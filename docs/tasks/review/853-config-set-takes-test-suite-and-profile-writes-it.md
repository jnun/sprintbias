# Task 853: config set takes TEST_SUITE, and profile writes it once confirmed

**Feature**: none
**Created**: 2026-12-10
**Plan**: 63
**From plan**: none
**Depends on**: 847
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-config.sh
**Refined**: 0
**Reworked**: 0

## Problem

Polish, profile and the work log all tell the person to set TEST_SUITE in docs/sprintbias.conf, but `./sprint.sh config set TEST_SUITE "…"` says "Unknown key", and a new conf has no TEST_SUITE line. Profile finds the full test command, writes "set the same command as TEST_SUITE" into the map, and leaves it unset, so every plan's polish skips the suite.

## Done when (automated)

- [x] `config set` accepts the team keys TEST_SUITE, PROOF_RERUNS, TEST_RUN, BREAK, WORK_TIMEOUT and TEST_TIMEOUT and writes them to docs/sprintbias.conf (the personal keys still go to docs/sprintbias.local.conf); the saved line names the file; `bash docs/tests/test-config.sh`.
- [x] Each team key is checked before it is written: BREAK takes on, plan or off; PROOF_RERUNS, WORK_TIMEOUT and TEST_TIMEOUT take a whole number 0 or more; TEST_SUITE and TEST_RUN take one line of text; `""` clears the key so default.conf applies; a bad value exits 1 and leaves both files untouched; `bash docs/tests/test-config.sh`.
- [x] `config show` lists the six team keys with their effective value and source, and `config set` with an unknown key lists them among the valid keys; `bash docs/tests/test-config.sh`.
- [x] The profile prompt tells the session: once the person confirms the full test command, run `./sprint.sh config set TEST_SUITE "<command>"` and say so in one line; with TEST_SUITE already set (its value is in the prompt), keep it and name any difference from the confirmed command; `bash docs/tests/test-profile.sh`.
- [x] A fresh install's docs/sprintbias.conf carries a commented TEST_SUITE line with an example, and an existing conf stays as it was; `bash docs/tests/test-setup-detection.sh`.
- [x] help config, DOCUMENTATION.md and command-matrix.md name the team keys and the file they go to; `bash docs/tests/test-commands.sh` and `bash docs/tests/test-docs.sh`.

## Signoff (human)

## Notes

- Field report: TEST_SUITE was empty for the life of the project, so no plan's polish ran a suite.
- Consequence: `config set` takes six team keys (TEST_SUITE, PROOF_RERUNS, TEST_RUN, BREAK, WORK_TIMEOUT, TEST_TIMEOUT) and writes them to the team file docs/sprintbias.conf, was personal keys only, all to docs/sprintbias.local.conf, because these settings shape every teammate's runs and polish reads them from the committed file.
- Consequence: profile writes TEST_SUITE once the person confirms the test command, was a hint in the map telling the person to set it, because the hint was never acted on.
- Decided: one list of team keys in config.sh beside KNOWN_ROLES picks the file, because one table keeps `set`, `show` and the usage text in step.
- Decided: TEST_ROOTS, STALL_MIN and the BREAK_*/BUDGET_* keys stay out of `config set`, because the task names the keys the docs tell people to set; `config set STALL_MIN 5` keeps exiting 1 in test-config.sh.
- Decided: the TEST_SUITE write rule lives in profile.sh's prompt (beside `_WRITE_RULE`, which gains the one `config set` call as its allowed exception), and the **Test:** line in `sprintbias_map_format` stays as is, because crew setup shares that format and test-profile.sh pins its text.
- Decided: profile.sh reads the current TEST_SUITE with `sprintbias_cfg` and puts it in the prompt, because the session then compares without guessing; test-profile.sh checks the prompt through `SPRINTBIAS_MODE=emit`.
- Decided: the commented line reads `# TEST_SUITE=npm test   # the full test command polish runs; uncomment and set yours`, or close to it, because an example teaches the form; test-setup-detection.sh reaches it by fencing the conf-creation lines in setup.sh as a sourced block, like its other helpers.
- Decided: TEST_TIMEOUT waits on #847, which adds the key to default.conf.

## References

docs/sprintbias/scripts/config.sh
docs/sprintbias/scripts/profile.sh
setup.sh (conf template)
docs/sprintbias/help/config.md
docs/sprintbias/default.conf (every key and its default)
docs/sprintbias/lib.sh (`sprintbias_cfg_set`, `sprintbias_break_mode`, `sprintbias_map_format`)
docs/guides/command-matrix.md
DOCUMENTATION.md

## Grounding

**Touching:** docs/sprintbias/scripts/config.sh, docs/sprintbias/scripts/profile.sh, setup.sh, docs/sprintbias/help/config.md, DOCUMENTATION.md, docs/guides/command-matrix.md, docs/tests/test-config.sh, docs/tests/test-profile.sh, docs/tests/test-setup-detection.sh, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, docs/sprintbias/default.conf

**Sources:** `docs/sprintbias/help/_registry` (command catalog), `docs/guides/command-matrix.md` (command surfaces), `DOCUMENTATION.md` (user manual), `CONTRIBUTING.md` (keep the surfaces in step), `docs/guides/running-tests.md` (test ladder)
**Standards:** `CONTRIBUTING.md` → ## Making a change (a user-facing command flag updates help, manual and command matrix together); `docs/sprintbias/guides/doc-style.md` for the help text.
**Terms:**
- None.
**Conflicts:**
- config.sh's comment and help config say every key `set` takes is personal and goes to sprintbias.local.conf → team keys go to sprintbias.conf; the comment, usage text and help page change in this task.
- profile.sh's `_WRITE_RULE` allows writing only the map → it gains the one `./sprint.sh config set TEST_SUITE` call as an exception.
- TEST_TIMEOUT is not in default.conf yet → #847 adds it; this task depends on 847.
- docs/project.md says our TEST_SUITE lives in docs/sprintbias.local.conf → Doc follow-up: refresh the map with `./sprint.sh profile` once the team file holds it.

## Questions

**Status: READY**

### Already complete
- `docs/sprintbias/default.conf` defines TEST_SUITE, PROOF_RERUNS, TEST_RUN, BREAK and WORK_TIMEOUT with defaults; polish reads TEST_SUITE through `sprintbias_suite_cmd` in polish-lib.sh.
- `sprintbias_cfg_set` in lib.sh writes one key to a named file; config.sh `cmd_set` already rejects multi-line values.
- The profile map template's **Test:** line names TEST_SUITE (test-profile.sh Test 6b).
- None of the outcomes is built: `valid_keys` takes only CLI, PROVIDER, FAST and the MODEL_* keys and always writes the local file; profile.sh never writes config; setup.sh writes a three-line header with no TEST_SUITE line.

### Remaining work
- config.sh: a team-key list, file routing to sprintbias.conf, per-key value checks, `show` rows and usage text.
- profile.sh: pass the current TEST_SUITE into the prompt and add the confirm-then-`config set` rule.
- setup.sh: a commented TEST_SUITE line in a fresh conf, fenced so test-setup-detection.sh can source it.
- Tests in test-config.sh, test-profile.sh and test-setup-detection.sh; help config, DOCUMENTATION.md, command-matrix.md and CHANGELOG.md in step.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: `config set` takes six team keys, checks each value and writes them to docs/sprintbias.conf; `profile` sets TEST_SUITE once the person confirms the test command; a fresh conf carries a commented TEST_SUITE example.

Tests run: `bash docs/tests/test-config.sh` (116 pass), `bash docs/tests/test-profile.sh` (279 pass), `bash docs/tests/test-setup-detection.sh` (234 pass), `bash docs/tests/test-commands.sh`, `bash docs/tests/test-docs.sh`, `bash docs/tests/test-manual-lean.sh` (121 pass).

New tests guard: test-config.sh "set: team keys go to sprintbias.conf" (routing, the saved line names the file, per-key value checks, `""` removes the line so default.conf applies, bad values leave both files untouched, show rows and sources including env BREAK/WORK_TIMEOUT, a local value that shadows a team key is named); test-profile.sh Test 14b (unset → the `config set TEST_SUITE` rule; set → the value in the prompt, keep it, name differences); test-setup-detection.sh "fresh install's docs/sprintbias.conf" (commented TEST_SUITE example, existing conf unchanged).

### Decided
- Consequence: `config set` takes six team keys (TEST_SUITE, PROOF_RERUNS, TEST_RUN, BREAK, WORK_TIMEOUT, TEST_TIMEOUT) and writes them to the team file docs/sprintbias.conf, was personal keys only, all to docs/sprintbias.local.conf, because these settings shape every teammate's runs and polish reads them from the committed file.
- Consequence: profile writes TEST_SUITE once the person confirms the test command, was a hint in the map telling the person to set it, because the hint was never acted on.
- Decided: `TEAM_KEYS` in config.sh beside KNOWN_ROLES picks the file and feeds `valid_keys`, `show` and the usage text, because one table keeps them in step.
- Decided: clearing a team key with `""` removes its line from docs/sprintbias.conf rather than writing `KEY=`, because an empty line in a nearer file reads as empty (PROOF_RERUNS would be blank, not 2), and the task says default.conf applies.
- Decided: `set` on a team key that docs/sprintbias.local.conf also holds prints a one-line note that the local value wins on this machine, because otherwise the write looks like it took effect when it did not.
- Decided: `show` names the environment for BREAK and WORK_TIMEOUT (captured before lib.sh fills WORK_TIMEOUT), the two team keys a run reads from `SPRINTBIAS_<KEY>`; the other four come from the files only.
- Decided: the TEST_SUITE rule sits right after `_WRITE_RULE` in profile.sh's prompt and names itself as the one write outside the map, and `sprintbias_map_format`'s **Test:** line stays as is, because crew setup shares that format.
- Decided: setup.sh's conf creation is now `new_team_conf` inside a `# >>> SprintBias team conf >>>` fence, which test-setup-detection.sh evals, because that runs the shipped code rather than a copy.
- Decided: the manual's Provider and model paragraph was reworded to name both files and the team keys within the 2,500-word cap (2,498 words).
- Decided: TEST_ROOTS, STALL_MIN and the BREAK_*/BUDGET_* keys stay out of `config set`; `config set STALL_MIN 5` still exits 1.

### Edges found
- Clearing: `KEY=` in docs/sprintbias.conf would shadow default.conf with an empty value; handled by removing the line.
- Shadowing: a team key that is also in docs/sprintbias.local.conf wins locally; `set` names it.
- Values: `-1`, `1.5`, `9m`, a lone space and `ON` are refused; `0` is accepted for the numeric keys.

### Doc follow-ups
- `docs/project.md` — says our TEST_SUITE lives in docs/sprintbias.local.conf; refresh it with `./sprint.sh profile` once the team file holds it.

### Files changed
- docs/sprintbias/scripts/config.sh
- docs/sprintbias/scripts/profile.sh
- setup.sh
- docs/sprintbias/help/config.md
- DOCUMENTATION.md
- docs/guides/command-matrix.md
- docs/tests/test-config.sh
- docs/tests/test-profile.sh
- docs/tests/test-setup-detection.sh
- CHANGELOG.md

**Proof**: 2026-12-11 · bash docs/tests/test-config.sh · pass

**Breaker**: 46 cases tried · polish

**Polished**: 2026-12-11 · 6 fixed · 2 filed
