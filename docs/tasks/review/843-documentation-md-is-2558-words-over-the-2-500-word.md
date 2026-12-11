# Task 843: DOCUMENTATION.md is 2558 words, over the 2,500-word cap in test-manual-lean.sh

**Feature**: none
**Created**: 2026-12-10
**Plan**: 62
**From plan**: 61
**Depends on**: none
**Size**: small
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-manual-lean.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

`bash docs/tests/test-manual-lean.sh` fails: `DOCUMENTATION.md` is 2,558 words, over its 2,500-word cap. The growth came from uncommitted manual edits in the working tree before task 838 (838's own manual line is word-neutral), so the plan's full suite fails at close.

## Done when (automated)

- [x] `DOCUMENTATION.md` is at most 2,500 words and `bash docs/tests/test-manual-lean.sh` passes (budget, glossary, pointers, moved rules, person-owned invariants, prose).
- [x] Every fact the manual carried is still stated once: the trim shortens wording only, and the checks in `bash docs/tests/test-policy.sh` that read `DOCUMENTATION.md` pass.

## Signoff (human)

<!-- sb:hint  What only a person can judge (a screen, real hardware). In a
     plan these move into one human test at the end. Empty when a machine
     proves everything. -->

None — the tests prove everything.

## Notes

<!-- sb:hint  Optional: constraints, edge cases, gotchas, answered-question
     guidance that shapes how. -->

- Decided: the `chat <id>` prompt word cap that `test-policy.sh` also checks (1,116 > 1,100 words, in `lib.sh`) is out of scope, because it guards a prompt, not the manual; filed as #864.
- Decided: dropping the `./sprint.sh config` example line and the "work and crew leave it" clause on `Owner` keeps every fact, because the prose above the example says `config` shows and changes settings, and the glossary's **person-only task** says agents leave person work where it sits.

## References

<!-- sb:hint  Related docs or files, one path per line. -->

<!-- sb:hint  The readiness check adds ## Grounding here. Keep one line in it
     current with the files you expect to change, for example
     **Touching:** src/auth/login.ts, src/auth/session.ts -->

- `DOCUMENTATION.md`
- `docs/tests/test-manual-lean.sh`
- `docs/sprintbias/guides/doc-style.md`

## Grounding

**Touching:** DOCUMENTATION.md
**Uses:** docs/tests/test-manual-lean.sh, docs/tests/test-policy.sh
**Sources:** `DOCUMENTATION.md` (the user manual and its glossary, Words used here)
**Standards:** `docs/sprintbias/guides/doc-style.md` → plain, direct sentences; `CLAUDE.md` → Guiding principles 2 (minimize context cost)
**Terms:**
- None.
**Conflicts:**
- The Done when line asked for `test-policy.sh` to pass, but its one failure is the `chat <id>` prompt cap in `lib.sh`, not the manual → the manual's checks are scored here, and the prompt cap goes to #864.

<!-- sb:hint  After work only: copy these headings to column 0 (indented so an
     unworked task reads unfinished), then run ./sprint.sh proof <id> "<test>".

       ## Completed

       **Summary**: <one plain sentence: what changed>

       ### Files changed
       <one repo-relative product path per line>

       ### Decided
       - Decided: X, because Y

       ### Assumptions
       ### Doc follow-ups
-->

## Questions

**Status: COMPLETE**

### Already complete
- `DOCUMENTATION.md` is 2,500 words (`wc -w`). The uncommitted trim in the working tree shortened the intro `help` line, the readiness check, human test and crew glossary entries, rules 7 and 9, the plan line, the `Owner` field, the chat header, crew rules 3 and 4, and a fast-mode bullet, and it removed the bare `config` example.
- `bash docs/tests/test-manual-lean.sh`: 117 passed, 0 failed.
- `bash docs/tests/test-policy.sh`: 271 passed, 1 failed. The failure is the `chat <id>` prompt cap (1,116 words, in `lib.sh`), which #864 tracks. The checks that read `DOCUMENTATION.md` pass.
- Every trimmed fact is still stated once: `config` shows and changes settings (the prose above the example), agents leave person work (glossary **person-only task**), and the handoff writes what is done ("land what is done").

### Remaining work
None — the manual is within its cap. Run `./sprint.sh proof 843 "bash docs/tests/test-manual-lean.sh"` to land it.

### Questions for the developer
None — task is fully defined.

## Test log

- 2026-12-11 · proof failed: bash docs/tests/test-manual-lean.sh · exit 1 · failed all 3 runs

        FAIL: manual is 2507 words (> 2500)
      Results: 117 passed, 1 failed

## Completed

**Proof**: 2026-12-11 · bash docs/tests/test-manual-lean.sh · pass

**Breaker**: 17 cases tried · polish

**Polished**: 2026-12-11 · 5 fixed · 0 filed
