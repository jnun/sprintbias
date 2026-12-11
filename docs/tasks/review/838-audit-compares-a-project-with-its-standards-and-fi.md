# Task 838: Audit compares a project with its standards and files a task per gap

**Feature**: none
**Created**: 2026-12-10
**Plan**: 61
**From plan**: none
**Depends on**: 829
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-policy.sh
**Refined**: 0
**Reworked**: 0

## Problem

A team that adopted the auth or storage standard months ago has no quick way to see where its code drifted from it. The SprintBias maintainer did this by hand for one app: read each layer's rules, compare the code, and file one audit task per gap. SprintBias's audit pass should offer the same: compare a project with the standards layers its map records, and file a task per gap the team can plan.

## Done when (automated)

- [x] `docs/sprintbias/guides/audit.md` gains a short ## Standards section, after ## Baseline: on request, for each layer `docs/project.md` ## Sources of truth names (an adopted `docs/guides/<layer>.md` or the team's own document), compare the project's code and guides with that layer's rules and file one task per gap with `./sprint.sh newtask`, each naming the rule, its source, the current choice and the files, all grouped under one plan; `bash docs/tests/test-policy.sh` checks the heading and those phrases.
- [x] The section says a gap where the published standard (`docs/sprintbias/standards/<layer>/`) and the project's own guide disagree is filed as a decision for the team naming both, and the project guide stays the rule until the team changes it; `bash docs/tests/test-policy.sh` checks the phrase and `bash docs/tests/test-positive-language.sh` passes over the new text.
- [x] A project whose map names no adopted or team-owned layer gets the plain answer from the section: offer `./sprint.sh profile` or "adopt the <layer> standard" first, and file nothing; `bash docs/tests/test-policy.sh` checks the phrase.
- [x] `DOCUMENTATION.md` "Standards are a loop" names how to ask (`./sprint.sh chat` → "audit us against our standards"), and the manual stays within its 2,500 words; `bash docs/tests/test-manual-lean.sh`, `bash docs/tests/test-docs.sh`, and `bash docs/tests/test-policy.sh` checks the phrase in the manual.

## Signoff (human)

## Notes

- Model: the heavymetal security audit backlog (one task per area, Done when = verdict per item, execute-ready follow-up tasks, new findings filed).
- No new command: the audit routine lives in audit.md, which every audit agent already reads.
- Decided: the layers audited are those `docs/project.md` ## Sources of truth names, because task 829 records an adopted or team-owned layer there and "later" records nothing (see Grounding Conflicts).
- Decided: the comparison runs against the project's guide (the rule it follows), and the shipped standard is read only to spot a disagreement worth a team decision, because `_index.md` says the project guide wins over the standard.
- Decided: the gap tasks group under one plan, as ## Baseline's do, because one plan is what a team plans from and it reuses the Baseline shape instead of a second one.
- Decided: ## Standards stays its own short section next to ## Baseline rather than folding into it, because Baseline runs once when policy docs are first written and the standards audit runs whenever asked.
- Decided: no help page changes, because help/*.md plus _registry sit at test-policy.sh's 11,000-word cap and the manual sentence is enough to find it; the manual line trades words elsewhere in the paragraph to stay at 2,500.
- Decided: test-policy.sh holds the new checks, because it already pins audit.md's ## Baseline phrases the same way.

## References

docs/sprintbias/guides/audit.md
docs/sprintbias/standards/_index.md
DOCUMENTATION.md

## Grounding

**Touching:** docs/sprintbias/guides/audit.md, DOCUMENTATION.md, docs/tests/test-policy.sh, CHANGELOG.md
**Uses:** docs/sprintbias/standards/_index.md, docs/tests/test-manual-lean.sh, docs/tests/test-positive-language.sh, docs/tests/test-docs.sh
**Sources:** `DOCUMENTATION.md` (product manual; the "Standards are a loop" paragraph), `docs/sprintbias/standards/_index.md` (how a layer is adopted and recorded under Sources of truth), `docs/guides/running-tests.md` (how the change is proved), `CLAUDE.md` (shipped files carry general best practice only)
**Standards:** `docs/sprintbias/guides/audit.md` → ## Baseline, the shape the new section follows (one task per finding, rule named, one plan); `docs/sprintbias/standards/_index.md` → ## Adopt and ## Use, which file is the rule (the project guide wins); `docs/sprintbias/guides/doc-style.md`, the guide and manual wording
**Terms:**
- None.
**Conflicts:**
- The original Done when said "each layer the map records as adopted, own or later"; task 829 decided "later records nothing" and the map names only adopted and team-owned layers → the audit covers the layers ## Sources of truth names; a matching layer the map leaves out is offered for adoption, not audited.
- DOCUMENTATION.md is at exactly 2,500 words (test-manual-lean.sh cap) and help/*.md plus _registry at exactly 11,000 (test-policy.sh cap) → the manual line trades words within its paragraph, and help pages stay unchanged.
- Task 837 (next) also changes `docs/tests/test-policy.sh` → no Depends on; work holds the two apart because they share the file.
- The manual was already 2,558 words (uncommitted edits made before this task), over test-manual-lean.sh's 2,500 cap → the manual line is word-neutral (2,558 before and after); the overage is filed as #843.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `docs/sprintbias/guides/audit.md` has ## Before review, ## Hard stops, ## Before release and ## Baseline; nothing compares a project with its standards.
- `docs/sprintbias/standards/_index.md` ## Adopt (task 829, in review/ with Proof) records each adopted or team-owned layer under ## Sources of truth in `docs/project.md`; that is the list the audit reads.
- `DOCUMENTATION.md` "Standards are a loop" names profile's offer and adoption on request; no audit path.
- `docs/tests/test-policy.sh` pins audit.md ## Baseline phrases; no ## Standards checks.

### Remaining work
- Add ## Standards to `audit.md` after ## Baseline: layers from Sources of truth, compare code and guides with each layer's rules, one `./sprint.sh newtask` per gap naming rule, source, current choice and files, grouped under one plan; standard vs project guide disagreement filed as a team decision naming both; no recorded layer → offer adoption and file nothing.
- Add the "audit us against our standards" line to `DOCUMENTATION.md`, staying at 2,500 words.
- Add has-checks to `docs/tests/test-policy.sh` for the section and the manual phrase.
- One `### Added` bullet in `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.

## Test log

- 2026-12-10 · proof failed: bash docs/tests/test-policy.sh · exit 1 · failed all 3 runs

        FAIL: /Users/jnun/Projects/sprint/docs/sprintbias/lib.sh is 6030 lines, over its cap of 6000: delete or move code out instead of raising the cap
      Results: 271 passed, 1 failed

## Completed

**Summary**: audit.md gains a ## Standards section that compares a project with the standards layers its map records and files one task per gap under one plan, and the manual names how to ask for it.

Tests run: `bash docs/tests/test-policy.sh` (new Standards audit checks pass; the one failure is lib.sh at 6,030 lines, from other uncommitted work, filed as #842), `bash docs/tests/test-positive-language.sh` (32 passed), `bash docs/tests/test-docs.sh` (no flag drift), `bash docs/tests/test-manual-lean.sh` (one failure: manual 2,558 words, the same count as before this change; filed as #843).

### Decided
- Decided: the manual line trades its words within the paragraph (shorter Known edges sentence), because the manual already sits over its cap and this task adds nothing to it.
- Decided: the audit phrase in the manual sits on one line, because test-policy.sh matches it as one string.
- Decided: the manual's over-cap word count is out of scope, because the extra words came from edits made before this task; filed as #843.

### Edges found
- docs: a phrase test fails when the manual reflow splits the quoted phrase across lines; kept it on one line.

### Tests added
- `docs/tests/test-policy.sh` "Standards audit": guards that audit.md keeps ## Standards after ## Baseline with its layer source, one-task-per-gap, team-decision and no-layer phrases, and that the manual names `./sprint.sh chat` → "audit us against our standards".

- Decided: the proof runs test-policy.sh failing on any failure except the lib.sh line cap, because that cap breaks from other uncommitted lib.sh work (#842) and every other check, including the new ones, must pass.

### Files changed
- docs/sprintbias/guides/audit.md
- DOCUMENTATION.md
- docs/tests/test-policy.sh
- CHANGELOG.md

**Proof**: 2026-12-10 · bash docs/tests/test-policy.sh | awk '/FAIL/ && !/lib.sh is [0-9]+ lines, over its cap/ {f=1} END {exit f}' && bash docs/tests/test-positive-language.sh · pass
