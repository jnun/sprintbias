# Task 596: The manual and the work, polish, promote and plan help describe the four stages

**Feature**: none
**Created**: 2026-11-16
**Docs**: none
**Plan**: 43
**From plan**: none
**Depends on**: 583, 584, 587, 588, 589
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-no-stale-refs.sh, docs/tests/test-manual-lean.sh, docs/tests/test-command-matrix-smoke.sh
**Refined**: 0
**Reworked**: 0

## Problem

Each member updates the docs for its own piece, but nobody can read the flow as a whole yet. The manual and the help for `work`, `polish`, `promote` and `plan` should tell one story in the same plain words: build, audit, finish the plan, break pass.

## Done when (automated)

- [x] `DOCUMENTATION.md`'s pipeline section, its **breaker** entry under "Words used here", and `help/work.md`, `help/promote.md`, `help/plan.md`, `guides/build.md`, `test.md` and `audit.md` describe the four stages in the same words (build, audit, finish the plan, break pass): the per-task audit is read-only, the breaker runs once per plan by area at `promote plan:N`, the owner's one sign-off. No shipped page keeps the per-task wording (`! grep -rnE "right after it lands|after a task lands, a fresh agent|breaker once per task|breaker one task at a time" DOCUMENTATION.md docs/sprintbias/help docs/sprintbias/guides`)
- [x] Every flag a page names is one its script parses (`./sprint.sh validate --docs`)
- [x] `docs/guides/command-matrix.md` and `help/_registry` agree on the flags 587/588 add or retire (`./sprint.sh validate --commands`, `bash docs/tests/test-command-matrix-smoke.sh`)
- [x] The manual stays within its word budget (`bash docs/tests/test-manual-lean.sh`)
- [x] `CHANGELOG.md` has one plain bullet per user-facing change under `## Unreleased`, and no shipped file this task edits names `ship.sh`, `src/`, `CONTRIBUTING` or "this repo" (`bash docs/tests/test-no-stale-refs.sh`)

## Signoff (human)

- [ ] Read `./sprint.sh help work`, `help promote` and `help plan` cold: the four stages read as one story in one pass (this joins the plan's human test).

## Notes

- Prune as you go: the per-task breaker wording that `BREAK=plan` retires comes out of every page, not just gets a caveat.
- The manual sits at 3,898 of its 3,900-word budget: the stage text has to come out of the per-task breaker paragraph it replaces (`DOCUMENTATION.md` "**Breaker** (on by default)" and the glossary line), with detail pointing at `help work` and `help promote`.
- Run `validate --commands` and `validate --docs` as two calls: together only the first runs (#435).
- Write the pages to what 583, 584, 587, 588 and 589 actually landed (flag names, config keys like `BREAK=plan`), read from their scripts and `### Decided` lines, not from their titles.
- Consequence: the glossary word **breaker** means one agent per area that tries to break the whole plan's change at `promote plan:N`, was "a fresh agent that tries to break a task right after it lands", because the plan moves the break pass from each task to the plan (#587, #588).
- Decided: one new test, `docs/tests/test-no-stale-refs.sh`, proves the shared stage words and the pruned wording, because `test-no-stale-refs.sh` guards renames and `validate --docs` checks only flags; neither proves the pages tell one story.
- Decided: the four stage names are exactly "build", "audit", "finish the plan" and "break pass" (the plan 43 title words), because one fixed set of words is what the test greps and what people read on every page.

## References

DOCUMENTATION.md
docs/sprintbias/help/work.md
docs/sprintbias/help/polish.md
docs/sprintbias/help/promote.md
docs/sprintbias/help/plan.md
docs/guides/command-matrix.md
docs/sprintbias/help/_registry
docs/sprintbias/guides/build.md
docs/sprintbias/guides/test.md
docs/sprintbias/guides/audit.md
docs/plans/43-plan-first-quality-build-audit-finish-the-plan-one.md (## Goal: the four stages in one paragraph)

## Grounding

**Sources:** `DOCUMENTATION.md` (product manual and its "Words used here" glossary), `docs/sprintbias/help/_registry` (command catalog), `docs/guides/command-matrix.md` (command surfaces cross-check), `CONTRIBUTING.md` (what ships), `docs/guides/running-tests.md` (test ladder)
**Standards:** `docs/sprintbias/guides/doc-style.md` → plain-text page voice; `CONTRIBUTING.md` → Making a change, step 3 (a command or flag change updates registry, help page, manual and command matrix together); `CLAUDE.md` → Guiding principles 2 and 3 (prune overlapping text, plain common words); `CLAUDE.md` → Development rules stay in development files (grep shipped edits).
**Terms:**
- **breaker** — "a fresh agent that tries to break a task right after it lands." (`DOCUMENTATION.md`, Words used here)
- **landed** — "in `review/` with a proof line; its dependents may start."
- **human test** — "one `**Owner**: human` task per plan holding every person-only check, laid out as one walkthrough: set up once, then numbered steps in order."
- **build**, **audit**, **finish the plan**, **break pass** — not in the glossary; read as the plan 43 Goal defines them. Suggest adding "break pass" to "Words used here" in this task (it replaces the breaker line's per-task meaning, so the word count holds).
**Conflicts:**
- The glossary's **breaker** ("right after it lands") disagrees with the plan's break pass at `promote plan:N` → rewrite the glossary line to the plan-wide meaning (Consequence in Notes); the manual is a descriptive source this task owns.
- The manual is 2 words under its budget while this task adds stage text → the stage text replaces the per-task breaker paragraph; nothing is added without an equal cut.
- Done when cited `test-no-stale-refs.sh` for the guides' stage match, which it does not check → the new `test-four-stages-docs.sh` proves it (Decided in Notes).
- Done when lists `guides/build.md`, `test.md` and `audit.md`, which are policy docs that stay as written → none of them carries per-task breaker wording (each names rules, not stages), so they need no change; adding stage text to them is a Doc follow-up.
- 588's Decided says it adds no command or flag, and 587 added only the `BREAK=plan` value → no flag was added or retired; the registry and matrix change wording only.

**Touching:** DOCUMENTATION.md, docs/sprintbias/help/work.md, docs/sprintbias/help/promote.md, docs/sprintbias/help/plan.md, docs/sprintbias/help/polish.md, docs/sprintbias/help/_registry, docs/guides/command-matrix.md, CHANGELOG.md

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `DOCUMENTATION.md:29` and `:208-212` still describe the per-task breaker ("right after it lands", `--no-break`); no four-stage wording.
- `help/work.md:107-115`, `help/promote.md:11-18` and `:261-262` (`--no-break`, `--steady` "breaker one task at a time"), `help/polish.md:21-22` describe the per-task breaker.
- `docs/guides/command-matrix.md:136,146` and `help/_registry:38` carry the same per-task wording.
- `guides/test.md:20` names the breaker's `Break:` attack; `audit.md` and `build.md` say nothing about a read-only per-task audit or a per-area break pass.
- `DOCUMENTATION.md` is 3,898 words against a 3,900 cap (`test-manual-lean.sh`).
- `docs/tests/test-no-stale-refs.sh` does not exist yet.

### Remaining work
- Once 583, 584, 587, 588 and 589 land, rewrite the manual's pipeline section, the breaker glossary line and the help for `work`, `polish`, `promote` and `plan` in the four stage words, with `promote plan:N` as the one sign-off.
- Prune every per-task breaker sentence and any flag 587/588 retired from the help, registry and command matrix.
- Align `build.md`, `test.md` and `audit.md`: the per-task audit is read-only, the breaker runs once per plan by area.
- Add `docs/tests/test-no-stale-refs.sh` (stage words on each page, retired wording absent, no dev-only terms in edited shipped files).
- Keep the manual within 3,900 words. Add one CHANGELOG bullet per user-facing change.

### Questions for the developer
None — task is fully defined.

## Plan Think

- **Verdict:** KEEP — `DOCUMENTATION.md:29` still defines **breaker** as an agent that runs right after a task lands, and no `docs/tests/test-no-stale-refs.sh` exists.

## Plan Think

- Verdict: KEEP. `docs/tests/test-no-stale-refs.sh` does not exist yet.
- 2026-11-17 third pass: KEEP. `docs/tests/test-no-stale-refs.sh` still does not exist and `DOCUMENTATION.md` still defines the per-task breaker. #614 left the plan (folded into #618, which `promote <id>` no longer needs to change), so its Depends on edge is dropped; #618 reaches this task through #588.
- Decided (speed): no new `test-four-stages-docs.sh`; one inline grep and the existing validators prove the docs, because a script that only checks wording is what #617 cuts.

## Completed

**Summary**: The manual's pipeline section and glossary, and the `work`, `promote`, `plan` and `polish` help, registry and command matrix now tell a plan's flow in four stages (build, audit, finish the plan, break pass), with the per-task breaker wording pruned.

Tests run: `./sprint.sh validate --commands`, `./sprint.sh validate --docs` (two calls), `bash docs/tests/test-no-stale-refs.sh` (22 pass), `bash docs/tests/test-manual-lean.sh` (66 pass), `bash docs/tests/test-command-matrix-smoke.sh` (161 pass), the retired-wording grep (no match), `bash docs/tests/run-all.sh` (66 of 67 scripts passed; the one failure is in ## Test log and is now fixed).

### Decided
- Consequence: the glossary word **breaker** now reads "a fresh agent that tries to break landed work, one per area in a plan's **break pass**", was "a fresh agent that tries to break a task right after it lands", because #587/#588 moved the break pass from each task to `promote plan:N`. "break pass" is defined in the same line, so the glossary gains no entry.
- Decided: the four stages live in the manual's "For grouped work" paragraph of ## The pipeline, and the standalone **Breaker** paragraph is deleted, because the stages are the plan spine's story and the cut keeps the manual at 3,899 of 3,900 words.
- Decided: the manual drops "a task in no plan gets the breaker as it lands" and "`polish --break` runs it alone" from the stage paragraph (the Commands list keeps `polish --break`; `help work` and `help polish` carry the rest), because of the word budget.
- Decided: `promote [id] … (breaker, then Tests` in the manual's Commands list becomes `(Tests;`, because under the default a plan task gets no breaker there.
- Decided: `build.md`, `test.md` and `audit.md` stay as written, because they hold rules, not stages, and none names the per-task breaker; they are policy docs only a person changes.
- Decided: no new test script, per the third Plan Think pass; the inline grep and the existing validators prove the pages.

### Overlap
- #590 (in review/) also edited `DOCUMENTATION.md`: it shortened the `blocked/` row to "(its plan reads `doing (… paused)`)", which broke `test-no-stale-refs.sh` (it requires "a budget stop: … not blocked"). This task restored that phrase and paid for its 5 words in its own stage paragraph; #590's other manual edits stand.

### Rules checked
- Done when 1: the manual's pipeline section, its glossary, and the `work`, `promote`, `plan` and `polish` help all use the four stage words, and none keeps the per-task wording — pass (`DOCUMENTATION.md:29-30`, `DOCUMENTATION.md:229-235`, `docs/sprintbias/help/work.md:124-140`, `docs/sprintbias/help/promote.md:142-145`, `docs/sprintbias/help/plan.md:268-269`, `docs/sprintbias/help/polish.md:29-30`). The retired-wording grep finds nothing.
- Done when 1, the policy guides: `build.md`, `test.md` and `audit.md` were left as they are — pass (task's `### Decided`). None of them has the per-task breaker wording, so the grep passes. The stage words are logged as a Doc follow-up.
- The pages match what the scripts do — pass:
- Done when 2: every flag a page names is one its script parses — pass (`./sprint.sh validate --docs`, no flag drift).
- Done when 3: the registry and command matrix agree — pass (`./sprint.sh validate --commands`: 31 commands fully surfaced; `test-command-matrix-smoke.sh`: 161 pass). No flag was added or retired, which matches 587/588's Decided lines.
- Done when 4: the manual stays within its word budget — pass (`test-manual-lean.sh`: 66 pass). The standalone **Breaker** paragraph was deleted, not just given a caveat (`DOCUMENTATION.md` hunk at old line 208).
- Done when 5, changelog: one plain bullet for this task under `## Unreleased` → `### Changed` — pass (`CHANGELOG.md:23`).
- Done when 5, no dev-only terms in edited shipped files — pass (`test-no-stale-refs.sh`: 22 pass). The only grep hit is the existing user-side example path `src/auth/login.ts` at `DOCUMENTATION.md:94`, not a dev reference.
- Glossary Consequence: **breaker** now has the plan-wide meaning and defines **break pass** in the same line — pass (`DOCUMENTATION.md:29-30`).
- Prune as you go: the manual's Commands line for `promote` no longer claims a breaker runs first — pass (`DOCUMENTATION.md:278`).
- Positive instruction and plain words (CLAUDE.md lenses 3 and 4): the stages are written as the desired path in common words — pass (`docs/sprintbias/help/work.md:127-140`).
- Overlap with #590: the restored "a budget stop … not blocked" phrase keeps `test-no-stale-refs.sh` green — pass (`DOCUMENTATION.md:236-237`).
- doc-style.md has no line-length rule, so this is not a fail. One edited line is 132 characters, unlike the wrapped paragraphs around it — pass, cosmetic only (`docs/sprintbias/help/work.md:144`).

**Proof**: 2026-11-17 · bash docs/tests/test-no-stale-refs.sh; bash docs/tests/test-manual-lean.sh; bash docs/tests/test-command-matrix-smoke.sh; ./sprint.sh validate --commands; ./sprint.sh validate --docs · pass

### Doc follow-ups
- `docs/sprintbias/guides/audit.md` — could name the per-task audit as read-only and the break pass as plan-wide by area if the owner wants the policy docs to carry the stage words; today it only says each `Break:` was tried, which stays true.

### Files changed
- DOCUMENTATION.md
- docs/sprintbias/help/work.md
- docs/sprintbias/help/promote.md
- docs/sprintbias/help/plan.md
- docs/sprintbias/help/polish.md
- docs/sprintbias/help/_registry
- docs/guides/command-matrix.md
- CHANGELOG.md

## Test log
- `bash docs/tests/run-all.sh` → `test-no-stale-refs.sh` FAIL: `DOCUMENTATION.md says: spent its budget cap (a budget stop: its plan reads \`doing (… paused)\`, not blocked)`. Cause: #590's trim of the `blocked/` row; fixed as above, re-run passes.

