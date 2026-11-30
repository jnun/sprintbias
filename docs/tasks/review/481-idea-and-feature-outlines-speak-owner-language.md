# Task 481: Idea and feature outlines speak owner language

**Feature**: none
**Created**: 2026-10-22
**Docs**: docs/ideas/super-newb-get-started.md
**Plan**: 36
**From plan**: none
**Depends on**: none
**Held**: fix #698
**Dependents**: 479, 480
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-create.sh
**Refined**: 0
**Reworked**: 0
**Touching:** docs/ideas/.TEMPLATE-idea.md, docs/sprintbias/ai/feynman-method.md, docs/sprintbias/scripts/create-idea.sh, docs/features/.TEMPLATE-feature.md, docs/sprintbias/ai/feature-creation.md, docs/sprintbias/scripts/create-feature.sh, docs/sprintbias/help/newidea.md, docs/sprintbias/help/newfeature.md, docs/sprintbias/learning/newidea.py, docs/sprintbias/learning/README.md, docs/tests/test-create.sh, docs/tests/test-create.sh, docs/sprintbias/learning/newfeature.py, CHANGELOG.md


## Problem

The idea template, its session and its demo talk like a startup coach (Spark,
Landscape, The Bet, Stress Test, pre-mortem, divergent and convergent, "eight
phases"). The feature template and session talk like an engineer (User
Stories, Functional Requirements, Acceptance Criteria). An owner stops to
translate every heading, which breaks the common-language rule, and `start`
(task 479) writes its outline from this template. The outlines need plain
headings an executive reads at a glance, with the same rigor underneath.

## Done when (automated)

- [x] `docs/ideas/.TEMPLATE-idea.md` uses plain headings in this order: What it
  is · Who it's for · The problem today · What already exists · Ways we could do
  it · What we'll try first, and why · What could go wrong · First version /
  Later · Pieces to build, and has a `**Sources:**` line under the header for
  `start` to fill. The words Phase, Spark, Bet, Landscape, Stress Test,
  pre-mortem, divergent and convergent are gone from the template
  (`bash docs/tests/test-create.sh` updated).
- [x] `ai/feynman-method.md` and the `create-idea.sh` prompt and its `Next:` line
  use the same headings and keep every check the phases made: real people with
  a real cost, at least three options, one failure mode with a response, a hard
  first-version line (`test-create.sh`).
- [x] `docs/features/.TEMPLATE-feature.md`, `ai/feature-creation.md` and the
  `create-feature.sh` prompt and its `Next:` line (`create-feature.sh:51`, "define
  requirements and acceptance criteria") read in owner language: What it is · Who uses it ·
  What they can do ("A customer can…") · How we'll know it works · Not in this
  version · Tasks · Notes. User Stories, Requirements and Acceptance Criteria
  are gone from all three, and testable wording carries through to tasks (`bash
  docs/tests/test-create.sh` asserts the new headings and the absence
  of the old ones).
- [x] `help/newidea.md`, `help/newfeature.md`, the `learning/newidea.py`
  demo and its row in `learning/README.md` (`:69`, "through eight phases")
  match the new names, and `grep -rnE "Spark|Stress Test|eight phases|User
  Stories|Acceptance Criteria|Implementation Tasks" docs/sprintbias` finds
  nothing (`./sprint.sh validate --docs`,
  `bash docs/tests/test-learning-demos.sh`, `bash docs/tests/run-all.sh`).

## Signoff (human)

- [ ] Read a fresh idea template and feature template as a non-engineer: no
  heading needs translating.

## Notes

- Consequence: idea and feature outlines read in owner headings, was the eight
  phases (Spark, Landscape, The Bet, Stress Test) and User Stories,
  Requirements, Acceptance Criteria, because an owner reads them without
  translating. The idea file gains a `**Sources:**` line, was none.
- Decided: existing idea and feature files keep their old headings, because
  nothing parses them (`check-alignment.sh:60-75` reads any `## ` heading), so
  no migration.
- Decided: the feature template keeps its task list, renamed `## Tasks` from
  `## Implementation Tasks`, with `## Notes` after it, because #480 links each
  feature's tasks back to it there and "task" is already the product's word;
  only `create-feature.sh:105` names the old heading.
- Decided: the `create-feature.sh:51` `Next:` line is in scope, because it is
  the first thing a person reads after `newfeature <name>` and still says
  "requirements and acceptance criteria"; a grep of `docs/sprintbias/` finds
  the old words nowhere else outside the files this task already lists.
- Plain text, no decoration (guides/doc-style.md).
- Decided: `DOCUMENTATION.md` is out of this task, because it names none of
  the old headings (no Spark, Landscape, Stress Test, User Stories or
  Acceptance Criteria in it today), and leaving it out lets this task run
  beside #477 and #482, which both edit the manual.
- Decided: `learning/README.md` joins Touching and Done when, because its
  `newidea` row (`:69`) still says "through eight phases" and the grep that
  proves the old words are gone covers all of `docs/sprintbias/`.
- Decided: the `create-feature.sh` prompt drops its references to sections the
  template never had (Technical Design, Testing Strategy, Documentation at
  `:105`), because the prompt should name only the headings the template
  carries.
- Decided: the help registry and command matrix one-liners stay as they are,
  because neither names a phase or an old heading.

## References

docs/ideas/.TEMPLATE-idea.md
docs/features/.TEMPLATE-feature.md
docs/sprintbias/ai/feynman-method.md
docs/sprintbias/ai/feature-creation.md
docs/sprintbias/scripts/create-idea.sh
docs/sprintbias/scripts/check-alignment.sh

## Grounding

**Sources:** `docs/sprintbias/help/_registry` (command catalog; `newidea`/`newfeature` rows unchanged), `docs/guides/running-tests.md` (test ladder the Done when commands run), `CONTRIBUTING.md` (repo map: templates and `docs/sprintbias/` ship via ship.sh)
**Standards:** `CLAUDE.md` → ## Guiding principles (3. Name in common language) for the heading words; `docs/sprintbias/guides/doc-style.md` → plain text, no decoration, for template and protocol prose; `docs/sprintbias/guides/test.md` → ## Edge cases for the template assertions (headings present, old words absent).
**Terms:**
- None. (No glossary yet; `LEXICON.md` is #486.)
**Conflicts:**
- `docs/ideas/.TEMPLATE-idea.md` and `docs/features/.TEMPLATE-feature.md` are dogfooding-folder paths but ship as product templates (CONTRIBUTING.md repo map) → edit them as product source.
- `learning/README.md:69` names "eight phases" but was not in Touching → added to Touching and Done when.
- `create-feature.sh:105` names template sections that do not exist (Technical Design, Testing Strategy, Documentation) → the rewritten prompt names only the new headings.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `docs/ideas/.TEMPLATE-idea.md` still has Phase 1–8 headings (Spark, Landscape, Bet, Stress Test, pre-mortem, divergent/convergent) and no `**Sources:**` line.
- `docs/features/.TEMPLATE-feature.md` still has Overview, User Stories, Requirements, Acceptance Criteria, Implementation Tasks.
- `ai/feynman-method.md` (Phases 1–8, gate table at :115), `ai/feature-creation.md:19-28`, `create-idea.sh:50,77-141`, `create-feature.sh:50,90-105`, `help/newidea.md:1,11-12`, `help/newfeature.md:10`, `learning/newidea.py:3-165`, `learning/README.md:69` all use the old words.
- `test-create.sh:69` and `test-create.sh:71-73` assert the old headings.
- `check-alignment.sh:60-75` reads any `## ` heading, so no parser depends on the old names.

### Remaining work
- Rewrite the idea template in the nine owner headings with a `**Sources:**` header line; keep the four checks (real people and cost, three or more options, one failure mode with a response, a hard first-version / later line) in its graduate checklist.
- Rewrite `feynman-method.md` and the `create-idea.sh` prompt and `Next:` line to the same headings and checks.
- Rewrite the feature template, `feature-creation.md` and the `create-feature.sh` prompt and `Next:` line to What it is · Who uses it · What they can do · How we'll know it works · Not in this version · Tasks · Notes.
- Update `help/newidea.md`, `help/newfeature.md`, `learning/newidea.py`, `learning/README.md`.
- Update both tests to assert the new headings and the absence of the old words; run `./sprint.sh validate --docs`, `bash docs/tests/test-learning-demos.sh`, `bash docs/tests/run-all.sh`.
- Add a `### Changed` bullet to `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.

## Test log

- 2026-11-28 · sent back: human: read a fresh idea template and feature template as a non-engineer and confirm no heading needs translating — a reader's judgment, the task's Signoff (human) → fix #698

## Completed

**Summary**: Idea and feature templates, their AI sessions, help pages and demos now use plain owner headings, with the same checks underneath.

Tests run: `bash docs/tests/test-create.sh` (57 passed), `bash docs/tests/test-create.sh` (43 passed), `bash docs/tests/test-learning-demos.sh` (123 passed), `./sprint.sh validate --docs`, `./sprint.sh validate --commands`, `bash docs/tests/run-all.sh` (all 69 scripts pass; the run was cut off twice by session limits, so it ran in two parts), and the grep from Done when (no matches in `docs/sprintbias`).

### Decided
- Decided: fixed feature template and feature-creation.md task hint now give newtask "Description" <feature-name>, because it sets the task's Feature line in one step and the hint named the field without the way to fill it
- Decided: fixed create-feature.sh prompt said remove "the blank checkboxes" yet keep the Tasks placeholder (a blank checkbox), now names the one under How we'll know it works, because the two instructions contradicted
- Decided: fixed newidea and newfeature demos' guided-session act ended on the fast path's fill-it-in Next line, now newfeature / newtask <feature>, because the session already filled the file
- Consequence: idea and feature outlines read in owner headings, was the eight phases (Spark, Landscape, The Bet, Stress Test) and User Stories, Requirements, Acceptance Criteria, because an owner reads them without translating. The idea file gains a `**Sources:**` line (template default `none yet`), was none.
- Consequence: the idea's "Graduation" checklist is now "Ready to build?", seven checks, was six phase gates, because "Ways we could do it" now has its own check (at least three options), which the phases kept only as a push-back rule.
- Decided: "The Bet" becomes "our pick" in the prose ("We think [way] will [fix the problem] for [people] because [reason]"), because "we believe… because…" keeps the rigor and "pick" needs no translating.
- Decided: the feature template drops Overview for "What it is" and folds non-functional needs (speed, security, accessibility) into "How we'll know it works", because each is a checkable line an owner can read.
- Decided: the feature template's task hint names the task's `**Feature**:` line, was "reference this feature in the task's Notes", because the task template already carries that field.
- Decided: `learning/newfeature.py` joins Touching, because its two `nextstep` lines replay the `create-feature.sh` `Next:` line word for word ("requirements and acceptance criteria"); the demo's card and narration now use the new headings.
- Decided: the idea `Next:` line reads "Fill the sections top to bottom — open the idea up first, then close it down.", keeping the open-then-narrow posture without "diverge/converge".
- Decided: fixed the `newidea` and `newfeature` demos' act 2 (guided session) ending on the fast path's fill-it-in `Next:` line, now `newfeature "…"` and `newtask "…" <feature>`, because the session has already filled the file and the real next step is the following command (`test-learning-demos.sh`).
- Decided: fixed the `create-feature.sh` prompt telling the AI to remove "the blank checkboxes" while keeping the Tasks placeholder (itself a blank checkbox), now naming the one under How we'll know it works, because the two lines contradicted each other (`test-create.sh`).
- Decided: fixed the feature template and `feature-creation.md` task hint to give `newtask "Description" <feature-name>`, because that argument sets the task's **Feature**: line in one step and the hint named the field without the way to fill it; `test-create.sh` follows the hint and checks the line names the feature file.

### Edges found
- Flaky (not this task): `test-chat.sh` "quit: no prefetch process left" failed once inside run-all and passed 132/132 alone, likely a timing race with other live sessions in this checkout.
- Case: `feynman-method.md`'s table check "At least one way it fails" vs prompt lowercase; the test matches the shared phrase "one way it fails, with a response".
- Case: `grep -qF "- A ___"` reads the needle as an option on BSD grep; `assert_absent` uses `--`, and the stub assertion drops the leading dash.

### Files changed
- docs/ideas/.TEMPLATE-idea.md
- docs/features/.TEMPLATE-feature.md
- docs/sprintbias/ai/feynman-method.md
- docs/sprintbias/ai/feature-creation.md
- docs/sprintbias/scripts/create-idea.sh
- docs/sprintbias/scripts/create-feature.sh
- docs/sprintbias/help/newidea.md
- docs/sprintbias/help/newfeature.md
- docs/sprintbias/learning/newidea.py
- docs/sprintbias/learning/newfeature.py
- docs/sprintbias/learning/README.md
- docs/tests/test-create.sh
- docs/tests/test-create.sh
- CHANGELOG.md

### Rules checked
- **Idea template headings** — pass (`docs/ideas/.TEMPLATE-idea.md:18-130`). It has the nine owner headings in the required order, plus a `**Sources:** none yet` line under the header (`:5`). Phase, Spark, Bet, Landscape, Stress Test, pre-mortem, divergent and convergent are all gone; `test-create.sh` Test 3b checks for them.
- **Idea session keeps every check the phases made** — pass (`docs/sprintbias/ai/feynman-method.md` "After the Session" table; `docs/sprintbias/scripts/create-idea.sh:134-141`). Real people with a real cost, at least three options, one way it fails with a response, and a hard first-version line are all still there. The `Next:` line uses the new words (`create-idea.sh:50`).
- **Feature template, protocol and prompt** — pass (`docs/features/.TEMPLATE-feature.md:7-49`, `docs/sprintbias/ai/feature-creation.md`, `docs/sprintbias/scripts/create-feature.sh:50,90-106`). The seven headings are in order. User Stories, Requirements, Acceptance Criteria, Overview and Implementation Tasks are gone. The prompt no longer names Technical Design, Testing Strategy or Documentation. Testable wording carries into each task's "Done when" (`feature-creation.md` Tasks section; `create-feature.sh:104`).
- **Help pages, demos and the learning README** — pass (`help/newidea.md:1,10-13`, `help/newfeature.md:9-10`, `learning/newidea.py`, `learning/newfeature.py:154,196`, `learning/README.md:69`). The Done when grep finds nothing in `docs/sprintbias`. There are also no old headings in `DOCUMENTATION.md` or `GETSTARTED.md`.
- **Tests check the new headings and the absence of the old words** — pass (`docs/tests/test-create.sh` Tests 3–3c, `docs/tests/test-create.sh` Tests 3–3b). Results: create-idea 57/57, create-feature 43/43, learning-demos 123/123, and `validate --docs` shows no drift.
- **Plain language and plain text** (common-language rule; `guides/doc-style.md`) — pass. The templates and protocols carry no emoji or decoration. "Our pick" replaces "The Bet".
- **Development rules stay out of shipped files** — pass. Grepping the changed shipped files for `ship.sh`, `src/`, `CONTRIBUTING` and "this repo" finds nothing.
- **The `Decided:` lines hold up** — pass. Nothing parses the old headings. The `**Feature**:` field the new task hint points to exists (`docs/tasks/.TEMPLATE-task.md:3`). Leaving `DOCUMENTATION.md` out is confirmed by the grep.
- **Changelog** — pass (`CHANGELOG.md`). There is one plain-language bullet under Unreleased.

**Proof**: 2026-11-18 · bash docs/tests/test-create.sh; bash docs/tests/test-create.sh · pass

**Breaker**: 14 cases tried · polish

**Polished**: 2026-11-28 · 8 fixed · 3 filed
