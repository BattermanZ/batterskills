---
name: code-review
description: 'Review committed and work-in-progress changes since a fixed point (commit, branch, tag, or merge-base) along three axes: Standards (does the code follow this repo''s documented coding standards?), Spec (does the code match what the originating issue/spec asked for?) and Defects (does the code give a wrong result on a path that can be reached?). Runs the reviews in parallel sub-agents and reports them side by side. Use when the user wants to review a branch, a PR, work-in-progress changes, or asks to "review since X".'
---

Three-axis review of the complete change since a fixed point, including committed, staged, unstaged, and untracked work:

- **Standards**: does the code conform to this repo's documented coding standards?
- **Spec**: does the code faithfully implement the originating issue / spec?
- **Defects**: does the code give a wrong result on a path that can be reached?

The axes run as **parallel sub-agents** so they don't pollute each other's context, then this skill aggregates their findings. Start every sub-agent with a fresh context window.

Read the repo's `AGENTS.md` and `AGENTS.local.md` if present for its issue-tracker instructions and coding-standards pointers. Follow the references they name. Ask the user only when steps 2 or 3 below find no pointer in either instruction file. An explicit statement that there is no separate standards document is sufficient.

## Process

### 1. Pin the fixed point

Whatever the user said is the fixed point: a commit SHA, branch name, tag, `main`, `HEAD~5`, etc. If they didn't specify one, ask for it.

Capture the review surface once:

- committed: `git diff <fixed-point>...HEAD` (three-dot, against the merge-base)
- staged: `git diff --cached`
- unstaged: `git diff`
- untracked: `git ls-files --others --exclude-standard`, with each relevant text file read as a new file

Also note the commit list via `git log <fixed-point>..HEAD --oneline`.

Before going further, confirm the fixed point resolves (`git rev-parse <fixed-point>`) and at least one part of the review surface is non-empty. A bad ref or wholly empty change should fail here, not inside the parallel sub-agents.

### 2. Identify the spec source

Look for the originating spec, in this order:

1. An issue, spec URL, or path supplied by the user or calling skill.
2. Issue references in the commit messages (`#123`, `Closes #45`, GitLab `!67`, etc.); fetch them via the tracker workflow named by the repo's instructions.
3. A spec file under `docs/`, `specs/`, or `.scratch/` matching the branch name or feature.
4. If nothing is found, ask the user where the spec is. If they say there isn't one, the **Spec** sub-agent will skip and report "no spec available".

### 3. Identify the standards sources

Read the standards sources named by the repo's instructions, including rules in the instructions themselves. When they state that there is no separate standards document, use those rules and the baseline below.

On top of whatever the repo documents, the Standards axis always carries the **smell baseline** below: a fixed set of Fowler code smells (_Refactoring_, ch.3) that applies even when a repo documents nothing. Two rules bind it:

- **The repo overrides.** A documented repo standard always wins; where it endorses something the baseline would flag, suppress the smell.
- **Always a judgement call.** Each smell is a labelled heuristic ("possible Feature Envy"), never a hard violation. Like any standard here, skip anything tooling already enforces.

Each smell reads *what it is* → *how to fix*; match it against the diff:

- **Mysterious Name**: a function, variable, or type whose name doesn't reveal what it does or holds. → rename it; if no honest name comes, the design's murky.
- **Duplicated Code**: the same logic shape appears in more than one hunk or file in the change. → extract the shared shape, call it from both.
- **Feature Envy**: a method that reaches into another object's data more than its own. → move the method onto the data it envies.
- **Data Clumps**: the same few fields or params keep travelling together (a type wanting to be born). → bundle them into one type, pass that.
- **Primitive Obsession**: a primitive or string standing in for a domain concept that deserves its own type. → give the concept its own small type.
- **Repeated Switches**: the same `switch`/`if`-cascade on the same type recurs across the change. → replace with polymorphism, or one map both sites share.
- **Shotgun Surgery**: one logical change forces scattered edits across many files in the diff. → gather what changes together into one module.
- **Divergent Change**: one file or module is edited for several unrelated reasons. → split so each module changes for one reason.
- **Speculative Generality**: abstraction, parameters, or hooks added for needs the spec doesn't have. → delete it; inline back until a real need shows.
- **Message Chains**: long `a.b().c().d()` navigation the caller shouldn't depend on. → hide the walk behind one method on the first object.
- **Middle Man**: a class or function that mostly just delegates onward. → cut it, call the real target direct.
- **Refused Bequest**: a subclass or implementer that ignores or overrides most of what it inherits. → drop the inheritance, use composition.

### 4. Spawn the sub-agents in parallel

Issue the sub-agent calls together, in the foreground, and aggregate the reports they return.

**Standards sub-agent prompt** includes:

- The complete review surface and commit list.
- The list of standards-source files you found in step 3, **plus the smell baseline from step 3** pasted in full, since the sub-agent has no other access to it.
- The brief: "Report, per file/hunk where relevant, (a) every place the diff violates a documented standard: cite the standard (file + the rule); and (b) any baseline smell you spot: name it and quote the hunk. Distinguish hard violations from judgement calls: documented-standard breaches can be hard, but baseline smells are always judgement calls, and a documented repo standard overrides the baseline. Skip anything tooling enforces. Findings only, with no preamble and no summary of the diff."

**Spec sub-agent prompt** includes:

- The complete review surface and commit list.
- The path or fetched contents of the spec.
- The brief: "Report: (a) requirements the spec asked for that are missing or partial; (b) behaviour in the diff that wasn't asked for (scope creep); (c) requirements that look implemented but where the implementation looks wrong. Quote the spec line for each finding. Findings only, with no preamble and no summary of the diff."

If the spec is missing, skip the Spec sub-agent and note this in the final report.

**Defects sub-agent prompt** includes:

- The complete review surface and commit list.
- The spec when there is one, as the statement of what the change is meant to do. This axis runs with or without it.
- The brief: "You did not write this change. Hunt for defects in it by reading code only: the diff, the files it touches, and the callers and callees around them. Do not run tests, scripts, builds or the app, and write nothing to disk; testing is the main agent's job. Report every place the code gives a wrong result, loses or corrupts data, leaks a secret, or breaks on an input or state a real caller can reach, and every test or guard in the diff that does not check what it claims to. For each finding give the file and line, the concrete input or state that breaks it, and what goes wrong. Then list the **assumptions** the finding rests on that reading cannot settle, such as a library's behaviour, a config value, what a caller really passes, or the data in production. Write each assumption as a check the main agent can run, with the result that would confirm the finding and the result that would refute it. A finding with no open assumption is marked `settled by reading`. Grade each one: blocker (harms users or their data, leaks a secret, breaks production or CI), major (a wrong result on a reachable path, or a test or guard that does not do what it claims), minor (any other real defect). Style, naming and structure belong to the Standards axis. End with what you checked and found sound, then what you did not check. Findings only, with no preamble and no summary of the diff."

### 5. Test the Defects assumptions

The Defects sub-agent runs nothing, so its findings arrive unproven. Run every check it listed yourself: the command, test, or lookup it names, with any throwaway scripts or tests in a scratch directory outside the working tree. Mark each finding `confirmed`, `refuted` or `still open`, and record the command and its output next to it. A finding marked `settled by reading` has nothing to run: check its file and line against the case it names, and mark it `confirmed` if the reading holds. Drop refuted findings from the report but name them in a one-line list, so the reader sees what was ruled out. If a check cannot run here, say why and leave the finding `still open`; don't guess the result.

Then fix each confirmed defect and rerun the check that confirmed it to show the fix holds. When a calling skill owns the fixes (`implement` and `implement-spec` do), skip the fixing and hand it the tested report instead.

### 6. Aggregate

Present the reports under `## Standards`, `## Spec` and `## Defects` headings, verbatim or lightly cleaned. Each Defects finding carries its status from step 5, its evidence, and the fix if you made one. Do **not** merge or rerank findings: the axes are deliberately separate (see _Why three axes_).

End with a one-line summary: total findings per axis, and the worst issue _within each axis_ (if any). Don't pick a single winner across axes; that's the reranking the separation exists to prevent.

## Why three axes

A change can pass on some axes and fail on another:

- Code that follows every standard but implements the wrong thing → **Standards pass, Spec fail.**
- Code that does exactly what the issue asked but breaks the project's conventions → **Spec pass, Standards fail.**
- Code that follows every standard and does what the issue asked, but gives a wrong result on a case the issue never spelled out → **Standards pass, Spec pass, Defects fail.**

Reporting them separately stops one axis from masking another.
