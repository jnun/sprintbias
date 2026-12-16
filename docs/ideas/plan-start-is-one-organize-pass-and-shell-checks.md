# Idea: Plan start is one organize pass and shell checks

**Status:** DRAFT
**Created:** 2026-12-15
**Sources:** run journals for plans 74 to 76 (`docs/tmp/run-work-2026121[45]-*.jsonl`, plan-start sessions); the breaker review of plan 77 (2026-12-15); `docs/sprintbias/scripts/plan-start.sh`, `gate-lib.sh`

<!-- Fill top to bottom: the first half opens the idea up, the second closes
     it down. AI agents: follow docs/sprintbias/ai/feynman-method.md. -->

## What it is

When `work plan N` starts a plan, the organize pass that already reads every member once also writes what the per-member readiness review writes today (each member's `## Grounding` and its READY stamp), and the shell checks that already guard readiness decide what enters next/. The per-member review stays for a task that enters next/ on its own (chat, gate-to-next). Triggered by plan 76: 21 minutes of plan start before any build, and the readiness review returning READY after organize in every case measured.

## Who it's for

**Who:** anyone who runs `work plan N`; most of all plans with many members.

**How we know it's real:** in plans 74 to 76, all 15 readiness reviews that ran right after an organize pass returned READY (1 in plan 74, 4 in plan 75, 10 in plan 76); none changed a member's verdict. Plan 76's ten reviews took 8.2 minutes in a row after a 12.8-minute organize session.

## The problem today

**What they do today:** plan start runs one organize session over the whole plan (build order, Depends on, the Goal, failure-path checks, merges), then one readiness session per member (`sprintbias_gate_review`: `## Grounding` with Sources, Standards, Terms, Conflicts, Touching and Uses; open questions to decision tasks; the READY stamp), then shell checks (a testable Done when, missing Grounding lines, #958's suite-only Tests line).

**What it costs them:** a second AI pass that re-reads every member and the code it touches, about 45 seconds and one session start per member; plan start is the first wait in every plan run.

**If nobody solves it:** plan start grows with plan size, and #981's parallel reviews only shorten the wait, not the work.

## What already exists

**What's out there:** a planner that writes complete, checkable work items in one pass, with deterministic checks as the gate, is the common shape for agent pipelines.

**What's been tried:** the organize pass (one session per plan) and its shell check with one repair turn (`_org_check` in `plan-start.sh`); the readiness review per member; #981 (plan 77) runs the reviews in parallel in exec mode.

**What's different here:** the shell already holds every hard readiness rule (`sprintbias_done_when_testable`, `sprintbias_grounding_missing`, `sprintbias_suite_only`); the per-member AI review mostly writes `## Grounding`, which the organize pass can write while it has each member open.

## Ways we could do it

1. **The obvious way:** organize writes each member's `## Grounding` and READY stamp; the shell checks run over every member; any finding goes back in organize's existing one repair turn; the per-member review runs only for tasks entering next/ outside plan start.

2. **The least-effort way:** keep the per-member review, but after an organize pass give it a short brief: fill only missing Grounding lines and stamp, no re-review of scope.

3. **The ambitious way:** organize writes Grounding, and a per-member review runs only where the shell finds a gap or a member carries an open question.

4. **(Optional) The unexpected way:** fold organize into the per-member reviews instead (each review also checks order and overlap against the plan), deleting the organize pass.

## What we'll try first, and why

**Our pick:** way 3.

> We think one organize pass that writes Grounding, with a per-member review only where the shell finds a gap, will cut plan start by most of its review time for anyone running `work plan N` because every hard readiness rule is already a shell check and the reviews after organize changed nothing in 15 of 15 cases.

**Why this one over the others:** it removes the repeated work while keeping a fresh, focused second look exactly where the shell says one is needed.

## What could go wrong

**How it could fail:**

- A fresh per-member review catches what a long plan-wide session misses (a wrong source, a term missing from the glossary); 15 cases is a small sample.
- A large plan (20 or more members) fills the organize session's context; Grounding written late in a long session is thinner.
- One failed organize session leaves every member unstamped, where per-member reviews fail one at a time.
- The decision path (an open question filed as the person's decision task, the task held on it) must move into organize or stay a shell step.

**What we're assuming:**

- Writing Grounding needs the same reading organize already does.
- The shell checks are the real readiness gate; the review adds little after organize.

**What it needs first:**

- #968's step journal and #981's parallel reviews landed, so the before-and-after is measured on equal terms.

**What we'll do about it:**

- Keep the per-member review for gaps; measure five plan starts against the current journals before making it the default.

## Tradeoffs to think about

| | For | Against |
|---|---|---|
| One pass writes Grounding | One read of each member; one session start in place of N; plan 76 saves about 8 minutes (about 2 after #981) | Loses a fresh, independent look per task; a long session can write thinner Grounding late |
| Shell checks as the gate | Deterministic; already enforced; matches "harness enforces, not prompts" | Only as good as the checks; a judgment the review made (a wrong source) has no shell check |
| Review only on a gap | Keeps a focused second look where it pays | Rarely-run code paths drift; two ways to reach READY to maintain |
| Keep things as they are (with #981) | No risk; reviews already parallel | Pays the duplicate pass on every plan |

## First version / Later

**First version:** organize writes each member's `## Grounding`; the shell checks run; a member with a gap or an open question gets the per-member review; measured on the next five plans.

**Later:** drop the per-member review after organize entirely if the gap path never changes a verdict.

## Pieces to build

- [ ] Feature: organize writes each member's `## Grounding` and READY stamp — serves our pick by reading each member once
- [ ] Feature: the shell readiness checks run over the whole plan after organize — serves our pick by keeping the gate deterministic
- [ ] Feature: a per-member review only for a gap or an open question — serves our pick by keeping a second look where it pays

When ready: `./sprint.sh newfeature [name]`, then `./sprint.sh newtask`.
