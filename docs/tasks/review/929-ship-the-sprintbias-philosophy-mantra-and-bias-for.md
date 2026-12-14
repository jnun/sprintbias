# Task 929: Ship the SprintBias philosophy: mantra and bias for done in the manual, the five steps reworded in build.md

**Feature**: none
**Created**: 2026-12-13
**Plan**: 72
**From plan**: none
**Depends on**: 928
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-policy.sh, bash docs/tests/test-five-steps.sh, bash docs/tests/test-docs.sh, bash docs/tests/test-manual-lean.sh
**Refined**: 0
**Reworked**: 0

## Problem

SprintBias has no one-line philosophy, and its five steps are worded as a dev-repo habit. Every agent reads `DOCUMENTATION.md` through the install pointer, and every build, `plan think` and work session reads the five steps from `docs/sprintbias/guides/build.md`. Put the philosophy where those agents already read it, said once in each place, so it shapes every run at no extra context cost.

The approved text (keep the wording as written):

Mantra: **Agents finish it. People judge it. Every change leaves it smaller.**

Bias for done:
1. Act on what you know. Record each assumption as `Decided:` and keep moving.
2. Build it right the first time: follow the project's rules, then published best practice.
3. Agents build, test and repair until everything passes. People see only passing work, and they judge the live result and make the ship call.

Clear, simple, smaller. Run every change through these steps, in order:
1. **Question.** Keep a requirement only if it names the failure it prevents and its owner.
2. **Delete.** If about one deletion in ten never comes back, delete more.
3. **Simplify.** Use the fewest parts, one way to do each thing, and plain words.
4. **Speed up.** Fix or delete any slow or flaky check.
5. **Automate.** Turn each repeated decision into a script, check or template.

## Done when (automated)

- [x] Goal (the philosophy ships where agents already read it): `DOCUMENTATION.md` opens (after the intro paragraph) with the mantra and the three Bias for done points, plus one line that every change runs the five steps in `docs/sprintbias/guides/build.md`; `test-docs.sh` checks the mantra and the three points by their exact text: `bash docs/tests/test-docs.sh`
- [x] The `Decided:` rule is said once: manual rule 6 points at Bias for done point 1 in place of repeating it, and `test-docs.sh` finds `Record each assumption as` exactly once in `DOCUMENTATION.md`: `bash docs/tests/test-docs.sh`
- [x] `docs/sprintbias/guides/build.md` `## Five steps, in order` holds the five steps above as its first five bullets, in order; `test-policy.sh`'s first-five-bullets check and owner check expect the new wording: `bash docs/tests/test-policy.sh`
- [x] The `plan think` prompt still reaches the steps by pointer and names them: `bash docs/tests/test-five-steps.sh`
- [x] Root `CLAUDE.md` `## How we work` carries the same five steps, worded as above, so dev and product say it once each the same way; `test-five-steps.sh` checks the five step names appear in order in both files: `bash docs/tests/test-five-steps.sh`
- [x] `test-five-steps.sh`'s "no copy of the steps' text" checks look for the new step wording (`Keep a requirement only if`, `Use the fewest parts`), so plan think still reaches the steps only by pointer: `bash docs/tests/test-five-steps.sh`
- [x] The shipped files carry no development rule: the existing ship-grep checks pass on the new text (`test-manual-lean.sh` for `DOCUMENTATION.md`, `test-policy.sh` for `build.md`): `bash docs/tests/test-manual-lean.sh`, `bash docs/tests/test-policy.sh`

## Signoff (human)

- [ ] The mantra, Bias for done and the reworded steps read well at the top of `DOCUMENTATION.md` and in `build.md`.

## Notes

- Decided: the steps live once in `build.md` (read by every build and plan think run) and the mantra and Bias for done live once in `DOCUMENTATION.md` (read by every agent via the install pointer), because saying each once keeps context cost low.
- Decided: keep "Delete" as the step name, because "audit" is a command name and "streamline" overlaps Simplify.
- Decided: manual rule 6 keeps its non-chat half (decide each open call by best practice …) and points at Bias for done point 1 for the `Decided:` record, because point 1 says the rule once and rule 6 adds only where it applies.
- Consequence: every agent reading the manual sees the mantra "Agents finish it. People judge it. Every change leaves it smaller." and the three Bias for done points, and every build reads the five steps in the new wording, was no stated philosophy and the steps "Question the requirement, and name its owner … Automate last", because the person approved this text for plan 72.
- Decided: the person approved the edits to the governing sources `build.md` and `CLAUDE.md` ## How we work (the approved text above), so the worker makes them here, not as Doc follow-ups.
- Decided: the CHANGELOG gets one `### Changed` bullet under `## Unreleased`, because the manual and build.md ship.
- Runs after #928, which also edits `build.md` and `test-policy.sh`, so same-file work runs in sequence.

## References

DOCUMENTATION.md
docs/sprintbias/guides/build.md
docs/sprintbias/scripts/plan-think.sh
docs/tests/test-policy.sh
docs/tests/test-five-steps.sh
CLAUDE.md

## Grounding

**Touching:** DOCUMENTATION.md, docs/sprintbias/guides/build.md, CLAUDE.md, CHANGELOG.md, docs/tests/test-policy.sh, docs/tests/test-five-steps.sh, docs/tests/test-docs.sh
**Uses:** docs/sprintbias/scripts/plan-think.sh, docs/tests/test-manual-lean.sh
**Sources:** `DOCUMENTATION.md` (product manual for users' projects), `CLAUDE.md` (agent instructions the project owns; Build policy), `docs/sprintbias/guides/build.md` (the shipped build policy every build and plan think run reads)
**Standards:** `docs/sprintbias/guides/doc-style.md` → ## Instructions, for the new manual and build.md lines; `CLAUDE.md` → Guiding principles 2 (minimize context cost), for saying each piece once; `CLAUDE.md` → "Development rules stay in development files", for the ship-grep on `DOCUMENTATION.md` and `build.md`.
**Terms:**
- None.
**Conflicts:**
- `test-policy.sh` lines 41–45 pin the old step wording ("Question the requirement, and name its owner") → update both checks to the new first five bullets and the new owner phrase ("names the failure it prevents and its owner").
- `test-five-steps.sh` lines 74–75 guard against a copy of the old step text in the plan think prompt → retarget them at the new wording so the guard still bites.
- `CLAUDE.md` ## How we work and `build.md` are governing sources → the person approved the text in ## Problem, so they change here.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `DOCUMENTATION.md` has no mantra or Bias for done; rule 6 still carries the full `- Decided: X, because Y` wording.
- `docs/sprintbias/guides/build.md` ## Five steps, in order holds the old wording (lines 9–13).
- `CLAUDE.md` ## How we work holds the old wording.
- `test-policy.sh` and `test-five-steps.sh` pin the old wording; `test-docs.sh` has no mantra check.
- `plan-think.sh` reaches the steps by pointer (line 272), which stays.

### Remaining work
- Add the mantra, the three Bias for done points and the five-steps pointer line after the manual's intro; trim rule 6 to point at point 1.
- Replace build.md's five step bullets and CLAUDE.md ## How we work with the approved wording.
- Update `test-policy.sh` (first-five and owner checks), `test-five-steps.sh` (no-copy guards, step names in order in build.md and CLAUDE.md), and `test-docs.sh` (mantra, three points, `Record each assumption as` once).
- One CHANGELOG `### Changed` bullet; run the four Tests scripts.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The manual now opens with the mantra, the three Bias for done points and a pointer to the five steps; build.md and CLAUDE.md carry the five steps in the approved wording; manual rule 6 points at Bias for done point 1; and the tests check all of it.

### Decided
- Consequence: every agent reading the manual sees the mantra "Agents finish it. People judge it. Every change leaves it smaller." and the three Bias for done points, and every build reads the five steps in the new wording, was no stated philosophy and the steps "Question the requirement, and name its owner … Automate last", because the person approved this text for plan 72.
- Decided: the philosophy sits between the intro paragraph and the States/Actions block, because the Done when places it after the intro and the States block still opens before ## How it works.
- Decided: the line "Clear, simple, smaller. Run every change through these steps, in order:" leads the steps in build.md and CLAUDE.md, and the manual's pointer line reads "Every change runs the five steps in `docs/sprintbias/guides/build.md`, in order.", because the approved text leads the steps with it and the manual says them only by pointer.
- Decided: rule 6 reads "record it by Bias for done point 1 as `- Decided: X, because Y`", because it keeps the record's format, which test-fast.sh and readers rely on, without saying the rule twice.
- Decided: the step bullets keep their bold names in build.md (`- **Question.** …`), because they match the approved text and let one check compare step names across build.md and CLAUDE.md.
- Decided: the manual checks live in test-docs.sh as DRIFT entries, following that file's existing task-854 guard.

### Edges found
- Missing file: `CLAUDE.md` is git-ignored, so a fresh clone has none; test-five-steps.sh skips its CLAUDE.md comparison when the file is absent rather than failing.
- Mutation: dropping a word from the mantra fails test-docs.sh; renaming CLAUDE.md's "Speed up" step fails test-five-steps.sh.

### Checks run
- bash docs/tests/test-policy.sh — 354 passed
- bash docs/tests/test-five-steps.sh — pass
- bash docs/tests/test-docs.sh — pass
- bash docs/tests/test-manual-lean.sh — 114 passed
- Neighbors that read the manual's rule 6: test-fast.sh (135 passed), test-finish-rule.sh (146 passed)

### New tests guard
- test-docs.sh (task 929 block): the mantra, the three points and the pointer line, word for word, at the manual's top; `Record each assumption as` appears once; rule 6 points at Bias for done.
- test-policy.sh: build.md's first five bullets are the new steps, and the owner phrase.
- test-five-steps.sh: plan think's prompt holds no copy of the new step text; build.md and CLAUDE.md name the five steps in the same order.

### Files changed
- DOCUMENTATION.md
- docs/sprintbias/guides/build.md
- CLAUDE.md
- CHANGELOG.md
- docs/tests/test-policy.sh
- docs/tests/test-five-steps.sh
- docs/tests/test-docs.sh

### Note for the person
- `CLAUDE.md` is git-ignored here, so its ## How we work edit lives only in this checkout and will not show in `git status`.

### Rules checked
- Governing sources go under Doc follow-ups — pass: the person approved the build.md and CLAUDE.md edits, recorded as a Decided: line (task ## Notes; docs/sprintbias/guides/build.md:42)
- Record each call as a Decided: line — pass (DOCUMENTATION.md:12, DOCUMENTATION.md:86)
- Development rules stay out of shipped files — pass: the ship-grep finds only the existing `src/` example paths (DOCUMENTATION.md:97)
- Each check fails when its behavior breaks — pass: mutations of the mantra placement, a second `Record each assumption as`, swapped steps, a renamed CLAUDE.md step and a step copied into plan think each fail (docs/tests/test-docs.sh:157, docs/tests/test-policy.sh:42, docs/tests/test-five-steps.sh:74)
- Each test sets up what it needs — pass: the CLAUDE.md check skips when the file is absent (docs/tests/test-five-steps.sh:206)
- Each test case names what it guards — pass (docs/tests/test-docs.sh:157, docs/tests/test-five-steps.sh:201)

**Breaker**: 14 cases tried · 0 fixed · 0 filed · $0.64

**Proof**: 2026-12-13 · bash docs/tests/test-policy.sh; bash docs/tests/test-five-steps.sh; bash docs/tests/test-docs.sh; bash docs/tests/test-manual-lean.sh · pass
