---
name: implement
description: "Claim, implement, validate, and ship one issue or spec."
disable-model-invocation: true
---

Implement exactly one issue or spec through to a pushed commit. For issue work, the issue is the completion ledger.

When given a ticket, fetch it, read it whole, and before anything else open with `TL;DR #<n>: <title>`: what the problem is and what the fix will be, in at most five plain lines.

## Running without questions, and running now

**"Stop asking" means carry on to the end.** When the user says to stop asking, or that nothing needs their approval until the end, keep working through step 6 (and step 7 where it applies) with no further questions: take your recommended default on each open point and record it in the issue's ledger, or the final report for spec work. The ticket, its branch and its work are kept until step 6 ships them. Abandoning the ticket, or deleting its branch or work, takes the user's explicit "stop", "abandon" or "drop this ticket".

That instruction answers questions; it grants no gate. A *risky* live test (step 1) that the brief does not carry as approved, a ticket someone else holds and a production environment still need the user's explicit approval, and a gate that stops (a dirty worktree, failed tracker access, a failed check or live pass, a merge conflict) still stops and reports.

**Every step runs now.** When a step looks better run at another time (at night, off-peak, later), say so in one line and run it now. It waits only when the user or the repo's instructions say to wait.

## Related faults, and work outside the ticket

A fault is **related** when it sits in this ticket's area: it breaks the same rule, or it lives in the part of the app this ticket changes. "Every way a note can name a picture" is one area; so is "what a Git commit takes in".

**List the family before the fix.** Before fixing a bug, name the rule it breaks and list the other ways that rule can fail: each form of input, each place in the code that applies the rule, each state it can meet. Test each one and write the list in the ledger, one line each, `fails` or `holds`. The list is complete when every place that applies the rule is on it.

**A related fault is fixed in this ticket**, whether the family list, the work or the review turned it up. The user has approved this for every repo, so a related fault is part of the requested outcome, and a repo's scope or work-packet rule is met by writing it down first: add it to the issue body as an unticked box with its reproduction, then fix it (spec work lists it in the final report). It becomes a follow-up instead when one of these holds:

- this ticket already holds 5 faults, its own included;
- step 4's full run has passed, and this change did not cause the fault;
- the issue names it as out of scope;
- it needs a choice only the user can make, or a *risky* live test (step 1).

**A follow-up** is everything else the work turns up that needs doing: a fault outside this ticket's area, or work the change made due, such as a release step or a caller that depends on what changed. File each one yourself as soon as it is clear, at any step; the final report names what you filed.

**Stale documentation is not a follow-up.** A doc, runbook, README, instruction or memory file that is wrong, whether this change made it so or it already was, is fixed in this session, and the final report names what you fixed. A ticket costs a whole fresh session; a stale paragraph costs a few lines here.

### Filing a follow-up

Faults collect in one open **area ticket** per area, titled `<Area>: faults to fix together`, with the area in the repo's own words (its module map or glossary, where it has one). Unreliable tests and developer tools are areas too. Two kinds of follow-up get a ticket of their own instead, with the same reproduction and brief and the repo's label for awaiting the maintainer's approval (`needs-triage` by default): work the change made due, which waits for this ticket to ship (step 7), and a fault that needs a choice only the user can make.

1. **Reproduce a fault once and keep the reproduction**: the command or steps, what they showed, the files whose code they exercise, and the commit they ran at, noting any uncommitted change the worktree held then. A follow-up with nothing to reproduce skips this.
2. **Find its area ticket.** List the tracker's open issues whose title ends in `faults to fix together` and take the one for the part of the app the fix lands in. It can take the fault when it is `ready-for-agent`, it is unassigned, its body opens with no `Do not start yet` line, and it holds fewer than 5 faults. When none can, create one, labelled `ready-for-agent` from the start: the user has approved handing every such fault to an agent, and the label holds even when this run ends without shipping.
3. **Write the fault into its body**, following the repo's own rules for tickets an agent writes, a public tracker's included. Under `## Faults`, near the top, goes one unticked box per fault. Below, each fault has a section of its own: the ticket it was found under, the reproduction, and an agent brief in the form [triage's AGENT-BRIEF.md](../triage/AGENT-BRIEF.md) sets out (naming the cause when you know it), its acceptance criteria as plain bullets, so that the unticked boxes count the faults left.
4. **Fetch it back** and confirm the box, the section and the label are there and the ticket is still unassigned. If a session took it meanwhile, take the fault out again and create a new area ticket for it. Record the number in this issue's ledger, or in the final report for spec work. When the repo names no tracker, list the follow-up in the final report instead.
5. **Carry on with this ticket without fixing it**, unless the user says to fold it into the same change.

### Working an area ticket

One session fixes all its faults in one change. Tick a fault's box when the evidence proves every one of its criteria. A fault that turns out to need a choice, a risky live test or a session of its own leaves the ticket, so that the others still ship: move its box and section to a new ticket and note the move in the ledger.

## Work that lands in stages

Some work reaches production one **stage** at a time: in a repo that deploys what is pushed, a later stage can need what an earlier one created (an account's user number, a registered agent) before it can be written. Write the stage plan in the issue's ledger before the first stage ships. Draft every stage before the first push, in the tree or as patch files in the session scratchpad when a stage must stay out of the tree until its turn, with a named placeholder for each value only an earlier stage can produce. Step 4 reviews and runs the whole plan once, every later stage's draft included in the review surface.

The stages then ship in order, each through the repo's commit, push and deployment gates and verified live before the next starts. A stage whose diff matches its reviewed draft, placeholders filled in, ships with no new review. A stage that departs from its draft is a fix after review (step 4). Step 5's live acceptance runs once the last stage is live, and step 6 closes the issue after it.

## 1. Establish the guardrails

Read every applicable `AGENTS.md`, from the repository root down into the directories the work touches. Re-check for nested instructions as the implementation surface becomes known.

Before changing code, identify from those instructions how to start or reach the app's live test environment and how to exercise its public interface. A production environment is not a test environment unless the user explicitly authorizes it.

If no usable live-test procedure is documented, decide how to test once you know the work: after step 2 has resolved and read it, and before changing code. Ask whether the change can be exercised entirely in disposable space. Disposable means three things at once: this run creates it, it sits under the session scratchpad or a temp directory, and this run removes it when step 5 ends, pass or fail. A throwaway Git repo with no remote outside that space, a fixture process started by this run and stopped by its saved PID, and an agent session pointed at a temporary copy of its settings and config directory all qualify. A test is not disposable when it touches any of:

- another host, which includes anything reached over SSH;
- a running service or container this run did not start;
- a container this run started that fails any condition of the throwaway-container rule below;
- a remote or a tracker outside the disposable space;
- real user data;
- shared configuration in the home directory (agent settings, hooks, skill links, shell startup files) rather than a temporary copy of it;
- anything else outside the disposable space: a message or alert that reaches a person, a paid call to an outside service, a write elsewhere on the machine.

A throwaway container also counts as disposable, on Docker or Podman, although the engine keeps it outside the scratchpad and temp directories. It qualifies when all of these hold:

- this run starts it;
- it publishes no host port;
- it mounts only disposable space or a volume this run created, so no real data, no shared home-directory configuration and no live checkout (copy the files into disposable space or into the image instead);
- it joins only a network this run created, or none; the engine's default network counts as one a running service may use;
- it runs unprivileged: no `--privileged`, no added capabilities, no host devices;
- this run removes it, with every network and volume it created, when step 5 ends, pass or fail.

Images pulled or built for it may stay. The engine storing it is not "a write elsewhere on the machine".

**A disposable test needs no approval.** Design it, record it in the issue's ledger (or the final report for spec work), run it at step 5, and carry on without asking.

**A live test is approved unless it is risky.** Design it with the smallest effect on the real system that still proves the change, record it in the ledger (or the final report for spec work), run it at step 5 and carry on without asking, in an unattended run too. A live test is *risky* when it could do either of these:

- **cut access**: lock the user or the agents out, by touching agent SSH access or its certificates, sign-in (an identity provider, an access proxy), DNS, a VPN or tunnel, a reverse proxy or firewall, or a hypervisor;
- **lose data for good**: delete or overwrite real data with no verified backup, migrate a database without a copy taken first, or touch the backups themselves.

**A risky test needs the user's approval.** The brief may carry it, under a section headed `**Live test (approved by the maintainer at triage, <date>):**`: that procedure is approved as written, unattended runs included. Otherwise stop, propose the procedure, say what makes it risky, and wait. Approving it clears this gate for the whole run: record the approved procedure in the ledger and continue to the end with no second stop to confirm it.

A procedure that has to change is checked again: still disposable, still not risky, or within what the user approved, carries on; a change that makes it risky stops and asks.

Work that looks docs-only, as step 4 defines it, can leave this decision until step 4 picks the path. Docs-only work has no live pass, so it needs no procedure and no approval. If step 4 picks the full-run path instead, settle the procedure by this rule before step 5.

Read the repo's `AGENTS.md` and `AGENTS.local.md` if present for its issue-tracker instructions and coding-standards pointers. Follow the references they name, at the phases the repo assigns them. Ask the user for a needed pointer only when neither instruction file supplies it. An explicit statement that there is no separate standards document is sufficient. This skill names no tracker of its own.

Inspect the worktree and branch before claiming the work. On a clean worktree, record the starting `HEAD` as the review fixed point and confirm pushing this branch will not include unrelated unpushed commits. If the current branch is not the repo's default branch, record the default branch too: step 6 merges the work into it, so the branch must carry nothing but this work on top of the default branch.

A dirty worktree is a **handover** or a stop. It is a handover when all three hold:

- every uncommitted file belongs to one issue, and that issue is assigned to you;
- that issue's ledger records the automated checks, the review and the live pass as done, or the live pass as skipped for docs-only work;
- no uncommitted file was modified after that record was written.

On a handover, resume that issue at step 6. Its ledger is the evidence: the checks, the review and the live pass stand as recorded. Ask the user only for what the ledger still shows outstanding, such as a check on their own device. Once it has shipped, start any further work from step 1 on the clean worktree.

Anything else is a stop: ask the user to resolve or explicitly include the pre-existing work.

## 2. Resolve and claim the work

- **An issue was supplied:** fetch it from the repo's tracker and confirm its title and repository. If it already has any assignee, require the user's explicit green light for that assigned issue; invoking this skill alone is not that green light. An assignee means a session is working on the issue now, or one left it without unassigning.
- **No work was supplied:** list the tracker's open issues carrying the `ready-for-agent` label, one line per issue rather than every body: `forgejo list --label ready-for-agent --brief` on Forgejo, which also marks open blockers and a parked body (one whose first line, after any `> *This was generated by AI ...*` note, starts with "Do not start yet"); on GitHub, `gh issue list --state open --limit 1000 --json number,title,labels,assignees` filtered by label name yourself, since `gh`'s `--label` filter has missed issues. Exclude assigned issues, issues with open blockers and parked issues, then choose the oldest eligible issue (lowest issue number). On GitHub that listing shows neither blockers nor the parking line, so read the candidate with `gh issue view` before claiming it and move to the next one if either applies. Stop if none is available.
- **The chosen issue is unassigned:** assign it to yourself, the way the tracker assigns work, before editing code, then fetch it again and verify the assignment succeeded. The assignee means only that this session is working on it.
- **Leaving without shipping:** when this run stops at a gate or ends without closing the issue, unassign it before you stop. When what stopped it still holds (an answer only the user can give outside a session, a date, an outside event), open the issue's body, after any AI note, with `> **Do not start yet.** <what it waits for>` (when it waits for the user, "Waits for <their name>: <what>"), so no queue or later run takes it. A question the next session can ask the user needs `needs-a-choice` instead. Never leave an issue assigned to park it.
- **A spec with no issue was supplied:** continue without issue actions.

**Read the ledger whole**: the body and every comment. The brief specifying the work, and the decisions that reshaped it, are often comments, so an issue read from its body alone can miss the contract entirely.

Issue work requires a tracker the repo's instructions name and working access to it. If the instructions name none, or name several without saying which leads, ask the user. If access fails, stop before claiming or changing anything. Do not substitute a tracker the repo did not name.

## 3. Implement and check

Implement the agreed work without reopening its design. A bug starts with its family list ("Related faults, and work outside the ticket"). Call the Skill tool with "tdd" where possible. Where the issue or spec already records the seams under test, use those. Otherwise choosing them is your call in this run, not a question for the user. Either way, before the first test, write the seams in the issue's ledger (or the final report for spec work) and carry on. That record is the agreement `tdd` asks for, so do not stop to confirm it. A bug whose ledger records a reproduction starts its fix from that reproduction, with no fresh one first; the failing test the fix begins from is part of the fix. As you go, run the quick checks: typechecking, the formatter and linter where they are fast, and the focused tests around the change.

This step ends when the quick checks pass. The full test suite does not run in this step, and neither does any repository-required validation: both wait for step 4, after the review fixes.

## 4. Review, fix and run the full checks

Call the Skill tool with "code-review" against the complete change since the recorded starting `HEAD`, including committed, staged, unstaged, and untracked work. Supply the issue or spec explicitly so the Spec axis does not depend on commit messages.

Resolve every actionable finding: fix it or record why it does not apply, and rerun the quick checks the fixes touch. No hard Standards finding, Spec finding, or blocker or major Defects finding may remain unresolved.

Once every finding is resolved, the tree that review covered is the **last reviewed state**; record its commit, or its diff hash for uncommitted work, in the ledger. **A fix after review is reviewed as a delta**: a behaviour change made after that point, from a failed full run, a stage that departs from its draft or a live pass, calls "code-review" with the last reviewed state as its fixed point and runs its Defects axis alone, adding the Spec axis when the fix changes what an acceptance criterion describes. Gather every fix one failure or live pass calls for into a single delta review. Its resolved findings move the last reviewed state forward.

Then decide which path the checks take, the **docs-only path** or the **full-run path**, and record it in the ledger, or in the final report for spec work.

**The docs-only path** is for a change to documentation and nothing else. The repo decides what counts as documentation: its `AGENTS.md` names it, or its check command detects it. Where the repo has no such rule, a change is docs-only when every changed path is Markdown outside any directory the build reads; under this fallback, Markdown that a tool or an agent loads as instructions, such as a skill or a prompt, is not documentation. Docs-only work runs the repo's fast text checks (a Markdown linter, a link or spelling check, whatever the repo has) and every repository-required validation that is not a build or a test suite. It skips the full suite, the dev server and live acceptance, and goes on to step 5, which records the skip.

**The full-run path** is for every other change. Run the full test suite and every repository-required validation once, on the reviewed and fixed code. This run is the gate for live acceptance:

- **The tree holds still while it runs.** Land no edit during the run. Record `git status --porcelain` and `git diff HEAD | sha256sum` before it starts and compare them when it ends. A run the tree changed under proves nothing: discard its result and run it again.
- **A failure gets a fix, and the fix decides what reruns.** A fix that only changes formatting, answers a lint finding without changing behaviour, or corrects a test's own mistake reruns only what failed: the failing test, the lint or the format step, not the whole suite. A fix that changes behaviour, a lint fix included, gets its delta review first, so nothing reaches live acceptance unreviewed, and that path ends in a new full run.
- **A failure that passes on an unchanged rerun is a flaky test.** Name the test in the ledger, or in the final report for spec work, and take the passing run.
- **The full run is a command of its own.** Never chain it with `git commit`, a push or a merge: that only repeats a run that just passed. Step 6's rerun after a merge that was not a fast-forward is not chaining; it runs alone, before the push. Neither are the repo's own commit-time checks, such as a pre-commit hook: they run as the repo set them, and this skill never bypasses them.

A repo rule that asks for more wins over both the docs-only path and the rerun of the failed part only: a full suite or a live pass that its `AGENTS.md` requires before every merge still runs.

The step ends when one full run has passed on a tree that did not change during it, or every failure in it had a fix that changed no behaviour and each failed part has since passed on its rerun.

## 5. Run final live acceptance

On the docs-only path, skip this step, apart from its rule below for a criterion only later outside state can prove: record in the ledger that the live pass was skipped because the change is docs-only, and go to step 6.

Once step 4's full run has passed, start or reach the live test environment step 1 settled: the documented one, the disposable one you designed, or the live test step 1 recorded. Exercise the changed behaviour through the app's real public interface and verify every applicable acceptance criterion. Record the commands, paths, URLs, or other evidence used. When the pass ends, pass or fail, remove any disposable space this run created for it, stop its fixture processes by their saved PIDs, remove its throwaway containers with the networks and volumes they created, and record that in the ledger.

**A criterion only later outside state can prove is not waited for here.** When a criterion depends on outside state this run's own action did not set off, or that is not certain within about 30 minutes (a scheduled job's next run, a timer, a result that may never come), check it once now. If it is not settled, hand it to a `follow-up add --check` card that says what to do for each outcome, record the card's link in the ledger, and carry on with the run. On a Forgejo tracker the card names the issue with `--ticket <owner>/<repo>#<n>` and the box stays unticked, for the card's check to tick before it closes the issue. `--ticket` reaches only Forgejo, so on any other tracker tick the box with a note naming the card, and the card files a new ticket if the outcome is bad. When a card already covers the criterion, start no watch at all. This is the global waiting rule ("Wait in the session for two things only") where that file is loaded. The deploy pipeline that step 6's push sets off stays a post-push check, run after that push as the repo's gates say.

If live acceptance exposes a defect, carry the pass on as far as it can go to find the others, fix them with the quick checks, and return to step 4 for one delta review of those fixes before repeating live acceptance. The final live pass must exercise the reviewed code. On the full-run path, a failed or skipped live pass blocks every remaining step.

## 6. Complete and ship

For issue work:

1. Check off each implementation or acceptance checkbox only when the live-pass evidence proves it complete, or, for docs-only work, the text checks and the diff. The checkboxes sit wherever the brief does, a comment as readily as the body; tick them in place there: save that text to a file, edit it, and write it back the tracker's way. Tick one proved box per command, matched by its whole text as a fixed string, so every other box keeps its state, a box a card holds on Forgejo included. A pattern that ticks every box at once is never the form:

   ```sh
   awk -v box='Retries stop after three attempts' '{ t = $0; sub(/^[ \t]*[-*+] \[ \] /, "", t) } t == box { sub(/\[ \]/, "[x]") } 1' body.md > body.tmp && mv body.tmp body.md
   ```

2. Fetch the issue again, comments included, and verify every required checkbox is checked. Count the unticked boxes in that fetched text, body and comments both, with a command that exits 0 at any count, so zero left reads as success:

   ```sh
   grep -cE '^[[:space:]]*[-*+] \[ \]' fetched.md || true
   ```

   Every required box the count finds blocks the release, except one step 5 handed to a card: it blocks only the close, which that card's check does.

Then inspect the final diff, commit only the intended work to the current branch, push that branch, and verify the remote contains the commit. Follow all repository-specific commit, push, deployment, and post-push validation gates in `AGENTS.md`.

If the work sits on a branch other than the default branch, merge it in and delete it:

1. Fetch the remote. Merge the work branch into the default branch, fast-forward when the default branch has not moved, a merge commit when it has. A conflict is a stop: abort the merge, leave both branches as they are, and report it.
2. When the merge was not a fast-forward, rerun every repository-required validation on the merged result, as a command of its own, before pushing it. Docs-only work reruns the checks step 4 gave it instead.
3. Push the default branch and verify the remote contains the merge.
4. Delete the work branch on the remote and locally. If it is checked out in a worktree you created for this work, remove that worktree first. A branch with an open pull request gets that pull request closed as merged by the tracker, or closed by you with a comment pointing at the merge commit.

Where the repo's instructions require a different landing path, such as merging only through a reviewed pull request, follow them instead and report what is left for a human.

When a Forgejo card holds a box, push but leave the issue open for the card to close: open its body, after any AI note, with `> **Do not start yet.** A follow-up card closes this: <card link>`, unassign it, and report the card's link. Inside a ticket-queue run, write `carded <commit> <card link>` instead of `shipped`, once the commit is on origin and that line is in the body, since `shipped` needs a closed issue.

Otherwise close the issue, the way the tracker closes work, only after validation, checkbox completion, commit, push, the merge and branch deletion, and any required post-push checks have all succeeded. Fetch it once more and verify it is closed. On any failure, leave the issue open and report the exact blocking gate.

## 7. Hand on the follow-ups

Once the work has shipped (pushed, a ticket a card holds included), hand every follow-up filed during this run to an agent, without asking. The user has approved this once for all follow-ups, so a question about one is never asked.

Area tickets carry `ready-for-agent` already. On each ticket for work the change made due, replace the awaiting-approval label with `ready-for-agent` and fetch it back to confirm. A ticket that needs the user's choice keeps its label, and the final report names it with its question. Then:

- **Inside a ticket-queue run** (its prompt names a status file), relabel before writing the `shipped`, `carded` or `closed` line, because the queue closes the pane once it reads that line. The label is the hand-off: a queue choosing its own tickets takes each one in its turn. Start no second queue on the same checkout. A queue given named issues never chooses, so the report also gives `ticket-queue <count> <N…>` for after it ends.
- **Otherwise, from a Herdr pane** (`HERDR_ENV=1`) in a repo ticket-queue serves (origin on GitHub or on `forgejo.batterlan.cc`, as Kamosu, Hatchdoor and batterlab are): call the Skill tool with "herdr", split a new pane in the checkout, and once the checkout is back on its integration branch with a clean tree, run `ticket-queue <count> <N…>` there, naming every `ready-for-agent` ticket that holds a follow-up. The step ends when that pane shows the queue's line for the first one, `[queue <time>] #<N> (pile named): <title>`.
- **Otherwise**, the report gives `ticket-queue <count> <N…>` to run from a Herdr pane in the checkout, or `/implement <N>` for each in a fresh session where ticket-queue does not serve the repo.

The final report lists the related faults fixed here, and each follow-up with the ticket it went to.
