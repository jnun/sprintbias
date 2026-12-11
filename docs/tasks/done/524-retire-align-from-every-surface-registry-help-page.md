# Task 524: Retire align, newtest, deps and split from every surface

**Feature**: none
**Created**: 2026-11-10
**Docs**: none
**Plan**: 46
**From plan**: 38
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-command-matrix-smoke.sh docs/tests/test-grok-provider.sh docs/tests/test-no-stale-refs.sh
**Refined**: 0
**Reworked**: 0

## Problem

Four commands nobody uses still cost context on every `help`, in the manual
and in the command matrix: `align` (scripts/check-alignment.sh), `newtest`
(scripts/create-test.sh), `deps` (scripts/deps.sh) and `split`
(scripts/split.sh). No script calls them and no plan has used them since
plan 38. Fewer, sharper commands are the product's own rule.

## Done when (automated)

- [x] `align`, `newtest`, `deps` and `split` are gone from `help/_registry`,
  their `help/*.md` pages, `DOCUMENTATION.md`, `docs/guides/command-matrix.md`
  and the `sprint.sh` dispatch (`cmd_*` functions too), and their scripts are
  deleted: `check-alignment.sh`, `create-test.sh`, `deps.sh`, `split.sh`
  (`./sprint.sh validate --commands`).
- [x] Each one, typed, prints one line naming what to use instead and exits 1:
  `align` → `plan think`, `newtest` → `newtask`, `deps` → `newtask`,
  `split` → `chat <id>` (`bash docs/tests/test-command-matrix-smoke.sh`).
- [x] No live surface still names them as commands: other help pages
  (`chat.md` "use `split`", `model.md` role list, `newtask.md` `newtest`),
  `model.sh` roles, and `test-no-stale-refs.sh` gains a check that
  `./sprint.sh (align|newtest|deps|split)` appears on no live surface
  (`bash docs/tests/test-no-stale-refs.sh`).
- [x] Re-running `setup.sh` on an older install removes the four scripts and
  four help pages: they join setup.sh's retired-files list
  (`bash docs/tests/test-no-stale-refs.sh`, plus a fresh install into a temp
  folder shows none of them).
- [x] Tests that only covered them are deleted (`test-check-alignment.sh`, the
  `split.sh` and `deps.sh` rows in `test-grok-provider.sh`, the four
  `expect_*` rows and the npm/manifest stubs in `test-command-matrix-smoke.sh`)
  (`bash docs/tests/test-grok-provider.sh`).
- [x] Their `MODEL_SPLIT` and `MODEL_DEPS` config keys are removed from
  `docs/sprintbias/config`, `setup.sh`'s model-key list and `model.sh`
  `KNOWN_ROLES`, and a project that still sets them gets no error
  (`bash docs/tests/test-grok-provider.sh`).

## Signoff (human)

None — a machine proves everything.

## Notes

- Decided: one task for all four, because they are the same change on the
  same files; #525, #526 and #527 were merged here.
- Decided: a typed retired command prints its replacement instead of
  "unknown command", because people and agents with old notes will type it.
- Consequence: `align`, `newtest`, `deps` and `split` are no longer commands,
  was four commands, because no script, test plan or recent work uses them
  and each costs context in every help listing.
- Decided: the replacement lines are `align` → `plan think`, `newtest` →
  `newtask`, `deps` → `newtask`, `split` → `chat <id>`, because plan think
  critiques a plan against its goal, chat already splits a task in
  conversation (chat.sh SPLIT mode), and the other two are one-off tasks.
- Decided: the full suite is not this task's proof; it runs at plan close
  (`promote plan:N`), because CONTRIBUTING.md leaves it to the maintainer
  and plan close.
- Decided: the word `split` stays where it names a plan-check Shape flag
  (lib.sh sprintbias_plan_shape, "plan think splits it") and chat's SPLIT
  mode, because those are not the retired command.
- Decided: the old installs' files are cleaned by setup.sh's retired-files
  list, because that is how earlier retirements (audit-deps, settle) were
  handled.

## References

docs/sprintbias/help/_registry
sprint.sh
setup.sh
docs/sprintbias/config
docs/sprintbias/scripts/model.sh
docs/guides/command-matrix.md
DOCUMENTATION.md
docs/tests/test-command-matrix-smoke.sh
docs/tests/test-grok-provider.sh
docs/tests/test-no-stale-refs.sh

## Grounding

**Sources:** `docs/sprintbias/help/_registry` (the command catalog), `sprint.sh` (dispatch), `DOCUMENTATION.md` (user manual), `docs/guides/command-matrix.md` (command matrix), `setup.sh` (install and upgrade cleanup), `docs/sprintbias/config` (model keys)
**Standards:** `CONTRIBUTING.md` → Making a change step 3 (a retired command updates registry, help page, manual and command matrix together); `CLAUDE.md` → Guiding principles 2 (fewer, sharper commands)
**Terms:**
- None.
**Conflicts:**
- `docs/guides/command-matrix.md` ## Retired names says a retired name gets "no runtime redirect"; this task's Done when asks for a one-line replacement → the four print their successor, and the section now names them as the exception.
- `docs/guides/running-tests.md` (a policy doc) still describes `newtest` test loops and `.TEMPLATE-test.md` → left as written; Doc follow-up and #693.
- The old Done when named the full suite (`run-all.sh`) as proof; CONTRIBUTING.md leaves the full suite to plan close → the proof is the targeted tests above.

**Touching:** docs/sprintbias/help/_registry, docs/sprintbias/help/align.md, docs/sprintbias/help/newtest.md, docs/sprintbias/help/deps.md, docs/sprintbias/help/split.md, docs/sprintbias/help/chat.md, docs/sprintbias/help/model.md, docs/sprintbias/help/newtask.md, docs/sprintbias/scripts/check-alignment.sh, docs/sprintbias/scripts/create-test.sh, docs/sprintbias/scripts/deps.sh, docs/sprintbias/scripts/split.sh, docs/sprintbias/scripts/model.sh, docs/sprintbias/help/promote.md, docs/sprintbias/ai/task-creation.md, docs/sprintbias/ai/provider-capabilities.md, GETSTARTED.md, docs/sprintbias/config, sprint.sh, setup.sh, DOCUMENTATION.md, docs/guides/command-matrix.md, docs/tests/test-command-matrix-smoke.sh, docs/tests/test-grok-provider.sh, docs/tests/test-no-stale-refs.sh, test-check-alignment.sh, CHANGELOG.md

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- All four scripts exist (`docs/sprintbias/scripts/check-alignment.sh`, `create-test.sh`, `deps.sh`, `split.sh`) and their help pages too.
- `_registry` still lists them (lines 27, 36, 48, 58); `sprint.sh` dispatches them (lines 836, 846, 849, 860) through `cmd_newtest`, `cmd_split`, `cmd_deps` and `cmd_align`.
- `MODEL_SPLIT` and `MODEL_DEPS` are still in `docs/sprintbias/config:88,99`, `setup.sh:1902` and `model.sh:31,43-44`.
- `test-command-matrix-smoke.sh:295,324,340,354` and `test-grok-provider.sh:279-280` still cover them; `test-check-alignment.sh` still exists.

### Remaining work
- Delete the four scripts, four help pages, registry rows, `cmd_*` functions and dispatch arms.
- Add a retired-command arm in `sprint.sh` that prints the replacement and exits 1.
- Clean the manual, command matrix, `chat.md`, `model.md`, `newtask.md` and the `model.sh` role list.
- Add the eight files to setup.sh's retired-files list; drop the two keys from config, setup.sh and model.sh.
- Update the smoke, grok-provider and no-stale-refs tests; delete `test-check-alignment.sh`; add a CHANGELOG bullet.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: `align`, `newtest`, `deps` and `split` are gone from every surface; typed, each prints its replacement on one line and exits 1, and setup.sh prunes their files and config keys from old installs.

Tests run: `bash docs/tests/test-command-matrix-smoke.sh` (133/133),
`bash docs/tests/test-grok-provider.sh` (70/70),
`bash docs/tests/test-no-stale-refs.sh` (24/24),
`./sprint.sh validate --commands` and `--docs` (clean), and a fresh
`./setup.sh` into a temp folder, run twice (all eight files pruned; the second
run also strips `MODEL_SPLIT`/`MODEL_DEPS`).

### Decided
- Consequence: `align`, `newtest`, `deps` and `split` are no longer commands, was four commands, because no script, test plan or recent work uses them and each costs context in every help listing.
- Decided: the retired lines go to stderr as `<cmd> is retired: use ./sprint.sh <successor>`, because it is an error exit and the full command is copy-pasteable.
- Decided: setup.sh also strips `MODEL_SPLIT=` and `MODEL_DEPS=` from an upgrading config (the existing dead-key block), because that is how earlier retired keys were handled; until then a set key is simply never read (Test 16 in `test-grok-provider.sh` proves `model show` stays clean).
- Decided: the four retired names join command-matrix.md's Retired names table, and `checkfeatures`/`audit-deps` rows now point at their final successors, because the table keeps each behavior's home findable.
- Decided: retiring `docs/tests/.TEMPLATE-test.md` (orphaned by `newtest`) is out of scope, because it touches `ship.sh`'s manifest, `src/` and a policy doc; filed as #693.

### Edges found
- re-runs: a fresh install from the unshipped `src/` still copies the four scripts and pages; the retired-files list prunes them in the same run, so installs are clean before and after `./ship.sh`.
- error paths: under `set -e`, capturing a retired command's exit 1 needs `|| _rc=$?`, or the smoke test aborts at the first retired command.

### Doc follow-ups
- `docs/guides/running-tests.md` — the tiers table row "Product test loops a user writes with newtest" and the `.TEMPLATE-test.md` sentence name a retired command; drop them with #693.

### Files changed
- sprint.sh
- setup.sh
- DOCUMENTATION.md
- GETSTARTED.md
- docs/sprintbias/help/_registry
- docs/sprintbias/help/align.md
- docs/sprintbias/help/newtest.md
- docs/sprintbias/help/deps.md
- docs/sprintbias/help/split.md
- docs/sprintbias/help/chat.md
- docs/sprintbias/help/model.md
- docs/sprintbias/help/newtask.md
- docs/sprintbias/help/promote.md
- docs/sprintbias/ai/task-creation.md
- docs/sprintbias/ai/provider-capabilities.md
- docs/sprintbias/scripts/check-alignment.sh
- docs/sprintbias/scripts/create-test.sh
- docs/sprintbias/scripts/deps.sh
- docs/sprintbias/scripts/split.sh
- docs/sprintbias/scripts/model.sh
- docs/sprintbias/config
- docs/guides/command-matrix.md
- docs/tests/test-command-matrix-smoke.sh
- docs/tests/test-grok-provider.sh
- docs/tests/test-no-stale-refs.sh
- test-check-alignment.sh
- CHANGELOG.md

**Proof**: 2026-11-28 · bash docs/tests/test-command-matrix-smoke.sh && bash docs/tests/test-grok-provider.sh && bash docs/tests/test-no-stale-refs.sh · pass

## Rework (round 1)

**Why:** `promote` ran this task's Tests on 2026-11-28 and they failed, so the
work has not landed. Fix the code, or, when later work changed what it
should do, update the test to match that later decision.

**Improve:**
- [x] **Tests pass: test-no-stale-refs.sh** — `bash docs/tests/test-no-stale-refs.sh` exits 0 (FAIL (exit 1)).
      Hint:   FAIL: no 'setup.sh .' sync claims; Results: 23 passed, 1 failed
- Decided: fixed outside this task — #703's breaker had named tests `source setup.sh .`, which the stale-claim check flags; the test names in docs/tests/test-setup-guard.sh now say "sourced with a dot argument".

**Breaker**: 9 cases tried · polish




**Polished**: 2026-12-10 · 6 fixed · 0 filed
