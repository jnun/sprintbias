# Idea: Crew lands through the harness and becomes the team path

**Status:** DRAFT
**Created:** 2026-12-15
**Sources:** `docs/sprintbias/scripts/crew.sh`, `docs/sprintbias/help/crew.md`, `docs/sprintbias/guides/crew.md`; this repo's `docs/crew/` (44 done tasks built by members); plans 74 to 77

<!-- Fill top to bottom: the first half opens the idea up, the second closes
     it down. AI agents: follow docs/sprintbias/ai/feynman-method.md. -->

## What it is

Bring crew up to date with the wins of plans 74 to 77 by making a member land each task through `work`'s landing steps, then use crew as the fast path for multi-codebase projects (lead, api, app), as the crew guide already recommends. Triggered by the person's memory that crew runs were "substantially faster", and an audit that found crew members still land by hand.

## Who it's for

**Who:** projects with two codebases sharing a contract (mindoverlabs: API plus iOS), work a person wants to steer, and work that needs a member's power (production, credentials, a device).

**How we know it's real:** the crew guide's own table names "Two codebases sharing a contract (API + app): lead, api, app"; this repo built 44 tasks with members (26 by `core`) in plans 41 to 48.

## The problem today

**What they do today:** a member builds its task, runs `./sprint.sh proof <id>`, moves the file to review/ and reports to the lead (`crew.sh`, the member's land step). The lead runs plan start, `work plan:N` for unrouted tasks, and `ship plan:N` at close.

**What it costs them:** the wins built into `work`'s landing steps skip every member's own task:

- `proof.sh` claims no test slot (#961, #973 claim one in `work`, `ship` and the sign-off lanes), so two members proving at once share one test setup: a bug.
- No setup hold (#959): a member debugs "X is not set" by hand.
- No blame of the owning task (#963), no prove-first resume (#966).
- No step journal (#968) or test-run counts (#965, #967): crew runs leave no timing data.
- The changed-files check, `Check:` lines and the per-task breaker run only at `ship`, so problems surface late and together.

What does reach crew, through shared code the lead runs: #958's suite-only check (plan start), #960's parallel plan runs, the plan's test task and fix pass (and #977 next), #979's breaker brief, #981's parallel reviews, and every shared prompt rule.

**If nobody solves it:** every landing-step win has to be built twice or crew falls further behind, and a team that picks crew for speed loses the safety `work` gives.

## What already exists

**What's out there:** agent teams with a coordinator and specialists, talking through messages and a shared board.

**What's been tried:** crew as it stands (lanes, long-lived member sessions, messaging, a lead that routes and closes, tmux windows, handoff at half context); `work <id>` on a doing/ task with `## Completed` only moves it to review/ (`_done_in_doing`, `_route_done`), with no landing steps.

**What's different here:** one landing path for everyone: a member's finished task goes through the same shell-enforced steps as a `work` task, so crew keeps its speed and gains every past and future landing win.

## Ways we could do it

1. **The obvious way:** a member lands with `./sprint.sh work <id>` on its finished task; `work` sees `## Completed` and runs the landing steps with no new session (proof with a slot, setup hold, owner blame, changed-files check, `Check:` lines, breaker, journal). The member prompt changes to that one command. Plus `proof.sh` claims a slot.

2. **The least-effort way:** only fix the bug: `proof.sh` claims a slot (`sprintbias_slot_claim default`, released on exit), and leave the rest to `ship`.

3. **The ambitious way:** way 1, plus `crew setup` proposes lanes from the project map and Touching history, and `crew up plan:N` becomes the suggested next command when a plan spans two codebases.

4. **(Optional) The unexpected way:** retire crew's own landing words entirely and let members be lane sessions `work` starts (the lanes idea), keeping crew only for powers and steering.

## What we'll try first, and why

**Our pick:** way 1.

> We think landing members through `work`'s landing steps will give crew teams every landing win with no second implementation for projects like mindoverlabs because the steps already run on a finished task's file, with no session needed.

**Why this one over the others:** two small changes (a slot in `proof.sh`, a landing path for a completed doing/ task) close the whole gap, and crew works today, so a trial needs no new feature.

## What could go wrong

**How it could fail:**

- The breaker runs inside the member's landing while the member starts its next task in the same lane, and both edit one file.
- A member skips the landing command and moves the file by hand, as it may today.
- The lead's routing and the member sessions stay AI judgment; the shell enforces the landing, not the routing.

**What we're assuming:**

- Crew's speed comes from lanes and kept context, which this keeps.
- `work <id>` can run on a task another session holds (**Crew** set) without claiming it.

**What it needs first:**

- Plans 76 and 77 landed; a release, since mindoverlabs runs 0.0.173.

**What we'll do about it:**

- The member waits for its landing command to end before its next task (the breaker's fixes finish first).
- Open call: whether the shell should refuse a member's hand move to review/ with no landing record, or only report it.

## Tradeoffs to think about

| | For | Against |
|---|---|---|
| Crew as the team path | Works today; lanes by codebase; members talk through calls; a person can steer a member | Setup per project; one AI session per running member; a lead whose routing is AI judgment; tmux to watch |
| Members land through `work` | One landing path; every landing win, past and future, reaches crew | The member waits on its landing (proof plus breaker) before its next task, so a lane is slower than a member that hands off and moves on |
| Fix only `proof.sh`'s slot | One small change; fixes the shared-test-setup bug for every `proof` user | Setup holds, owner blame, the journal and the early breaker still skip crew |
| Keep crew separate from `work` | Crew stays a light layer | Every landing win must be built twice, or crew falls behind again |
| Compared with lanes in `work` | Steerable; conversation built in | More moving parts and cost; less enforced by the shell |

## First version / Later

**First version:** `proof.sh` claims a slot; a member lands with `./sprint.sh work <id>` through the landing steps; crew setup and one plan run on mindoverlabs, measured against its plan 4 `work` run.

**Later:** crew setup proposes lanes from the map; `crew up plan:N` suggested when a plan spans codebases; decide with the lanes idea which one becomes the default team path.

## Pieces to build

- [ ] Feature: `proof.sh` claims a test slot — serves our pick by ending the shared-test-setup collision between members
- [ ] Feature: a finished doing/ task lands through the landing steps with no session — serves our pick by giving crew one landing path
- [ ] Feature: the member prompt lands with `./sprint.sh work <id>` — serves our pick by routing every member landing through the shell

When ready: `./sprint.sh newfeature [name]`, then `./sprint.sh newtask`.
