# Task 713: Manual, config and templates: one glossary, one line per config key, shorter task hints

**Feature**: none
**Created**: 2026-11-29
**Docs**: none
**Plan**: 48
**From plan**: none
**Depends on**: 711, 718, 716, 721, 722
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-manual-lean.sh, docs/tests/test-no-stale-refs.sh, docs/tests/test-positive-language.sh, docs/tests/test-setup-guard.sh, docs/tests/test-policy.sh
**Refined**: 0
**Reworked**: 0
**Touching:** DOCUMENTATION.md, GETSTARTED.md, docs/sprintbias/config, docs/tasks/.TEMPLATE-task.md, docs/ideas/.TEMPLATE-idea.md, docs/tests/.TEMPLATE-test.md, src/docs/tests/.TEMPLATE-test.md, docs/sprintbias/DOC_STATE.md, docs/sprintbias/lib.sh, docs/sprintbias/ai/task-creation.md, docs/sprintbias/help/newtask.md, docs/sprintbias/help/work.md, docs/sprintbias/scripts/chat-folder.sh, docs/sprintbias/scripts/crew.sh, setup.sh, release.sh, CONTRIBUTING.md, CHANGELOG.md, src/CLAUDE.md, src/AGENTS.md, src/.cursorrules, src/.windsurfrules, src/.github/copilot-instructions.md, docs/tests/test-manual-lean.sh, docs/tests/test-setup-guard.sh, docs/tests/test-plan-lifecycle.sh, docs/tests/test-proof.sh, docs/tests/test-python3-needs.sh, docs/tests/test-run-journal.sh

## Problem

DOCUMENTATION.md (3,896 words) defines landed three times and blocked five ways; config is 97% comments (1,167 of 1,203 words); every new task carries the 622-word template, ~345 words of it hints that repeat the manual; docs/tests/.TEMPLATE-test.md serves the retired newtest command; the pointer sentence lives in five places.

## Done when (automated)

- [x] DOCUMENTATION.md has one glossary (**Words used here**), one line per term, and each term (landed, blocked, …) is defined there once; Principles, Solo, Creating work, the run-journal schema and the Test loop / Edge cases restatement are each deleted or one pointer line (to `docs/sprintbias/guides/test.md` for the last); Installing is one pointer to GETSTARTED.md; the manual is 2,500 words or fewer, and `bash docs/tests/test-manual-lean.sh` holds that budget (its 3,900 cap lowered to 2,500, its moved-rule checks updated to where each rule now lives)
- [x] docs/sprintbias/config gives each key one comment line (what it does, its default), keeps a short header with the precedence line, and names no internal function and no SPRINTMD_* legacy note; a check in `bash docs/tests/test-manual-lean.sh` (or a neighbor suite script) fails on a key with more than one comment line or a `sprintbias_`/`SPRINTMD_` name in config
- [x] docs/tasks/.TEMPLATE-task.md's ## Completed hint is 60 words or fewer; **Docs** leaves the template, `ai/task-creation.md`, `help/newtask.md` and `help/promote.md` when no script reads it, and `sprintbias_set_task_plan` (docs/sprintbias/lib.sh:4182-4205) then anchors on **Created**, proved by an older-task fixture with no **Plan** and no **Docs** field in the matching test; docs/ideas/.TEMPLATE-idea.md drops its restated method, checklist and divider bars
- [x] docs/tests/.TEMPLATE-test.md is deleted, ship.sh's manifest (ship.sh:64) drops it, and setup.sh removes the shipped `docs/tests/.TEMPLATE-test.md` from an existing install (beside its legacy list at setup.sh:336-349); `bash docs/tests/test-no-stale-refs.sh` and `bash docs/tests/test-setup-guard.sh` pass with no reference to it left in shipped files
- [x] `pointer_block` in setup.sh is the one source of the AI pointer text: CLAUDE.md, AGENTS.md, .cursorrules, .windsurfrules and .github/copilot-instructions.md are all written from it, and no src/ file holds a second copy of the sentence; a case in `bash docs/tests/test-setup-guard.sh` installs into a temp folder and checks each written pointer carries pointer_block's text
- [x] docs/sprintbias/DOC_STATE.md's header is one line above the field lines, and its counters still parse (`bash docs/tests/test-no-stale-refs.sh`, `./sprint.sh status`)
- [x] The manual holds no prohibition list (two or more adjacent lines opening with a negation) and at most 2 never-lines, proved by `bash docs/tests/test-positive-language.sh` and `bash docs/tests/test-manual-lean.sh`; `bash docs/tests/test-policy.sh` still passes

## Signoff (human)

- Read the trimmed DOCUMENTATION.md top to bottom as a newcomer: each term is clear from its one glossary line, and nothing you need to start a task is missing.

## Notes

Audit: manual auditor items 1, 4-11, 13, 14, 16.

Decided (owner, 2026-11-29): the owner approved the full audit ("All of this looks strong"), command retirements included.

- Decided: this task depends on #718, because the config file's key list and its precedence header are what #718 settles, and one line per key is written once against that final set.
- Decided: the manual budget is 2,500 words, about a third under today's 3,896, because the deletions named here (Principles, Solo, Creating work, the journal schema, the test-loop restatement, four duplicate definitions) cut roughly that much, and a fixed budget keeps it from growing back.
- Decided: the manual budget lives in test-manual-lean.sh, not test-policy.sh, because test-manual-lean.sh already holds the manual's word cap (3,900) and test-policy.sh caps prompt fragments; one home per budget.
- Decided: the one glossary is the manual's existing **Words used here** block, because it is already the home the manual points to; #486's LEXICON.md can move it later and does not hold this task.
- Decided: "the manual auditor's negative list" reads as the manual's prohibition lines, rewritten in positive form per CLAUDE.md principle 4, because that is the auditor's finding and test-positive-language.sh already scans the manual.
- Decided: setup removes the shipped dotted `docs/tests/.TEMPLATE-test.md` on update, because a file that stops shipping otherwise lingers in every existing install; #693 asks for the same retirement and closes COMPLETE once this lands.
- Decided: the dotfile pointers (.cursorrules, .windsurfrules, copilot-instructions.md) take their text from pointer_block like CLAUDE.md and AGENTS.md, because today setup.sh's walk prepends the src/ copies' text, which is the duplicate; setup lists those targets itself, and ship.sh's SHIP_MUST_TRACK and CONTRIBUTING.md's repo map follow.
- Decided: config stays user territory; the one-line comments reach fresh installs, and merge_config keeps adding new keys to existing ones, because rewriting a user's config is outside what setup does.

- Decided: the one glossary also settles RELEVANT / OUTDATED against STALE and drops "warm-route" for a plain phrase, because each read two ways in the manual and prompts.

## References

The 2026-11-29 six-auditor review (manual, prompts, commands, demos, engine, scripts).
- `DOCUMENTATION.md` (glossary at :20, Distinctions :155, Test loop/Edge cases :200-215)
- `docs/sprintbias/config`, `docs/sprintbias/DOC_STATE.md`
- `setup.sh` (pointer_block :677, legacy templates :336-349, SKIP/PREPEND lists :1404-1420, prepend walk :1474)
- `ship.sh` (manifest :64, SHIP_MUST_TRACK :433-441)
- `docs/sprintbias/lib.sh:4182-4205` (sprintbias_set_task_plan)
- `docs/tests/test-manual-lean.sh`, `docs/tests/test-positive-language.sh`

## Grounding

**Sources:** `DOCUMENTATION.md` (product manual for users' projects), `CONTRIBUTING.md` (repo map: what ships; src/ pointer files), `docs/guides/running-tests.md` (test ladder and unit-script contract)
**Standards:** `CLAUDE.md` → ## Guiding principles (minimize context cost, instruct positively) for each cut and rewrite; `docs/sprintbias/guides/doc-style.md` for the manual's prose; `docs/sprintbias/guides/test.md` → ## Edge cases for the template and setup checks.
**Terms:**
- None. (The project map lists no glossary; the manual's **Words used here** is the product's glossary, and this task edits it.)
**Conflicts:**
- The Done when said test-policy.sh holds the manual budget; test-manual-lean.sh already holds it → the budget moves into test-manual-lean.sh (Decided above).
- CONTRIBUTING.md's repo map says src/ pointer files are edited in src/ with no docs/ copy; one pointer source retires them → CONTRIBUTING.md and ship.sh's SHIP_MUST_TRACK update in the same change.
- #693 retires the same test template → this task does it; #693 closes COMPLETE.
- #486 plans a LEXICON.md as the one language home → the manual's glossary is the home now; #486 may move it later.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- DOCUMENTATION.md is 3,896 words; Principles (:116), Solo (:305), Creating work (:348), run journal (:406), Installing (:422) and the Test loop/Edge cases restatement (:200-215) are all still present.
- config is 1,203 words with 101 comment lines and the SPRINTMD_* note at :15-16.
- .TEMPLATE-task.md is 622 words, .TEMPLATE-idea.md 610; **Docs** is read by no script (only lib.sh's anchor comment/code at :4184-4197 and prose in task-creation.md, help/newtask.md, help/promote.md).
- docs/tests/.TEMPLATE-test.md exists; ship.sh:64 ships it; setup.sh:341 lists only the undotted legacy form.
- The pointer sentence sits in pointer_block plus src/CLAUDE.md, src/AGENTS.md, src/.cursorrules, src/.windsurfrules and src/.github/copilot-instructions.md; the three dotfiles are prepended from their src/ text.
- DOC_STATE.md's header is four lines.

### Remaining work
- Trim the manual to 2,500 words with one glossary and pointer lines; lower test-manual-lean.sh's cap and update its moved-rule checks.
- One comment line per config key; add the config check.
- Shorten the task and idea templates; drop **Docs** and re-anchor sprintbias_set_task_plan on **Created** with a fixture.
- Delete .TEMPLATE-test.md; update ship.sh, setup.sh (remove from installs), stale refs.
- Make pointer_block the only pointer source; retire the src/ copies; update SHIP_MUST_TRACK and CONTRIBUTING.md; add the install check.
- One-line DOC_STATE header; rewrite the manual's prohibition lines positively; log the change in CHANGELOG.md.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The manual is cut to 2,470 words around one glossary, config gives each key one comment line, the task and idea templates are shorter with no **Docs** field, the test-loop template is retired, and every AI pointer is written from setup.sh's `pointer_block`.

Tests run: bash docs/tests/test-manual-lean.sh (110 pass), test-no-stale-refs.sh (34), test-positive-language.sh (27), test-setup-guard.sh (68), test-policy.sh (241), plus neighbors test-plan-lifecycle, test-run-journal, test-proof, test-python3-needs, test-create, test-done-when, test-scrub-scaffold, test-config, test-fast, test-start, test-commands, test-docs, test-crew, test-chat, test-edge-cases, test-setup-detection, test-session-handoff, test-human-test, test-person-only, test-changelog and others, all green; `./sprint.sh status` reads the new DOC_STATE.md. test-finish-rule.sh fails 24 checks on retired `blocked/` prompt wording, none of it from this task's files (already filed as #728).

### Decided
- Decided: the journal's event schema moves beside `sprintbias_journal` in `docs/sprintbias/lib.sh` and the manual keeps one pointer line, because the writer is the source of truth and test-run-journal.sh can keep the round trip there; compacted into long comment lines to keep lib.sh under test-policy's 6,500-line cap.
- Decided: rule 6 keeps the chat/work split, the Decided format and the change-a-call command, and points at `guides/build.md` for Consequence, Assumptions, decision tasks and filing, because build.md already holds that judgment and the manual had restated it.
- Decided: the install details (needs, status line and its `.sprintbias-bak` undo, tmux) live in GETSTARTED.md, which already had the needs list; the manual's Installing section is one pointer in ## How it works.
- Decided: `**Size**: small`, `PARALLEL_SHARED_FILES` and `SPRINTBIAS_SLOT` leave the manual for `help work`, which already explained SPRINTBIAS_SLOT.
- Decided: the retired `docs/tests/.TEMPLATE-test.md` goes on setup.sh's RETIRED_FRAMEWORK_FILES list (beside `docs/epics/.TEMPLATE-epic.md`), not the undotted-legacy loop at :354, because that loop only removes an undotted copy when the dotted one stays; the src/ mirror copy is removed now, since release.sh never prunes a dropped TEMPLATE_FILES entry.
- Decided: setup.sh lists the AI dotfiles itself (`AI_DOTFILES`) and the src/ walk skips them along with CLAUDE.md and AGENTS.md, so an older src/ that still holds a pointer copy can never overwrite a user's file; `.github/copilot-instructions.md` still follows the platform (skipped on `none`).
- Decided: release.sh's SHIP_MUST_TRACK guards `src/.github` and `src/.gitignore.template`, the hand-kept distributables left.
- Decided: the config check counts the comment lines directly above each key (exactly one), proves itself on a two-line fixture, and also requires the precedence header line.
- Decided: glossary lines are one physical line each, so "one line per term" is checkable; test-manual-lean.sh checks the block, the terms, that in review / signed off / lands / held are not defined again elsewhere, and that the deleted sections stay gone.
- Decided: card verdicts settle in the glossary (RELEVANT a real need, OUTDATED done/not real/replaced, STALE still right but low priority), and chat-folder.sh's STALE definition drops "superseded", which OUTDATED owns; crew.sh's "starts warm" reads "ready to start the moment it is free".
- Decided: `sprintbias_set_task_plan` inserts **Plan** after **Created** for every older task (one with **Docs** too), because **Created** is on every task the template ever wrote; a task with no **Created** is refused unchanged, as before.
- Decided: rule 4 reads "mean finished work" in place of "not stale", so "stale" keeps its one card meaning.

### Edges found
- Older tasks: no **Plan**/**Docs** field, an old **Docs** field, and no anchor at all; each proved in test-plan-lifecycle.sh, plus a second run leaving one **Plan** line.
- Update path: an existing install keeps its old config text and DOC_STATE header (setup leaves user territory as written); only fresh installs get the new forms.
- Dotfiles: a user's own `.cursorrules` text stays and the pointer is written once across two runs; copilot is reached only on a GitHub platform.
- Fix-task filing (lib.sh `<!-- sb:hint  After work only` marker) and the template scrub still find the template's hints after the rewrite (test-promote, test-scrub-scaffold).

### Doc follow-ups
- `docs/guides/running-tests.md` — its path table still lists `docs/tests/*.md` "Product test loops a user writes with newtest" and says `.TEMPLATE-test.md` ships as their template; both are retired by this task.
- `CONTRIBUTING.md` — step 2 still says to run `./sprint.sh validate --commands`, which is retired; `bash docs/tests/test-commands.sh` is its live form.

### Notes for others
- #693 (retire the test-loop template) is met by this task and can close COMPLETE.
- #727 (test-manual-lean over its word cap) is met: the manual is 2,470 words against the new 2,500 cap.

### Files changed
DOCUMENTATION.md
GETSTARTED.md
CHANGELOG.md
CONTRIBUTING.md
setup.sh
release.sh
docs/sprintbias/config
docs/sprintbias/DOC_STATE.md
docs/sprintbias/lib.sh
docs/sprintbias/ai/task-creation.md
docs/sprintbias/help/newtask.md
docs/sprintbias/help/work.md
docs/sprintbias/scripts/chat-folder.sh
docs/sprintbias/scripts/crew.sh
docs/tasks/.TEMPLATE-task.md
docs/ideas/.TEMPLATE-idea.md
docs/tests/.TEMPLATE-test.md
src/docs/tests/.TEMPLATE-test.md
src/CLAUDE.md
src/AGENTS.md
src/.cursorrules
src/.windsurfrules
src/.github/copilot-instructions.md
docs/tests/test-manual-lean.sh
docs/tests/test-setup-guard.sh
docs/tests/test-plan-lifecycle.sh
docs/tests/test-proof.sh
docs/tests/test-python3-needs.sh
docs/tests/test-run-journal.sh

**Proof**: 2026-11-29 · bash docs/tests/test-manual-lean.sh && bash docs/tests/test-no-stale-refs.sh && bash docs/tests/test-positive-language.sh && bash docs/tests/test-setup-guard.sh && bash docs/tests/test-policy.sh && bash docs/tests/test-plan-lifecycle.sh · pass


**Polished**: 2026-11-29 · 0 fixed · 0 filed
