# Task 507: Status and plan check share one plan line in the folder words

**Feature**: none
**Created**: 2026-11-10
**Docs**: none
**Plan**: 38
**From plan**: none
**Depends on**: 505, 506
**Dependents**: 510
**Parent**: none
**Fixes**: none
**Crew**: core
**Tests**: docs/tests/test-plan-lifecycle.sh docs/tests/test-status-feedback.sh docs/tests/test-crew.sh
**Refined**: 0
**Reworked**: 0

## Problem

`./sprint.sh status` prints every member of every plan (plan 28 takes eleven lines to say it is done), while bare `plan check` says the same in one line per plan from its own `summary_line`, in words of its own (incomplete, defined, draft, in review). Two summaries can drift, and new words cost the reader a translation. Each plan should read in one line, in the lifecycle folder words people already know, from one function both views call; and the causes check finds should come out of one function too, so the coming `plan fix` acts on check's findings instead of re-deriving them.

## Done when (automated)

- [x] `sprintbias_plan_summary FILE` in `docs/sprintbias/lib.sh` is the only summary code (plan-check.sh's `summary_line` is gone) and prints `plan N  <word>  <title>  (note)` with exactly these words: `backlog` (scoped, not in the sprint; note `(draft)` while the latch is DRAFT), `next` (started, nothing worked yet), `doing` (work begun, nothing wrong; note `(K of T open, running)` when a live session or run holds a member, from the run journals and agents data, else `(K of T open, paused)`), `blocked` (note names the first cause), `review` (all landed, sign-off next), `done` (signed off). `blocked` outranks every other word. Assertions per word in `bash docs/tests/test-plan-lifecycle.sh`.
- [x] `blocked` covers each P3 cause, one fixture plan per cause, each asserted with its note in `bash docs/tests/test-plan-lifecycle.sh`: a failed run, a doing/ claim with no session and no record, a task sent back twice or more, a task in blocked/, a plan member with no task file, a review/ task with no proof.
- [x] A budget stop reads `doing (… paused)`; waiting on a dependency or on a held fix reads `doing`. Assertions in `bash docs/tests/test-plan-lifecycle.sh`.
- [x] One lib function emits the cause records `plan|id|cause|evidence` (free text last), one per finding; `plan check <id>` prints them and nothing else computes causes. Assertion in `bash docs/tests/test-plan-lifecycle.sh` that the printed causes and the records match on the fixture.
- [x] Status prints one line per plan from the same function, no member rows and no per-plan `next:` lines; the Plans heading names `./sprint.sh plan check <id>`. On one board, status's plan lines equal bare plan check's lines after stripping ANSI: `bash docs/tests/test-plan-lifecycle.sh`. The old status asserts (the `plan_status` helper uses at ~391, 413, 423, 434, 466, 699-700, 711, 733) move to the folder words.
- [x] Bare plan check's Next ranks blocked first, then doing (paused), then review, then next, then backlog; a mixed fixture proves the top-ranked plan wins (and that nobody wrapped the function in `$(...)`, which would lose its globals). `bash docs/tests/test-plan-lifecycle.sh`.
- [x] Status's closing Next keeps its order: ready next/ tasks win; a review plan gives `promote plan:N`; a doing plan with backlog members and empty next/ gives `work plan N`. `bash docs/tests/test-status-feedback.sh` keeps its `ends_with` cases and adds that one.
- [x] Exit codes as task 505: 0 when no plan reads blocked, 3 when one does, never a crash. `bash docs/tests/test-plan-lifecycle.sh`.
- [x] `docs/tests/fixtures/plan-board/seed.sh` (new) seeds one plan per P3 word and one per blocked cause, with pinned mtimes; `docs/tests/fixtures/plan-board/clean.golden` (new, the only golden) holds `status`, bare `plan check` and `plan check <id>` for each plan under `=== <command>` headers, dates and ages masked. `bash docs/tests/test-plan-lifecycle.sh` compares it byte for byte under `TZ=UTC` and `TZ=Asia/Tokyo`, with no sleep; `UPDATE_GOLDEN=1` rewrites it.
- [x] `docs/sprintbias/scripts/crew.sh` ~219 (no-target orcha prompt) names the plan to take in the new words. Assertion in `bash docs/tests/test-crew.sh`.
- [x] Every test and demo line this change breaks is updated here, and `bash docs/tests/run-all.sh` passes.

## Signoff (human)

- [ ] `./sprint.sh status` in a real project: the Plans section reads at a glance, and the closing Next is the step you would take.

## Notes

- Decided (person, 2026-11-10): state words reuse the lifecycle folder words, no new vocabulary (P3, quoted in plan 38's ## Decided).
- Decided: status drops per-plan `next:` lines; its closing Next is the one step and `plan check <id>` is the drill-down.
- Decided: the golden is built here, not earlier, because this task is what fixes the output's shape; later tasks keep it byte-identical or update it on purpose with a one-line reason under their ## Completed ### Decided.
- Decided: the cause record format `plan|id|cause|evidence` is the contract plan fix (plan 39) reads; keep free text last so `IFS='|' read` hands it whole.
- Gotcha: globals set inside `$(...)` are lost. Callers call the function directly. `status_plans` already runs in a subshell and passes `@…` hint lines to the parent: derive them from the word and open count.
- Status prints ANSI when piped (it honors only NO_COLOR): strip before comparing.
- "running" reuses `sprintbias_run_live` and the agents data; a member held by no live session reads paused.
- The 9-field read of the 10-field counts line in status_plans is harmless (nheld unused); it goes with the rewrite.
- Pass the counts line into `sprintbias_plan_state` so a plan is counted once. lib.sh's state case labels move to the new words in task 510.
- Decided: depends on 505 as well as 506, because the exit-code line reads "as task 505" and 505 removes the AI and --why paths this rewrite would otherwise carry.
- Decided: the plan words print lowercase, as the folder names do, because they name folders; doc-style's "Status words in capitals" covers card stamps (READY, OUTDATED), and the **Status:** latch keeps its capitals.

## References

docs/sprintbias/scripts/plan-check.sh (summary_line, consider_next, member_why)
sprint.sh (status_plans, closing Next in cmd_status)
docs/sprintbias/lib.sh (sprintbias_plan_counts, sprintbias_plan_state, sprintbias_run_live)
docs/tests/fixtures/dep-glitch-matrix/seed.sh (seeding style)

## Grounding

**Sources:** `DOCUMENTATION.md` (The pipeline: the lifecycle folders backlog → next → doing → review → done, and blocked/), `docs/plans/38-plan-check-and-status-one-story-fast-robust.md` (## Decided P3: the plan words and blocked causes), `docs/sprintbias/help/_registry` (command catalog), `docs/sprintbias/lib.sh` (shared plan rollup: sprintbias_plan_counts, sprintbias_plan_state, sprintbias_run_live), `docs/sprintbias/guides/doc-style.md` (output style), `docs/guides/command-matrix.md` (command surfaces)
**Standards:** `docs/sprintbias/guides/doc-style.md` → Terminal Cards (Choices: one line per item `N  title  STATUS`; Summary: end with the next command in full) and `DOCUMENTATION.md` line ~63 (every command ends with one result line, then `Next: ./sprint.sh …`). The plan line follows the Choices shape with the word in the status slot: `plan N  <word>  <title>  (note)`. Plan 38 ## Decided P3 is the rule for the words; this task writes it into `help/plan.md` and `help/status.md` as the one definition of each word, and adds a Lists row to doc-style Terminal Cards (`plan N  word  title  (note)`; a state that names a folder uses the folder word, lowercase).
**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/plan-check.sh, sprint.sh, docs/sprintbias/scripts/crew.sh, docs/sprintbias/help/status.md, docs/sprintbias/help/plan.md, DOCUMENTATION.md, docs/guides/command-matrix.md, docs/tests/fixtures/plan-board/seed.sh, docs/tests/fixtures/plan-board/clean.golden, docs/tests/test-plan-lifecycle.sh, docs/tests/test-status-feedback.sh, docs/tests/test-crew.sh, docs/sprintbias/guides/doc-style.md, CHANGELOG.md
**Terms:**
- **backlog / next / doing / review / done** — "Work flows one direction: **backlog → next → doing → review → done**." (DOCUMENTATION.md, The pipeline). No glossary or LEXICON.md exists yet (task 486 creates it).
- **blocked** — P3: "something went wrong; note names the first cause; blocked outranks every other word."
**Conflicts:**
- The project has no glossary for the plan words → use plan 38 P3 as written; task 486 (LEXICON.md) adds them.
- The blocked/ folder means a task that cannot start (not fully defined, or needs the person's access), while P3's plan word blocked also covers a failed run, a stale claim, a send-back loop, a missing file and a proofless review → follow P3, the person's newest explicit decision; a plan member in blocked/ is one cause among six, and the note names which.
- plan-check.sh's def_state header says "blocked is undefined, not …" and its words (incomplete, defined, draft, in review) differ from P3 → this task replaces summary_line and those words in the summary; task 510 moves the remaining labels (lib.sh state case labels, promote.sh) to the folder words.
- doc-style Terminal Cards: "Status words in capitals" vs P3's lowercase folder words → lowercase, recorded as Decided in ## Notes.
- help/status.md line ~16 ("Plans list each member's folder and standing") describes the member rows this task removes → rewrite it here, along with help/plan.md, DOCUMENTATION.md and command-matrix.md.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `docs/sprintbias/lib.sh` has no `sprintbias_plan_summary` and no cause-record function; `sprintbias_plan_counts` (~3127), `sprintbias_plan_state` (~3162) and `sprintbias_run_live` (~1603) exist to build on.
- `docs/sprintbias/scripts/plan-check.sh` still owns `summary_line` (~478) with the old words (done, in review, incomplete, defined, draft), plus `consider_next` (~470) and `member_why` (~157).
- `sprint.sh` `status_plans` (~519) still prints member rows and per-plan `next:` lines (~564, ~590), with the heading "a plan's state comes from its members' folders".
- `docs/sprintbias/scripts/crew.sh` ~219 still says "orchestrate the STARTED plan with open work"; `test-crew.sh` has no assertion on it.
- `docs/tests/fixtures/plan-board/` does not exist; the only fixture is `dep-glitch-matrix/`.
- `test-plan-lifecycle.sh` `plan_status` asserts (390, 411, 423, 434, 464, 698, 711, 733) still expect `→ SIGNED OFF · open …` and `→ STARTED · …`.

### Remaining work
- Add `sprintbias_plan_summary FILE` and the `plan|id|cause|evidence` cause emitter to lib.sh; delete `summary_line`; point plan check (bare and `<id>`) and status_plans at them.
- Implement the six words with their notes (draft, running/paused from run journals and agents data), blocked precedence and the six causes, budget stop as paused.
- Status: one line per plan, no member rows or `next:` lines, heading names `./sprint.sh plan check <id>`, `@…` hint lines derived from word and open count; closing Next order kept, plus the doing-plan case in test-status-feedback.sh.
- Bare plan check Next ranking blocked > doing (paused) > review > next > backlog; exit 0 or 3.
- New `plan-board/seed.sh` and `clean.golden` compared under two time zones, with `UPDATE_GOLDEN=1`.
- crew.sh no-target orcha prompt in the new words, asserted in test-crew.sh.
- Update help/status.md, help/plan.md, DOCUMENTATION.md, command-matrix.md, broken tests and demos, and the CHANGELOG; `bash docs/tests/run-all.sh` passes.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `status` and bare `plan check` now print the same one line per plan in the lifecycle folder words (backlog, next, doing, blocked, review, done) from one lib function, and every blocked cause comes from one cause-record function that `plan check <id>` prints and `plan fix` can read.

Tests run: `bash docs/tests/test-plan-lifecycle.sh` (313 pass), `bash docs/tests/test-status-feedback.sh` (50 pass), `bash docs/tests/test-crew.sh` (367 pass), `./sprint.sh validate --commands`, `./sprint.sh validate --docs`, `bash docs/tests/run-all.sh` (53 of 53 scripts green).

### Decided
- Decided: `sprintbias_plan_causes PLAN_FILE [COUNTS]` emits `plan|id|cause|evidence` with cause slugs `failed`, `stalled`, `sent-back`, `blocked`, `missing`, `unproven`, in member order, because short fixed slugs are what `plan fix` (plan 39) can switch on, and the evidence stays free text last.
- Decided: `plan check <id>` prints a Blocked section, one line per record (`#ID  cause: evidence` and its command), and the Why section covers only members with no cause; the `[unexplained]` mark is gone, because the cause slug now says what kind of hang-up it is and member_why no longer computes causes of its own.
- Decided: a blocked plan's report ends with the first cause's command (`chat 900`, `work 906`), not `work plan N`, because that is the step that unblocks it.
- Decided: commands per cause: `failed`, `stalled`, `unproven` → `work <id>`; `blocked`, `sent-back` → `chat <id>` (a rework that is not converging needs a talk, not another run); `missing` → `chat plan N`.
- Decided: "running" reads the work run journals (`sprintbias_run_live`) and the Claude Code session registry (`$CLAUDE_CONFIG_DIR` or `~/.claude`, `sessions/*.json`, the file `./sprint.sh agents` reads) through a new shell helper `sprintbias_crew_live`: a live pid named for the task's **Crew** member with its cwd here. Shell over python, because status calls it per doing/ member.
- Decided: a doing/ claim a live crew session holds is never stalled, because the session is working it.
- Decided: a fresh doing/ claim no run or session holds reads `paused` with no command, because a subagent the registry never lists may still hold it.
- Decided: `doing` note counts open plus held members as open (`1 of 1 open, 1 open fix, paused`), and names open fix tasks, because both are work still to land.
- Decided: a plan with no members reads `backlog (no members yet)`, one with only its human test `backlog (only its human test)`, because neither is in the sprint and P3 has no empty word.
- Decided: bare Next ranks a READY backlog plan (`plan start N`) before a draft (`chat plan N`), and a running doing plan and a done plan after backlog, because a running plan needs nothing from you and `plan done` only tidies.
- Decided: status emits `@open N` for doing and next plans with open members and for a READY backlog plan, so the old READY-plan case still ends `work plan N` (work plan starts what is still in backlog/).
- Decided: status prints the plan lines unindented, byte-equal to bare plan check, because the task requires the two views to match and an indent would need the summary inside a pipe, losing its globals.
- Decided: the cause and age helpers (`sprintbias_outcome_result`, `sprintbias_file_age_min`, `sprintbias_first_rework`, `SPRINTBIAS_STALL_MIN`) moved from plan-check.sh into lib.sh, because the cause function there needs them.
- Decided: the golden fixture pins every mtime to 2026-01-01 and fakes the live session with the test's own pid in a registry under the board (`CLAUDE_CONFIG_DIR`), so the running and stalled cases need no sleep and no real session.

### Edges found
- held-lines indent: plan check's held block printed its follow-up line with two extra spaces (a stray indent after each held line's newline); fixed in plan-check.sh.
- seed under set -e: a trailing `[ -n "$x" ] && printf` in a function returned 1 and stopped the seed; written as `if` statements.
- duplicate plan ids: with several reports, a later clean report no longer overwrites an earlier blocked report's Next.
- stale state (pid reuse): a session registry file a crashed session left, whose pid a newer process took, read live, so its plan read `doing (running)` and the claim never read stalled; `sprintbias_crew_live` now drops a pid whose process began after the file last changed, as agents.py `started_after` does (new `_sprintbias_pid_started_after` in lib.sh).
- neighbor (double run): with every open member in doing/ held by a live crew session, status's closing Next and `plan check <id>` said `work plan N`, and `work plan`'s resume pass checked only live work runs, so following it started a second agent on the held task. The summary now sets `SPRINTBIAS_PLAN_LIVE` (members held live); status emits `@open` only for open work nobody holds; `plan check <id>` ends `Next: ./sprint.sh agents` then; work.sh's resume pass skips a task `sprintbias_task_held_live` holds, matching crew.sh's takeover rule ("leave each doing/ task with no live session" to the next run).

### Assumptions
- Claude Code's session registry writes compact JSON (`"name":"runner"`, numeric `"pid"`), as it does today; a spaced or quoted form would read as no live session (paused, never wrongly running).

### Doc follow-ups
- `docs/sprintbias/help/plan.md`, `DOCUMENTATION.md`, `docs/sprintbias/scripts/promote.sh` — the report's `Plan state: STARTED / LANDED / SIGNED OFF` labels and `sign off a LANDED plan` still use the old state words; task 510 moves them to the folder words (and updates clean.golden with a one-line reason).

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/plan-check.sh
- sprint.sh
- docs/sprintbias/scripts/crew.sh
- docs/sprintbias/help/status.md
- docs/sprintbias/help/plan.md
- docs/sprintbias/guides/doc-style.md
- DOCUMENTATION.md
- docs/guides/command-matrix.md
- docs/tests/fixtures/plan-board/seed.sh
- docs/tests/fixtures/plan-board/clean.golden
- docs/tests/test-plan-lifecycle.sh
- docs/tests/test-status-feedback.sh
- docs/tests/test-crew.sh
- CHANGELOG.md
- docs/sprintbias/scripts/work.sh

**Proof**: 2026-11-10 · bash docs/tests/test-plan-lifecycle.sh · bash docs/tests/test-status-feedback.sh · bash docs/tests/test-crew.sh · bash docs/tests/test-work-resume.sh · pass

**Breaker**: 14 cases tried · 2 fixed · 0 filed · $1.76
