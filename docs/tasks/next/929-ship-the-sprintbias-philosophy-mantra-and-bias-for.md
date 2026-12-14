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

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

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

- [ ] Goal (the philosophy ships where agents already read it): `DOCUMENTATION.md` opens (after the intro paragraph) with the mantra and the three Bias for done points, plus one line that every change runs the five steps in `docs/sprintbias/guides/build.md`; `test-docs.sh` checks the mantra and the three points by their exact text: `bash docs/tests/test-docs.sh`
- [ ] The `Decided:` rule is said once: manual rule 6 points at Bias for done point 1 in place of repeating it, and `test-docs.sh` finds `Record each assumption as` exactly once in `DOCUMENTATION.md`: `bash docs/tests/test-docs.sh`
- [ ] `docs/sprintbias/guides/build.md` `## Five steps, in order` holds the five steps above as its first five bullets, in order; `test-policy.sh`'s first-five-bullets check and owner check expect the new wording: `bash docs/tests/test-policy.sh`
- [ ] The `plan think` prompt still reaches the steps by pointer and names them: `bash docs/tests/test-five-steps.sh`
- [ ] Root `CLAUDE.md` `## How we work` carries the same five steps, worded as above, so dev and product say it once each the same way; `test-five-steps.sh` checks the five step names appear in order in both files: `bash docs/tests/test-five-steps.sh`
- [ ] `test-five-steps.sh`'s "no copy of the steps' text" checks look for the new step wording (`Keep a requirement only if`, `Use the fewest parts`), so plan think still reaches the steps only by pointer: `bash docs/tests/test-five-steps.sh`
- [ ] The shipped files carry no development rule: the existing ship-grep checks pass on the new text (`test-manual-lean.sh` for `DOCUMENTATION.md`, `test-policy.sh` for `build.md`): `bash docs/tests/test-manual-lean.sh`, `bash docs/tests/test-policy.sh`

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

<!-- sb:hint  Related docs or files, one path per line. -->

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

<!-- sb:hint  The readiness check adds ## Grounding here. Keep one line in it
     current with the files you expect to change, for example
     **Touching:** src/auth/login.ts, src/auth/session.ts -->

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
