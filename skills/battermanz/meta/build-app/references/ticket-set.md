# The shape of the ticket set

## Size

`~/.claude/docs/tickets.md`, "Filing", says where to split. Lean towards fewer tickets: each one is a fresh session, and a fixed share of every session goes to reading the repo, building and reviewing its own work.

## Order

Blocking edges put the set in this order, so a stop at any moment leaves a working app:

1. **The core**: what makes the app usable for the purpose in the decisions file. For an existing app it starts with what step 1 measured as broken, each fault a ticket ahead of whatever builds on the faulty part.
2. **Going live**, blocked by the core only.
3. **Extras**, each blocked by going live, each reaching the live app through a release of its own.
4. **The review**, blocked by every other ticket.

For an app that waits for the owner's word, the going-live ticket is gated and blocks nothing: a ticket behind a gated one never becomes workable, and the run would end after the core. Its extras and its review are blocked by the core instead, the extras stop at the pushed commit, and the going-live ticket releases everything at once on his go.

## Every ticket

- Says what to build from the owner's side, with acceptance boxes a session can tick from evidence.
- A screen ticket names its prototype page and carries the four-size check as a box.
- A box says "Aurélien" or "the maintainer" only when he alone can tick it: the queue reads a box with either word as a ticket that needs him. Elsewhere write "the owner".

## The going-live ticket

For an app that goes live by itself, the procedure the owner approved in step 6 sits under the heading `**Live test (approved by the maintainer at triage, <date>):**`. Putting an app live touches the reverse proxy and a first live database, which `implement` holds for his approval unless the brief carries that heading.

Its boxes:

- the data copied aside before the switch, with the copy's path in the closing comment (an app that has data),
- the previous version kept, and the one command that goes back to it named (an app that was live before),
- the app answering at its address, checked from another host,
- a card for the owner, `follow-up add --yours --due +1m`, titled "<App> is live": its description is every entry of the choices file in plain words, what was chosen and what the other option was. The card's title and link reach him on Telegram within the hour.

For an app that waits for the owner's word the ticket is the same without the heading, gated with a body that opens `> **Do not start yet.** Waits for Aurélien: your go to put it live`.

## The review ticket

One ticket, last. Its session:

1. runs `code-review` over everything the run changed (fixed point: the commit before the run's first ticket; spec: the decisions file and the prototype),
2. opens every screen of the finished app at the four sizes and uses it for the purpose the decisions file gives, noting what a first-time user would trip over.

The confirmed findings are filed as `ready-for-agent` tickets, grouped per area the way the `implement` skill's `FILING.md` (`~/.claude/skills/implement/FILING.md`) says, and the queue then works them until the stop time, pausing at the ceiling. Those tickets start no further review.

When the owner said "spend it all", the review ticket also files the next review ticket, blocked by its own findings, and the rounds go on until the stop time, pausing at the ceiling. A round with no finding files no next round: nothing is left to fix.
