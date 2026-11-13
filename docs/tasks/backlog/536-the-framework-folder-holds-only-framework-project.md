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
**Refined**: 0
**Reworked**: 0

## Problem

Beyond the project map (#535), four project files still live inside the
framework folder `docs/sprintbias/`: `config` (the project's settings),
`config.local` (personal overrides), `DOC_STATE.md` (the project's ID
counters and installed version) and `tmp/` (run logs and scratch). `setup.sh`
and `ship.sh` each carry special cases to protect or skip them. Rule: nothing
for a project lives inside the framework folders, ever.

## Done when (automated)

- [ ] The four move to one project-owned folder, `.sprintbias/` at the project
      root: `.sprintbias/config`, `.sprintbias/config.local`,
      `.sprintbias/state.md` and `.sprintbias/tmp/`. Every script reads the new
      paths. `grep -rn` over `docs/sprintbias/`, `sprint.sh` and `setup.sh` for
      the old paths finds only migration lines.
      `bash docs/tests/run-all.sh` passes.
- [ ] Re-running `setup.sh` on an old install moves each file (with `git mv`
      when tracked), keeps content and counters exactly, merges new config
      keys into the moved config, and adds `.sprintbias/config.local` and
      `.sprintbias/tmp/` to `.gitignore`. `bash docs/tests/test-setup-detection.sh`
      asserts it on a fixture old install.
- [ ] After install, `docs/sprintbias/` matches `src/docs/sprintbias/` with
      nothing added, and `ship.sh` carries no per-project exclusions.
      `bash docs/tests/test-setup-detection.sh` asserts it.
- [ ] `./sprint.sh validate --commands` and `./sprint.sh validate --docs`
      pass.

## Signoff (human)

- [ ] Update a real project from the previous release and confirm its
      settings, ID counters and next task id carry over.

## Notes

- Decided: `.sprintbias/` at the root, the convention for a tool's
  per-project files (`.claude/`, `.grok/`, `.vscode/`, `.github/`). It keeps
  `docs/` for writing people read and `docs/sprintbias/` for the framework
  only. Runner-up: `docs/.sprintbias/`, which keeps the install inside
  `docs/` but hides settings in a docs tree. The owner can swap the folder
  name before this starts; the rest of the task holds either way.
- The shipped default config stays in the framework (renamed
  `docs/sprintbias/config.default`, read-only); `setup.sh` copies it to
  `.sprintbias/config` on first install and merges new keys on update.
- `DOC_STATE.md` is project state, not documentation; `state.md` names what
  it is.
- In this repo `docs/sprintbias/config` and `DOC_STATE.md` are dogfood
  files; move ours the same way so the product tree holds only product.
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

## Questions

**Status: READY**

- Filed in plan 27 authoring (2026-11-11) from the owner's rule: nothing for
  a project inside the framework folders.
