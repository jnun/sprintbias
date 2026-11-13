# Task 505: Plan check is passive: no AI, no Status explanation

**Feature**: none
**Created**: 2026-11-10
**Docs**: none
**Plan**: 38
**From plan**: none
**Depends on**: none
**Dependents**: 506
**Parent**: none
**Fixes**: none
**Crew**: core
**Tests**: docs/tests/test-plan-lifecycle.sh docs/tests/test-status-feedback.sh docs/tests/test-learning-demos.sh docs/tests/test-no-stale-refs.sh
**Refined**: 0
**Reworked**: 0

## Problem

`plan check` should be passive: it reads the files, changes none, and calls no AI. Today `plan check <id>` and `plan check all` run a paid AI diagnosis (`plan-why.sh`) by themselves whenever they see an unexplained hang-up at a terminal, and `--why` runs it anywhere. Every report also spends a "Plan file: **Status:**" line, and sometimes a three-line "stays X because" paragraph, explaining a field that goes stale. The AI step belongs in the coming `plan fix` (plan 39), which acts on what check finds.

## Done when (automated)

- [x] `docs/sprintbias/scripts/plan-check.sh` never names `plan-why.sh` or any AI CLI (`claude`, `grok`, `sprintbias_run_*`, `sprintbias_provider_*`): a grep assertion in `bash docs/tests/test-plan-lifecycle.sh`.
- [x] `--why` and `plan check all` are removed (they only fed the AI): `plan check all` and `plan check 5 --why` print usage and exit 1. The three `all` assertions (test-plan-lifecycle.sh ~522-525) and the `--why` diagnosis assertions (~792-795, ~822) are replaced by these. `bash docs/tests/test-plan-lifecycle.sh`.
- [x] A report has no "Plan file:" line and no "stays DRAFT because" paragraph; "Plan state:  not started (READY)" still prints. The assertions in `bash docs/tests/test-status-feedback.sh` (header comment line 10, lines ~121-124) flip to say so.
- [x] An unexplained hang-up still prints with its `[unexplained]` tag, its plain cause, and the existing per-member command (`→ ./sprint.sh work N`, `chat N`); no line names `plan fix` yet, since that command does not exist. Assertion in `bash docs/tests/test-plan-lifecycle.sh`.
- [x] Exit codes: 0 when nothing is blocked; 3 when a plan reads blocked (any member on the blocked list below); never a crash under `set -euo pipefail`. Both cases tested for bare `plan check` and `plan check <id>` in `bash docs/tests/test-plan-lifecycle.sh`.
- [x] `docs/sprintbias/scripts/plan-why.sh` and `docs/sprintbias/ai/plan-why.md` stay on disk, unchanged except for a one-line header note: "kept for plan fix (plan 39); no caller until then". `bash docs/tests/test-no-stale-refs.sh` passes.
- [x] Surfaces match: `help/plan.md` (the `[id|all] [--why]` heading ~86, the **Plan file** bullet ~95, the AI block ~125-131, the `plan check all` / `--why` sentence ~138 and the usage line ~162 deleted or rewritten; "read-only" reads "passive"; exit 3 documented), the `plan` row of `help/_registry` (no `check [--why]`, no AI clause), `plan.sh` usage line 36 and header line 8, `docs/guides/command-matrix.md` plan check row (no AI, no `all`, no **Status:** explanation), `DOCUMENTATION.md` lines ~302-304 (the `--why` line gone). `docs/guides/provider-reality.md` notes that KK-47 no longer backs plan check. `./sprint.sh validate --commands` and `./sprint.sh validate --docs` pass.
- [x] The learning demos stop showing the removed line: `docs/sprintbias/learning/work.py` (~253) and `docs/sprintbias/learning/team-signoff.py` (~184, a `real(...)` mirror of real output). `bash docs/tests/test-learning-demos.sh` passes.
- [x] `CHANGELOG.md`: the unshipped `## Unreleased` → `### Added` plan check bullet is rewritten in place without its AI / `--why` clause, and the `### Changed` bare-plan-check bullet loses its "`plan check all` prints every report" clause; no counter-entry is added. `grep -n 'plan check all\|--why' CHANGELOG.md` finds nothing under `## Unreleased`.

## Signoff (human)

- [ ] At your own terminal, `./sprint.sh plan check <id>` on a plan with a hang-up runs no AI and changes no file.

## Notes

- Decided (person, 2026-11-10): plan check is PASSIVE: never changes a file, no AI (P2).
- Decided: the blocked list is the person's P3 list: a failed run, a doing/ claim with no session and no record, a task sent back twice or more, a task in blocked/, a plan member with no task file, a review/ task with no proof. Task 507 turns it into the plan word "blocked"; here it only sets exit 3.
- Decided: keep the **Status:** field and its DRAFT / READY / STARTED latch; delete only the explanation lines. Six readers use STARTED (`sprintbias_plan_state`, `crew.sh` ~240, `chat-folder.sh` ~204, the plan-start re-run, `sprintbias_list_plans`, the chat-plan prompt) and READY drives `loop --refill`.
- Gotcha: exit 3 is new. Callers that run plan check under `set -e` (none in the scripts today; agents run it by hand) must read 3 as a finding, not a crash. Say so in `help/plan.md`.
- Bare `plan check` never filled UNEXPLAINED; the id path is the only one that changes output.
- Decided: `plan check all` goes with `--why`, and the `### Changed` changelog bullet that announces it is trimmed too, because it is unshipped and `all` only existed to feed `--why` (plan 38 Decided); nothing else in the scripts calls `plan check all` (grepped).
- Decided: exit 3 applies to both bare `plan check` (any plan reads blocked) and `plan check <id>` (that plan reads blocked); usage errors stay exit 1, because 1 already means misuse in every SprintBias script.
- Decided: the `[unexplained]` tag stays a report tag only; `WHY_OPEN`/`UNEXPLAINED` may be kept as the feed `plan fix` will read or removed, the implementer's call, as long as nothing in plan-check.sh pipes it to an AI.
- **Touching:** docs/sprintbias/scripts/plan-check.sh, docs/sprintbias/scripts/plan.sh, docs/sprintbias/scripts/plan-why.sh, docs/sprintbias/ai/plan-why.md, docs/sprintbias/help/_registry, docs/sprintbias/help/plan.md, DOCUMENTATION.md, docs/guides/command-matrix.md, docs/guides/provider-reality.md, docs/sprintbias/learning/work.py, docs/sprintbias/learning/team-signoff.py, docs/tests/test-plan-lifecycle.sh, docs/tests/test-status-feedback.sh, docs/tests/test-learning-demos.sh, CHANGELOG.md

## References

docs/sprintbias/scripts/plan-check.sh (finish, report_plan, arg loop)
docs/sprintbias/scripts/plan-why.sh
docs/plans/38-plan-check-and-status-one-story-fast-robust.md (## Decided)
docs/plans/39-plan-fix-repair-and-settle-by-the-written-rules.md (where plan-why.sh goes next)
docs/sprintbias/help/plan.md (plan check section ~86-140)
docs/tests/test-plan-lifecycle.sh (~515-525 bare/all, ~780-825 unexplained and --why)
docs/tests/test-status-feedback.sh (~5-12 header, ~115-128 Status assertions)

## Grounding

**Sources:** `docs/sprintbias/help/_registry` (command catalog, single source for command surfaces), `docs/sprintbias/help/plan.md` (plan command help), `DOCUMENTATION.md` (user manual), `docs/guides/command-matrix.md` (maintainer command matrix), `docs/guides/provider-reality.md` (provider known-unknowns KK table), `docs/sprintbias/scripts/plan-check.sh` (plan check behavior), `docs/plans/38-plan-check-and-status-one-story-fast-robust.md` (P2/P3 decisions), `CHANGELOG.md` (unreleased notes)
**Standards:** `CONTRIBUTING.md` → Making a change, step 3 (a retired flag updates registry, help page, manual and command matrix; `validate --commands` / `--docs`); `CLAUDE.md` → How we work (delete the step: `all` and `--why` go rather than linger); `docs/sprintbias/guides/doc-style.md` (help and manual wording); exit-code rule: 0 clean, 1 misuse, 3 a finding, written into `help/plan.md` by this task.
**Terms:**
- **passive** — no project glossary exists (`LEXICON.md` is task 486). Reading used: reads files, changes none, calls no AI (plan 38, P2).
- **blocked (plan)** — no glossary entry; reading used: the P3 list in ## Notes. Task 507 owns the plan word.
**Conflicts:**
- Task names `DOCUMENTATION.md` ~292-294; the lines are now ~302-304 → work from the current lines.
- Task's surface list missed `help/plan.md` ~86, ~95, ~138, ~162, `plan.sh` line 8, and the CHANGELOG `### Changed` `plan check all` clause, which all still teach `all`/`--why`/the **Plan file** line → added to Done when.
- `provider-reality.md` KK-47 names `plan check --why` as its user → re-point it at the coming `plan fix` (plan 39) and say plan check no longer uses it; the RESOLVED proof stays.
- Task 510 also edits the manual, help and demos for plan words → 505 removes only the AI, `all`, `--why` and **Plan file** / "stays" lines; 510's folder-word pass lands after (it depends on 507, which follows this plan's order).
- No glossary for "passive" or plan "blocked" → readings above; suggest adding both to the LEXICON in task 486 (Doc follow-up).

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `plan-check.sh` still pipes UNEXPLAINED to `plan-why.sh` in `finish` (~447-460), parses `--why` (~52), keeps `all` (~514-539), prints `Plan file:` (~316) and the "stays X because" paragraph (~381); no exit 3 anywhere (exits 0/1 only).
- `plan-why.sh` and `ai/plan-why.md` exist without the header note.
- Tests still assert `all` (test-plan-lifecycle.sh ~522-525), `--why` diagnosis (~792-800, ~822-825), and the Plan file / stays lines (test-status-feedback.sh ~10, ~121-122).
- Demos still show the line: `learning/work.py:253`, `learning/team-signoff.py:184`.
- Surfaces still teach `all`/`--why`: `plan.sh:36`, `help/plan.md` ~86/125-138/162, `_registry` plan row, `command-matrix.md:114`, `DOCUMENTATION.md:303`, `provider-reality.md` KK-47, CHANGELOG Unreleased Added and Changed bullets.

### Remaining work
- Strip the AI call, `--why` and `all` from `plan-check.sh`; both print usage and exit 1.
- Drop the **Plan file** line and the "stays X because" paragraph; keep `Plan state:` and the `[unexplained]` lines with their per-member commands.
- Add exit 3 for a blocked plan (bare and id), safe under `set -euo pipefail`.
- Header note on `plan-why.sh` and `ai/plan-why.md`.
- Update the tests, demos, help, registry, manual, command matrix, KK-47 and CHANGELOG as listed in Done when.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: `plan check` is now passive: no AI, no `--why`, no `plan check all`, no "Plan file:" line or "stays DRAFT because" note, and it exits 3 when a plan reads blocked.

Tests run: `bash docs/tests/test-plan-lifecycle.sh` (201 pass), `bash docs/tests/test-status-feedback.sh` (37 pass), `bash docs/tests/test-learning-demos.sh` (102 pass), `bash docs/tests/test-no-stale-refs.sh` (19 pass), neighbors `bash docs/tests/test-done-when.sh` (28 pass) and `bash docs/tests/test-person-only.sh` (96 pass), `./sprint.sh validate --commands`, `./sprint.sh validate --docs`.

### Decided
- Decided: the no-AI grep assertion excludes `sprintbias_run_live`, because it only checks whether a work session is alive (lib.sh) and calls no AI; every other `sprintbias_run_*`, `sprintbias_provider_*`, `claude`, `grok` and `plan-why` name fails the test.
- Decided: `WHY_OPEN` stays (it drives the `[unexplained]` tag); `UNEXPLAINED`, `WHY_EVIDENCE` and `latest_log` are removed, because nothing reads them now and `plan fix` can gather its own evidence.
- Decided: a new `WHY_BLOCKED` flag marks the P3 list in `member_why`; the report sets the run's exit 3 from it, and bare `plan check` walks each plan's members through the same function (`plan_blocked`), so both paths share one definition.
- Decided: any extra argument (`plan check 5 --why`, `plan check 5 x`) prints usage and exits 1; `all` and `--why` alone fail the plan-id check and print the same usage.
- Decided: the header note in the shipped `plan-why.sh` / `ai/plan-why.md` reads "kept for the coming plan fix command; no caller until then", without "(plan 39)", because plan 39 is this repo's own work item and shipped files carry no dev-internal references (CLAUDE.md, "Development rules stay in development files").
- Decided: added one `### Changed` CHANGELOG bullet for the removed "Plan file:" line and the new exit 3, because the Plan file line shipped in an earlier release (CHANGELOG line ~79) and exit 3 is new behavior a script can observe; the unshipped `--why` / `all` bullets were rewritten in place with no counter-entry, as the task says.

### Edges found
- test fragility: `test-plan-lifecycle.sh` captured bare `plan check` without `|| true` under `set -e`, so the new exit 3 aborted the run; fixed.
- exit code: a `review/` member with no proof now makes bare `plan check` exit 3, so the existing "bare check exits 0" assertion became exit 3, and a new all-clean fixture proves exit 0.
- doc drift: `help/plan.md` ~190 (the plan flow's "Anytime" line) still called plan check "read-only" after the task said it reads "passive"; fixed to "passive … no moves, no AI", with a test.
- speed: bare `plan check` re-walked every member of every plan through `member_why` to set exit 3, taking 3.3s to 6.9s on this repo; `plan_blocked` now reads the summary's counts (missing or unproven → blocked at once, no open member → nothing to walk) and walks only open members: 5.1s, same exit codes. Bare and id checks are tested to agree on all six blocked classes and three clean ones.

- doc drift: `help/plan.md`'s exit codes listed "no plans" under exit 1 (misuse), but bare `plan check` with no plans yet prints "No plans yet." and exits 0; the help now reads "`0` nothing reads blocked, or no plans yet" and exit 1 names "no plan with that id", with tests for both and for a duplicated id whose blocked copy sets exit 3 and Next in either file order.

### Files changed
- docs/sprintbias/scripts/plan-check.sh
- docs/sprintbias/scripts/plan.sh
- docs/sprintbias/scripts/plan-why.sh
- docs/sprintbias/ai/plan-why.md
- docs/sprintbias/help/_registry
- docs/sprintbias/help/plan.md
- DOCUMENTATION.md
- docs/guides/command-matrix.md
- docs/guides/provider-reality.md
- docs/sprintbias/learning/work.py
- docs/sprintbias/learning/team-signoff.py
- docs/tests/test-plan-lifecycle.sh
- docs/tests/test-status-feedback.sh
- docs/tests/test-learning-demos.sh
- CHANGELOG.md

### Doc follow-ups
- `LEXICON.md` (task 486) — add "passive" (reads files, changes none, calls no AI) and plan "blocked" (the P3 list; task 507 owns the word).

**Breaker**: 31 cases tried · 2 fixed · 0 filed · $1.13
**Breaker** (second pass): 42 cases tried · 1 fixed · 0 filed

**Proof**: 2026-11-10 · bash docs/tests/test-plan-lifecycle.sh docs/tests/test-status-feedback.sh docs/tests/test-learning-demos.sh docs/tests/test-no-stale-refs.sh · pass
