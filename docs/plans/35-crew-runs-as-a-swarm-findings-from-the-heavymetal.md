# Plan 35: Crew runs as a swarm: findings from the heavymetal plan 69 run

**Created**: 2026-10-12
**Status:** STARTED
**Crew**: none

## Goal

A structured crew works one plan as a swarm: one command starts the lead and
the members it needs, they route, build, check and hand off to each other by
name, and the person watches and steers instead of opening terminals. Members
come from what the heavymetal plan 69 crew run shows, filed as it happens.

## Why

<!-- Optional short rationale — why group this work now. Leave empty if the
     Goal already says it. -->



## Decided

Every member task builds to the current manual and commands; read these before
planning the work.

- Decided: words come from DOCUMENTATION.md → **Words used here** (sprint, the
  gate, landed, signed off, breaker, human test, lane, emit, orcha, wave,
  handoff), and a task that adds a term (the `Active:` line, person-only task)
  adds it to that list in the same change, because that list is the lexicon
  (#486 reorganizes it; there is no LEXICON.md). "Swarm" stays out of shipped
  text: say crew.
- Decided: shipped text (help, manual, `ai/`, crew.sh prompts) names no task
  numbers, plan numbers or maintainer docs, because shipped files must hold for
  any project.
- Decided: every command and every new output path ends with one result line,
  then `Next: ./sprint.sh …`, because that is the manual's first rule for
  agents. New end-of-run items join the existing **Needs your attention**
  checklist in work.sh instead of starting a new section.
- Decided: crew starts subagent-first. `crew <orcha> plan:N` is the start; the
  orcha runs members as subagents, messages members with a live session, and
  drains generic stretches with `SPRINTBIAS_MODE=exec ./sprint.sh work
  --parallel plan:N </dev/null`. `crew up plan:N` adds live tmux windows only
  for the members on the `Active:` line, for watching or steering. Help and
  guides present it in that order, because live sessions cost the person's
  attention and context.
- Decided: crew.sh prompts stay short (the orcha prompt was just cut by a
  quarter): a new rule is one line in the existing numbered rules, never a
  paragraph, because every session pays for every line.
- Decided: handoff is at `CREW_HANDOFF_TOKENS` (100000) or about a quarter of
  the window, with state in files (the task's `## Notes`, the plan's `## Crew`
  board and `### Orcha notes`), never agent memory.
- Decided: a queue rule goes where every runner reads it. work.sh
  `_queue_files` feeds `work`, `work plan N`, `work --parallel` and the orcha's
  pool; `loop.sh` counts and picks from next/ on its own (`count_tasks`,
  `CURRENT_TASK`) and needs the same rule, because otherwise `loop --refill`
  never refills and a stuck pass points at `gate`.
- Decided: calls are `- Decided:` lines (manual rule 6); what only a person can
  confirm goes under `### Assumptions` and into the human test, #488.

## Member tasks

<!-- One "- #ID — short title" line per task; [x] means the task is in done/.
     IDs are references — resolve each against docs/tasks/*/ for location. -->

- #455 — crew up plan:N starts the lead and its Active members in one command
- #456 — Fast work and crew leave person-only tasks in next/ alone
- #457 — Chats report changes already made as Fixed: lines
- #458 — Crew sessions start working when they open
- #459 — Crew lead routes by May touch and single-owner steps
- #460 — crew setup builds lanes from the project's own agents and standards
- #461 — crew setup decides and builds instead of asking
- #462 — No budget cap by default; a project sets one when it wants a ceiling
- #463 — agents crashes with no flags on macOS bash
- #464 — Crew keeps what lasts in project files, not agent memory
- #465 — crew setup builds the project map first when a project has none
- #466 — The crew lead runs members as subagents from their profiles
- #467 — The crew lead stays light and hands off before its context runs out
- #468 — work and crew run on Linux bash 5
- #469 — Crew members prove a task with targeted tests; the full suite runs once at plan close
- #470 — Crew runs tests on a shared Simulator, database or port one at a time
- #471 — A known bug is fixed now, as deep as a solid result needs, and teaches the project
- #472 — Every worker follows one six-step loop: build, test, adjust, resolve, fix, submit
- #473 — The crew lead hands off early, at a quarter of its context used, with a brain dump, and a new lead takes over
- #474 — Tasks a crew files during a plan carry --from-plan
- #488 — Human test for plan 35

## Crew

**Handoff:** online (2026-10-28)

Approach: the five open tasks were fixed in place during the heavymetal run;
each needs only its remaining test assertion or doc sentence, then a proof line.
They share DOCUMENTATION.md, help/work.md, crew.sh and the test files, so they
run as two chains: crew setup (#461 then #464) and work docs (#462, #471, #472).
No lane-only step, so the work pool drains them.

Active: orcha (the work pool builds)

- orcha: plan close done; next: none; state: waiting on the person's sign-off
- core: none; next: none; state: idle (no task in its lane)
- demos: none; next: none; state: idle (no task in its lane)
- signoff: none; next: plan-close suite if asked; state: idle

Done:
- #461, work pool (general), proof: bash docs/tests/test-crew.sh (329 passed); validate --commands · pass
- #462, work pool (general), proof: test-edge-cases.sh Test 9; grep BUDGET_WORK=5.00 DOCUMENTATION.md; run-all.sh · pass
- #464, work pool (general), proof: bash docs/tests/test-crew.sh · pass (built on #461 (landed))
- #471, work pool (general), proof: test-edge-cases, test-profile, test-promote; validate --docs · pass (built on #462 (landed))
- #472, work pool (general), proof: test-proof-loop, test-edge-cases, test-finish-rule, test-fast; validate --commands; run-all.sh · pass (built on #471 (landed))

Next:
- Plan LANDED; full suite green (docs/tmp/promote-plan-35-suite.log); human test #488 arranged
- The person: run the walkthrough in #488, then ./sprint.sh promote plan:35

Open calls:
- Decided: the work pool drains all five, because each task is generic (no lane-only step, no live member session) and no member's May touch covers crew.sh, test-crew.sh or test-edge-cases.sh
- Decided: #464 depends on #461 and #462 -> #471 -> #472 run in order, because they share crew.sh/test-crew.sh and DOCUMENTATION.md/help/work.md/test-edge-cases.sh

- Decided: the five tasks hold against the decisions made since 2026-10-12 (the Unreleased changelog, done-over-cost, Decided-line recording, Owner: human tasks), because each remaining change only proves code that already follows them; checked 2026-10-28 after four landed
- Open: backlog #383 bounds `work --max` with BUDGET_WORK_MAX, against the newer no-cap-by-default call and #462's "--max clears both caps"; outside this plan, left for the person to rework or close

### Orcha notes

- Pool started 2026-10-28 with SPRINTBIAS_MODE=exec ./sprint.sh work --parallel plan:35; log in docs/tmp/log-work-*.
- Pool workers ran the full suite (run-all.sh) as proof on #462 and #472, against #469 (targeted tests during work, full suite once at close); slower only, no wrong result.
- #462 had no Breaker line at close: polish --break 462 hit BREAK_MAX_TURNS (25); re-ran with BREAK_MAX_TURNS=50: 22 cases · 2 fixed · 0 filed.
- Human test #488: moved the four new lines into the walkthrough (step 1 manual reads, #461 into Build the crew), steps renumbered.
- #488 (human test) is already in done/; at close, check whether the run reopens it or files a new one.

## Signoff (human)

<!-- Optional. What only a person can check across the whole plan: real
     hardware, the full flow end to end. plan start gathers these and every
     member's Signoff (human) into one human test, run once the plan lands.
     Agents never wait on it. Leave empty when tests prove everything. -->

<!--
AI: Full plan guidance is in DOCUMENTATION.md → Plans. A plan is a relational
index, not a container: Status is DRAFT | READY | STARTED, and members stay in
their own lifecycle folders. Keep it plain text — no emoji, color, or ASCII art.
See docs/sprintbias/guides/doc-style.md
-->
