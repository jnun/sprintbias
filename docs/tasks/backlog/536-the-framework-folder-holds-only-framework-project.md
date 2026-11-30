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
**Refined**: 1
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

- [ ] The three move to plain, visible files in `docs/`: `docs/config`,
      `docs/config.local` and `docs/state.md`. The lock folders
      (`.sprint-alloc.lock`, `.sprint-flaky.lock`) are created in `docs/tmp/`
      beside `run.lock`. The empty `docs/sprintbias/tmp/` is deleted. Every
      script reads the new paths. `grep -rn` over `docs/sprintbias/`,
      `sprint.sh` and `setup.sh` for the old paths finds only migration lines.
      `bash docs/tests/run-all.sh` passes.
- [ ] Re-running `setup.sh` on an old install moves each file (with `git mv`
      when tracked), keeps counters exactly, writes the moved `docs/config`
      with only the lines whose value differs from `config.default` (every
      effective value unchanged), removes an old empty `docs/sprintbias/tmp/`
      and any stale lock folder left in `docs/sprintbias/`, and adds
      `docs/config.local` to `.gitignore`.
      `bash docs/tests/test-setup-detection.sh` asserts it on a fixture old
      install.
- [ ] Config reads in four layers, key by key: the environment, then
      `docs/config.local`, then `docs/config`, then the shipped
      `docs/sprintbias/config.default`. A fresh install's `docs/config` holds
      a short header and only the keys setup asked about. `setup.sh` carries
      no `merge_config` and no retired-key cleanup for `docs/config`.
      `./sprint.sh config show` names each value's source as `default`,
      `config` or `config.local` (or the environment).
      `bash docs/tests/test-config.sh` asserts the layer order and sources.
- [ ] `./sprint.sh config set` writes personal keys (`CLI`, `PROVIDER`,
      `MODEL_*`, `FAST`, `BUDGET_*`, `AGENT_HOSTS`) to `docs/config.local` and
      every other key to `docs/config`. `bash docs/tests/test-config.sh`
      asserts both routes.
- [ ] When the project already has a `docs/config` or `docs/state.md` that
      SprintBias did not write (no SprintBias header line), `setup.sh` leaves
      it untouched, names the clash, and stops before moving anything.
      `bash docs/tests/test-setup-detection.sh` asserts it on a fixture.
- [ ] After install, `docs/sprintbias/` matches `src/docs/sprintbias/` with
      nothing added, `ship.sh` (or `release.sh` after #722) carries no per-project
      exclusions, and `setup.sh` has no `USER_TERRITORY` entry inside
      `docs/sprintbias/`.
      `bash docs/tests/test-setup-detection.sh` asserts it.
- [ ] `./sprint.sh validate --commands` and `./sprint.sh validate --docs`
      pass.

## Signoff (human)

- [ ] Update a real project from the previous release and confirm its
      settings, ID counters and next task id carry over.

## Notes

- Consequence: a project's settings and ID counters live as plain files in
  `docs/`: `docs/config`, `docs/config.local` and `docs/state.md`, was
  `docs/sprintbias/config`, `docs/sprintbias/config.local` and
  `docs/sprintbias/DOC_STATE.md`, because nothing for a project lives inside
  the framework folder, and everything SprintBias adds stays in `docs/`,
  visible, beside `docs/project.md` and `docs/tmp/`. Settled with the owner
  (2026-11-29). Rejected: a root `.sprintbias/` (a second root to learn) and
  any dot folder (hidden from `ls`, ripgrep and glob by default, so agents
  miss it).
- Decided: the ID lock folders live in `docs/tmp/`, because they are
  short-lived scratch, `run.lock` already lives there, and `docs/tmp/` is
  already gitignored.
- Consequence: `docs/config` holds only the project's own choices, over a
  shipped `docs/sprintbias/config.default` that lists and documents every
  key, was a full 143-line copy of the defaults merged on each update,
  because the file then shows what the project decided, a changed default
  reaches every project that never chose otherwise, and `setup.sh` loses its
  merge and retired-key steps. Settled with the owner (2026-11-29).
- Consequence: `config set` sends personal keys (agent, models, `FAST`,
  budgets, hosts) to `docs/config.local`, was only `FAST`, because each
  person picks their own agent and models without committing them for the
  team. Shared keys (`TEST_SUITE`, `TEST_RUN`, `TEST_ROOTS`, `BREAK`,
  timeouts, `PROOF_RERUNS`, `PARALLEL_SHARED_FILES`) go to `docs/config`.
- `config.default` is framework: setup replaces it on every update, and
  users read it (or `./sprint.sh config show`) to see every key.
- `DOC_STATE.md` is project state, not documentation; `state.md` names what
  it is.
- In this repo `docs/sprintbias/config` and `DOC_STATE.md` are dogfood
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

## Refine (round 1)

**Sharpened:** Scope shrank to three files plus the ID lock folders, since run
logs already live in `docs/tmp/`; the empty `docs/sprintbias/tmp/` is deleted.
The owner set the home to plain files in `docs/` (`config`, `config.local`,
`state.md`) with locks in `docs/tmp/`, and added a guard for a user's own
`docs/config`. Config becomes sparse over a shipped `config.default`
(no merge on update), and `config set` routes personal keys to
`config.local`. A Done when item now requires that no `USER_TERRITORY` entry
remains inside `docs/sprintbias/`.

## Questions

**Status: READY**

- Filed in plan 27 authoring (2026-11-11) from the owner's rule: nothing for
  a project inside the framework folders.
