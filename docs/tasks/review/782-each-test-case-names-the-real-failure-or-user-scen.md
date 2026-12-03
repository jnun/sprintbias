# Task 782: Each test case names the real failure or user scenario it guards

**Feature**: none
**Created**: 2026-12-02
**Plan**: 53
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Size**: small
**Tests**: docs/tests/test-policy.sh
**Refined**: 0
**Reworked**: 0

## Problem

Some test cases guard no failure that ever happened and no scenario a person meets. They cost time on every run and teach nothing when they fail. Each case should say what real failure or user scenario it guards.

## Done when (automated)

- [x] `docs/sprintbias/guides/test.md` ## Proving work says, in one rule: each test case names, in one line, the real failure or user scenario it guards (a `- fail:` line, a breaker case, a bug report, or a step a person takes), never a guess about what might break. test-policy.sh asserts that wording. `bash docs/tests/test-policy.sh`
- [x] The worker prompt (`sprintbias_proof_rule`) and the breaker/polish attack text (`sprintbias_break_attack`, shared by the breaker and every polish lane) each point at that rule by name (test.md ## Proving work) when they add a test case; test-policy.sh asserts the pointer in the built work prompt and in the polish rule. `bash docs/tests/test-policy.sh`
- [x] The work prompt stays under its word caps in test-policy.sh (below 1155 words). `bash docs/tests/test-policy.sh`

## Signoff (human)

- [ ] Read the new test cases a plan adds: each one's name or comment says which failure or user step it guards.

## Notes

- Decided: the rule applies to new cases, and plan close trims old ones as it touches them, because a suite-wide rewrite would be one large sweep.
- Decided: sharpen the existing test.md ## Proving work bullet ("Write a new test from a real failure … and name it in the test") in place rather than add a second rule, because one source per rule and the bullet already holds half of it; add the user-scenario half and the one-line naming.
- Decided: prove it with `test-policy.sh`, not `test-docs.sh`, because test-docs.sh only checks help-page flags against scripts, while test-policy.sh already asserts test.md wording and the built work prompt.
- Decided: the prompts carry a pointer (test.md ## Proving work), not the rule's text, because the judgment lives once in the phase guide and the work prompt has a word cap.

## References

docs/sprintbias/guides/test.md
docs/sprintbias/lib.sh
docs/sprintbias/scripts/polish-lib.sh
docs/tests/test-policy.sh

## Grounding

**Touching:** docs/sprintbias/guides/test.md, docs/sprintbias/lib.sh, docs/tests/test-policy.sh, CHANGELOG.md
**Uses:** docs/sprintbias/scripts/polish-lib.sh, docs/sprintbias/scripts/work.sh

**Sources:** `docs/guides/running-tests.md` (the project's test ladder; wins over test.md here), `CONTRIBUTING.md` (change steps: a lib.sh prompt fragment carries the output contract and a `sprintbias_policy` line, the judgment lives once in the phase guide; keep test-policy.sh under its word cap), `CHANGELOG.md` (user-facing change log).
**Standards:** `docs/sprintbias/guides/test.md` → ## Proving work and ## Rule format (a rule is one top-level bullet in plain words); `docs/sprintbias/guides/doc-style.md` for the wording; `CLAUDE.md` → Guiding principles 2 and 4 (minimize context cost, instruct positively).
**Terms:**
- **breaker** — a fresh agent that tries to break work in review, one per area in a plan's polish pass.
**Conflicts:**
- The brief named `test-docs.sh` as proof, but it checks help flags only, never guide or prompt text → proof moves to `test-policy.sh`, which already asserts test.md wording and the built prompts.
- test.md ## Proving work already holds a "write a new test from a real failure and name it" rule → the work sharpens that bullet in place instead of adding a second one.
- #781 also edits the worker prompt in `lib.sh` (`sprintbias_proof_rule`) → the two share a file and run in sequence; no prerequisite either way.

## Questions

**Status: READY**

### Already complete
- `docs/sprintbias/guides/test.md` ## Proving work: "Write a new test from a real failure (a `- fail:` line from a person, a breaker case, a bug report) and name it in the test, never from a guess about what might break." Covers the real-failure half; lacks the user-scenario half and the one-line-per-case naming.
- Checked `sprintbias_proof_rule` (worker prompt, lib.sh), `sprintbias_break_attack` (breaker and polish lanes, lib.sh, used by polish-lib.sh `sprintbias_polish_rule`): both point at test.md ## Edge cases, neither at the naming rule.
- `test-docs.sh` checks help-page flags only; `test-policy.sh` asserts test.md text and the work prompt (word caps at 70% of 1676 and below 1155).

### Remaining work
- Sharpen the test.md ## Proving work bullet: each test case names, in one line, the real failure or user scenario it guards.
- Point `sprintbias_proof_rule` and `sprintbias_break_attack` at test.md ## Proving work when they add a test case.
- Assert the wording and both pointers in `test-policy.sh`; keep the work prompt under its caps.
- One `### Changed` bullet under `## Unreleased` in CHANGELOG.md.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: test.md ## Proving work now says each test case names, in one line, the real failure or user scenario it guards, and the worker, breaker and polish prompts point at that rule. Tests run: `bash docs/tests/test-policy.sh` (252 pass), `bash docs/tests/test-proof.sh` (407 pass), `bash docs/tests/test-finish-rule.sh` (149 pass), `bash docs/tests/test-polish-routing.sh` (43 pass), `bash docs/tests/test-commands.sh` (pass).

### Decided
- Decided: the worker pointer reads "- Name what each new test guards (test.md ## Proving work).", and the aside "(a pass writes the **Proof**: line; its dependents may start)" leaves the proof line to make room, because the proof rule stays at its 181-word cap from #781, no test pins the aside, and `help proof` already says what a pass writes.
- Decided: the breaker/polish pointer sits inside `sprintbias_break_attack`'s write-tests bullet, because that one fragment reaches the breaker and every polish lane, so one edit covers both.
- Decided: the 5-line comment on `sprintbias_run_bounded` in lib.sh is tightened to 3 lines with the same contract, because test-policy.sh's comment-contract check failed on it and blocked this task's proof; it was not this task's code (uncommitted work from an earlier session) and no other task was in doing/.

### Edges found
- word cap: the proof rule sat at 180 of 181 words, so any pointer needed an equal trim; `"in review, unproven"` is pinned by test-proof.sh and stays.

**Proof**: 2026-12-02 · bash docs/tests/test-policy.sh && bash docs/tests/test-proof.sh · pass

### Files changed
- docs/sprintbias/guides/test.md
- docs/sprintbias/lib.sh
- docs/tests/test-policy.sh
- CHANGELOG.md

## Test log
- `bash docs/tests/test-policy.sh` — "lib.sh comment blocks are 1-3 line contracts" failed on lib.sh `sprintbias_run_bounded` (5-line comment, pre-existing); fixed as decided above.
- `bash docs/tests/test-proof.sh` — "Unproven label" failed after a first trim dropped the "in review, unproven" sentence; restored it and trimmed the Proof aside instead.

