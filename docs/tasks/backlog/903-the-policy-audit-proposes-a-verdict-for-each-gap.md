# Task 903: The policy audit proposes a verdict for each gap

**Feature**: none
**Created**: 2026-12-11
**Plan**: 69
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-policy.sh
**Refined**: 0
**Reworked**: 0

## Problem

A client project's policy audit filed nine "Decide the <layer> guide gaps" tasks covering 82 rules, all for the person, with no suggested answer for any rule. The routing is right (the team owns its guides), but the person has to reason through every rule from scratch. The audit has the decision register and the code in front of it; it should propose the answer, so the person only reviews the ones they disagree with.

## Done when (automated)

- [ ] audit.md ## Standards says: for each gap, propose a verdict (adopt, adapt or keep ours) with a one-line reason drawn from the decision register, the project's guides or the code, and file the gaps of one layer as one task whose Done when lists each rule with its proposed verdict; the person accepts the list or changes the lines they disagree with. `bash docs/tests/test-policy.sh` checks the rule.
- [ ] A verdict the decision register already settles is applied in that task as Decided, not asked. `bash docs/tests/test-policy.sh`

## Signoff (human)

## Notes

- Decided: one task per layer stays, each carrying proposed verdicts, because the person reviews a short list faster than they answer open questions (bias for finishing: assume and record Decided).

## References

src/docs/sprintbias/guides/audit.md (## Standards)
docs/tests/test-policy.sh

## Grounding

**Touching:** src/docs/sprintbias/guides/audit.md, docs/tests/test-policy.sh, CHANGELOG.md
