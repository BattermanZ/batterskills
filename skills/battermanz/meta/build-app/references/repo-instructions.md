# What the repo instructions hold before the queue starts

Every ticket session reads the repo's `AGENTS.md` first and inherits nothing from the orchestrator's conversation. Before the first ticket is filed, that file (or a doc it points at) carries each item below, fitted to this app. Appieness's `AGENTS.md` (`~/coding/appieness`) is a worked example.

## Pointers

- **The decisions file**: build it as written and do not reopen it.
- **The choices file** and its rule. A session that chooses alone something that changes what a figure or a screen means adds one entry as it makes the choice, in the same commit. An entry says what the owner sees, what was chosen, what the other option was, and the ticket. A session adds its entry at the end and searches the file for the screen or word its ticket is about, never reading it whole. Technical choices go in the build notes.
- **The build notes**, `docs/build/`, one file per topic (the stack, the tests, each part of the app, releases). The instructions list each file with the work that needs it, and a session opens only those. A topic that outgrows about 15 KB is split. With one growing `docs/build.md`, 71 of an app's 118 session and reviewer logs held a large read of it or of the choices file (batterlab#1090).
- **The prototype** as the contract for shapes, sizes, positions and wording, with how to serve it.
- **The tracker**, how a ticket ships (a commit on the default branch, or a pull request), and where the coding standards are.

## How a session works here

- **The owner is away.** Take your recommended answer, record it and carry on. A failed check still stops the ticket.
- **The owner's pick of the prototype is his answer on how the screens look.** A screen built to its prototype page ships without waiting for him, and that replaces the hold `~/.claude/docs/design.md` puts on visible changes. A visible thing the prototype does not show is the session's choice, with an entry in the choices file.
- **One command set**: check, test, build and run, each one command, with what each needs (network, `.env`).
- **The dependency rules** of Kamosu's `AGENTS.md`, restated or pointed at.
- **Live acceptance**, written as the documented procedure `implement` asks for, so a session needs no approval: where the read-only copy of the real data lives, how to start the app on a copy, which fake stands in for each outside service, and which real calls a ticket may make (read-only, how many, how far apart).
- **The live app** takes no part in live acceptance. A change reaches it through a release, and the instructions say who may release and how to go back.

## Standing rules

1. **Every screen at four sizes.** A change to a screen is exercised in a real browser at phone, tablet, desktop and wide (Appieness uses 390x844, 768x1024, 1280x900 and 1920x1080, with no sideways scroll from 360 px up), and compared with its prototype page.
2. **Real data stays out of the repo.** Tests, fixtures and the prototype use invented data. A copy of the real data for measuring lives outside the repo, read-only, with every login removed, at a path the instructions name. Tickets and commit messages carry counts and totals, never contents.
3. **Tests hold nothing a scanner reads as a secret.** A test login or key is put together while the test runs, never stored ready-made or pre-encoded.
4. **The test suite has a time limit**, written here beside the measured time of a full run. For a new app, the first ticket that leaves a suite writes both. A ticket that takes the suite past the limit says why in its closing comment, or brings it back under.
5. **A fault that makes a later ticket wrong** gets a ticket of its own before the session goes on. The later ticket waits for it with a native blocker, and so does the review ticket while it is open.
6. **Tests never contact a real service.** The suite passes with no network and no `.env`.
