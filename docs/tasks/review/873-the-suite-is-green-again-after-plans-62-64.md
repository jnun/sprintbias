# Task 873: The suite is green again after plans 62–64

**Feature**: none
**Created**: 2026-12-11
**Plan**: 65
**From plan**: none
**Depends on**: none
**Size**: small
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-upgrade-layout.sh; bash docs/tests/test-edge-cases.sh; bash docs/tests/test-profile.sh; bash docs/tests/test-lib-unused.sh; bash docs/tests/test-proof.sh
**Refined**: 0
**Reworked**: 0

## Problem

The full suite at the end of plan 63's run failed 4 scripts for reasons other than size caps. test-upgrade-layout compares every config line before and after an upgrade, so the new keys (KEEP_AWAKE, TEST_SUITE, PROOF_RERUNS, TEST_RUN, BREAK, WORK_TIMEOUT, TEST_TIMEOUT) read as changed settings. test-edge-cases still expects the test.md and breaker-prompt wording #859 replaced. test-profile's #855 case (a dead path before a closing `]`) fails because a polish revert of lib.sh dropped that fix. test-lib-unused finds a lib.sh function or config key with no shipped reader.

## Done when (automated)

- [x] test-upgrade-layout proves every setting the person had keeps its value, and new keys may appear with their defaults; `bash docs/tests/test-upgrade-layout.sh`.
- [x] test-edge-cases checks the rules #859 wrote (the few-fast-checks policy and the safety rule) and the breaker prompt as it now reads; `bash docs/tests/test-edge-cases.sh`.
- [x] A dead path before a closing bracket (`[see docs/x.md]`) is flagged again, with globs still skipped; `bash docs/tests/test-profile.sh`.
- [x] Every lib.sh function and config key has a shipped reader, or the unused one is deleted; `bash docs/tests/test-lib-unused.sh`.
- [x] TEST_TIMEOUT defaults to 900 seconds in code, default.conf and help, as #847 decided; `bash docs/tests/test-proof.sh`.

## Signoff (human)

None — the suite proves everything.


## Notes

- Suite log: docs/tmp/polish-run-suite.log (2026-12-11 02:15).
- Decided: TEST_TIMEOUT stays 900 s, because #847's own Notes decide 900 over 600 (a whole API suite can honestly pass 10 minutes) and code, default.conf, help/config.md, help/proof.md, help/polish.md and test-proof.sh all agree; the original "600" line misread that task.
- Decided: test-upgrade-layout compares only keys present before the upgrade (each must keep its value; keys new in the release may appear with their defaults), because an upgrade that adds a setting is the product working, and a dropped or changed old key is still caught.
- Decided: test-edge-cases asserts the current wording ("Prove each Done when line with the fewest, fastest checks" in test.md; "Try each Break: line of the policy rules the change touches" in sprintbias_break_attack), because #859 rewrote those rules on purpose and the guides are the source of truth.
- Decided: the #855 fix strips a trailing `]`/`)` closer before the glob/placeholder check in sprintbias_dead_pointers (lib.sh), so `docs/x.md]` reads as a path while `ios/.env.*` and `docs/{id}.md` stay skipped, because the glob test on `[\[\]]` currently swallows the closing bracket.
- Decided: delete sprintbias_next_dep_resolution from lib.sh, because chat-folder.sh now carries its own `_next_dep_resolution` and nothing else calls the lib.sh copy; it also frees lib.sh lines under its cap.

## References

docs/tests/test-upgrade-layout.sh
docs/tests/test-edge-cases.sh
docs/tests/test-profile.sh
docs/tests/test-lib-unused.sh
docs/sprintbias/lib.sh
docs/tasks/review/847-each-test-script-has-a-timeout-of-its-own.md
docs/sprintbias/guides/test.md

## Grounding

**Touching:** docs/tests/test-upgrade-layout.sh, docs/tests/test-edge-cases.sh, docs/sprintbias/lib.sh
**Uses:** docs/sprintbias/guides/test.md, docs/sprintbias/scripts/chat-folder.sh, docs/tests/test-profile.sh, docs/tests/test-lib-unused.sh, docs/tests/test-policy.sh, setup.sh

**Sources:** `docs/sprintbias/guides/test.md` (test policy wording the suite asserts), `docs/sprintbias/lib.sh` (shared shell library, dead-pointer scan, breaker prompt), `docs/sprintbias/default.conf` (config defaults incl. TEST_TIMEOUT), `docs/guides/running-tests.md` (suite ladder).
**Standards:** `docs/sprintbias/guides/test.md` → ## Proving work (few fast targeted checks); `docs/tests/test-policy.sh` → code line caps (delete or move code out, never raise the cap).
**Terms:**
- None.
**Conflicts:**
- The task's TEST_TIMEOUT line (600) disagrees with #847's Decided line and all code and help (900) → keep 900; the line is rewritten and already passes.
- docs/project.md ## Known edges: Bash 3.2 parse rules apply to any edit in the awk/heredoc of sprintbias_dead_pointers → run touched scripts under `/bin/bash`.

## Questions

**Status: READY**

### Already complete
- TEST_TIMEOUT default is 900 in `sprintbias_test_timeout` (lib.sh), default.conf, help/config.md, help/proof.md and help/polish.md, matching #847's decision; `bash docs/tests/test-proof.sh` passes (427/0).
- Checked by running each script on 2026-12-11: upgrade-layout 41/1, edge-cases 257/2, profile 317/1, lib-unused 18/1. The failures match the Problem exactly.

### Remaining work
- test-upgrade-layout.sh, check "every setting reads the same after": compare only the KEY VALUE rows from `before`; each must appear unchanged in `after` (extra keys allowed).
- test-edge-cases.sh: update the two asserts (test.md "a test per Done when case"; "breaker draws from Break: lines first") to the current wording in test.md and `sprintbias_break_attack`.
- lib.sh `sprintbias_dead_pointers` awk: strip a trailing `]`/`)` before the glob/placeholder skip so `[see docs/bracket-gone.md]` flags; globs stay silent.
- lib.sh: delete `sprintbias_next_dep_resolution` (unused; chat-folder.sh has `_next_dep_resolution`).
- Run the five Tests scripts; run touched code under `/bin/bash`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The four suite failures left by plans 62–64 are fixed: upgrade-layout allows new keys, edge-cases asserts #859's wording, the dead-path scan flags a path before `]` again, and the unused `sprintbias_next_dep_resolution` is gone from lib.sh.

Tests run (all under `/bin/bash`): test-upgrade-layout 42/0, test-edge-cases 260/0, test-profile 318/0, test-lib-unused 19/0, test-proof 427/0; `bash -n lib.sh`. test-policy: lib.sh is back to its 6000-line cap (was over); its other 4 failures are size caps outside this task (the Problem excludes them): a 4-line comment block at lib.sh `sprintbias_*` near line 5561, the chat <id> prompt (1116 words), help/work.md (1146), help total (11799).

### Decided
- Decided: test-upgrade-layout fails when any `KEY VALUE` row from before the upgrade is missing after it, and prints each changed or dropped row, because new release keys are the product working while a lost setting is the bug it guards.
- Decided: test-edge-cases also asserts test.md's safety rule ("runs the same without the local .env, live keys, network or clock"), because the Done when names it alongside the few-fast-checks rule.
- Decided: sprintbias_dead_pointers strips trailing `)`/`]` closers (and punctuation after them) before the glob/placeholder check, because the closer belongs to the sentence; a glob like `ios/.env.[ab]` keeps its `[` and stays skipped.
- Decided: delete sprintbias_next_dep_resolution from lib.sh, because chat-folder.sh carries its own `_next_dep_resolution` and nothing calls the lib.sh copy.

### What each test guards
- upgrade-layout "every setting reads the same after": an update that drops or changes a person's setting.
- edge-cases test.md asserts: the policy text #859 wrote drifting out of test.md.
- profile #855: a crew/policy doc citing a dead path inside `[...]` going unreported.

### Files changed
- docs/sprintbias/lib.sh
- docs/tests/test-upgrade-layout.sh
- docs/tests/test-edge-cases.sh

**Proof**: 2026-12-11 · bash docs/tests/test-upgrade-layout.sh; bash docs/tests/test-edge-cases.sh; bash docs/tests/test-profile.sh; bash docs/tests/test-lib-unused.sh; bash docs/tests/test-proof.sh · pass

**Breaker**: 18 cases tried · polish

**Polished**: 2026-12-11 · 4 fixed · 0 filed
