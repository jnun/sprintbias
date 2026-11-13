# Task 472: Every worker follows one six-step loop: build, test, adjust, resolve, fix, submit

**Feature**: none
**Created**: 2026-10-12
**Docs**: none
**Plan**: 35
**From plan**: none
**Depends on**: #471
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-proof-loop.sh
**Refined**: 0
**Reworked**: 1

## Problem

The test loop every worker and crew member receives was a list of rules in no stated order, so an agent decided for itself when to test, when to fix and when to land. The person's settled order of work is: build what was defined, test what was built, adjust what fails, resolve known conflicts, fix all bugs, submit for review. Stating it once, in that order, is the fastest path and leaves nothing to re-decide.

## Done when (automated)

- [x] sprintbias_proof_rule states the loop as six numbered steps in that order, each carrying its existing rule (smallest outcome first; targeted tests and one assertion per case; Test log and audit the test first; resolve conflicts by best practice and record each; fix every known bug as deep as needed with ### Edges found; Summary and Proof line), within the 19-line budget. Proven by `bash docs/tests/test-proof-loop.sh`
- [x] work, crew and the breaker prompts still carry the loop (Test loop: header). Proven by `bash docs/tests/test-edge-cases.sh`, `bash docs/tests/test-finish-rule.sh`, `bash docs/tests/test-fast.sh`
- [x] DOCUMENTATION.md **Test loop** and help/work.md **Finish-first** each state the loop as build, test, adjust, resolve, fix, submit, in that order (the rule's header phrase, verbatim), and test-proof-loop.sh fails when either file or sprintbias_proof_rule drops that phrase. Proven by `bash docs/tests/test-proof-loop.sh`
- [x] The manual and help still pass the docs checks. Proven by `./sprint.sh validate --commands`, `bash docs/tests/run-all.sh`

## Signoff (human)

- Read DOCUMENTATION.md **Test loop** and `./sprint.sh help work`: the six steps read plainly and match what a worker prompt says.

## Notes

- Decided: step 4 names the conflicts an agent meets mid-task (the docs, a - Decided: line, a task in doing/), because those are the ones a worker can resolve; plan-level conflicts stay with plan think and the gate.
- Decided: the loop is a strict order rather than a guideline, because a fixed protocol saves the thinking an agent spends choosing one.

## References

docs/sprintbias/lib.sh
docs/sprintbias/help/work.md
DOCUMENTATION.md
docs/tests/test-edge-cases.sh
docs/tests/test-proof-loop.sh
docs/sprintbias/guides/doc-style.md

## Grounding

**Sources:** `docs/sprintbias/lib.sh` (sprintbias_proof_rule, line ~807: the loop every worker, crew and breaker prompt carries), `DOCUMENTATION.md` (user manual; **Test loop** paragraph ~line 208), `docs/sprintbias/help/work.md` (work help; **Finish-first** ~line 95), `docs/sprintbias/help/_registry` (command catalog), `docs/tests/test-proof-loop.sh` (proof-loop assertions via assert_contains).
**Standards:** `docs/sprintbias/guides/doc-style.md` → Voice, Plain Not Decorated, For Agents (short plain prose, no decoration); `CONTRIBUTING.md` → Making a change, step 3 (a help page change keeps help, DOCUMENTATION.md and validate in step); root `CLAUDE.md` → Development rules stay in development files (both docs ship: no ship.sh, src/, CONTRIBUTING or "this repo" in them).
**Terms:**
- None. The project has no glossary yet (LEXICON.md is task 486); "test loop", "Test log", "proof line" are used as DOCUMENTATION.md defines them.
**Conflicts:**
- Task vs current code: Done when item 3 was checked, but DOCUMENTATION.md **Test loop** and help/work.md **Finish-first** never name the six steps (only lib.sh:807 does), and no test checks them → unchecked the item; the work adds the phrase to both docs and an assertion to test-proof-loop.sh.
- help/work.md **Finish-first** says "implement → test → ## Completed → review/" (a four-step summary) vs the six-step rule → replace that chain with the six-step phrase so help and prompt agree.
- No glossary defines the loop's step names → use the rule's own wording; suggest adding "test loop" to LEXICON.md under task 486.
**Touching:** DOCUMENTATION.md, docs/sprintbias/help/work.md, docs/tests/test-proof-loop.sh, CHANGELOG.md

## Completed

**Summary**: Every worker now follows one six-step loop in order: build what was defined, test what was built, adjust what fails, resolve known conflicts, fix all bugs, submit for review.

Fixed in place during the heavymetal plan 69 crew run (2026-10-12), then filed so the record matches the code.

Rework round 1 (2026-10-28): DOCUMENTATION.md **Test loop** and help/work.md **Finish-first** now open with the rule's header phrase "build, test, adjust, resolve, fix, submit, in that order", and test-proof-loop.sh asserts that phrase in sprintbias_proof_rule, DOCUMENTATION.md and help/work.md. Checked the new assertion fails (113/114) when help/work.md drops the phrase. Tests run: test-proof-loop.sh (114/114), `./sprint.sh validate --commands` and `--docs` (clean), run-all.sh (53/53 scripts).

### Decided
- Decided: the manual paragraph names each step with its existing detail (Test log, audit first, conflicts, proof line) rather than a separate numbered list, because the manual stays prose and the numbered list already lives in the prompt.
- Decided: the phrase sits on one line in each doc, because the assertion is a fixed-string grep and a line wrap inside it would hide the match.

### Edges found
- Wrapping: a phrase split across lines escapes `grep -F`; both docs keep it on one line.
- Drop: removing the phrase from help/work.md fails the new assertion (checked, then restored).
- Coverage (breaker): the header phrase alone let a rule with a dropped or reordered step pass; test-proof-loop.sh now checks the six numbered steps appear once each in order, the manual's prose walks them in the same order, and the exec and both emit prompts carry step 6 (each new check seen failing under a mutation, then restored).

**Breaker**: 13 cases tried · 0 fixed · 0 filed · $0.45

**Proof**: 2026-10-28 · bash docs/tests/test-proof-loop.sh; bash docs/tests/test-edge-cases.sh; bash docs/tests/test-finish-rule.sh; bash docs/tests/test-fast.sh; ./sprint.sh validate --commands; bash docs/tests/run-all.sh · pass

### Files changed
docs/sprintbias/lib.sh
docs/sprintbias/help/work.md
DOCUMENTATION.md
docs/tests/test-edge-cases.sh
docs/tests/test-proof-loop.sh

## Rework (round 1)

**Why:** The third Done when item is checked but not met. `sprintbias_proof_rule` states the six-step loop correctly and every named test passes, but the two places a person reads about the loop still describe the older unordered version: DOCUMENTATION.md's **Test loop** paragraph and help/work.md's **Finish-first** line never name build, test, adjust, resolve, fix, submit, and no test checks them. So the manual and the prompt disagree, which is the drift this task was meant to close. One short pass on the docs, plus an assertion that keeps them in step, closes it.

**Improve:**
- [x] **Manual and help name the six steps** — DOCUMENTATION.md **Test loop** and help/work.md each state the loop as build, test, adjust, resolve, fix, submit, in that order, matching the steps in sprintbias_proof_rule, and a new assertion in test-proof-loop.sh fails when either file drops the ordered phrase (`bash docs/tests/test-proof-loop.sh`).
      Hint: DOCUMENTATION.md "**Test loop** (every worker)"; help/work.md "**Finish-first**"; docs/sprintbias/lib.sh sprintbias_proof_rule line 1. Decided: reuse the rule's header phrase "build, test, adjust, resolve, fix, submit" verbatim in both docs, because one wording makes one grep enough to keep the three surfaces in step.

## Questions

**Status: READY**

### Already complete
- `docs/sprintbias/lib.sh:806-830` sprintbias_proof_rule states "Test loop: build, test, adjust, resolve, fix, submit, in that order." with six numbered steps carrying each existing rule, within budget (Done when item 1).
- work, crew, emit and breaker prompts carry "Test loop:" (`test-proof-loop.sh` lines 129, 158, 166); `bash docs/tests/test-proof-loop.sh` passes 111/111 (Done when item 2).

### Remaining work
- DOCUMENTATION.md **Test loop** (~line 208): state the loop as "build, test, adjust, resolve, fix, submit, in that order", keeping the Test log, audit, Decided and proof detail.
- help/work.md **Finish-first** (~line 95): replace "implement → test → ## Completed → review/" with the same six-step phrase.
- test-proof-loop.sh: assert the phrase appears in lib.sh's rule, DOCUMENTATION.md and help/work.md.
- Run `bash docs/tests/test-proof-loop.sh`, `./sprint.sh validate --commands`, `bash docs/tests/run-all.sh`; grep both docs for `ship.sh`, `src/`, `CONTRIBUTING`, "this repo"; refresh the proof line and Files changed.

### Questions for the developer
None — task is fully defined.
