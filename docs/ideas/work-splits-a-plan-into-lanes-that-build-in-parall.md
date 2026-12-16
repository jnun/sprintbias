# Idea: Work splits a plan into lanes that build in parallel

**Status:** DRAFT
**Created:** 2026-12-15
**Sources:** run journals of 2026-12-14 and 2026-12-15 (plans 73 to 76, here); the mindoverlabs plan 4 run on 0.0.173; this repo's crew-era plans 41 to 48

<!-- Fill top to bottom: the first half opens the idea up, the second closes
     it down. AI agents: follow docs/sprintbias/ai/feynman-method.md. -->

## What it is

`work plan N` groups a plan's tasks into lanes by the files they touch (an API codebase, an app codebase, the engine), gives each lane one long-lived worker session that builds its tasks in dependency order, and runs the lanes in parallel. It brings the speed people remember from running a crew into the default path, with no setup. Triggered by the person's observation that crew runs were "substantially faster", and by measuring where `work` runs spend their time.

## Who it's for

**Who:** anyone running `work plan N`, most of all a project with two or more codebases in one repo (API plus iOS, web plus mobile), and agencies running many client plans.

**How we know it's real:** mindoverlabs' plan 4 ran api and iOS tasks one at a time behind each other (2 h 54 m wall for a handful of tasks); the person's experience is that this repo's crew-era plans (41 to 48) built faster with members working in tandem; no journal from then measures it.

## The problem today

**What they do today:** `work` starts a fresh worker session per task (up to 4 small tasks sharing a file batch into one), holds tasks apart by file, then runs a breaker session per task.

**What it costs them:** each fresh session re-reads the guides, `CLAUDE.md` and the code it touches; each task pays its own breaker (2 to 21 minutes on 2026-12-14); a project that never turns parallel on runs disjoint codebases in a line.

**If nobody solves it:** teams with two codebases reach for a crew to get speed, and pay its setup and orchestration cost, or accept runs that take hours.

## What already exists

**What's out there:** agent teams split by role or area (one agent per service) are the common pattern in multi-agent coding tools.

**What's been tried:** crew (`./sprint.sh crew`): lanes, long-lived sessions and messaging, run by a lead agent the person starts. `work`'s small-task batch: one session for up to 4 small tasks sharing a file. #960 makes plan runs parallel by default.

**What's different here:** the lanes form from **Touching:** lines with no setup, and every task still lands through `work`'s landing steps, so the shell enforces proof, holds, the changed-files check and the journal.

## Ways we could do it

1. **The obvious way:** widen the batch. Group a plan's tasks into lanes by shared files (tasks that share a file are one lane), one session per lane, lanes in parallel, each task landing on its own as today.

2. **The least-effort way:** keep per-task sessions and only make lanes the unit of parallelism and of the breaker: tasks in one lane run in sequence, lanes run at once, one breaker per lane at its end.

3. **The ambitious way:** lanes plus conversation: each lane's prompt names the other lanes and their files; a lane posts a cross-lane call (an API shape change) to the plan's `## Decided` and messages the lanes it affects; the receiving lane reads it before its next task.

4. **(Optional) The unexpected way:** let a project's existing crew member files define the lanes when present (their **May touch** paths), and form them from Touching lines otherwise.

## What we'll try first, and why

**Our pick:** way 1 with way 3's `## Decided` posting (no messaging yet), and one breaker per lane.

> We think lanes formed from Touching lines will cut a two-codebase plan's wall time about in half for teams like mindoverlabs because disjoint codebases build at once and each lane reads its context once.

**Why this one over the others:** it reuses the batch session, the handoff rule and the landing steps that exist, adds no command or flag, and keeps every landing shell-enforced.

## What could go wrong

**How it could fail:**

- A long lane session fills its context; the handoff at half context keeps quality, but each handoff costs a re-read.
- One breaker per lane finds a defect late, after later tasks in the lane built on it.
- Lanes form wrong when Touching lines are incomplete, and two lanes edit one file.
- In this repo nearly every task uses `lib.sh`, so most plans form one lane: the gain here is context reuse and fewer breakers, not parallelism.

**What we're assuming:**

- Crew's speed came mostly from area lanes and kept context, not from the lead's judgment.
- Touching lines are good enough to form lanes (the landing's changed-files check catches strays).

**What it needs first:**

- Plans 76 and 77 landed (#968's step journal, to measure before and after; #969, #976 and #981 change the same run loop).

**What we'll do about it:**

- Measure a lane run against a plain run on the same kind of plan with #968's journal before making lanes the default.

## Tradeoffs to think about

| | For | Against |
|---|---|---|
| Lanes automatic from Touching | No setup; works in projects with no crew | Lanes are only as good as Touching lines |
| One session per lane | Context read once; fewer sessions to start | A bad early call carries through the lane; longer sessions need handoffs |
| One breaker per lane | 1 breaker in place of N (plan 75: 4 → 1, about 15 min) | A defect surfaces after the lane's later tasks built on it; findings must name the task that changed the file |
| Calls posted to `## Decided` | Lanes agree on shared contracts; the person sees every call | Lanes read the board between tasks, not live; a call can land after another lane built on the old shape |
| Stays in `work` | Every landing step, past and future, applies; one path to maintain | Less steerable than a crew member a person can talk to |

## First version / Later

**First version:** lanes from Touching lines, one session per lane, lanes in parallel, one breaker per lane, calls posted to `## Decided`; measured on one mindoverlabs plan against its plan 4 run.

**Later:** live messaging between lanes; crew member files as lane definitions; a lane per pass (stress, security) over review/ work.

## Pieces to build

- [ ] Feature: lane formation from Touching lines — serves our pick by splitting a plan by area with no setup
- [ ] Feature: one worker session per lane, landing each task through the landing steps — serves our pick by reading context once
- [ ] Feature: one breaker per lane at its end — serves our pick by cutting breaker sessions from N to one per lane
- [ ] Feature: cross-lane calls in the plan's `## Decided` — serves our pick by keeping shared contracts in step

When ready: `./sprint.sh newfeature [name]`, then `./sprint.sh newtask`.
