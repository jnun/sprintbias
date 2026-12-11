# Task 837: The readiness check grounds design calls in the matching standard

**Feature**: none
**Created**: 2026-12-10
**Plan**: 61
**From plan**: none
**Depends on**: 829
**Size**: small
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-policy.sh
**Refined**: 0
**Reworked**: 0

## Problem

Profile now offers each standards layer that matches the stack: adopt it, point at the team's own document, or later (#829). An adopted or team-owned layer gets one line under ## Sources of truth in `docs/project.md`; a layer left for later gets no line. build.md ## Grounding still says only "follow a written rule, or write one from the matching reference", so a task touching auth grounds the same way whether the team adopted the auth standard, keeps its own, or has none yet. The readiness check should ground each design call in the project's choice: the document the map names is the rule, and a layer the map leaves out grounds in the standard itself, named on the **Standards:** line.

## Done when (automated)

- [x] build.md ## Grounding, Standards bullet, says: a layer the map names under ## Sources of truth (adopted guide or the team's own document) is the rule for that layer; a layer the map leaves out names `docs/sprintbias/standards/<layer>/` on the **Standards:** line and writes the project rule from it; `bash docs/tests/test-policy.sh` asserts both phrases in build.md and keeps build.md at most 60 lines.
- [x] The gate's grounding prompt still sends the agent to build.md ## Grounding for that rule (one source, no copy in `gate-lib.sh`); `bash docs/tests/test-policy.sh`.
- [x] The rule reads positively and stays general (no stack names beyond the `<layer>` folder pattern); `bash docs/tests/test-positive-language.sh`.

## Signoff (human)

None — the tests prove it.

## Notes

- Depends on #829 (in review/ with proof) for the ## Stacks table, the Adopt routine and the Sources of truth layer lines.
- Decided: the layer choice is read from ## Sources of truth, not ## Policy, because #829 records adopted and own layers there (for example an **Auth:** line pointing at docs/guides/auth.md, adopted from the auth standard) and keeps ## Policy to Build, Test and Audit.
- Decided: "later" is read as the layer's absence from ## Sources of truth, because #829 records nothing for later; a layer never offered (no stack row) grounds the same way.
- Decided: the fixture readiness run with the stub CLI is dropped, because the gate prompt references build.md ## Grounding rather than inlining it, and a stub cannot show what a live agent writes; test-policy.sh asserts the rule text instead.
- Decided: the edit lands in build.md's existing Standards bullet (one or two sentences), because build.md sits at 43 of its 60-line cap and the rule refines that bullet's "No rule exists" step.

## References

docs/sprintbias/guides/build.md
docs/sprintbias/standards/_index.md
docs/sprintbias/scripts/gate-lib.sh
docs/tasks/review/829-profile-offers-the-matching-standards-adopt-one-or.md
docs/tests/test-policy.sh

## Grounding

**Touching:** docs/sprintbias/guides/build.md, docs/tests/test-policy.sh, CHANGELOG.md
**Uses:** docs/sprintbias/standards/_index.md, docs/sprintbias/scripts/gate-lib.sh, docs/tests/test-positive-language.sh
**Sources:** `docs/sprintbias/guides/build.md` (how we build, ## Grounding), `docs/sprintbias/standards/_index.md` (layers, ## Adopt and the Sources of truth line it writes), `docs/guides/running-tests.md` (test ladder)
**Standards:** `docs/sprintbias/standards/_index.md` → ## Adopt (the map line form an adopted or own layer takes); `CLAUDE.md` → Guiding principles 2 and 4 (context cost, positive instruction)
**Terms:**
- None.
**Conflicts:**
- The task said the layer choice lives in `docs/project.md` ## Policy as `auth: later`; #829 records adopted and own layers under ## Sources of truth and records nothing for later → the rule reads ## Sources of truth and treats an absent layer as later (Notes).
- The second outcome named `docs/tests/test-dep-work.sh`, which covers work's hold path, not the gate prompt → the check lives in `docs/tests/test-policy.sh`.

## Questions

**Status: READY**

### Already complete
- #829 (review/, proven): `_index.md` ## Stacks and ## Adopt, and the profile prompt that writes `**<Layer>:**` lines under ## Sources of truth for adopted and own layers (`profile.sh`, `_STANDARDS_OFFER`).
- build.md ## Grounding already routes a missing rule to `docs/sprintbias/standards/` via `_index.md`; `gate-lib.sh` `sprintbias_grounding_rule` already points the gate at build.md ## Grounding.
- None of the three outcomes is met: build.md does not yet tie the rule to the map's Sources of truth line or name `docs/sprintbias/standards/<layer>/` on the **Standards:** line, and test-policy.sh has no assertion for it.

### Remaining work
- Sharpen build.md's Standards bullet: a layer named under ## Sources of truth is the rule; a layer the map leaves out names `docs/sprintbias/standards/<layer>/` on **Standards:** and writes the project rule from it.
- Add test-policy.sh assertions for both phrases and that `sprintbias_grounding_rule` still points at build.md ## Grounding.
- Run `bash docs/tests/test-policy.sh` and `bash docs/tests/test-positive-language.sh`; add a CHANGELOG ### Changed bullet.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: build.md's Grounding Standards bullet now grounds each design call in the map's choice: a layer named under ## Sources of truth is the rule, and a layer the map leaves out names docs/sprintbias/standards/<layer>/ on the **Standards:** line and writes the project rule from it.

Tests run: `bash docs/tests/test-policy.sh` (265 passed), `bash docs/tests/test-positive-language.sh` (32 passed).

### Decided
- Decided: the "map leaves the layer out" case folds into the existing "No rule exists" step instead of a new sentence, because both write the project rule from the shipped standard; build.md stays at 43 lines.
- Decided: the gate check asserts `sprintbias_grounding_rule` names build.md ## Grounding and that gate-lib.sh carries no copy of the layer rule, because one source keeps the gate and build.md from drifting.

### Edges found
- context cost: test-policy.sh's 11000-word help cap was already met at HEAD, so #810's `--fixes` help text pushed it over; #810 trimmed help/newtask.md to fit (noted there).

### What each new test guards
- test-policy.sh "build.md: a mapped layer is the rule" and "an unmapped layer names its standard": the two grounding phrases stay in build.md.
- test-policy.sh "the gate's grounding rule points at build.md ## Grounding" and "gate-lib.sh holds no copy of the layer rule": one source for the rule.

### Files changed
- docs/sprintbias/guides/build.md
- docs/tests/test-policy.sh
- CHANGELOG.md

### Doc follow-ups
- `docs/sprintbias/guides/build.md` — edited in this task, as its Done when asks; a person should confirm the wording, as build.md is a policy doc.

**Proof**: 2026-12-10 · bash docs/tests/test-policy.sh; bash docs/tests/test-positive-language.sh · pass
