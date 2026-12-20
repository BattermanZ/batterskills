"""Find PubMed papers, fetch PMC XML or publisher supplements and locate citations."""

import argparse
import base64
import json
import os
import re
import subprocess
import time
import xml.etree.ElementTree as ET
from pathlib import Path
from urllib.parse import urlencode
from urllib.request import urlopen

BASE = "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/"


def get(url):
    with urlopen(url, timeout=60) as response:
        return response.read()


def search_page(term, start):
    query = urlencode(
        {
            "db": "pubmed",
            "term": term,
            "retstart": start,
            "retmax": 100,
            "retmode": "json",
        }
    )
    result = json.loads(get(BASE + "esearch.fcgi?" + query))["esearchresult"]
    return int(result["count"]), result["idlist"]


def ids(term):
    seen = set()
    while True:
        count, batch = search_page(term, len(seen))
        if not count and not seen and not batch:
            print("No PubMed matches")
            return
        if count > 9999:
            raise ValueError("Narrow query to at most 9999 results")
        if not batch or seen.intersection(batch) or len(set(batch)) != len(batch):
            raise ValueError("Empty or repeated PubMed results")
        seen.update(batch)
        yield from batch
        if len(seen) == count:
            return
        time.sleep(0.5)


def article(data, expected=None):
    try:
        root = ET.fromstring(data)
    except ET.ParseError as exc:
        raise ValueError("Invalid XML") from exc
    for node in root.iter():
        node.tag = node.tag.split("}")[-1]
    if root.tag in ("pmc-articleset", "article-set"):
        root = root.find("article")
    if root is None or root.tag != "article" or not text(root.find("body")):
        raise ValueError("No article body. Try PMC HTML.")
    if expected and not any(
        text(n).removeprefix("PMC") == expected
        for n in root.findall("./front/article-meta/article-id")
        if n.get("pub-id-type") in ("pmc", "pmcid")
    ):
        raise ValueError("PMC identifier mismatch or unknown")
    return root


def text(node):
    return " ".join("".join(node.itertext()).split()) if node is not None else ""


def render(root):
    lines = []

    def walk(node):
        if node.tag == "tr":
            lines.append(
                "\t".join(text(cell) for cell in node if cell.tag in ("th", "td"))
            )
        elif (
            node.tag in ("label", "article-title", "title", "p")
            and node.find(".//tr") is None
        ):
            lines.append(text(node))
        else:
            if node.tag == "p" and node.text:
                lines.append(node.text.strip())
            for child in node:
                if node.tag == "p" and child.find(".//tr") is None:
                    lines.append(text(child))
                else:
                    walk(child)
                if node.tag == "p" and child.tail:
                    lines.append(child.tail.strip())

    walk(root)
    return "\n".join(lines)


def footer(page):
    match = re.search(r"(?im)^[ \t]*page\s+(\d+)(?:\s*(?:of|/)\s*\d+)?\s*\Z", page)
    return match[1] if match else "?"


def identity(first, title):
    def norm(s):
        return re.sub(r"[\W_]+", "", s.casefold())

    if (
        re.search(r"(?im)^\s*(correction|erratum|retraction)\b", first)
        or len(norm(title)) < 12
        or norm(title) not in norm(first)
    ):
        raise ValueError("First page title mismatch or uncertain")


def pdftext(data, *args):
    return subprocess.run(
        ["pdftotext", *args, "-", "-"], input=data, stdout=subprocess.PIPE, check=True
    ).stdout.decode()


def verify(data, title):
    if not data.startswith(b"%PDF-"):
        raise ValueError("Expected PDF")
    identity(pdftext(data, "-f", "1", "-l", "1"), title)


def download(landing, url, title):
    from playwright.sync_api import sync_playwright

    with sync_playwright() as pw:
        browser = pw.chromium.launch(
            channel="chrome", headless=not bool(os.getenv("DISPLAY"))
        )
        page = browser.new_page()
        page.goto(landing, wait_until="domcontentloaded", timeout=60000)
        page.wait_for_timeout(6000)
        print(page.title())
        encoded = page.evaluate(
            """async url => {
                const response = await fetch(url, {mode: "same-origin", signal: AbortSignal.timeout(60000)});
                if (!response.ok) throw Error("HTTP " + response.status);
                const blob = await response.blob();
                return await new Promise((resolve, reject) => {
                    const reader = new FileReader();
                    reader.onerror = () => reject(reader.error);
                    reader.onload = () => resolve(reader.result.split(",")[1]);
                    reader.readAsDataURL(blob);
                });
            }""",
            url,
        )
        data = base64.b64decode(encoded, validate=True)
        verify(data, title)
        return data


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="action", required=True)
    for name, args in {
        "search": "query out",
        "pmc": "pmcid out",
        "xml": "source out",
        "pdf": "landing url title out",
        "cite": "source phrase",
    }.items():
        cmd = sub.add_parser(name)
        for arg in args.split():
            cmd.add_argument(arg)
    a = parser.parse_args()
    if a.action == "cite":
        found = False
        for i, page in enumerate(
            pdftext(Path(a.source).read_bytes(), "-layout").split("\f"), 1
        ):
            for line in page.splitlines():
                if a.phrase.casefold() in line.casefold():
                    print(f"PDF {i} printed {footer(page)} | {line.strip()}")
                    found = True
        if not found:
            raise ValueError("No match")
        return
    if a.action == "search":
        data = "".join(i + "\n" for i in ids(a.query)).encode()
    elif a.action == "pmc":
        num = a.pmcid.removeprefix("PMC")
        if not num.isdecimal():
            raise ValueError("Expected PMC number")
        data = get(BASE + f"efetch.fcgi?db=pmc&id={num}&retmode=xml")
        article(data, num)
    elif a.action == "xml":
        data = render(article(Path(a.source).read_bytes())).encode()
    else:
        data = download(a.landing, a.url, a.title)
    with open(a.out, "xb") as file:
        file.write(data)
    print(a.out, len(data), "bytes, unopened")


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError, KeyError, subprocess.CalledProcessError) as error:
        raise SystemExit(str(error))
