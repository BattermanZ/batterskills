# Filing a follow-up

How a session puts on the tracker what it found and does not fix. `/implement` sends its follow-ups here. Any other session that meets a fault while doing something else files it this way too, with the difference under "Outside `/implement`".

## 1. Reproduce a fault once

Keep the reproduction: the command or steps, what they showed, the files whose code they exercise, and the commit they ran at, noting any uncommitted change the worktree held then. A follow-up with nothing to reproduce skips this.

## 2. Look for it on the tracker

The tracker is that of the repo whose code is at fault, so a fault in a shared tool goes to the tool's own repo. When this session cannot reach that tracker, file it here as a ticket of its own with the awaiting-approval label (step 3), naming the tool and nothing private. When the repo names no tracker, the final report describes the follow-up instead.

Search every open issue, assigned and full ones included (on GitHub with `--limit 1000`, because the default list stops at 30). A fault that is already there is not filed again: add what is new as a comment on its ticket.

## 3. Choose its ticket

These get a ticket of their own:

| The follow-up | Label | And |
|---|---|---|
| needs a choice only the user can make, a *risky* live test (`/implement` step 1), or a change the repo's rules reserve for the user | the repo's label for awaiting the maintainer's approval, `needs-triage` by default | the question, or the proposed test, in the body |
| cannot start before this run's change lands: work the change made due, or a fault in code it rewrites or adds | `ready-for-agent` | this issue blocks it, and the faults among them share one ticket, up to 5 (when the work has no issue, file it once that work is pushed) |
| makes a later ticket wrong | `ready-for-agent` | it blocks that ticket |
| needs a session of its own, or a machine this session cannot reach | `ready-for-agent` | what it needs, in the body's first lines |

Every other fault joins its **area ticket**: the one open ticket that collects an area's faults, titled `<Area>: faults to fix together`, with the area in the repo's own words (its module map or glossary, where it has one). The area is the part of the app the fix lands in. Unreliable tests and developer tools are areas too.

An area ticket takes the fault when a queue could start it now and it has room: labelled `ready-for-agent`, unassigned, no `Do not start yet` line opening its body, no open blocker, no `no-cloud` label, no local `parked/t<N>` branch, and fewer than 5 faults. When none does, create one, labelled `ready-for-agent` from the start: the user has approved handing every such fault to an agent, and the label holds even when this run ends without shipping. In a repo without that label, an unlabelled area ticket takes the fault, and the final report says so.

Every ticket filed or joined here also carries the marks that fit it, `UI` and `no-cloud` ([triage's SKILL.md](../triage/SKILL.md), "The marks `UI` and `no-cloud`"). An area ticket carries a mark as soon as one of its faults fits it.

A blocker is the tracker's native dependency. Set it before the `ready-for-agent` label, or a queue can take the ticket in between. On Forgejo: `forgejo dependencies <waiting number> <blocking number>`. On GitHub it takes the blocking issue's `id`, not its number: `gh api -X POST repos/<owner>/<repo>/issues/<waiting number>/dependencies/blocked_by -F issue_id=<id>`. If the tracker refuses it, or the two tickets are in different repos, give the waiting ticket the awaiting-approval label and say in its body what it waits for.

## 4. Write it

- **One unticked box per fault**, under `## Faults` near the top of an area ticket, saying what goes wrong. The queue reads "maintainer" or "real phone" in a box as work for the user, so leave such words out of it.
- **One section per fault** below: the ticket it was found under, the reproduction, and an agent brief in the form [triage's AGENT-BRIEF.md](../triage/AGENT-BRIEF.md) sets out, naming the cause when you know it. Its acceptance criteria are plain bullets, and a pasted `- [ ]` line gets `> ` in front, because every unticked box counts as a fault left.
- **Follow the repo's own rules for tickets an agent writes.** On a public tracker, name no person, host or address and quote nobody's notes or data. A security hole goes in no public issue, box or comment: report it to the user, by the route the repo's `SECURITY.md` gives.
- **Read the body again right before you write it, and change only your part.** GitHub keeps the last write and drops the other without a word. On Forgejo, `forgejo replace-body --based-on` refuses a stale one.

A fault that moves to another ticket takes its box and section along, and the ticket it left gets a comment saying where it went.

## 5. Check it

Fetch the ticket back and confirm its labels, marks included, any blocker, and the fault's box and section are there. If a session took the area ticket meanwhile, take the fault out again and create a new area ticket for it. Record the number in this issue's ledger, or in the final report for spec work.

## Outside `/implement`

Starting work needs the user's yes there. Read `needs-triage` for `ready-for-agent` in all of the above: join only an area ticket that carries `needs-triage`, or create it with that label. An area can then have one ticket of each kind. The reply names each ticket filed, and any ticket it now holds up.
