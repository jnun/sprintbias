# Task 710: Move the maintainer-only checks out of the shipped files (validate --commands/--docs, prettydoc.py, plan-why)

**Feature**: none
**Created**: 2026-11-29
**Docs**: none
**Plan**: 48
**From plan**: none
**Depends on**: 706, 707, 708, 709, 717, 718
**Dependents**: 711
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-validate-tasks.sh, docs/tests/test-no-stale-refs.sh, docs/tests/test-policy.sh, docs/tests/test-commands.sh, docs/tests/test-docs.sh, docs/tests/test-grok-provider.sh
**Refined**: 0
**Reworked**: 0
**Touching:** docs/sprintbias/scripts/check-commands.sh, docs/sprintbias/scripts/check-docs.sh, docs/tests/test-commands.sh, docs/tests/test-docs.sh, docs/sprintbias/scripts/validate-tasks.sh, docs/sprintbias/help/validate.md, docs/sprintbias/help/_registry, docs/sprintbias/scripts/plan-why.sh, docs/sprintbias/ai/plan-why.md, docs/sprintbias/scripts/config.sh, docs/sprintbias/config, setup.sh, CONTRIBUTING.md, docs/guides/running-tests.md, docs/guides/command-matrix.md, DOCUMENTATION.md, docs/tests/test-grok-provider.sh, docs/tests/test-plan-lifecycle.sh, docs/tests/test-config.sh, docs/tests/test-validate-tasks.sh, docs/sprintbias/help/config.md, docs/guides/provider-reality.md, CHANGELOG.md

## Problem

check-commands.sh and check-docs.sh verify the framework's own surfaces (registry, dispatch, help, manual), which a user never edits, yet they ship and `validate --commands` / `--docs` dispatch them (validate-tasks.sh:36-41). plan-why.sh and ai/plan-why.md have no caller once #705 points work.sh:2382 at `plan check`; plan-why.sh:59 is the last user of the AUDIT model role.

## Done when (automated)

- [x] check-commands.sh and check-docs.sh move to docs/tests/test-commands.sh and docs/tests/test-docs.sh, so run-all.sh's `test-*.sh` glob runs them; they still resolve the repo root and pass from there (`bash docs/tests/test-commands.sh`, `bash docs/tests/test-docs.sh`)
- [x] The `validate --commands` / `--docs` arms (validate-tasks.sh:36-41), registry rows, help flags and manual lines are gone; CONTRIBUTING.md, docs/guides/running-tests.md and docs/guides/command-matrix.md name `bash docs/tests/test-commands.sh` and `bash docs/tests/test-docs.sh`
- [x] scripts/plan-why.sh, ai/plan-why.md and the AUDIT role (MODEL_AUDIT in config, model.sh KNOWN_ROLES, setup.sh `_model_keys`) are deleted; test-grok-provider.sh drops AUDIT from its role loop; #705's role-set check passes (`bash docs/tests/test-grok-provider.sh`)
- [x] The deleted shipped files are in setup.sh's RETIRED_FRAMEWORK_FILES and MODEL_AUDIT in its dead-key strip; `grep -rn 'validate --commands\|validate --docs\|check-commands\|check-docs' docs/sprintbias DOCUMENTATION.md GETSTARTED.md sprint.sh` finds none
- [x] The named Tests pass (`bash docs/tests/test-validate-tasks.sh`, `bash docs/tests/test-no-stale-refs.sh`, `bash docs/tests/test-policy.sh`)

## Signoff (human)

None — every outcome is checked by a script.

## Notes

Audit: scripts auditor items 2, 3, 11; prompts auditor item 5. Dev-only: CONTRIBUTING.md and docs/guides/running-tests.md change; shipped files keep no mention of the moved checks.

Decided (owner, 2026-11-29): the owner approved the full audit ("All of this looks strong"), command retirements included.

- Decided: prettydoc.py stays shipped, because doc-style.md ships for users' own guides ("Put guides in docs/guides/", doc-style.md:3-5) and tells the writer to run prettydoc on every tab table (doc-style.md:38, :85-86).
- Decided: this task depends on the command retirements (#706, #707, #708, #709, #717, #718), because each of them proves its work with `./sprint.sh validate --commands`, which this task removes.
- Decided: BUDGET_AUDIT stays, because promote.sh:1029 and polish.sh:668 still read it; it is a budget key, separate from the AUDIT model role.
- Decided: the moved scripts derive the repo root from docs/tests/ (two levels up) and keep their output contract, because run-all.sh only needs a non-zero exit on failure.
- Decided: comments that name the moved checks (sprint.sh:305, help/_registry:19, check-docs.sh:3) are reworded to name no command, because the Done when grep covers comments too.
- Decided: test-plan-lifecycle.sh:501 drops `plan-why` from its grep pattern, because the file it guards is gone.
- Decided: removing the arms also ends the bug where `validate --commands --docs` ran only the first check (each arm `exec`s), because run-all.sh runs test-commands.sh and test-docs.sh as separate scripts.
- Consequence: `./sprint.sh validate --commands` and `validate --docs` are gone from users' projects, was two checks of the framework's own surfaces, because a user never edits those surfaces; `validate` keeps checking task files.

## References

The 2026-11-29 six-auditor review (manual, prompts, commands, demos, engine, scripts).

- `docs/sprintbias/scripts/validate-tasks.sh:33-45` — the `--docs` / `--commands` arms and usage line
- `docs/sprintbias/scripts/check-commands.sh:14-21`, `check-docs.sh:23-27` — root resolution to adjust after the move
- `docs/sprintbias/scripts/plan-why.sh:59` — `sprintbias_tier_model AUDIT`
- `docs/sprintbias/config:97`, `scripts/model.sh:31`, `setup.sh:1747` (RETIRED_FRAMEWORK_FILES), `setup.sh:1889-1896` (dead keys), `setup.sh:1992` (`_model_keys`)
- `docs/tests/test-grok-provider.sh:235`, `docs/tests/test-plan-lifecycle.sh:501`

## Grounding

**Sources:** `CONTRIBUTING.md` (repo map, change steps), `DOCUMENTATION.md` (product manual), `docs/guides/running-tests.md` (test ladder), `docs/sprintbias/help/_registry` (command catalog), `docs/guides/command-matrix.md` (command surfaces), `docs/guides/provider-reality.md` (model roles)
**Standards:** `CLAUDE.md` → Development rules stay in development files (maintainer checks leave shipped files); `CONTRIBUTING.md` → Making a change, step 3 (keep the surfaces in step); `docs/guides/running-tests.md` → unit-script contract (the moved checks follow it)
**Terms:**
- None.
**Conflicts:**
- The Touching line and References name `scripts/model.sh` and `sprint.sh:305`, but #718 merged model.sh into `scripts/config.sh` and the sprint.sh comment is already gone → the AUDIT role comes out of config.sh's `KNOWN_ROLES` and usage, and `help/config.md`; sprint.sh needs no change.
- `docs/guides/running-tests.md` is a policy doc that stays as written → only its command lines (ladder row, command block, checklist item) change to the moved scripts; no rule or `Check:` line changes, because the task's Done when names this file and the old command no longer exists.
- CLAUDE.md and CONTRIBUTING.md step 2-3 tell agents to run `./sprint.sh validate --commands` / `--docs` → this task rewrites CONTRIBUTING.md to name `bash docs/tests/test-commands.sh` / `test-docs.sh`; root CLAUDE.md names neither form, so it stays.
- The Problem says plan-why.sh:59 is the last user of AUDIT, but gate.sh:69 also resolves it → #708 (a dependency) deletes gate.sh first, so plan-why.sh is the last caller once this task starts.
- Plan-why already has no dispatcher (plan.sh routes only think/start/check/done); work.sh:2382 still prints `plan why` → #705 repoints that line; this task only deletes the orphaned files.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `validate-tasks.sh:33-41` still dispatches check-docs.sh / check-commands.sh; `help/validate.md:7-8` still lists both flags.
- docs/tests/test-commands.sh and docs/tests/test-docs.sh do not exist.
- scripts/plan-why.sh and ai/plan-why.md exist; no dispatcher calls plan-why.sh.
- MODEL_AUDIT is live in config:97, model.sh:31 and setup.sh:1992; gate.sh:69 also resolves AUDIT until #708 deletes it.
- setup.sh RETIRED_FRAMEWORK_FILES and the dead-key strip carry none of these yet.

### Remaining work
- Move both checks to docs/tests/ with root resolution fixed; delete the validate arms, help lines, registry mentions and manual lines.
- Delete plan-why.sh, ai/plan-why.md and the AUDIT role everywhere it is listed (config, model.sh, setup.sh `_model_keys`, test-grok-provider.sh, provider guides).
- Add the deleted files to RETIRED_FRAMEWORK_FILES and MODEL_AUDIT to the dead-key strip.
- Point CONTRIBUTING.md, running-tests.md and command-matrix.md at the new test scripts; make the shipped-files grep come back empty.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The two framework self-checks now live in docs/tests/ as test-commands.sh and test-docs.sh, `validate` checks only task files, and plan-why and the AUDIT model role are deleted.

Tests run: `bash docs/tests/test-commands.sh`, `test-docs.sh` (also from /tmp), `test-validate-tasks.sh`, `test-no-stale-refs.sh`, `test-policy.sh`, `test-grok-provider.sh`, `test-config.sh`, `test-plan-lifecycle.sh`, `test-command-matrix-smoke.sh`, `test-help-resolve.sh`, `test-edge-cases.sh`, `test-fast.sh`, `test-five-steps.sh`, `test-learning-demos.sh`; `./sprint.sh validate`; `bash -n setup.sh`; the Done when grep (empty).

### Decided
- Consequence: `./sprint.sh validate --commands` and `validate --docs` are gone from users' projects, was two checks of the framework's own surfaces, because a user never edits those surfaces; `validate` keeps checking task files.
- Consequence: `validate` now stops with exit 1 and the usage line on an option it does not know, was silently ignoring it, because a leftover `validate --commands` would otherwise run the task check and read as a pass.
- Consequence: the `MODEL_AUDIT` config key and the `AUDIT` role in `config set` are gone, was an unused role whose only caller was plan-why.sh, because nothing resolves it; setup.sh strips it from an updated config.
- Decided: the moved scripts resolve the root as `$SCRIPT_DIR/../..` and source `docs/sprintbias/lib.sh` from it; check-docs's old "run from root" branch is dropped, because the file now has one fixed home.
- Decided: the two retired flags join command-matrix.md's Retired names table but not its "prints its successor" list, because the successor is a maintainer path that shipped files must not name; they get the unknown-option error instead.
- Decided: the _registry comment's sub-form example changes from `validate --docs` to `status <id>`, a sub-form row that still exists.
- Decided: provider-reality.md KK-47 stays as proven Claude behavior and now names plan-why.sh as deleted, because plan 39 (its "coming plan fix") no longer exists and the row is still the evidence for a headless read-only fan-out.
- Decided: plan-why.sh carried an uncommitted edit from #717 (agents → crew); it was deleted with that edit, because this task deletes the file.

### Edges found
- Again and after: an old habit `./sprint.sh validate --commands` silently passed once the arm was gone → unknown options now exit 1 (test-validate-tasks.sh covers `--commands`, `--docs`, `--bogus`).
- Neighbors: test-docs.sh found help/validate.md's prose still describing `--docs` / `--commands` → that prose is removed.
- Neighbors: test-config.sh and help/config.md also listed MODEL_AUDIT → updated (not in the original Touching).

### Doc follow-ups
- `docs/project.md` — the **Lint:** line still names `./sprint.sh validate --commands` (`--docs`); refresh it with `./sprint.sh profile` to `bash docs/tests/test-commands.sh` / `test-docs.sh`.

### Files changed
- docs/tests/test-commands.sh
- docs/tests/test-docs.sh
- docs/sprintbias/scripts/check-commands.sh
- docs/sprintbias/scripts/check-docs.sh
- docs/sprintbias/scripts/plan-why.sh
- docs/sprintbias/ai/plan-why.md
- docs/sprintbias/scripts/validate-tasks.sh
- docs/sprintbias/help/validate.md
- docs/sprintbias/help/_registry
- docs/sprintbias/help/config.md
- docs/sprintbias/scripts/config.sh
- docs/sprintbias/config
- DOCUMENTATION.md
- setup.sh
- docs/tests/test-validate-tasks.sh
- docs/tests/test-grok-provider.sh
- docs/tests/test-config.sh
- docs/tests/test-plan-lifecycle.sh
- CONTRIBUTING.md
- docs/guides/running-tests.md
- docs/guides/command-matrix.md
- docs/guides/provider-reality.md
- CHANGELOG.md

**Proof**: 2026-11-29 · bash docs/tests/test-validate-tasks.sh; bash docs/tests/test-no-stale-refs.sh; bash docs/tests/test-policy.sh; bash docs/tests/test-commands.sh; bash docs/tests/test-docs.sh; bash docs/tests/test-grok-provider.sh · pass


**Polished**: 2026-11-29 · 0 fixed · 0 filed
