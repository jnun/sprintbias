# Task 536: The framework folder holds only framework: project settings, counters and run logs move out of docs/sprintbias

**Feature**: none
**Created**: 2026-11-11
**Docs**: DOCUMENTATION.md
**Plan**: none
**From plan**: none
**Depends on**: 535
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-setup-detection.sh
**Refined**: 2
**Reworked**: 0

## Problem

Beyond the project map (#535), three project files still live inside the
framework folder `docs/sprintbias/`: `config` (the project's settings),
`config.local` (personal overrides) and `DOC_STATE.md` (the project's ID
counters and installed version), plus the ID-allocation lock folders created
beside it. `setup.sh` and `ship.sh` each carry special cases to protect or
skip them. Rule: nothing for a project lives inside the framework folders,
ever.

## Done when (automated)

- [x] A project's own files live beside the framework folder:
      `docs/sprintbias.conf` (team settings, committed, only what differs from
      `docs/sprintbias/default.conf`), `docs/sprintbias.local.conf` (personal,
      gitignored) and `docs/sprintbias.state` (`KEY=value`: `VERSION`,
      `TASK_ID`, `BUG_ID`, `PLAN_ID`). Lock folders live in `docs/tmp/`.
      `docs/sprintbias/` after an install or update equals the release's
      `src/docs/sprintbias/`. `bash docs/tests/test-upgrade-layout.sh`
- [x] Updating a project installed by the previous release (with a team pin,
      an explicit `KEY=`, a custom key, a personal pin, tasks, a bug and a
      hand-made task file) leaves every `config show` value the same, carries
      the counters (raised to the highest id on disk), removes the old files,
      gitignores the personal file, and the next `newtask` id skips the
      hand-made one. `bash docs/tests/test-upgrade-layout.sh`
- [x] A second update changes no file. `bash docs/tests/test-upgrade-layout.sh`
- [x] The update fails loudly: each step checks its result, the settings move
      is verified key by key before the old file goes, and a conflict (old
      and new file both present) stops with `✗ Update stopped: …`, exit 1, and
      both files untouched. `bash docs/tests/test-upgrade-layout.sh`
- [x] A fresh install writes the new layout. `bash docs/tests/test-upgrade-layout.sh`
- [x] A missing state file or counter heals: `newtask` rebuilds it from the
      files on disk, writes it back and warns once. A personal file left at
      the old path (a teammate who pulled the update) moves on the first
      `./sprint.sh` command. `bash docs/tests/test-upgrade-layout.sh`
- [x] Config reads env → `sprintbias.local.conf` → `sprintbias.conf` →
      `default.conf`; `config show` names each source; `config set` writes
      to `sprintbias.local.conf`. `bash docs/tests/test-config.sh`
- [x] The full suite passes. `bash docs/tests/run-all.sh`

## Signoff (human)

- [ ] Update a real project from the previous release and confirm its
      settings, ID counters and next task id carry over.

## Notes

- Consequence: a project's settings and ID counters live as plain,
  tool-named files beside the framework folder: `docs/sprintbias.conf`,
  `docs/sprintbias.local.conf` and `docs/sprintbias.state`, was
  `docs/sprintbias/config`, `docs/sprintbias/config.local` and
  `docs/sprintbias/DOC_STATE.md`, because nothing for a project lives inside
  the framework folder, and a file named for its tool says whose it is
  (`tsconfig.json`, `mkdocs.yml`) and collides with no project's own
  `docs/config` or `docs/conf.py`. The `.local` twin follows
  `settings.local.json` / `.env.local`. `ls docs/` sorts the folder and its
  three files together. Settled with the owner (2026-12-01; replaces the
  2026-11-29 `docs/config` / `docs/state.md` names). Rejected: a root
  `.sprintbias/` (a second root to learn), any dot folder or dot file
  (hidden from `ls`, ripgrep and glob by default, so agents miss it), and the
  `.env` extension (tools and agents treat it as secrets, and some auto-load it).
- Decided: the state file is `KEY=value`, not markdown, because it is machine
  state: one grep reads it, and markdown bold invites hand edits.
- Decided: the state file drops the `Last Updated` line, because every
  `newtask` rewrote it, so two branches that each filed a task always
  conflicted on it; git already dates every change.
- Decided: the shipped defaults file is `default.conf`, because it backs
  the two `.conf` files and carries the same extension and format.
- Decided: an older `setup.sh` run after this update is not guarded: it
  seeds its counters from the highest id on disk (no id reuse) and writes a
  default `config` the new scripts ignore; re-running the new `setup.sh`
  fixes it. The CHANGELOG bullet says so.
- Decided: setup.sh is assumed to finish; a stopped update is re-run, and
  each step is safe to repeat. No dual-read of the old paths, because the
  owner chose "re-run setup" over carrying two layouts (2026-12-01). Kept:
  the gitignored `config.local` moves itself, because a pull never carries it.
- Decided: the slimmed team file drops comment lines, because old shipped
  comments cannot be told from the person's, and only a file that matches
  its last commit is slimmed, so git keeps every original line. A file with
  lines no commit holds (untracked, staged or edited) moves whole.
- Decided: renumbering a hand-made duplicate id moves to #742, because it is
  cleanup, not the layout; the next `newtask` already skips past a hand-made id.
- Decided: tests that run the whole installer use `docs/tests/lib-release-src.sh`,
  a source shaped as `release.sh` leaves it from the live tree, so they test
  what ships before `src/` is refreshed.
- Decided: no clash guard for a pre-existing file, because the tool-named
  paths cannot belong to the project.
- Decided: the ID lock folders live in `docs/tmp/`, because they are
  short-lived scratch, `run.lock` already lives there, and `docs/tmp/` is
  already gitignored.
- Consequence: `docs/sprintbias.conf` holds only the project's own choices, over a
  shipped `docs/sprintbias/default.conf` that lists and documents every
  key, was a full 143-line copy of the defaults merged on each update,
  because the file then shows what the project decided, a changed default
  reaches every project that never chose otherwise, and `setup.sh` loses its
  merge and retired-key steps. Settled with the owner (2026-11-29).
- Consequence: `config set` sends personal keys (agent, models, `FAST`,
  budgets, hosts) to `docs/sprintbias.local.conf`, was only `FAST`, because each
  person picks their own agent and models without committing them for the
  team. Shared keys (`TEST_SUITE`, `TEST_RUN`, `TEST_ROOTS`, `BREAK`,
  timeouts, `PROOF_RERUNS`, `PARALLEL_SHARED_FILES`) go to `docs/sprintbias.conf`.
- `default.conf` is framework: setup replaces it on every update, and
  users read it (or `./sprint.sh config show`) to see every key.
- In this repo `docs/sprintbias/config` and `DOC_STATE.md` are our own
  files; move ours the same way so the product tree holds only product.
- Decided: run logs, discuss checklists and the run lock stay in `docs/tmp/`,
  because they already live outside the framework folder (`lib.sh` writes
  there) and `docs/tmp/` is the path every prompt names.
- Decided: the ID counters stay (renamed, not removed), because they keep a
  deleted task's id from being reused, and a reused id would break
  **Depends on** lines.
- Update `DOCUMENTATION.md`, `help/config.md`, `CONTRIBUTING.md` (repo map),
  `docs/guides/command-matrix.md` and every test that names the old paths.
  Add a `### Changed` bullet to `CHANGELOG.md`.

## References

setup.sh
ship.sh
docs/sprintbias/lib.sh
docs/sprintbias/config
docs/sprintbias/DOC_STATE.md
docs/sprintbias/help/config.md
docs/sprintbias/scripts/config.sh
docs/tests/test-config.sh

## Questions

**Status: READY**

- Filed in plan 27 authoring (2026-11-11) from the owner's rule: nothing for
  a project inside the framework folders.

## Completed

**Summary**: A project's settings and ID counters now live beside the framework folder (`docs/sprintbias.conf`, `docs/sprintbias.local.conf`, `docs/sprintbias.state`), `docs/sprintbias/default.conf` ships every key, and `setup.sh` moves an existing project over, checking every setting before it removes the old file and stopping loudly on any failure.

### Decided
- Decided: setup.sh is assumed to finish; a stopped update is re-run (owner, 2026-12-01). Each step checks its result and `sb_fail` stops with the cause and the fix.
- Consequence: `./sprint.sh config set` writes to `docs/sprintbias.local.conf`, was FAST there and every other key in the team file, because every key it takes (agent, provider, models, fast mode) is personal.
- Decided: the slimmed team file drops comment lines, because old shipped comments cannot be told from a person's, and only a file that matches its last commit is slimmed; one with uncommitted or never-committed lines moves whole. Was: any file git tracks, which lost a staged-but-uncommitted note (breaker).
- Decided: renumbering hand-made duplicate ids moved to #742.
- Decided: test boards that copy the framework no longer inherit this repo's counters, so boards that need ids far from their fixtures seed `TASK_ID=700` (test-human-test, test-open-questions).
- Decided: tests that run the whole installer use `docs/tests/lib-release-src.sh` (live docs/ shaped as release.sh leaves src/), because src/ holds the last release until the maintainer runs release.sh.

### Assumptions
- `./release.sh` runs before anyone installs this: setup.sh stops with "default.conf is missing" when run from the old src/.

### Edges found
- A hand-made task above the counter: setup.sh raises TASK_ID to it on update (tested).
- An older state key setup.sh does not know (`**sprint_WIDGET_ID**`) carries over (tested).
- Two layouts at once: old and new file both present → loud stop, both untouched (tested).
- An install leaves `docs/sprintbias/scripts/.gitkeep` (existing #734 bug); noted on #734.
- Again and after (breaker, fixed): a tracked `docs/sprintbias/config` with a staged, never-committed note was slimmed and `git rm`'d, so the note was lost with no copy in git while the step said "git keeps the old file and its comments"; it now slims only a file matching HEAD and moves any other whole (setup.sh:2128, test-upgrade-layout.sh section 6).
- Again and after (breaker, fixed): test-upgrade-layout.sh took HEAD as "the previous release", so once the new layout was committed it installed the new layout as the old one and 8 checks failed; it now pins the last commit whose src/ shipped `docs/sprintbias/config`, and skips in a clone without that history (test-upgrade-layout.sh:37-50).

### Files changed
- setup.sh
- release.sh
- src/.gitignore.template
- docs/sprintbias/lib.sh
- docs/sprintbias/default.conf (was docs/sprintbias/config)
- docs/sprintbias/scripts/config.sh
- docs/sprintbias/scripts/create-task.sh
- docs/sprintbias/scripts/create-bug.sh
- docs/sprintbias/scripts/create-plan.sh
- docs/sprintbias/scripts/sync.sh
- docs/sprintbias/scripts/polish-lib.sh
- docs/sprintbias/help/config.md
- docs/sprintbias/help/newplan.md
- docs/sprintbias/help/work.md
- docs/sprintbias/guides/crew.md
- docs/sprintbias/guides/provider-capabilities.md
- sprint.sh
- DOCUMENTATION.md
- docs/tests/test-upgrade-layout.sh (new; breaker: pinned old release, section 6), docs/tests/lib-release-src.sh (new), and the fixtures of 38 tests moved to the new paths

### Rules checked
- Prove each Done when case with a test that runs without a person — pass (docs/tests/test-upgrade-layout.sh:63-133)
- Each test sets up what it needs, same without .env, keys, network or clock — fail, fixed: it leaned on HEAD being the old release (docs/tests/test-upgrade-layout.sh:37-50)
- Write a new test from a real failure — pass (docs/tests/test-upgrade-layout.sh:135, the breaker case)
- Run the targeted tests for the files you changed — pass (Proof line below)
- Edge cases, again and after: state left by an earlier version — fail, fixed (setup.sh:2128)
- Edge cases, empty/one/many/malformed: missing, non-numeric, zero-padded and conflict-marked counters — pass (docs/sprintbias/lib.sh alloc_id)
- Edge cases, neighbors: newbug, newplan and newtask from a subfolder heal and lock in docs/tmp/ — pass (docs/sprintbias/lib.sh sprintbias_lock)
- The task's Done when is met by the change that landed — pass (docs/tests/test-upgrade-layout.sh 30/30)
- Each Decided: line holds up against the project's goals — fail, fixed: the slim-comments line re-decided (## Decided above)

**Breaker**: 12 cases tried · 2 fixed · 0 filed. Tried: tracked config with an uncommitted note; staged-never-committed config; previous-release pinning after commit; malformed `TASK_ID=abc`; zero-padded `TASK_ID=0099`; git conflict markers in the state file (id still clears disk; markers remain, cosmetic); missing state for newbug and newplan (heals; `VERSION` drops until the next setup, which reads it as "unknown", harmless); newtask from a subfolder; a second heal warns no more; CRLF and explicit-empty values; duplicate keys; the conflict stop. · $1.58

**Proof**: 2026-12-01 · bash docs/tests/test-upgrade-layout.sh && bash docs/tests/test-setup-detection.sh && bash docs/tests/test-config.sh && bash docs/tests/test-setup-guard.sh · pass
