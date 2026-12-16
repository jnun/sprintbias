# Task 990: release.sh installs src/ into this repo the way setup.sh installs any project

**Feature**: none
**Created**: 2026-12-15
**Plan**: 78
**From plan**: none
**Depends on**: none
**Held**: fix #1002, fix #1008, fix #1009, fix #1010
**Dependents**: 991, 992, 993
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-release.sh, bash docs/tests/test-setup-guard.sh, bash docs/tests/test-release-tag.sh, bash docs/tests/test-upgrade-layout.sh, bash docs/tests/test-files-only.sh, bash docs/tests/test-shell.sh, bash docs/tests/test-run-all-summary.sh
**Refined**: 0
**Reworked**: 0

## Problem

SprintBias builds itself, and today the copy it runs is the copy it edits: `./sprint.sh` runs `docs/sprintbias/`, the workers edit `docs/sprintbias/`, and `release.sh` mirrors `docs/` into `src/`. A run reloads those files from disk all along (each look-again round's `work.sh`, every proof's `proof.sh` and `lib.sh`, plan start, the breaker, the CLI wrappers), so in plan 76 the run that built #968 proved #964 and #976 with the `lib.sh` and `work.sh` #968 was editing. The person's decision (2026-12-15): this repo runs SprintBias exactly as an installed project does, `docs/` and `docs/sprintbias/` being the installed copy; all editing happens in `src/`; `./release.sh`, run when the work is done, is the one thing that changes the installed copy.

This task turns `release.sh` around: from mirroring `docs/` into `src/` to installing `src/` into this repo.

## Done when (automated)

- [x] Goal, `./release.sh` is the one thing that changes what runs: `./release.sh` takes `src/` as the source: its suite gate runs the tests against `src/` (after #991), it bumps `src/VERSION` and rolls `CHANGELOG.md`, then installs `src/` into this repo the way `setup.sh` installs a project: `docs/sprintbias/`, the root `sprint.sh`, `DOCUMENTATION.md`, `GETSTARTED.md` and the `.TEMPLATE-*` files are replaced from `src/`, and a byte check proves the installed copy equals `src/`. `bash docs/tests/test-release.sh`
- [x] The install leaves this repo's own work and dev files exactly as they are: `docs/tasks/`, `docs/plans/`, `docs/bugs/`, `docs/ideas/`, `docs/history/`, `docs/tests/`, `docs/guides/`, `docs/sprintbias.conf`, `.local.conf`, `.state` (its counters keep rising as `setup.sh` keeps them), and the dev `CLAUDE.md`, `AGENTS.md`, `README.md`, `CONTRIBUTING.md`, which get no pointer block. `bash docs/tests/test-release.sh`
- [x] `setup.sh` still refuses to install into the SprintBias source repo when run by hand (`is_sprintbias_source`); only `release.sh` installs here, through one named path. `bash docs/tests/test-setup-guard.sh`
- [x] `./release.sh --dry-run` lists what the install would replace and runs nothing; `./release.sh --no-bump` installs with no version change, for updating the running copy between versions; the install gate (a temp project, `./sprint.sh status` and `--version`) still runs. `bash docs/tests/test-release.sh`
- [x] A release while a `work` or `ship` run holds `docs/tmp/run.lock` stops before it installs, names the live run in one line, and changes nothing, so the SprintBias running a build is never the one being replaced. `bash docs/tests/test-release.sh`
- [x] An install that fails midway (a copy error, a missing `src/` file) ends in one line naming the file and leaves the installed copy whole: either the previous release or, after a re-run of `./release.sh --no-bump`, the new one; a re-run with nothing changed reports nothing to install. `bash docs/tests/test-release.sh`
- [x] The switch happens once: the first release after this task mirrors `docs/` into `src/` the old way when `src/` lacks changes the installed copy has, then installs from `src/` from then on; ## Completed records the version at the switch. `bash docs/tests/test-release.sh`
- [x] After the switch, a release that finds the installed copy changed since the last release (a hand edit in `docs/sprintbias/` or a root shipped file) stops before it installs and names each changed file, so an edit made in the wrong copy is never overwritten. `bash docs/tests/test-release.sh`
- [x] Every release and install a test runs goes into a copy under `docs/tmp/`; this checkout's `docs/sprintbias/`, root `sprint.sh` and `src/` read byte-identical before and after the task's Tests. `bash docs/tests/test-release.sh`

## Signoff (human)

None — the scripts prove it.

## Notes

- Decided: the person chose this model on 2026-12-15: edit `src/`, install with `release.sh`, so the SprintBias that runs a build is never the one being changed.
- Decided: the person runs `./release.sh` once before this plan starts, so `src/` already equals `docs/` and the switch mirror copies nothing; the mirror stays as the fallback for a repo that skipped that step.
- Decided: the existing scripts that run `release.sh` or `sb_release_src` (test-release-tag, test-upgrade-layout, test-files-only, test-shell) join **Tests**, because a change to release.sh breaks them first; plan 76's close showed a behavior change caught only by the full suite costs a fix task and a second test pass.
- Decided: `bash docs/tests/test-run-all-summary.sh` joins **Tests**, because it runs `sb_release_src` and guards the `docs/tmp/run-all.pass` stamp the suite gate trusts, which this task's gate rework touches.
- Decided: the run-lock check reads `docs/tmp/run.lock` the way `sprintbias_run_lock` does (pid alive and a `work`/`ship` run), so a stale lock left by a dead run does not hold a release.
- Decided: #990 keeps today's suite gate command and lands first; #991 then points the suite at `src/`, because #991 lists #990 as its prerequisite and the gate's target path is #991's change.
- Decided: `release.sh` reuses `setup.sh`'s install logic through one named entry rather than a second copier, so this repo installs exactly as a project does.
- #991 points the tests at `src/`, #992 moves the docs and open tasks to `src/` paths, #993 keeps other projects on released code. This plan runs before plan 77, so plan 77 builds in `src/`.
- Source: plan 76's run, 2026-12-15; the person's decision the same day.

## References

release.sh (its mirror, gates and manifest: ROOT_FILES, TEMPLATE_FILES, the suite and install gates)
setup.sh (`is_sprintbias_source`, the install steps, `pointer_block`, `sb_state_write`)
docs/tests/test-setup-guard.sh, docs/tests/test-release-tag.sh (existing release and guard tests)
CONTRIBUTING.md (## How a change reaches users)

## Grounding

**Touching:** release.sh, setup.sh, docs/tests/test-release.sh (new), docs/tests/test-release-tag.sh
**Uses:** docs/sprintbias/lib.sh (`sprintbias_run_lock`, `docs/tmp/run.lock` format), docs/tests/lib-setup-guard.sh, docs/tests/lib-run-all.sh, docs/tests/run-all.sh, docs/tests/test-shell.sh, docs/tests/test-run-all-summary.sh

**Sources:** `CONTRIBUTING.md` (repo map and change steps; ## How a change reaches users), `docs/guides/running-tests.md` (test ladder; suite and install gates), `CLAUDE.md` (## Human-owned actions: `./release.sh` is the person's)
**Standards:** `docs/sprintbias/guides/build.md` → ## Every change (one way to do each thing: one install path, no second copier); `docs/sprintbias/guides/test.md` → ## Edge cases (mid-run failure, re-run, stale state) for the failure and re-run checks; `docs/guides/running-tests.md` → unit-script contract (tests work in copies under `docs/tmp/`)
**Terms:**
- None.
**Conflicts:**
- `CONTRIBUTING.md` ## How a change reaches users says `docs/` is live and `release.sh` mirrors `docs/` into `src/` → this task changes the behavior only; #992 rewrites CONTRIBUTING.md, CLAUDE.md and the guides to the `src/` model.
- `setup.sh`'s comment above `is_sprintbias_source` says the source repo "is never an install target" → the guard stays for a hand run; `release.sh` installs here through one named entry, and the comment names that entry as the one exception.
- `docs/project.md` **Deploy** says `release.sh` mirrors `docs/` → `src/` and commits, tags and pushes; the mirror direction changes here and `release.sh` already runs no git → recorded under ### Doc follow-ups for #947.
- The suite gate runs `docs/tests/run-all.sh` against the installed copy until #991 lands → the gate keeps its command here; #991 points it at `src/`.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `release.sh` still mirrors `docs/` into `src/` (Step 1 diff of `ROOT_FILES`, `TEMPLATE_FILES`, `TREE_MIRRORS` live → dist) and has no run-lock check or install-into-this-repo step.
- `setup.sh` `is_sprintbias_source` refuses this repo with no named entry for `release.sh`.
- `docs/tests/test-release.sh` does not exist.
- `src/docs/sprintbias/` and the root shipped files equal `docs/` today (only an untracked `__pycache__` differs), so the switch mirror has nothing to copy, as Notes expect.

### Remaining work
- Turn `release.sh` around: gate, bump `src/VERSION`, roll `CHANGELOG.md`, install `src/` into this repo through one named `setup.sh` entry, byte-verify.
- Keep this repo's work, settings, counters and dev instruction files untouched (no pointer block).
- Stop on a live `docs/tmp/run.lock`; stop on a hand edit in the installed copy after the switch, naming each file; one-time switch mirror when `src/` lacks installed changes.
- Fail midway in one line with the installed copy whole; a re-run completes or reports nothing to install.
- `--dry-run` lists the install and runs nothing; `--no-bump` installs with no version change; install gate unchanged.
- Add `docs/tests/test-release.sh` covering each case in copies under `docs/tmp/`; keep the existing release and guard tests green; CHANGELOG bullet.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `./release.sh` now gates `src/`, bumps, and installs `src/` into this repo through setup.sh's one named entry (`sb_release_install`), stopping on a live run or a hand edit in the installed copy, with a one-time docs/ → src/ switch for a repo that has no install record yet.

**Version at the switch:** 0.0.176. No release has run since this task, so this checkout has no `docs/sprintbias.installed` yet: the next `./release.sh` (or `./release.sh --no-bump`, which keeps 0.0.176) takes the switch. `src/` equals the installed copy today (only an untracked `__pycache__` differs), so that switch mirror copies nothing and the release installs 0.0.176's `src/` (or 0.0.177's, with a bump) and writes the record.

### Decided
- Decided: `setup.sh` gains `sb_release_install`, the one entry `release.sh` calls (through `source ./setup.sh` in a subshell, which stops at setup.sh's sourced guard), because it installs `src/` the way setup.sh does without a second copier; a hand-run `./setup.sh` still refuses the source repo, and the entry installs only into the repo it lives in.
- Decided: the walk and the release install share one skip rule, `sb_src_skip` (src/'s metadata, the AI pointers, `.github/`, bytecode), which replaces the walk's `SKIP_FILES` list, so both installs read one list of what ships.
- Decided: the install stages every file under `docs/tmp/release-install/`, byte-checks the stage, checks each destination folder is writable, then swaps `docs/sprintbias/` in by one folder rename and each root or template file by its own rename, because a failure before the swap then leaves the previous install whole and a running script keeps its old inode.
- Decided: the install keeps each file's mode from `src/` (`cp -p`), not setup.sh's 755-for-scripts rule, because git tracks the installed copy's modes here.
- Decided: `.gitkeep` placeholders are not installed, because the repo's own folders (`docs/guides/`, `docs/data/`, …) are the repo's and already exist.
- Consequence: a new tracked file `docs/sprintbias.installed` records what the last release installed (one `cksum size path` line per file), was none, because a release needs to know which installed files changed since it, and a record under `docs/tmp/` would be lost on a fresh clone and would make the next release re-run the switch and overwrite `src/` edits.
- Decided: a file counts as a hand edit when it differs from the record and from `src/`, because one equal to `src/` loses nothing to the install, and the same rule lets a `--no-bump` re-run finish an install that stopped after the swap.
- Decided: the install sets `VERSION=` in `docs/sprintbias.state` to the installed version and leaves the counters as they are (`sb_state_write` with zero seeds, so a counter only rises), because `./sprint.sh --version` reads it and setup.sh keeps a project's state that way; a repo with no state file gets none.
- Decided: a file the last record listed outside `docs/sprintbias/` that `src/` no longer ships is removed by the install and listed by `--dry-run`, so a retired template leaves the installed copy too.
- Decided: the run-lock check reads `docs/tmp/run.lock` through the installed `lib.sh`'s `sprintbias_run_holder` (pid alive, a work/ship/pipeline command), runs before anything prints, and prints one line; a dry run notes the live run and goes on, because a dry run changes nothing.
- Decided: a missing manifest file in `src/` (`ROOT_FILES`, `TEMPLATE_FILES`, `src/docs/sprintbias/lib.sh`) stops the release before the gates with one line naming it, because nothing should change when `src/` is incomplete.
- Decided: with nothing to replace, the release still runs its gates and then prints "Nothing to install", because the install gate is part of every release and `test-release-tag.sh` relies on `--no-bump` running it.
- Decided: the suite gate keeps today's command (`bash docs/tests/run-all.sh` on the installed copy and the `docs/tmp/run-all.pass` fingerprint), as ## Notes decided; #991 points it at `src/`.
- Decided: no CHANGELOG.md bullet, because `release.sh` never ships and setup.sh's install into projects is unchanged.
- Decided: `test-release.sh` builds its fixture from this checkout's `src/` (not `sb_release_src`, which still builds from `docs/` until #991), under `docs/tmp/`, with `TMPDIR` left outside the repo so the install gate's temp project is not inside a source repo.

### Assumptions
- None.

### For #991, #992, #993
- Until the first release takes the switch, the switch mirror copies `docs/` over `src/` for every file that differs: an edit made in `src/` before then is overwritten. Recommended: the person runs `./release.sh --no-bump` once now that #990 has landed, which takes the switch at 0.0.176 and writes `docs/sprintbias.installed`; from then on an edit in `docs/sprintbias/` or a root shipped file stops the release and is named.
- The suite stamp's fingerprint (`sb_release_fingerprint`) covers `docs/sprintbias/` and the root files, not `src/docs/sprintbias/`: once edits move to `src/`, an old green stamp stays green after a `src/` edit. #991 moves the gate and the fingerprint to `src/`.

### Doc follow-ups
- `CONTRIBUTING.md` — ## How a change reaches users, ## Making a change step 5 and the repo map still describe `docs/` → `src/` mirroring and "the suite gate, before the mirror"; they need the install direction, `docs/sprintbias.installed` in the repo map (does not ship), and the hand-edit stop (#992).
- `docs/guides/running-tests.md` — ## Fresh Install says the suite gate runs "before the mirror" and a red suite "leaves `src/` unchanged"; it should say before any change, and name the install into this repo after the bump (#992).
- `CLAUDE.md` — "Development rules stay in development files" and the edit-under-`docs/` wording follow the old direction (#992).
- `docs/project.md` — **Build:** says `./release.sh` fills `src/`, and **Deploy:** says it mirrors `docs/` → `src/` and commits, tags and pushes; it now installs `src/` here and runs no git; refresh with `./sprint.sh profile` (#947).

### Edges found
- Again and after: a `--no-bump` re-run with nothing changed reports nothing to install and still runs both gates.
- Again and after: an install that stops after the folder swap leaves files equal to `src/`, which the hand-edit check must not flag; the rule "differs from the record and from `src/`" covers it.
- Again and after: a stale `docs/tmp/run.lock` from a dead run does not hold a release.
- Neighbors: `test-release-tag.sh` edited the installed `sprint.sh` to break the install gate; after the switch that edit is a hand edit, so the test now edits `src/sprint.sh`.
- Neighbors: a fixture without `docs/data/`, `docs/designs/`, `docs/examples/` trips the orphan-folder gate (`src/docs/<name>` with no `docs/<name>`).
- Platform: running as root, a read-only folder does not stop a write, so the midway-failure case skips there.
- Again and after: a template `src/` retires (dropped from `src/` and the manifest) stopped the release as a hand edit, because `installed_changes` summed only files `src/` still ships; fixed in `release.sh` `installed_changes` (a recorded file is summed too, so an unchanged one is no edit).
- Again and after: with that the only change, `sb_release_install` counted nothing, said "Nothing to install" and left the retired file in place and out of the new record; fixed in `setup.sh` (the retired files count toward the install and are removed).
- Again and after: a work run started while the suite gate ran (minutes without a stamp) had its framework replaced, since the lock was read only before the gates; fixed: `release.sh` reads the lock again before the bump and stops in one line.

### Tests
- `bash docs/tests/test-release.sh` (new, 69 checks, ~30 s: about 3 s per release for the install gate): guards each Done when line — the one named path, the switch, the install set and modes, the repo's own files and counters, `--dry-run`, `--no-bump`, nothing to install, the hand-edit stop, the live-run stop, the missing `src/` file, the midway failure and its re-run, and this checkout unchanged.
- `bash docs/tests/test-release-tag.sh` 66/0, `test-setup-guard.sh` 72/0, `test-upgrade-layout.sh` 42/0, `test-files-only.sh` 67/0, `test-shell.sh` 103/0, `test-run-all-summary.sh` 46/0.
- Tier 0 and neighbors of the setup.sh walk change: `./sprint.sh validate`, `test-commands.sh` 238/0, `test-no-stale-refs.sh` 41/0, `test-setup-guard-github.sh` 50/0, `test-setup-guard-update.sh` 25/0, `test-setup-detection.sh` green.

### Rules checked
- Build the smallest change that meets Done when — pass (`release.sh:789`, one install step through `sb_release_install`)
- One way to do each thing (one install path, no second copier) — pass (`setup.sh:249`, `release.sh:790`)
- Record each call as a Decided: line — pass (## Completed ### Decided)
- Keep each source of truth in step, or record a Doc follow-up — pass (### Doc follow-ups names CONTRIBUTING.md, running-tests.md, CLAUDE.md, project.md)
- Leave changes you did not make as they are — pass (`docs/tests/test-release.sh` section 3: the repo's own files byte-for-byte unchanged)
- Each check fails when the behavior breaks — pass (the three breaker cases in `docs/tests/test-release.sh` fail against the unfixed code, 8 failures)
- Tests work in copies under `docs/tmp/`, without network or clock — pass (`docs/tests/test-release.sh` section 8)
- Edge cases: again and after (re-run, half-finished run, hand edit) — fail, fixed (`release.sh:449`, `setup.sh:265`, `release.sh:765`)

**Breaker**: 14 cases tried · 3 fixed · 0 filed · $1.44

### Files changed
- release.sh
- setup.sh
- docs/tests/test-release.sh
- docs/tests/test-release-tag.sh

**Proof**: 2026-12-15 · bash docs/tests/test-release.sh; bash docs/tests/test-setup-guard.sh; bash docs/tests/test-release-tag.sh; bash docs/tests/test-upgrade-layout.sh; bash docs/tests/test-files-only.sh; bash docs/tests/test-shell.sh; bash docs/tests/test-run-all-summary.sh · pass

## Test log

- `bash docs/tests/test-release.sh` — "the switch release exits 0" and 32 more: the distribution gate stopped on orphan folders `src/docs/data`, `src/docs/designs`, `src/docs/examples`; the fixture lacked those `docs/` folders. Fixed in the fixture.
- `bash docs/tests/test-release-tag.sh` — "--no-bump publishes nothing" (the dry run now says "installs only"), "the install output is printed" and "the failing step is named" (an edit to the installed `sprint.sh` now stops the release as a hand edit). Fixed the wording check and moved the edit to `src/sprint.sh`.
- 2026-12-15 · sent back: fix pass: `bash docs/tests/test-release.sh` failed: expected on the switch release (no `docs/sprintbias.installed`), the suite gate proves the code the release ships, so an edit made only in the installed copy reruns the suite on it (or the switch mirror runs before the gate), got the gate tests `src/` with a green stamp that ignores `docs/`, then the switch mirror copies the untested `docs/sprintbias/` edit into `src/` and installs it (`release.sh:648` gate runs before `release.sh:671` mirror). → fix #1002
- 2026-12-16 · sent back: fix pass: `bash docs/tests/test-release-tag.sh` failed: expected `./release.sh publish` refuses to tag main's tip when that commit's src/ does not match its `src/.release-manifest` (main moved past the release commit with src/ edits), naming the step, got it creates tag and Release `v<VERSION>` on that commit, so the curl one-liner installs a tag setup.sh refuses as unreleased and its "rerun the one-liner as is" advice repeats the same refusal. → fix #1008
- 2026-12-16 · sent back: fix pass: `bash docs/tests/test-files-only.sh` exited 1, and again on its rerun alone → fix #1009
- 2026-12-16 · sent back: fix pass: `bash docs/tests/test-run-all-summary.sh` exited 1, and again on its rerun alone → fix #1010
