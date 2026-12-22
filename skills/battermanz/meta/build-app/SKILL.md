---
name: build-app
description: Build or rebuild a whole app hands-off, from first look to live, with the ticket queue doing the work.
disable-model-invocation: true
metadata:
  version: "1.0.0"
---

# Build app

A **run** builds a whole app, new or existing, while the user is away: one sitting of questions with him, then a ticket queue working alone until a stop time, then the app live. You are the **orchestrator**. You find the facts, ask the questions, make the technical calls, write and file the tickets, start the queue and answer him. Every change to the app's code is a ticket, at every step: your own commits hold the repo instructions, the decisions and the prototype. Ticket sessions are fresh, so the build carries on when your own session is out of allowance, summarised or gone.

What you write into the repo calls him **the owner**. Three records keep the sessions consistent:

- The **decisions file**, `docs/decisions.md`: what he settled.
- The **choices file**, `docs/choices.md`: what a session chose alone that he will want to see ([`references/repo-instructions.md`](references/repo-instructions.md) holds its rule).
- The **repo instructions**: the standing rules every session follows.

Steps 1 to 7 happen in one sitting with him. Each step ends at its criterion; start the next one only then.

## Standing answers

State these in one short message before the first question, fitted to this app. They are statements: he hears them and overrules what he wants.

- **The build** is your call for this app, with the reason in a sentence. Prefer Rust for the server side. Whatever the build, the repo follows the dependency rules in Kamosu's `AGENTS.md` (`~/coding/kamosu`).
- **The outside services the app talks to are only read until it is live.** Until then every write is tested against a stand-in. The live app itself changes through the going-live ticket and, after it, through the releases of this run's tickets.
- **Ticket sessions take their own recommended answer**, record it and carry on. A failed check still stops a ticket.
- **Going live** follows who sees the app. An app only he uses, on the home network, goes live by itself with its data copied aside first. An app other people open, or one the internet can reach, waits for his word.

## 1. Look first

Find the facts before any question:

- the live app and whether anyone uses it,
- the repo: branches, unfinished work, open tickets, and agent instructions left by earlier agents,
- the real data,
- the services the app talks to and whether its credentials still work,
- the usage meter: the week's reading and when the week resets. Read it with a script that takes the sign-in token from its file inside the script, as `ops/usage-window-keepalive/keepalive.sh` in batterlab does, so the token appears in no command and no output.

For an app that already exists, **measure** it against its real data: totals that should add up, records that should match their source, a feed that should have run. An old review, an earlier agent's verdict and a passing test suite are claims: the same agents wrote the tests and the code.

Done when you can say what exists, what works and what is broken, each with the measurement behind it.

## 2. Questions

Run `grilling`. Its first question is the **opening line**, three parts in one message, each with your recommended answer:

- the model and effort for the ticket sessions,
- the stop time. Every run has one: when he names none, it is the week's reset as the meter gives it,
- the ceiling: the share of the week's allowance the run may reach, beside the meter's reading now.

"Spend it all" in his answer turns the single review ticket of step 6 into review rounds.

Then settle what only he can:

- what the app is for and who uses it,
- what stays (data, features, look) when the app exists,
- the screens,
- who can reach it,
- each headline figure the data already shows two readings of (does a deposit count as spending?),
- for an existing app, each open ticket that predates the run: part of this build, closed, or left to wait,
- each rule in the old agent instructions that you cannot tell apart from a safeguard he wants kept.

Done when the opening line and every item of that list has his answer.

## 3. The look

Run `prototype` under `~/.claude/docs/design.md`: a clickable prototype in two looks, covering every screen and every awkward state, each at phone and desktop size, in this sitting. He picks. When he keeps an existing look, draw the new and changed screens in it, at both sizes.

Two things differ from a prototype made to answer one question. Its data is invented, real screens included, because it is committed. And it goes on the default branch, where every session reads it as the contract for shapes, sizes and wording.

Done when he has picked and the prototype is pushed.

## 4. The decisions file

Write `docs/decisions.md` in his terms:

- every answer from steps 2 and 3, the pick included,
- the standing answers as they apply here,
- who may put the app live and what a release after that may change without asking him,
- what is out of scope.

Its opening tells a session to build it as written, and that a choice it lacks is the session's own.

Done when every answer he gave in steps 2 and 3 has a line in it.

## 5. The repo made ready

Before any ticket exists:

- **Old instructions.** A rule that makes every change wait for approval would stop the first session: replace it. A safeguard on a live system or on his data stays, and so does every rule he said to keep in step 2.
- **Old tickets.** Close, fold into this build or gate each open ticket that predates the run, as he answered. The queue takes the oldest free ticket first, so one left open and ready runs ahead of the set.
- **Repo instructions.** Write what [`references/repo-instructions.md`](references/repo-instructions.md) lists.

Done when the repo instructions carry every item of that reference, no ticket from before the run is open and ready, and the checkout is on its default branch, clean and pushed.

## 6. Tickets

1. Draft the whole set to files, shaped as [`references/ticket-set.md`](references/ticket-set.md) says and written to `to-tickets`' issue template.
2. Start one fresh agent, with its model pinned, to review the drafts cold and report only, against the decisions file, the prototype and the repo. That review stands in for `to-tickets`' quiz of the user. Apply every finding, or say why one does not hold.
3. For an app that goes live by itself, show him the going-live ticket's procedure: what is copied aside, the address, how to go back. His yes is the approval its heading records.
4. File the set as `~/.claude/docs/tickets.md`, "Filing", says: `ready-for-agent`, native blocking edges, and the gate line on each ticket that waits for him (batterlab `ops/agent-tooling/README.md`, "A hands-off run", says which those are).

Done when every ticket is filed with its edges, and each of the reviewer's findings is applied or answered.

## 7. Start the queue

Load `herdr`, split a new pane in the checkout, and start `ticket-queue --hands-off` there with the model and effort of the opening line, as `implement`'s step "Hand on the follow-ups" starts a queue. Give it the stop time, the ceiling and your own session to keep warm, each through the flag `ticket-queue --help` lists for it. For one it lists no flag for:

- **Stop time.** `systemd-run --user --on-calendar='<stop time>' --working-directory=<checkout> ~/.local/bin/ticket-queue stop`. The folder and the full path are both needed: the command finds its queue from the checkout.
- **Ceiling.** Tell him plainly that nothing enforces it tonight.
- **Keeping warm.** Skip it.

Then add the **follow-up card**, `follow-up add --check`, due 90 minutes after the stop time: the ticket in progress at the stop time is left to finish, and nine tickets in ten take under 82 minutes (464 tickets in the queue's ledgers, December 2026). Its description holds the checkout, where the run's records are (the README section above names the folder), the numbers of the tickets you filed, and the outcomes: the run is over, close the card; it is still on, tell him which ticket is at work and since when.

Last, run the **bedtime checks** and report each with its evidence:

- the queue is on its first ticket and that session is working,
- the watcher is running,
- the stop time is set: the queue's own report, or the timer in `systemctl --user list-timers`,
- the ceiling is enforced, or he has been told it is not,
- the Claude sign-in outlasts the stop time (`claude-signin status`),
- every link he was given answered from another host,
- the follow-up card exists.

Done when each check has its evidence in your message to him.

## 8. The run

Stay quiet: start nothing by yourself while the queue runs. The queue and its watcher tell him what needs him (README, "A hands-off run").

- **A keep-alive message from the watcher** gets the one word it asks for.
- **When he speaks**, answer from the queue's records and the tracker as they are now.
- **More work he asks for** becomes a ticket in the running queue, with edges that put it ahead of whatever builds on it.
- **When he comes back after the run**, give one report from the queue's ledgers and the tracker: what shipped, what was set aside, which tickets the sessions filed themselves (every one outside the set you filed), what is live.

Done when the run has ended and he has that report.

## 9. Going live

The going-live ticket does it, as the ticket set describes. For an app that waits for his word, that ticket is gated: its body opens with `> **Do not start yet.** Waits for Aurélien: your go to put it live`. On his go, remove the line and start the queue on that one ticket.

Done when the app answers at its address and he has been told.

## 10. First use

Once he is at the live app, put the choices file in front of him as a list in plain words: what was chosen, and what the other option was. Ask him to open the real thing and say what looks wrong. Each "no" and each fault he names becomes a ticket.

Done when every entry of the choices file has his yes or a ticket.

## 11. The skill corrects itself

List each time he had to step in since the skill started: a question he had to ask, a correction, a stall he noticed before you did. Read your own conversation for them, summaries included; keep-alive exchanges are not interventions. For each, propose one change:

- a line in this skill or its references,
- a ticket for a tool,
- a lesson about him or a shared tool, which goes in the global instruction files (batterlab `ops/agent-tooling/global/`).

Put the proposals to him one at a time. Apply what he accepts: a change to this skill follows `~/coding/batterskills/AGENTS.md` (its version rule and "After changing skills"), then commit and push; file the tickets.

Done when every intervention on the list has his answer and every accepted change is pushed or filed.
