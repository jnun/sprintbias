# Task 535: The project map lives at docs/project.md, outside the framework folder

**Feature**: none
**Created**: 2026-11-11
**Docs**: DOCUMENTATION.md
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: 536
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-profile.sh docs/tests/test-setup-detection.sh
**Refined**: 0
**Reworked**: 0

## Problem

The project map describes the user's project, yet `./sprint.sh profile` writes
it to `docs/sprintbias/project.md`, inside the framework folder that
`setup.sh` owns and replaces. It survives only because `ship.sh` excludes it
and nothing deletes it, and it reads to agents and people as part of the tool.
Rule: nothing for a project lives inside the framework folders, ever. The map
belongs beside the project's own work.

## Done when (automated)

- [x] `./sprint.sh profile` writes and checks the map at `docs/project.md`,
      and every reader (scripts, `lib.sh`, `ai/` guidance, help pages,
      `DOCUMENTATION.md`, learning demos) points there.
      `bash docs/tests/test-profile.sh` asserts the new path, and
      `grep -rn "sprintbias/project.md"` over `docs/sprintbias/`, `sprint.sh`,
      `DOCUMENTATION.md`, `GETSTARTED.md` and `setup.sh` finds only the
      migration line in `setup.sh`.
- [x] Re-running `setup.sh` on a project that has `docs/sprintbias/project.md`
      moves it to `docs/project.md` (with `git mv` when tracked) and keeps its
      content byte for byte; when both exist it keeps `docs/project.md` and
      says so. `bash docs/tests/test-setup-detection.sh` asserts both.
- [x] A fresh install ships no `docs/project.md`, and `ship.sh` no longer
      carries a `project.md` exclusion. `bash docs/tests/run-all.sh` passes.
- [x] `./sprint.sh validate --commands` and `./sprint.sh validate --docs`
      pass.

## Signoff (human)

- [ ] Run `./sprint.sh profile` in a real project and confirm the map lands at
      `docs/project.md`.

## Notes

- Decided: `docs/project.md`, because it sits with the project's own work
  (`docs/tasks/`, `docs/plans/`, `docs/features/`) and reads as "about this
  project". `docs/guides/` was the runner-up; it holds how-to guides, and the
  map is an index of where truth lives, not a guide.
- Write the rule into `DOCUMENTATION.md` where it describes the framework
  folder: `docs/sprintbias/` holds only the framework; everything about the
  project lives outside it. #536 moves the remaining project files.
- Update the tests that name the old path (test-chat-folder, test-dep-work,
  test-crew, test-loop, test-human-test, test-manual-lean, test-person-only,
  test-edge-cases, user-testing.md), `docs/guides/field-trial.md`, and the
  backlog tasks that name it (#453, #480). Clear the stale
  `docs/sprintbias/learning/__pycache__/`.
- Add a `### Changed` bullet to `CHANGELOG.md`: the map moved, and setup
  moves an existing one.

## References

docs/sprintbias/scripts/profile.sh
docs/sprintbias/lib.sh
docs/sprintbias/help/profile.md
setup.sh
ship.sh
docs/tests/test-profile.sh
docs/tests/test-setup-detection.sh

## Grounding

**Sources:** `DOCUMENTATION.md` (the manual: rules, words, the project map), `docs/sprintbias/lib.sh` (`SPRINTBIAS_PROJECT_MAP`, orientation), `setup.sh` (install and layout cleanup), `ship.sh` (distribution mirror), `CONTRIBUTING.md` (what ships)
**Standards:** `setup.sh` → LAYOUT CLEANUP (path-presence only; user work is moved, with `git mv` when tracked, as the `docs/epics/` → `docs/plans/` move does) — followed; testable logic sits in a fenced `# >>> SprintBias …` block, as the detection and scaffold helpers do.
**Terms:**
- **project map** — `docs/project.md`, pointers to where the project's knowledge lives. (updated in this task from the old path)
**Conflicts:**
- Manual rule 3 said `project.md` lives inside the framework → rewritten: `docs/sprintbias/` holds only the framework; your work lives everywhere else under `docs/`. `DOC_STATE.md` (setup-managed ID counters) still sits there until #536 moves it.
- Done tasks, `docs/tmp/` logs and `CHANGELOG.md` history name the old path → left as history; they record what was true then.
- `src/` still carries the old path → it is refreshed by `./ship.sh`, which is the person's step.
**Touching:** setup.sh, ship.sh, DOCUMENTATION.md, CHANGELOG.md, docs/sprintbias/{lib.sh,scripts/profile.sh,scripts/edges.sh,scripts/crew.sh,help/profile.md,help/chat.md,help/promote.md,ai/crew-setup.md,ai/refine.md,ai/audit-excellence.md,learning/profile.py}, docs/crew/*.md, docs/guides/field-trial.md, docs/tests/*, docs/tasks/backlog/453, 480

## Questions

**Status: READY**

- Decided with the owner (2026-11-11): location `docs/project.md`.

## Test log

- `bash docs/tests/run-all.sh` → 55/56; `test-manual-lean.sh`: `FAIL: manual is 3909 words (> 3900)`. The rule-3 rewrite was too long; shortened it, and `bash docs/tests/test-manual-lean.sh` now passes (3895 words, 57/57).


## Completed

**Summary**: The project map moved from `docs/sprintbias/project.md` to `docs/project.md`, every reader points there, and re-running `setup.sh` moves an existing map (with `git mv` when tracked), keeping `docs/project.md` when both exist.

Tests run: `bash docs/tests/test-profile.sh` (66/66), `bash docs/tests/test-setup-detection.sh` (154/154), `bash docs/tests/test-manual-lean.sh` (57/57), `./sprint.sh validate --commands`, `./sprint.sh validate --docs`, `bash docs/tests/run-all.sh`.

### Decided
- Decided: the migration keeps `docs/project.md` when both files exist and says so, because the new location is the one every reader now uses and overwriting would lose the user's newer map.
- Decided: `CHANGELOG.md` history lines and done tasks keep the old path, because they record what was true then.

### Assumptions
- `./sprint.sh profile` in a real project lands the map at `docs/project.md` the same way the test fixture does (Signoff).

### Edges found
- Again and after: a project with both `docs/sprintbias/project.md` and `docs/project.md` → keeps `docs/project.md`, leaves the old file, and reports it (asserted).
- Neighbors: `test-manual-lean.sh` word cap tripped by the rule-3 rewrite → shortened (see Test log).
- Neighbors: `profile check` counts new top-level `docs/*.md` files as drift, and the map is now one of them, so a freshly written (untracked) `docs/project.md` reported itself as "may be out of date". Fixed: `sprintbias_profile_check` also skips the map in its added-files list (test-profile Test 11).
- Round trips: an old map that is a relative symlink (`docs/sprintbias/project.md -> ../../MAP.md`) moved with its target unchanged and ended up dangling. Fixed: `migrate_project_map` re-bases a relative link one folder up and moves the index entry when the link is tracked; absolute links keep their target (test-setup-detection mig8–mig10).

**Breaker**: 14 cases tried · 2 fixed · 0 filed · $1.07

### Doc follow-ups
- `src/` — still carries the old path until the person runs `./ship.sh`.
- `docs/sprintbias/DOC_STATE.md` — still project state inside the framework folder; #536 moves it.

### Files changed
- setup.sh
- ship.sh
- DOCUMENTATION.md
- CHANGELOG.md
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/profile.sh
- docs/sprintbias/scripts/edges.sh
- docs/sprintbias/scripts/crew.sh
- docs/sprintbias/help/profile.md
- docs/sprintbias/help/chat.md
- docs/sprintbias/help/promote.md
- docs/sprintbias/ai/crew-setup.md
- docs/sprintbias/ai/refine.md
- docs/sprintbias/ai/audit-excellence.md
- docs/sprintbias/learning/profile.py
- docs/tests/test-profile.sh
- docs/tests/test-setup-detection.sh

**Proof**: 2026-11-11 · bash docs/tests/test-profile.sh; bash docs/tests/test-setup-detection.sh; bash docs/tests/run-all.sh (56/56, after breaker fixes: test-profile 69/69, test-setup-detection 160/160); ./sprint.sh validate --commands; ./sprint.sh validate --docs · pass
