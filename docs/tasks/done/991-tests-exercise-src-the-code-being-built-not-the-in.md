# Task 991: Tests exercise src/, the code being built, not the installed copy in docs/

**Feature**: none
**Created**: 2026-12-15
**Plan**: 78
**From plan**: none
**Depends on**: 990
**Held**: fix #1011
**Dependents**: 992, 993
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-tests-use-src.sh, bash docs/tests/test-work-landing.sh, bash docs/tests/test-release-tag.sh, bash docs/tests/test-commands.sh, bash docs/tests/test-run-all-summary.sh
**Refined**: 0
**Reworked**: 0

## Problem

SprintBias builds itself, and today the copy it runs is the copy it edits: `./sprint.sh` runs `docs/sprintbias/`, the workers edit `docs/sprintbias/`, and `release.sh` mirrors `docs/` into `src/`. A run reloads those files from disk all along (each look-again round's `work.sh`, every proof's `proof.sh` and `lib.sh`, plan start, the breaker, the CLI wrappers), so in plan 76 the run that built #968 proved #964 and #976 with the `lib.sh` and `work.sh` #968 was editing. The person's decision (2026-12-15): this repo runs SprintBias exactly as an installed project does, `docs/` and `docs/sprintbias/` being the installed copy; all editing happens in `src/`; `./release.sh`, run when the work is done, is the one thing that changes the installed copy.

The tests copy or run `docs/sprintbias/` (123 of 145 scripts, 1,458 references, among them every work board `lib-work-stub.sh` builds with `cp -R "$ROOT/docs/sprintbias/."`, and 32 scripts that run the repo's own `./sprint.sh`). Under the new model that is the installed copy, so a test would check the old code, not the change.

## Done when (automated)

- [x] Goal, the tests exercise `src/`: the shared test setup defines one framework path, `src/docs/sprintbias/` (with `src/sprint.sh` and the `src/` templates), and every test that builds a board or a sandbox copies or installs from it; no test copies, sources or runs `$ROOT/docs/sprintbias/` or the repo's root `sprint.sh`, except a test of the installed copy itself. `bash docs/tests/test-tests-use-src.sh`
- [x] A guard script `docs/tests/test-tests-use-src.sh` fails on any test line that loads the installed copy outside that exception, naming the file and line, and proves it on a probe file; a `src/` missing `src/docs/sprintbias/` or `src/sprint.sh` makes the shared setup stop with one line naming the missing path, never fall back to the installed copy. `bash docs/tests/test-tests-use-src.sh`
- [x] The suite's pass stamp follows `src/`: `sb_release_fingerprint` hashes all of `src/` (less `tmp/` and bytecode), `docs/tests/` and `setup.sh` in place of `docs/sprintbias/` and the root shipped files, so an edit under `src/` invalidates `docs/tmp/run-all.pass` and an edit only to the installed copy leaves it as it was; `sb_release_src` copies `setup.sh` and `src/` as they stand, with no overlay from `docs/`. `bash docs/tests/test-run-all-summary.sh`
- [x] A work board built from `src/`, a release built from `src/` and the command catalog each pass: `bash docs/tests/test-work-landing.sh`, `bash docs/tests/test-release-tag.sh`, `bash docs/tests/test-commands.sh`; `./sprint.sh ship plan:78` runs the full suite against `src/` once, at close.

## Signoff (human)

None — the scripts prove it.

## Notes

- Decided: one framework path in the shared setup, because 1,458 scattered paths drift and one name is easy to guard.
- Decided: three targeted scripts stand for the three ways a test loads the framework (a stubbed work board, a release build, the repo's own `./sprint.sh`); the full suite runs once at the plan's close, where it proves every script's new path.
- Decided: `src/` equals `docs/` when this plan starts (the person releases first), so a test that fails against `src/` names a real gap, never a stale copy.
- Decided: change by shell where the edit is mechanical (a path prefix), and by hand only where a test reads the repo's own board.
- Decided: the guard covers every shipped surface a test can load from the repo root: `docs/sprintbias/`, the root `sprint.sh`, `DOCUMENTATION.md`, `GETSTARTED.md` and `docs/*/.TEMPLATE-*`, reached through a repo-root variable (`ROOT`, `REPO`, `PROJECT_ROOT`, a `dirname`-derived path) or after `cd` to the repo root; a path relative to a sandbox the test built stays allowed, because those are all the installed copy and a sandbox path is the test's own copy.
- Decided: a test of the installed copy itself carries one marker line, `# sb:tests-installed-copy <why>`, and the guard skips that file, because a named, greppable exception stays visible and needs no list kept in step elsewhere.
- Decided: `run-all.sh` and the `lib-*.sh` helpers follow the same rule (they source `src/docs/sprintbias/lib.sh`), because the runner loading the installed copy would mix two versions in one run.
- Decided: no CHANGELOG line, because the change is to the maintainer test suite only and ships nothing.
- Source: the person's decision, 2026-12-15.

## References

docs/tests/lib-work-stub.sh (`ROOT`, the board copy), docs/tests/lib-checks.sh (`REPO`)
docs/tests/lib-release-src.sh (`sb_release_src`: builds the next release from `docs/`; it builds from `src/` now)
docs/tests/run-all.sh
docs/guides/running-tests.md
docs/sprintbias/guides/test.md (## Proving work)

## Grounding

**Touching:** docs/tests/*.sh (the framework path in every script, among them lib-work-stub.sh, lib-checks.sh, lib-release-src.sh, lib-run-all.sh, run-all.sh), docs/tests/fixtures/dep-glitch-matrix/check-inventory.sh, docs/tests/lib-src.sh (new), docs/tests/test-tests-use-src.sh (new), docs/guides/running-tests.md, new tasks via ./sprint.sh newtask
**Uses:** src/docs/sprintbias/ (the framework under test), src/sprint.sh, setup.sh, release.sh

**Sources:** `docs/guides/running-tests.md` (the test ladder and unit-script contract), `CONTRIBUTING.md` (repo map, change steps)
**Standards:** `docs/sprintbias/guides/test.md` → ## Proving work (targeted Tests while built, full suite at plan close); `docs/sprintbias/guides/doc-style.md` for the running-tests.md edit.
**Terms:**
- None.
**Conflicts:**
- `CONTRIBUTING.md` and `docs/guides/running-tests.md` still say `docs/` is where the tests run against → this task updates `running-tests.md` (a descriptive source it touches); CONTRIBUTING.md and the other dev docs are #992's, which depends on this task.
- `sb_release_fingerprint` and `sb_release_src` read `docs/sprintbias/` while #990 also touches `lib-release-src.sh` → #990 lands first (this task depends on it) and keeps the suite gate's path; this task points both at `src/`, as #990's Notes assign.
- `docs/project.md` names `docs/sprintbias/help/_registry` as the command catalog → it stays the installed copy's path; #992 or a `./sprint.sh profile` refresh moves the map to `src/`, filed there, not here.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `docs/tests/test-tests-use-src.sh` does not exist.
- `lib-work-stub.sh:283-299` sets `WORK` to `$ROOT/docs/sprintbias/scripts/work.sh` and copies `$ROOT/docs/sprintbias/.` and `$ROOT/sprint.sh` into every board.
- `lib-checks.sh:12-16` sources `$REPO/docs/sprintbias/lib.sh`; `run-all.sh:198` and `lib-run-all.sh:37` load the installed copy too.
- `lib-release-src.sh` overlays `docs/sprintbias` and the root shipped files onto `src/`; `sb_release_fingerprint` hashes `docs/sprintbias` and root files, not `src/`.
- 123 of 145 test scripts name `docs/sprintbias` (about 1,300 lines); 31 run the root `sprint.sh` through a repo-root variable.
- `src/docs/sprintbias/` equals `docs/sprintbias/` today (only `__pycache__` differs), so the switch starts from a matching copy.

### Remaining work
- One framework path (`src/docs/sprintbias/`, `src/sprint.sh`, `src/` templates) in the shared setup, stopping with one line when a piece is missing.
- Rewrite every test script's repo-root framework paths to `src/`; mark any test of the installed copy with `# sb:tests-installed-copy`.
- Point `sb_release_src` and `sb_release_fingerprint` at `src/`; update test-run-all-summary.sh's "framework edit changes the fingerprint" case to edit under `src/`.
- Write `docs/tests/test-tests-use-src.sh` with a probe file for the guard and the missing-path stop.
- Update `docs/guides/running-tests.md` to say the suite tests `src/`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Every test script now copies, sources and runs the framework from `src/` through one shared path (`SB_SRC` in the new `docs/tests/lib-src.sh`), a guard script keeps it that way, and the suite's pass stamp and release build follow `src/`.

### Decided
- Decided: the one framework path is `SB_SRC`, this repo's `src/`, set (and exported) by `docs/tests/lib-src.sh`; scripts name `$SB_SRC/docs/sprintbias`, `$SB_SRC/sprint.sh` and `$SB_SRC/docs/<x>/.TEMPLATE-*`, because `src/` already has the installed layout, so one prefix swap covers every shipped file.
- Decided: `lib-src.sh` checks `src/docs/sprintbias/` and `src/sprint.sh` and exits with one stderr line naming the missing path, and takes no override variable, because a leaked override could point the suite back at the installed copy.
- Decided: a subshell that `cd`s to the repo root and sources the framework keeps the repo as its working folder and sources `src/docs/sprintbias/...`, because those calls read the repo's own map and board (dead pointers, gate text), and running from `src/` would change what they read.
- Decided: scripts that ran the root `sprint.sh` on the repo itself (`test-python3-needs.sh`, `smoke-grok-spine.sh`) now run on a temp copy of `src/`, because running `src/sprint.sh` in place treats `src/` as the project and writes run files into the release tree.
- Decided: the guard skips its own file and `lib-src.sh` by name, and treats a quoted phrase with a space and no expansion as prose (a label or expected line), because those name shipped files as text, not as paths a test loads.
- Decided: the guard also fails on a test line that writes into `$SB_SRC` (a redirect, `mkdir`, `rm`, `touch`, `mv`, `sed -i`, or a `cp` into it), because the mechanical rewrite turned one sandbox write in `test-setup-guard.sh` into a write into `src/`, and the path check alone missed it.
- Decided: `test-release.sh` (#990's) carries `# sb:tests-installed-copy`, because its checkout snapshot proves a release run in a copy leaves this checkout's installed copy as it was; its one other installed-copy read (the `sb_release_install` callers grep) now reads `src/`.
- Decided: `test-release-tag.sh`'s fixture installs its own `src/` as its installed copy, as `test-release.sh` does, because a fixture whose installed copy came from the repo's `docs/` would make the release switch mirror the old copy over `src/`.
- Decided: `lib-run-all.sh` sandbox suites carry `lib-src.sh` and a `src/` with the framework, because the copied `run-all.sh` now sources it.
- Decided: no CHANGELOG line, because the change is to the maintainer test suite only and ships nothing (restated from ## Notes).
- Decided: the pre-existing `smoke-grok-spine.sh` failure ("GROK_AGENT=1 → emit" reads `exec`, also on the last committed copy) is out of scope, because it predates this task and is about mode detection; filed as #1001.

### Assumptions
- None.

### Files changed
- docs/tests/lib-src.sh
- docs/tests/test-tests-use-src.sh
- docs/tests/lib-release-src.sh
- docs/tests/lib-run-all.sh
- docs/tests/run-all.sh
- docs/tests/test-run-all-summary.sh
- docs/tests/test-release-tag.sh
- docs/tests/test-release.sh
- docs/tests/test-no-stale-refs.sh
- docs/tests/test-python3-needs.sh
- docs/tests/smoke-grok-spine.sh
- docs/tests/fixtures/dep-glitch-matrix/check-inventory.sh
- docs/tests/*.sh: the other 85 scripts and libs whose framework path moved to `$SB_SRC` (mechanical: the `lib-src.sh` source line and the path prefix; by hand in test-crew.sh, test-crew-up.sh, test-promote.sh, test-promote-hold.sh, test-plan-board*.sh, test-policy.sh, test-finish-rule.sh, test-setup-guard.sh)
- docs/guides/running-tests.md

### Edges found
- Neighbors: some scripts reuse a repo-root name for a sandbox (`REPO="$TMP/sprintbias-copy"` in test-setup-guard.sh), so a blind `$REPO/docs/sprintbias` → `$SB_SRC` swap wrote a fixture file into `src/`; reverted, and the guard now drops such a name for that file and fails on any write into `$SB_SRC`.
- Neighbors: framework variables used to reach dev files by `/../` (`$SPRINTBIAS_SRC/../tests/fixtures`, `../guides/command-matrix.md`, `../guides/field-trial.md`) point into `src/` after the move; they now name the repo paths.
- Neighbors: output filters anchored on a shipped path (`^DOCUMENTATION\.md:` in test-no-stale-refs.sh, the Consequence-rule home in test-policy.sh) needed the `src/` prefix.
- Round trips: `docs/sprintbias.conf` matched a `docs/sprintbias\b` pattern; the guard reads `docs/sprintbias` only as a whole path segment.
- Round trips (breaker): the guard missed common shell forms of loading the installed copy: `"$ROOT"/sprint.sh` and `"${ROOT}"/docs/sprintbias/…` (quote before the slash), `"$HERE/../../docs/sprintbias"`, `"$(git rev-parse --show-toplevel)/docs/sprintbias/…"`, `pushd "$ROOT"`, `cd "$ROOT/"`, `cd -- "$ROOT"` and a root named by `${HERE%/docs/tests}`; fixed in test-tests-use-src.sh and locked in as probe lines 17–25.
- Again and after (breaker): with no `docs/sprintbias.installed` yet, `release.sh` gates the suite on `src/` and then mirrors `docs/` into `src/`; the stamp now ignores the installed copy, so an edit made there ships untested (filed under ### Outside failures).

### Tests
- `bash docs/tests/test-tests-use-src.sh` (new, 20 checks, ~2 s): guards that no test copies, sources, runs or writes the installed copy or `src/` the wrong way (probe files for each load form, the sandbox and label forms it leaves alone, the marker, a sandbox reuse of `REPO`, writes into `src/`), that every `$SB_SRC` user sources `lib-src.sh`, and that `lib-src.sh` stops in one line on a `src/` missing `docs/sprintbias/` or `sprint.sh`.
- `bash docs/tests/test-run-all-summary.sh` 49/0: new cases guard that an installed-copy edit keeps the stamp, a `src/` edit (lib.sh, sprint.sh) changes it, and `sb_release_src` copies `src/` with no overlay.
- `bash docs/tests/test-work-landing.sh` 160/0, `test-release-tag.sh` 66/0, `test-commands.sh` green.
- Neighbors of hand edits, all green: test-no-stale-refs 41, test-policy 367, test-python3-needs 9, test-finish-rule 146, test-next-action 34, test-task-rules 65, test-edge-cases 66, test-done-when 28, test-create 134, test-ai-stub 52, test-crew 349, test-crew-up 116, test-cleanup-tmp 65, test-profile 362, test-work-plan-close 180, test-run-all 20, test-cli-hooks 72, test-files-only 67, test-setup-guard 72, test-setup-detection 238, test-sync 79, test-upgrade-layout 42, test-shell 103, test-chat 165, test-promote 117, test-promote-hold 29, test-plan-board 132, test-plan-board-golden 2, test-plan-board-index 63, test-doc-followups 62, test-positive-language 32, test-work-landing-silence 12, test-docs green. `smoke-grok-spine.sh` 24/1 (the pre-existing failure, #1001).
- After the runs, `src/` holds no new file and equals the installed copy byte for byte.
- The full suite was not run here (the run was declined); it runs once at `ship plan:78`, as ## Notes plan.

### Outside failures
- `bash docs/tests/test-release.sh` — expected: on the switch release (no `docs/sprintbias.installed`), the suite gate proves the code the release ships, so an edit made only in the installed copy reruns the suite on it (or the switch mirror runs before the gate); actual: the gate tests `src/` with a green stamp that ignores `docs/`, then the switch mirror copies the untested `docs/sprintbias/` edit into `src/` and installs it (`release.sh:648` gate runs before `release.sh:671` mirror). → #1002
```bash
# in a copy of the repo with no docs/sprintbias.installed (git init, no commit)
bash -c '. docs/tests/lib-release-src.sh; sb_release_fingerprint > docs/tmp/run-all.pass'
echo "# edit only in installed copy" >> docs/sprintbias/lib.sh
./release.sh --dry-run | grep -E "Switch|lib.sh|Suite gate"
# ▸ Switch: no docs/sprintbias.installed yet, so this release first mirrors docs/ into src/ once:
#   ~ docs/sprintbias/lib.sh (edited)
# ▸ Suite gate: green — docs/tmp/run-all.pass matches these files; the suite would not rerun
```

### Rules checked
- Fewest, fastest checks per Done when — pass (docs/tests/test-tests-use-src.sh:1, ~2 s)
- Each check fails when the behavior breaks — fail, fixed (docs/tests/test-tests-use-src.sh:82: the guard passed on quoted, inline and pushd root forms; probe lines 17–25 now fail it)
- Each test case names its failure in one line — pass (docs/tests/test-tests-use-src.sh:173)
- Each test sets up what it needs — pass (docs/tests/test-tests-use-src.sh:14)
- Full suite at plan close and before a release — fail → filed under ### Outside failures (release.sh:648, the switch release gates `src/` but ships `docs/`)
- A failure outside the task's files goes to its area's script — pass (### Outside failures names docs/tests/test-release.sh)

**Breaker**: 14 cases tried · 1 fixed · 1 filed · $1.05

**Proof**: 2026-12-15 · bash docs/tests/test-tests-use-src.sh; bash docs/tests/test-work-landing.sh; bash docs/tests/test-release-tag.sh; bash docs/tests/test-commands.sh; bash docs/tests/test-run-all-summary.sh · pass

### Doc follow-ups
- `CONTRIBUTING.md` — ## Making a change step 2 and the suite gate text still say the tests run against `docs/`; they should say the suite tests `src/` through `docs/tests/lib-src.sh` (#992).
- `docs/project.md` — **Tests:** and **Code** describe `docs/sprintbias/` as the live framework under test; refresh with `./sprint.sh profile` once #992 moves the dev docs (#992).
- 2026-12-15 · re-check: prerequisite #990 was sent back (fix #1002); re-run this task's tests once #1002 lands

## Test log
- `bash docs/tests/test-policy.sh`: "Consequence rule: one home (lib.sh) (expected 'docs/sprintbias/lib.sh ', got 'src/docs/sprintbias/lib.sh ')" — the expectation now names `src/`.
- `bash docs/tests/test-no-stale-refs.sh`: "\"the sprint\" only in the manual's word list" — the manual's allow filter now anchors on `src/DOCUMENTATION.md`.
- `bash docs/tests/test-crew-up.sh`: "command matrix crew row names the start hold" — the matrix path went through `src/`; it now reads `docs/guides/command-matrix.md`.
- `git status src/` after test-setup-guard.sh: untracked `src/docs/sprintbias/scripts/lib.sh` — the sandbox write fixed above; file removed.
- 2026-12-16 · re-check: prerequisite #990 was sent back (fix #1008); re-run this task's tests once #1008 lands
- 2026-12-16 · re-check: prerequisite #990 was sent back (fix #1009); re-run this task's tests once #1009 lands
- 2026-12-16 · re-check: prerequisite #990 was sent back (fix #1010); re-run this task's tests once #1010 lands
- 2026-12-16 · sent back: fix pass: `bash docs/tests/test-tests-use-src.sh` exited 1, and again on its rerun alone → fix #1011
