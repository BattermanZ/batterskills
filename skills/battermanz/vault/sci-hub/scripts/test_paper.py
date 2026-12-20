"""Offline regression checks for paper.py."""

import unittest
from unittest.mock import patch

import paper


class Tests(unittest.TestCase):
    def test_errors(self):
        for xml in (b"<html/>", b"<article/>", b"502"):
            with self.assertRaises(ValueError):
                paper.article(xml)
        with self.assertRaises(ValueError):
            paper.verify(b"<html/>", "Wrong title")
        with self.assertRaises(ValueError):
            paper.identity("Another paper", "A different research article")

    def test_table(self):
        root = paper.article(
            b"<article><body><p>Here<table-wrap><table><tr><th>A</th><th>B</th></tr><tr><td/><td>2</td></tr></table></table-wrap></p></body></article>"
        )
        self.assertIn("Here", paper.render(root))
        self.assertIn("A\tB\n\t2", paper.render(root))

    def test_footer(self):
        self.assertEqual(paper.footer("See page 27"), "?")
        with self.assertRaises(ValueError):
            paper.identity(
                "Correction to: A different research article",
                "A different research article",
            )
        self.assertEqual(paper.footer("text\nPage 7/246"), "7")
        self.assertEqual(paper.footer("text\n42"), "?")

    def test_pages(self):
        with patch.object(
            paper, "search_page", side_effect=[(2, ["1"]), (2, ["2"])]
        ) as call:
            self.assertEqual(list(paper.ids("term")), ["1", "2"])
            call.assert_called_with("term", 1)
