# Task 849: Polish with no TEST_SUITE finds the suite or says it ran none

**Feature**: none
**Created**: 2026-12-10
**Plan**: 62
**From plan**: none
**Depends on**: 858
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-polish-routing.sh; bash docs/tests/test-work-pipeline.sh; bash docs/tests/test-promote.sh
**Refined**: 0
**Reworked**: 0

## Problem

When TEST_SUITE is empty in docs/sprintbias.conf, polish prints one line (`Suite: none`) and goes on: no full-suite run before or after its fixes, and the plan's sign-off still reads polished. A person skimming the log takes the plan as suite-checked when nothing ran.

## Done when (automated)

- [x] With TEST_SUITE empty and a **Test:** command under the map's `## Commands` (docs/project.md), polish says `Suite: <cmd> (from docs/project.md; set TEST_SUITE to keep it)` in one line and runs that command as the full suite; the `## Policy` **Test:** line (a guide path) and the template's `...` placeholder never count as a command; `bash docs/tests/test-polish-routing.sh`.
- [x] TEST_SUITE, when set, wins over the map; `bash docs/tests/test-polish-routing.sh`.
- [x] With no suite anywhere (TEST_SUITE empty; no map, or no usable **Test:** command), polish says `Suite: none — no full suite ran (set TEST_SUITE in docs/sprintbias.conf)`, each task's **Polished** line, the plan's `## Polish` section and the closing `Polish …` line read `no full suite ran` in place of `suite green`; `bash docs/tests/test-polish-routing.sh`.
- [x] A plan polished with no suite still reaches sign-off, and reads `polished, no full suite ran` (with how to set TEST_SUITE) in work's sign-off list and in `ship plan:N`, never `suite green`; `bash docs/tests/test-work-pipeline.sh` and `bash docs/tests/test-promote.sh`.
- [x] `help polish` describes the map fallback and the no-suite case; `bash docs/tests/test-docs.sh`.

## Signoff (human)

None — the tests prove every outcome.

## Notes

- profile already writes **Test:** in the map and asks for the same command as TEST_SUITE.
- Decided: `sprintbias_suite_cmd` returns the effective command (TEST_SUITE, else the map's `## Commands` **Test:** command, first backticked value), and one sibling helper names its source, because every caller (the suite run, the repair prompt, `sprintbias_tree_fingerprint` in the stamp and `sprintbias_polish_fresh`) must agree on one command.
- Decided: a map value counts as a command only when it sits under `## Commands` and is not `...` or a `.md` path, because docs/project.md also has a `## Policy` **Test:** line that points at a guide.
- Decided: running the map's command is safe to do unasked, because docs/project.md is a project-owned file with the same trust as docs/sprintbias.conf, and the line says how to pin it.
- Decided: no suite still writes the pass stamp (a no-suite marker in it) so the plan can close, because a missing optional suite warns and never blocks; the wording, not the gate, carries the difference.
- Consequence: polish, work's sign-off list and `ship plan:N` say `no full suite ran` where they said `suite green` for a project with no suite, and polish runs the map's **Test:** command when TEST_SUITE is empty, was `Suite: none` followed by `suite green`, because a skimming reader took an unchecked plan as suite-checked.
- Decided: the profile side (proposing and writing TEST_SUITE) is out of scope, because it is its own task; filed as #853.
- Decided: depends on #858, because 858 moves the suite run and the pass-stamp writing into pipeline.sh Stage 4; this task changes what that one suite run resolves and what the stamp and sign-off lines say.

## References

docs/sprintbias/scripts/polish-lib.sh (sprintbias_suite_cmd, the Suite: none line)
docs/sprintbias/lib.sh (map format **Test:**)
docs/sprintbias/help/polish.md
docs/sprintbias/scripts/pipeline.sh (Stage 5 sign-off list)
docs/sprintbias/scripts/ship.sh (the `✓ Polished … suite green` lines)
docs/project.md (## Commands **Test:**, ## Policy **Test:**)

## Grounding

**Touching:** docs/sprintbias/scripts/polish-lib.sh, docs/sprintbias/scripts/pipeline.sh, docs/sprintbias/scripts/ship.sh, docs/sprintbias/help/polish.md, docs/tests/test-polish-routing.sh, docs/tests/test-work-pipeline.sh, docs/tests/test-promote.sh, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, docs/tests/lib-work-pipeline.sh, docs/tests/lib-promote.sh
**Sources:** `docs/sprintbias/help/_registry` (command catalog; `help polish` text), `docs/guides/running-tests.md` (test ladder), `DOCUMENTATION.md` (manual; line "Polish runs `TEST_SUITE`" stays true)
**Standards:** `CLAUDE.md` → Guiding principles (common language, instruct positively) for the new lines; `docs/sprintbias/guides/test.md` → the suite at plan close.
**Terms:**
- None.
**Conflicts:**
- docs/project.md carries two **Test:** lines (`## Commands` the suite, `## Policy` a guide path) → read only the `## Commands` one.
- #858 rewrites where `_sb_polish_suite` runs and where the stamp is written (polish-lib.sh, pipeline.sh) → this task depends on 858 and builds on its single suite run.

## Questions

**Status: READY**

### Already complete
- `sprintbias_suite_cmd` (polish-lib.sh) reads TEST_SUITE only; `_sb_polish_suite` prints `Suite: none (TEST_SUITE is empty in docs/sprintbias.conf)` and sets SB_SUITE_RC=0, so the pass stamps green.
- pipeline.sh Stage 5 prints `polished, suite green`; ship.sh prints `✓ Polished … suite green` from the same stamp; neither knows a suite never ran.
- The map template in lib.sh (`sprintbias_map_format`) already writes `## Commands` **Test:** with the full-suite command.
- No map fallback and no `no full suite ran` wording exist yet.

### Remaining work
- Resolve the suite command from TEST_SUITE, else the map's `## Commands` **Test:** command, and say which in one line.
- Mark a no-suite pass in the stamp, the **Polished** line, `## Polish` and the closing line; read it in work's sign-off list and `ship plan:N`.
- Cover both cases in test-polish-routing.sh, test-work-pipeline.sh and test-promote.sh; update `help polish`; one CHANGELOG bullet.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Polish resolves the full suite from TEST_SUITE, else the map's `## Commands` **Test:** command, and says `no full suite ran` everywhere it said `suite green` when neither names one.

Tests run: `bash docs/tests/test-polish-routing.sh` (200 passed), `bash docs/tests/test-work-pipeline.sh` (140 passed), `bash docs/tests/test-promote.sh` (304 passed), `bash docs/tests/test-docs.sh`, `bash docs/tests/test-commands.sh`.

### Decided
- Decided: fixed DOCUMENTATION.md's suite line and the command matrix's polish row now name the map's **Test:** fallback (and the matrix, `no full suite ran` and TEST_TIMEOUT), because both still said polish runs only TEST_SUITE
- Decided: fixed DOCUMENTATION.md's suite line and the command matrix's polish row to name the map's **Test:** fallback and `no full suite ran`, because both still said polish runs only TEST_SUITE (polish).
- Decided: `sprintbias_suite_cmd` returns TEST_SUITE, else `sprintbias_map_suite_cmd` (first backticked value of the `## Commands` **Test:** line, `...` and `.md` paths rejected); `sprintbias_suite_source` names conf/map/none, because the suite run, the repair prompt, the stamp fingerprint and `sprintbias_polish_fresh` must agree on one command.
- Decided: the no-suite pass stamp ends in ` nosuite` and `sprintbias_polish_suite_note` reads it for work's sign-off list and `ship plan:N`, because the stamp's date field may hold a space (a time), so the marker is matched as a suffix, never by field position.
- Decided: the map path honors `SPRINTBIAS_PROJECT_MAP`, because lib.sh already makes that the one map location.
- Consequence: polish, work's sign-off list and `ship plan:N` say `no full suite ran` where they said `suite green` for a project with no suite, and polish runs the map's **Test:** command when TEST_SUITE is empty, was `Suite: none` followed by `suite green`, because a skimming reader took an unchecked plan as suite-checked.

### Edges found
- format: a stamp date with a time (`2026-11-27 10:00`) shifts fields; read the marker as a suffix (ship.sh strips it from the date it prints).
- parse: docs/project.md has two **Test:** lines; only the `## Commands` one counts, the `## Policy` guide path never does.
- env: a `&` background job ignores SIGINT, so test-work-pipeline's Ctrl-C test fails there and passes run normally (known agent-shell signal edge).

### Test log
- `bash docs/tests/test-work-pipeline.sh` run as a `&` job: 4 FAIL in the Ctrl-C test ("the run stops, interrupted"); rerun in the foreground: 140 passed. Environment, not code.

### New tests guard
- test-polish-routing.sh Test 1 (no-suite lines) and Test 7c: the map fallback, the placeholder/guide-path rejection, and TEST_SUITE winning over the map.
- test-work-pipeline.sh Test 11: a plan with no suite reaches sign-off reading `no full suite ran`, in work and `ship plan:N --dry-run`.
- test-promote.sh Test 14c: ship's own pass and a fresh stamp both read `no full suite ran`, and the close question still comes.

### Files changed
- docs/sprintbias/scripts/polish-lib.sh
- docs/sprintbias/scripts/pipeline.sh
- docs/sprintbias/scripts/ship.sh
- docs/sprintbias/help/polish.md
- docs/tests/test-polish-routing.sh
- docs/tests/test-work-pipeline.sh
- docs/tests/test-promote.sh
- CHANGELOG.md
- DOCUMENTATION.md
- docs/guides/command-matrix.md

**Proof**: 2026-12-11 · bash docs/tests/test-polish-routing.sh · pass

**Breaker**: 14 cases tried · polish

**Polished**: 2026-12-11 · 5 fixed · 0 filed
