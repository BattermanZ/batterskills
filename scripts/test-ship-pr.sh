#!/usr/bin/env bash
# Tests for ship-pr. GitHub and the mirror are bare repos in a throwaway
# directory, and gh is a stub that answers REST calls (`gh api`) from JSON files
# there, merging and deleting branches in the bare "GitHub" repo the way GitHub
# would. It refuses every other gh command the way a Claude Code cloud session
# does, so a pass proves ship-pr needs nothing but the REST API.
#
#   scripts/test-ship-pr.sh
set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
PASS=0 FAIL=0
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
unset CLAUDE_CODE_REMOTE

# --- the gh stub ---------------------------------------------------------------
mkdir -p "$T/bin"
cat >"$T/bin/gh" <<'EOF'
#!/usr/bin/env python3
import json, os, subprocess, sys
S = os.environ["GH_STATE"]
def load(p): return json.load(open(os.path.join(S, p)))
def save(p, d): json.dump(d, open(os.path.join(S, p), "w"))
def git(*a, cwd=None, check=True):
    r = subprocess.run(["git", *a], cwd=cwd, capture_output=True, text=True)
    if check and r.returncode: sys.exit(f"stub gh: git {a} failed: {r.stderr}")
    return r.stdout.strip() if check else r
a = sys.argv[1:]
with open(os.path.join(S, "gh.log"), "a") as f: f.write(json.dumps(a) + "\n")
gh_repo = os.environ["GH_REPO_DIR"]
opt = lambda name: a[a.index(name) + 1] if name in a else None
def out(data):
    expr = opt("--jq")
    if expr is None: print(json.dumps(data)); sys.exit(0)
    r = subprocess.run(["jq", "-r", expr], input=json.dumps(data), text=True, capture_output=True)
    sys.stdout.write(r.stdout); sys.exit(r.returncode)
def tip(branch):
    r = git("rev-parse", "-q", "--verify", "refs/heads/" + branch, cwd=gh_repo, check=False)
    return r.stdout.strip() if r.returncode == 0 else ""
def pull(n):
    p = load(f"pr-{n}.json")
    if not p["merged"]: p["head"]["sha"] = tip(p["head"]["ref"]) or p["head"].get("sha", "")
    return p
if a[0] != "api":
    # What the GitHub proxy of a cloud session answers to gh's GraphQL commands.
    sys.exit("HTTP 403: GitHub GraphQL is not available from Claude Code sessions; use the REST API")
method = opt("-X") or "GET"
fields = dict(a[i + 1].split("=", 1) for i, x in enumerate(a) if x == "-f")
path = [x for x in a[1:] if x.startswith("repos/")][0]
route, _, query = path.partition("?")
parts = route.split("/")
if parts[1:3] != ["Me", "Repo"]: sys.exit(f"stub gh: wrong repository in {path}")
rest = parts[3:]
if os.environ.get("GH_API_FAILS") and rest[0] == "issues":
    sys.exit("gh: Server Error (HTTP 502)")
if rest[0] == "pulls" and len(rest) == 1:
    out(load("open-prs.json"))
elif rest[0] == "pulls" and len(rest) == 2:
    out(pull(rest[1]))
elif rest[0] == "pulls" and rest[2] == "commits":
    out(load(f"pr-{rest[1]}-commits.json"))
elif rest[0] == "pulls" and rest[2] == "merge" and method == "PUT":
    pr = pull(rest[1])
    if fields.get("merge_method") != "merge": sys.exit("stub gh: not a merge commit")
    if fields.get("sha") != pr["head"]["sha"]:
        sys.exit("gh: Head branch was modified. Review and try the merge again. (HTTP 409)")
    w = os.path.join(S, "merge-clone")
    subprocess.run(["rm", "-rf", w])
    git("clone", "-q", gh_repo, w)
    git("checkout", "-q", pr["base"]["ref"], cwd=w)
    git("merge", "-q", "--no-ff", "-m", "Merge pull request", "origin/" + pr["head"]["ref"], cwd=w)
    git("push", "-q", "origin", pr["base"]["ref"], cwd=w)
    pr["state"] = "closed"; pr["merged"] = True
    pr["merge_commit_sha"] = git("rev-parse", "HEAD", cwd=w)
    save(f"pr-{rest[1]}.json", pr)
    if os.environ.get("PUSH_AFTER_MERGE"):
        git("checkout", "-q", pr["head"]["ref"], cwd=w)
        git("commit", "-q", "--allow-empty", "-m", "late", cwd=w)
        git("push", "-q", "origin", pr["head"]["ref"], cwd=w)
    if os.environ.get("MERGE_CLOSES", "1") == "1":   # the close-issues workflow
        for name in os.listdir(S):
            if name.startswith("issue-") and not name.endswith("-comments.json"):
                d = load(name)
                if "pull_request" not in d: d["state"] = "closed"; save(name, d)
    out({"merged": True, "sha": pr["merge_commit_sha"]})
elif rest[0] == "compare":
    base, head = "/".join(rest[1:]).split("...")
    out({"behind_by": int(git("rev-list", "--count", f"{head}..refs/heads/{base}", cwd=gh_repo)),
         "ahead_by": int(git("rev-list", "--count", f"refs/heads/{base}..{head}", cwd=gh_repo))})
elif rest[:2] == ["git", "refs"] and method == "DELETE":
    # The GitHub proxy of a cloud session rejects branch deletions.
    if os.environ.get("GH_DELETE_REFUSED"): sys.exit("gh: branch deletion is not allowed (HTTP 403)")
    git("update-ref", "-d", "refs/heads/" + "/".join(rest[3:]), cwd=gh_repo)
elif rest[:2] == ["git", "ref"]:
    sha = tip("/".join(rest[3:]))
    if not sha: sys.exit("gh: Not Found (HTTP 404)")
    out({"object": {"sha": sha}})
elif rest[0] == "issues" and len(rest) == 3:
    f = f"issue-{rest[1]}-comments.json"
    out(load(f) if os.path.exists(os.path.join(S, f)) else [])
elif rest[0] == "issues":
    f = os.path.join(S, f"issue-{rest[1]}.json")
    if not os.path.exists(f): sys.exit("gh: Not Found (HTTP 404)")
    out(load(f"issue-{rest[1]}.json"))
else:
    sys.exit(f"stub gh: unhandled {a}")
EOF
chmod +x "$T/bin/gh"

# --- a scenario ------------------------------------------------------------------
# GitHub and the mirror both hold dev and feature/x; the checkout sits on
# feature/x; pull request #5 asks to merge it and closes issue #7. The checkout's
# origin names github.com, rewritten to the bare repo, as a real checkout's does.
setup() {
  rm -rf "$T/s"; mkdir -p "$T/s/state"
  S="$T/s" G="$T/s/github.git" F="$T/s/forge.git" W="$T/s/work"
  git init -q --bare -b dev "$G"; git init -q --bare -b dev "$F"
  git clone -q "$G" "$W" 2>/dev/null
  git -C "$W" config "url.$G.insteadOf" git@github.com:Me/Repo.git
  git -C "$W" remote set-url origin git@github.com:Me/Repo.git
  git -C "$W" remote set-url --add --push origin "$G"
  git -C "$W" remote set-url --add --push origin "$F"
  git -C "$W" remote add BatterForge "$F"
  echo a >"$W/a"; git -C "$W" add a; git -C "$W" commit -qm base
  git -C "$W" push -q origin dev
  git -C "$W" switch -qc feature/x; echo b >"$W/b"; git -C "$W" add b; git -C "$W" commit -qm work
  git -C "$W" push -q origin feature/x
  export GH_STATE="$S/state" GH_REPO_DIR="$G"
  pr base=dev head=feature/x body="Closes #7"
  echo '[]' >"$S/state/open-prs.json"
  issue 7 open "do the thing"
}
pr() { # pr key=value… : rewrites pull request #5
  local base=dev head=feature/x body="" mergeable=true from=Me/Repo kv
  for kv in "$@"; do local "$kv"; done
  jq -n --arg b "$base" --arg h "$head" --arg body "$body" --arg from "$from" --argjson m "$mergeable" '{state: "open",
    merged: false, mergeable: $m, merge_commit_sha: null, title: "A change", body: $body,
    base: {ref: $b, repo: {full_name: "Me/Repo"}}, head: {ref: $h, sha: "", repo: {full_name: $from}}}' \
    >"$S/state/pr-5.json"
  echo '[{"commit": {"message": "work"}}]' >"$S/state/pr-5-commits.json"
}
# open_prs <number>:<repository>:<head>:<base>… : the open pull requests GitHub
# lists. "deleted" is the repository of a fork that is gone.
open_prs() {
  printf '%s\n' "$@" | jq -R 'split(":") | {number: (.[0] | tonumber), base: {ref: .[3], repo: {full_name: "Me/Repo"}},
    head: {ref: .[2], repo: (if .[1] == "deleted" then null else {full_name: .[1]} end)}}' \
    | jq -s . >"$S/state/open-prs.json"
}
issue() { jq -n --arg s "$2" --arg b "$3" '{state: $s, body: $b}' >"$S/state/issue-$1.json"; }
comments() { local n=$1; shift; printf '%s\n' "$@" | jq -R '{body: .}' | jq -s . >"$S/state/issue-$n-comments.json"; }
# on_github <branch> <file>: a commit lands on GitHub's copy of the branch, as another merge would.
on_github() {
  rm -rf "$S/other"; git clone -q "$G" "$S/other" 2>/dev/null
  git -C "$S/other" checkout -q "$1"; echo z >"$S/other/$2"; git -C "$S/other" add "$2"
  git -C "$S/other" commit -qm "another change"; git -C "$S/other" push -q origin "$1"
}

run() { OUT="$(cd "$W" && PATH="$T/bin:$PATH" SHIP_PR_WAIT=1 SHIP_PR_POLL=1 "$HERE/ship-pr" "$@" 2>&1)"; RC=$?; }
ref() { git -C "$1" rev-parse -q --verify "refs/heads/$2" 2>/dev/null; }

check() { # check <name> <condition…>
  local name="$1"; shift
  if "$@"; then PASS=$((PASS + 1)); else FAIL=$((FAIL + 1)); echo "FAIL: $name"; printf '    %s\n' "${OUT//$'\n'/$'\n'    }"; fi
}
has() { grep -qF -- "$1" <<<"$OUT"; }
not() { ! "$@"; }
merged_on_github() { [[ "$(jq -r .merged "$S/state/pr-5.json")" == true ]]; }

# --- tests ------------------------------------------------------------------------
setup; run 5
check "a clean merge exits 0" [ "$RC" = 0 ]
check "the merge commit is on GitHub's dev" merged_on_github
check "the mirror's dev matches GitHub's" [ "$(ref "$G" dev)" = "$(ref "$F" dev)" ]
check "the branch is gone from GitHub" [ -z "$(ref "$G" feature/x)" ]
check "the branch is gone from the mirror" [ -z "$(ref "$F" feature/x)" ]
check "the branch is gone locally" [ -z "$(ref "$W" feature/x)" ]
check "the checkout is on dev at the merge" [ "$(git -C "$W" branch --show-current)" = dev ]
check "local dev is GitHub's dev" [ "$(ref "$W" dev)" = "$(ref "$G" dev)" ]
check "the issue is reported closed" has "#7 closed"
check "every call to gh was a REST call" not grep -qv '^\["api"' "$S/state/gh.log"

run 5
check "a second run finishes cleanly" [ "$RC" = 0 ]
check "a second run finds the branch already gone" has "already gone from GitHub"

setup; pr base=main; run 5
check "a pull request into main is refused" [ "$RC" = 1 ]
check "and nothing was merged" not merged_on_github

release_branch() { git -C "$W" branch -q "docs/release-v$1" dev; git -C "$W" push -q origin "docs/release-v$1"; }

setup; release_branch 1.2.3; run 5
check "a release branch with no tag blocks other merges" [ "$RC" = 1 ]
check "the refusal names the release" has "docs/release-v1.2.3, not yet tagged v1.2.3"
check "and nothing was merged" not merged_on_github

setup; release_branch 1.2.3; git -C "$W" tag v1.2.3 dev; git -C "$W" push -q origin v1.2.3; run 5
check "a tagged, finished release blocks nothing" [ "$RC" = 0 ]

setup; open_prs 9:Me/Repo:dev:main; run 5
check "the release's own pull request into main blocks too" [ "$RC" = 1 ]
check "the refusal names it" has "#9 dev → main"
check "and nothing was merged" not merged_on_github

setup; open_prs 9:Me/Repo:development:main; run 5
check "it blocks in a repository whose integration branch is development" [ "$RC" = 1 ]

setup; open_prs 9:Them/Repo:fix/typo:main; run 5
check "a fork's pull request into main does not block" [ "$RC" = 0 ]
check "and a note names it and where it is aimed" has "note: #9 fix/typo from Them/Repo is aimed at main"
check "and the merge went on" merged_on_github

setup; open_prs 5:Me/Repo:feature/x:dev 9:Them/Repo:fix/typo:dev; run 5
check "open pull requests into dev block nothing" [ "$RC" = 0 ]
check "and get no note" not has "#9"

setup; release_branch 1.2.3; open_prs 9:Me/Repo:docs/release-v1.2.3:main; run 5
check "a release branch aimed at main by mistake still blocks" [ "$RC" = 1 ]
check "as an untagged release" has "docs/release-v1.2.3, not yet tagged v1.2.3"

setup; open_prs 9:Them/Repo:dev:main; run 5
check "a fork's branch called dev does not block either" [ "$RC" = 0 ]
check "and a note names it" has "note: #9 dev from Them/Repo is aimed at main"

setup; open_prs 9:deleted:dev:main; run 5
check "nor does one whose fork was deleted" [ "$RC" = 0 ]
check "and the note says so" has "note: #9 dev from a deleted fork is aimed at main"

setup; open_prs 9:Me/Repo:hotfix:main; run 5
check "nor does another branch of the repository itself" [ "$RC" = 0 ]
check "and a note names it" has "note: #9 hotfix from Me/Repo is aimed at main"

setup; open_prs 8:Them/Repo:dev:main 9:Me/Repo:dev:main; run 5
check "a fork's pull request beside the release's does not hide it" [ "$RC" = 1 ]
check "the refusal names the release" has "#9 dev → main"
check "and not the fork's" not has "#8 dev → main"
check "and nothing was merged" not merged_on_github

setup; release_branch 1.2.3; pr head=docs/release-v1.2.3; run 5
check "the release's own bump merges" [ "$RC" = 0 ]
check "and its branch is kept, which keeps the release open" [ -n "$(ref "$G" docs/release-v1.2.3)" ]
pr base=dev head=feature/x body="Closes #7"; run 5
check "so a merge right after the bump is still refused" [ "$RC" = 1 ]

setup; release_branch 1.2.3; pr head=docs/release-v1.2.3 from=Them/Repo; run 5
check "a fork's branch named like the release's bump is not taken for it" [ "$RC" = 1 ]
check "and nothing was merged" not merged_on_github

setup; comments 7 "## Agent Brief" "- [x] done" "- [ ] the screen checked on a phone"; run 5
check "an unticked box stops the merge" [ "$RC" = 1 ]
check "the refusal quotes the box" has "- [ ] the screen checked on a phone"
check "and nothing was merged" not merged_on_github
run 5 --allow-unticked
check "--allow-unticked merges anyway" [ "$RC" = 0 ]
check "and says so" has "merging with unticked boxes"

setup; pr mergeable=false; run 5
check "a conflicting pull request is refused" [ "$RC" = 1 ]
check "the refusal says so" has "conflicts with dev"
check "and nothing was merged" not merged_on_github

# Behind its base: another merge landed on dev after the branch was cut.
setup; on_github dev z; run 5
check "a pull request behind its base is refused" [ "$RC" = 1 ]
check "the refusal counts the commits it lacks" has "#5 is behind dev by 1 commit"
check "and says how to bring it up to date" has "git merge origin/dev"
check "and nothing was merged" not merged_on_github
git -C "$W" fetch -q origin dev; git -C "$W" merge -q -m "Merge dev" origin/dev; git -C "$W" push -q origin feature/x; run 5
check "once the branch holds its base's latest code it merges" [ "$RC" = 0 ]
check "and the other change is still on dev" git -C "$G" cat-file -e dev:z

setup; pr body=""; issue 6 open ""; comments 6 "- [ ] a box in an issue only a commit names"
printf '%s\n' '[{"commit": {"message": "work"}}, {"commit": {"message": "more\n\nFixes #6"}}]' >"$S/state/pr-5-commits.json"; run 5
check "an issue named only in a commit message counts" [ "$RC" = 1 ]
check "its unticked box is quoted" has "a box in an issue only a commit names"

setup; issue 8 open ""; jq '.pull_request = {}' "$S/state/issue-8.json" >"$S/x" && mv "$S/x" "$S/state/issue-8.json"
issue 6 closed ""; pr body="Closes #8, fixes #6, closes #7"; run 5
check "a pull request and a closed issue named by keyword pass" [ "$RC" = 0 ]
check "the closed issue counts as closed" has "#6 closed"
check "the pull request is not waited on" not has "#8"

setup; git clone -q "$F" "$S/other" 2>/dev/null; echo z >"$S/other/z"; git -C "$S/other" add z
git -C "$S/other" commit -qm "mirror only"; git -C "$S/other" push -q origin dev; run 5
check "a mirror with its own commits stops the run" [ "$RC" = 1 ]
check "and says a person is needed" has "needs a person"
check "and the branch is not deleted" [ -n "$(ref "$G" feature/x)" ]

setup; PUSH_AFTER_MERGE=1 run 5
check "a branch pushed to after the merge does not fail the run" [ "$RC" = 0 ]
check "GitHub's copy of it is kept" [ -n "$(ref "$G" feature/x)" ]
check "with a note" has "on GitHub has commits that are not in the merge, kept"

setup; echo changed >"$W/b"; run 5
check "uncommitted work on the branch does not fail the run" [ "$RC" = 0 ]
check "the local branch is kept" [ -n "$(ref "$W" feature/x)" ]
check "the checkout stays on it" [ "$(git -C "$W" branch --show-current)" = feature/x ]
check "the change is still there" [ "$(cat "$W/b")" = changed ]

setup; git -C "$W" switch -q dev; git -C "$W" worktree add -q "$S/wt" feature/x; run 5
check "a branch held by another worktree is kept" [ -n "$(ref "$W" feature/x)" ]
check "with a note naming the worktree" has "checked out in $S/wt"
check "and local dev is fast-forwarded" [ "$(ref "$W" dev)" = "$(ref "$G" dev)" ]

setup; GH_API_FAILS=1 run 5
check "a GitHub that cannot be read stops the run" [ "$RC" = 1 ]
check "saying so" has "HTTP 502"
check "and nothing was merged" not merged_on_github

setup; pr body="Closes #99, closes #7"; run 5
check "an issue number that does not exist is skipped" [ "$RC" = 0 ]

setup; git -C "$W" push -q origin dev:refs/heads/stack; pr base=stack body="Closes #7"; run 5
check "a base the workflow does not watch merges" [ "$RC" = 0 ]
check "without waiting on the issues" has "stay open"

setup; git -C "$W" worktree add -q "$S/wt" dev; run 5
check "dev held by another worktree does not fail the run" [ "$RC" = 0 ]
check "the branch checked out here is kept" [ -n "$(ref "$W" feature/x)" ]
check "with a note" has "cannot be (is it checked out elsewhere?)"

setup; git -C "$W" remote set-url BatterForge "$S/nowhere.git"; run 5
check "an unreachable mirror stops the run after the merge" [ "$RC" = 1 ]
check "saying so" has "the mirror cannot be reached"
check "before any branch is deleted" [ -n "$(ref "$G" feature/x)" ]
git -C "$W" remote set-url BatterForge "$F"; run 5
check "running it again finishes the job" [ "$RC" = 0 ]
check "the mirror catches up" [ "$(ref "$G" dev)" = "$(ref "$F" dev)" ]
check "and the branch goes" [ -z "$(ref "$G" feature/x)" ]

setup; MERGE_CLOSES=0 run 5
check "an issue the workflow never closes fails the run" [ "$RC" = 1 ]
check "naming the issue" has "#7 is still open"

setup; git -C "$W" remote remove BatterForge; run 5
check "a checkout with no mirror is refused outside a cloud session" [ "$RC" = 1 ]
check "and nothing was merged" not merged_on_github

setup; GH_DELETE_REFUSED=1 run 5
check "a branch GitHub will not delete stops the run outside a cloud session" [ "$RC" = 1 ]

# --- in a Claude Code cloud session -------------------------------------------------
# No mirror remote, origin in the https form a probe session showed on 24 December
# 2026, and GitHub's proxy rejects branch deletions.
cloud() {
  git -C "$W" remote remove BatterForge
  git -C "$W" config --unset-all remote.origin.pushurl
  git -C "$W" config "url.$G.insteadOf" https://github.com/Me/Repo
  git -C "$W" remote set-url origin https://github.com/Me/Repo
}
setup; cloud; CLAUDE_CODE_REMOTE=true GH_DELETE_REFUSED=1 run 5
check "in a cloud session a clean merge exits 0" [ "$RC" = 0 ]
check "the merge is on GitHub" merged_on_github
check "the mirror is left to the ticket queue's driver" has "no mirror remote here"
check "and is not touched" [ "$(ref "$G" dev)" != "$(ref "$F" dev)" ]
check "a refused branch deletion is a note" has "GitHub refused to delete feature/x"
check "the checkout ends on dev at the merge" [ "$(git -C "$W" rev-parse HEAD)" = "$(ref "$G" dev)" ]
check "the issue is reported closed" has "#7 closed"
# The driver's pass on BatterCode: the same command in a checkout that has the mirror.
git clone -q "$G" "$S/home" 2>/dev/null
git -C "$S/home" config "url.$G.insteadOf" git@github.com:Me/Repo.git
git -C "$S/home" remote set-url origin git@github.com:Me/Repo.git
git -C "$S/home" remote add BatterForge "$F"
W="$S/home"; run 5
check "run again outside the cloud session, it finishes a merge made in it" [ "$RC" = 0 ]
check "the mirror catches up" [ "$(ref "$G" dev)" = "$(ref "$F" dev)" ]
check "and the branch goes from GitHub" [ -z "$(ref "$G" feature/x)" ]

setup; cloud; on_github dev z; CLAUDE_CODE_REMOTE=true run 5
check "in a cloud session a pull request behind its base is refused too" [ "$RC" = 1 ]
check "and nothing was merged" not merged_on_github

setup; git -C "$W" remote set-url origin https://example.com/Me/Repo.git; run 5
check "an origin that names no GitHub repository is refused" [ "$RC" = 1 ]
check "saying how to name it" has "SHIP_PR_REPO"
OUT="$(cd "$W" && PATH="$T/bin:$PATH" SHIP_PR_REPO=Me/Repo SHIP_PR_WAIT=1 SHIP_PR_POLL=1 "$HERE/ship-pr" 5 2>&1)"; RC=$?
check "SHIP_PR_REPO names it instead" has "#5 A change"

setup; run 5x
check "a bad argument is refused" [ "$RC" = 2 ]

echo "ship-pr: $PASS passed, $FAIL failed"
((FAIL == 0))
