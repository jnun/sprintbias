# Task 596: The manual and the work, polish, promote and plan help describe the four stages

**Feature**: none
**Created**: 2026-11-16
**Docs**: none
**Plan**: 43
**From plan**: none
**Depends on**: 583, 584, 587, 588, 589, 595
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-four-stages-docs.sh, docs/tests/test-manual-lean.sh, docs/tests/test-command-matrix-smoke.sh, docs/tests/test-no-stale-refs.sh
**Refined**: 0
**Reworked**: 0

## Problem

Each member updates the docs for its own piece, but nobody can read the flow as a whole yet. The manual and the help for `work`, `polish`, `promote` and `plan` should tell one story in the same plain words: build, audit, finish the plan, break pass.

## Done when (automated)

- [ ] `DOCUMENTATION.md`'s pipeline section and `help/work.md`, `help/polish.md`, `help/promote.md` and `help/plan.md` name the four stages in the same words (build, audit, finish the plan, break pass), with `promote plan:N` as the owner's one sign-off; a new `docs/tests/test-four-stages-docs.sh` greps each page for the four stage names and for `promote plan:N` (`bash docs/tests/test-four-stages-docs.sh`)
- [ ] The retired per-task breaker wording is gone from every shipped page: no "right after it lands", "after a task lands, a fresh agent", "breaker once per task" or "breaker one task at a time" in `DOCUMENTATION.md`, `docs/sprintbias/help/` or `docs/sprintbias/guides/`; the manual's **breaker** entry under "Words used here" reads as the plan-wide break pass (`bash docs/tests/test-four-stages-docs.sh`)
- [ ] `docs/sprintbias/guides/build.md`, `test.md` and `audit.md` match: the per-task audit is read-only, and the breaker runs once per plan by area (`bash docs/tests/test-four-stages-docs.sh`)
- [ ] Every flag a page names is one its script parses (`./sprint.sh validate --docs`)
- [ ] `docs/guides/command-matrix.md` and `help/_registry` agree on the flags 587/588 add or retire (`./sprint.sh validate --commands`, `bash docs/tests/test-command-matrix-smoke.sh`)
- [ ] The manual stays within its word budget (`bash docs/tests/test-manual-lean.sh`)
- [ ] `CHANGELOG.md` has one plain bullet per user-facing change under `## Unreleased`, and no shipped file this task edits names `ship.sh`, `src/`, `CONTRIBUTING` or "this repo" (`bash docs/tests/test-no-stale-refs.sh`, plus a grep of the edited files in `test-four-stages-docs.sh`)

## Signoff (human)

- [ ] Read `./sprint.sh help work`, `help promote` and `help plan` cold: the four stages read as one story in one pass (this joins the plan's human test).

## Notes

- Prune as you go: the per-task breaker wording that `BREAK=plan` retires comes out of every page, not just gets a caveat.
- The manual sits at 3,898 of its 3,900-word budget: the stage text has to come out of the per-task breaker paragraph it replaces (`DOCUMENTATION.md` "**Breaker** (on by default)" and the glossary line), with detail pointing at `help work` and `help promote`.
- Run `validate --commands` and `validate --docs` as two calls: together only the first runs (#435).
- Write the pages to what 583, 584, 587, 588 and 589 actually landed (flag names, config keys like `BREAK=plan`), read from their scripts and `### Decided` lines, not from their titles.
- Consequence: the glossary word **breaker** means one agent per area that tries to break the whole plan's change at `promote plan:N`, was "a fresh agent that tries to break a task right after it lands", because the plan moves the break pass from each task to the plan (#587, #588).
- Decided: one new test, `docs/tests/test-four-stages-docs.sh`, proves the shared stage words and the pruned wording, because `test-no-stale-refs.sh` guards renames and `validate --docs` checks only flags; neither proves the pages tell one story.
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

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `DOCUMENTATION.md:29` and `:208-212` still describe the per-task breaker ("right after it lands", `--no-break`); no four-stage wording.
- `help/work.md:107-115`, `help/promote.md:11-18` and `:261-262` (`--no-break`, `--steady` "breaker one task at a time"), `help/polish.md:21-22` describe the per-task breaker.
- `docs/guides/command-matrix.md:136,146` and `help/_registry:38` carry the same per-task wording.
- `guides/test.md:20` names the breaker's `Break:` attack; `audit.md` and `build.md` say nothing about a read-only per-task audit or a per-area break pass.
- `DOCUMENTATION.md` is 3,898 words against a 3,900 cap (`test-manual-lean.sh`).
- `docs/tests/test-four-stages-docs.sh` does not exist yet.

### Remaining work
- Once 583, 584, 587, 588 and 589 land, rewrite the manual's pipeline section, the breaker glossary line and the help for `work`, `polish`, `promote` and `plan` in the four stage words, with `promote plan:N` as the one sign-off.
- Prune every per-task breaker sentence and any flag 587/588 retired from the help, registry and command matrix.
- Align `build.md`, `test.md` and `audit.md`: the per-task audit is read-only, the breaker runs once per plan by area.
- Add `docs/tests/test-four-stages-docs.sh` (stage words on each page, retired wording absent, no dev-only terms in edited shipped files).
- Keep the manual within 3,900 words. Add one CHANGELOG bullet per user-facing change.

### Questions for the developer
None — task is fully defined.

<!-- sb:hint  The gate adds ## Grounding here before work (sources, standards,
     terms, conflicts). The worker keeps one line in it current: the files it
     expects to change, full repo-relative paths, comma-separated, so
     parallel runs let tasks that share a file take turns,
     for example **Touching:** src/auth/login.ts, src/auth/session.ts -->

<!-- sb:hint  After work only — audit trail of what was touched. Helps committers,
     later audits, and "what broke?" recovery. List the product files you
     edited to complete the task — one repo-relative path per line. Leave this
     task file out: its folder location and git history already track it. Copy
     the two headings below to column 0
     (UNINDENTED — they are indented here only so a fresh, unworked task is not
     mistaken for a finished one), then list the paths under "Files changed":

       ## Completed

       **Summary**: <one plain sentence: what changed, for someone reading
       the project's history>

       ### Files changed
       src/auth/login.ts
       docs/tests/test-login.sh

       **Proof**: 2026-11-16 · <targeted test commands> · pass

     The **Proof** line means the task has landed: its tests passed and the
     tasks waiting on it may start. Leave it out while a test still fails.

     Each call you made while working (a format, a limit, a reading of the
     task) goes under ## Completed; the person sees it at the end of the run:

       ### Decided
       one bullet per call: - Decided: X, because Y

     What only a person can confirm (a device, a live account) goes under
     ## Completed too; it joins the plan's human test:

       ### Assumptions
       - The scanner sends one line per barcode

     When the work made a source of truth wrong and updating it is out of
     scope (or it is a governing source), add under ## Completed:

       ### Doc follow-ups
       - `docs/GLOSSARY.md` — add "plan"; the code now uses it

     Keep the headings and **Proof** wording exact: the runner reads them
     word for word. Fill this in after work. -->

<!-- sb:hint
AI: Full task-writing guidance is in docs/sprintbias/ai/task-creation.md
Keep it plain text — no emoji, color, or ASCII art. See docs/sprintbias/guides/doc-style.md
-->
