# Task 481: Idea and feature outlines speak owner language

**Feature**: none
**Created**: 2026-10-22
**Docs**: docs/ideas/super-newb-get-started.md
**Plan**: 36
**From plan**: none
**Depends on**: none
**Dependents**: 479
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-create-idea.sh docs/tests/test-create-feature.sh
**Refined**: 0
**Reworked**: 0


## Problem

The idea template, its session and its demo talk like a startup coach (Spark,
Landscape, The Bet, Stress Test, pre-mortem, divergent and convergent, "eight
phases"). The feature template and session talk like an engineer (User
Stories, Functional Requirements, Acceptance Criteria). An owner stops to
translate every heading, which breaks the common-language rule, and `start`
(task 479) writes its outline from this template. The outlines need plain
headings an executive reads at a glance, with the same rigor underneath.

## Done when (automated)

- [ ] `docs/ideas/.TEMPLATE-idea.md` uses plain headings in this order: What it
  is · Who it's for · The problem today · What already exists · Ways we could do
  it · What we'll try first, and why · What could go wrong · First version /
  Later · Pieces to build, and has a `**Sources:**` line under the header for
  `start` to fill. The words Phase, Spark, Bet, Landscape, Stress Test,
  pre-mortem, divergent and convergent are gone from the template
  (`bash docs/tests/test-create-idea.sh` updated).
- [ ] `ai/feynman-method.md` and the `create-idea.sh` prompt and its `Next:` line
  use the same headings and keep every check the phases made: real people with
  a real cost, at least three options, one failure mode with a response, a hard
  first-version line (`test-create-idea.sh`).
- [ ] `docs/features/.TEMPLATE-feature.md`, `ai/feature-creation.md` and the
  `create-feature.sh` prompt read in owner language: What it is · Who uses it ·
  What they can do ("A customer can…") · How we'll know it works · Not in this
  version. Testable wording carries through to tasks (`bash
  docs/tests/test-create-feature.sh` updated).
- [ ] `help/newidea.md`, `help/newfeature.md`, `DOCUMENTATION.md` and the
  `learning/newidea.py` demo match the new names (`./sprint.sh validate --docs`,
  `bash docs/tests/test-learning-demos.sh`, `bash docs/tests/run-all.sh`).

## Signoff (human)

- [ ] Read a fresh idea template and feature template as a non-engineer: no
  heading needs translating.

## Notes

- Decided: existing idea and feature files keep their old headings. Nothing
  parses them, so no migration.
- Check `check-alignment.sh` and anything else that greps feature section names
  before renaming them.
- Plain text, no decoration (guides/doc-style.md).

## References

docs/ideas/.TEMPLATE-idea.md
docs/features/.TEMPLATE-feature.md
docs/sprintbias/ai/feynman-method.md
docs/sprintbias/ai/feature-creation.md
docs/sprintbias/scripts/create-idea.sh
docs/sprintbias/scripts/check-alignment.sh

## Plan Think

- Verdict: KEEP. The problem is real, and the task left out three shipped
  surfaces that carry the same names. `docs/ideas/.TEMPLATE-idea.md:18-134` still has "Phase 1: The
  Spark" through "Ready to Graduate?", `docs/features/.TEMPLATE-feature.md:14-28`
  has User Stories, Requirements and Acceptance Criteria, and the old names also
  live in `create-feature.sh:91-103`, `create-idea.sh:50`
  ("Work through the eight phases") and `learning/newidea.py:7,166-213`. Those
  three are now in Done when; leaving them would ship mixed vocabulary.
- Checked for parsers before the rename: `check-alignment.sh:60-75` reads any
  `## ` heading followed by a `**Status**` line and names no section, so the
  rename is safe and the Notes' no-migration call stands.
- Platform Architect: one vocabulary across template, prompt, demo and manual,
  or the next edit reintroduces drift.
- Experience Officer: the outline is the newcomer's first artifact, so its
  headings are the product.
- Tension and resolution: rigor versus plain words. The checks stay, only the
  labels change. Added the `**Sources:**` line so 479 has a fixed place to name
  the intake folder.
- Lens: elegant design (one vocabulary) and common language.

