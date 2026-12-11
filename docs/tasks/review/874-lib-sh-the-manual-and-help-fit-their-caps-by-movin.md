# Task 874: lib.sh, the manual and help fit their caps by moving code out, not trimming

**Feature**: none
**Created**: 2026-12-11
**Plan**: 65
**From plan**: none
**Depends on**: 873
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-policy.sh; bash docs/tests/test-manual-lean.sh; bash docs/tests/test-lib-unused.sh; bash docs/tests/test-commands.sh; bash docs/tests/test-docs.sh
**Refined**: 0
**Reworked**: 0

## Problem

Every plan pushes lib.sh over its 6000-line cap and the manual, help pages and chat prompt over their word caps, and each run spends repair rounds and fix tasks trimming them back: lib.sh is at 6025 lines, the manual at 2520 words, and #869 lists help/work.md, the chat prompt and the help total. Trimming a few lines at a time never holds. Moving whole topics out of lib.sh into the topic libraries that already exist, and moving reference detail out of the manual into help pages, keeps the caps with room to spare.

## Done when (automated)

- [x] lib.sh is under 5500 lines because whole sections moved to the libraries their callers already source (work-lib.sh, polish-lib.sh, gate-lib.sh, flaky-lib.sh or a new `*-lib.sh`), each sourced by every script that calls it; `bash docs/tests/test-policy.sh` (Code line caps) and `bash docs/tests/test-lib-unused.sh`.
- [x] Every command whose script sources a moved library still runs: `bash docs/tests/test-commands.sh`.
- [x] DOCUMENTATION.md is under 2450 words, with reference detail moved to the help page that owns it; `bash docs/tests/test-manual-lean.sh`.
- [x] help/work.md is at most 1067 words, the `chat <id>` prompt at most 1067 words besides the method, and help/*.md + _registry at most 10670 words (3% under each cap), by moving or deleting repeated detail rather than raising a cap; `bash docs/tests/test-policy.sh` (Help budgets) and `bash docs/tests/test-docs.sh`.
- [x] The agent-markers comment above `SPRINTBIAS_AGENT_MARKERS` (lib.sh, ## AI execution mode, from #852) is three lines or fewer; `bash docs/tests/test-policy.sh` (Comment contracts).

## Signoff (human)

None — the suite proves everything.

## Notes

- Replaces the cap tasks #864, #868, #871, #872 and #869 covers the same pages; #869 is folded in here.
- Raising a cap is out: the caps keep context cost down (CLAUDE.md lens 2).
- Measured 2026-12-11: lib.sh 6025 lines (cap 6000), manual 2520 words (cap 2500), help/work.md 1146 (cap 1100), `chat <id>` prompt 1116 (cap 1100), help total 11799 (cap 11000), comment run at lib.sh `SPRINTBIAS_AGENT_MARKERS` 4 lines.
- Large lib.sh sections that fit a topic library: ## Reruns and flaky tests (~106 lines → flaky-lib.sh), ## The plan's full suite (~259 → a library ship.sh/polish.sh source), ## The human test: one per plan (~675), ## Plan-membership reverse index (~441). Move whole sections; check each function's callers (grep -w) so every caller sources its new home.
- Decided: the help total comes down by deleting text that repeats across help pages or repeats the manual, because moving manual detail into help adds words there; a manual paragraph moved to a help page replaces that page's shorter mention of it, and the net help total still lands at or under 10670.
- Decided: the full suite (`run-all.sh`) is dropped from Done when, because CONTRIBUTING.md step 2 runs it once at plan close (`ship plan:N`); the worker runs the named scripts plus test-commands.sh and test-docs.sh.
- Decided: depends on #873, because #873 deletes `sprintbias_next_dep_resolution` and fixes `sprintbias_dead_pointers` in lib.sh (same file) and makes test-lib-unused green; this task runs after it in sequence.

## References

docs/sprintbias/lib.sh
docs/sprintbias/scripts/*-lib.sh
DOCUMENTATION.md
docs/sprintbias/help/
docs/tests/test-policy.sh
docs/tests/test-manual-lean.sh
docs/tests/test-lib-unused.sh
docs/sprintbias/guides/doc-style.md

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/signoff-lib.sh, docs/sprintbias/scripts/flaky-lib.sh, docs/sprintbias/scripts/gate-lib.sh, docs/sprintbias/scripts/polish-lib.sh, docs/sprintbias/scripts/plan-check.sh, docs/sprintbias/scripts/chat.sh, DOCUMENTATION.md, docs/sprintbias/help/*.md, docs/project.md, CHANGELOG.md, docs/tests/test-chat.sh, docs/tests/test-crew.sh, docs/tests/test-person-only.sh, docs/tests/test-plan-board.sh, docs/tests/test-promote.sh, docs/tests/test-proof.sh, docs/tests/test-human-test.sh
**Uses:** docs/tests/test-policy.sh, docs/tests/test-manual-lean.sh, docs/tests/test-lib-unused.sh, sprint.sh, docs/sprintbias/ai/conversation.md

**Sources:** `DOCUMENTATION.md` (product manual), `docs/sprintbias/help/_registry` (command catalog; help index), `CONTRIBUTING.md` (what ships, change steps), `docs/guides/running-tests.md` (test ladder), `CLAUDE.md` (guiding principles: lens 2 context cost)
**Standards:** `CLAUDE.md` → ## Guiding principles (lens 2: minimize context cost; pruning is a feature), `CLAUDE.md` → ## How we work (delete before simplify), `docs/sprintbias/guides/doc-style.md` → help/manual prose
**Terms:**
- None.
**Conflicts:**
- Done when listed the full suite, CONTRIBUTING.md step 2 leaves it to plan close → the worker runs the named scripts; the full suite runs at `ship plan:N`.
- Moving manual detail into help pages pushes the help total (already 799 over) further over → the help total is cut by deleting repetition, and each moved manual paragraph replaces the help page's existing mention.
- #873 also edits lib.sh and owns the test-lib-unused fix → this task depends on #873 and runs after it.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- Checked `wc -l docs/sprintbias/lib.sh`: 6025 lines, over the 6000 cap.
- `bash docs/tests/test-policy.sh`: 5 fails (lib.sh line cap, comment run at the agent-markers block, `chat <id>` prompt 1116, help/work.md 1146, help total 11799).
- `bash docs/tests/test-manual-lean.sh`: manual 2520 words (> 2500).
- `bash docs/tests/test-lib-unused.sh`: `sprintbias_next_dep_resolution` unused; #873 deletes it.
- Topic libraries exist: work-lib.sh, polish-lib.sh, gate-lib.sh, flaky-lib.sh.

### Remaining work
- Move whole lib.sh sections (at least ~525 lines) to topic libraries, sourced by every caller.
- Trim the agent-markers comment to three lines.
- Cut DOCUMENTATION.md to under 2450 words by moving reference detail to its help page.
- Bring help/work.md and the `chat <id>` prompt to 1067 words or fewer and the help total to 10670 or fewer, by deleting repetition.
- Run the named test scripts plus test-commands.sh and test-docs.sh.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Whole lib.sh sections moved to topic libraries (lib.sh 6025 → 5339 lines), and the manual, help pages and `chat <id>` prompt cut to under their caps by deleting repeated detail. Tests run: test-policy, test-manual-lean, test-lib-unused, test-commands, test-docs, plus test-plan-lifecycle, test-polish-routing, test-dep-work, test-status-feedback, test-consequences, test-validate-tasks, test-human-test, test-person-only, test-plan-board, test-promote, test-proof, test-chat, test-crew, test-help-resolve, test-rules-checked, test-plan-think-report — all green.

Measured after: lib.sh 5339 lines; DOCUMENTATION.md 2441 words; help/work.md 1055; `chat <id>` prompt 1065 besides the method; help/*.md + _registry ~10396; the agent-markers comment 3 lines with its section header.

### Decided
- Decided: fixed the manual's Provider and model pointer now reads "(`help config`; every key and its default is in `default.conf`)", because it said `help config` lists each key, and that page leaves out BUDGET_WORK, TEST_ROOTS, BREAK_MAX_TURNS, BUDGET_BREAK and PARALLEL_SHARED_FILES, the detail #874 moved out of the manual
- Decided: ## Reruns and flaky tests moves whole to flaky-lib.sh, because its only callers (proof.sh, polish-lib.sh) already source it.
- Decided: `sprintbias_file_fix_task` and the human-test writing block (`sprintbias_dep_order` through `sprintbias_plan_ensure_human_test`) move to a new `scripts/signoff-lib.sh`, sourced by gate-lib.sh, polish-lib.sh and plan-check.sh, because those three reach every caller (work, pipeline, plan start, chat-folder, gate-to-next through gate-lib; ship, polish through polish-lib) with one source line each; the predicates (`sprintbias_is_human_task` …) and `sprintbias_unmet_deps` stay in lib.sh because lib.sh itself calls them.
- Decided: the leftover lib.sh header "The plan's full suite" becomes "Unmet dependencies", because only `sprintbias_unmet_deps` and `sprintbias_deps_not_sprint_ready` remain under it.
- Decided: the `chat <id>` prompt keeps `sprintbias_consequence_rule` (test-consequences pins it) and drops repeats instead: the section list the template already carries, the CONTEXT restatements, and "never how to build it" (the prompt's first line already says so); test-chat's two pinned phrases follow the new wording.
- Decided: the manual drops the config key-file list, BUDGET_WORK, TEST_ROOTS/TEST_RUN and the crew emit/exec gloss, because help config, help work, help ship/proof and help crew already own them; help crew gains the exec half of the emit/exec line.
- Decided: tests that source only lib.sh and call a moved function now source its library too (test-person-only, test-plan-board, test-promote, test-proof), and test-crew Test 19 copies signoff-lib.sh beside plan-check.sh.

### Edges found
- isolated install: a test that copies one script (plan-check.sh) without its new library fails with "command not found" at the moved function — test-crew Test 19, fixed by copying signoff-lib.sh.
- sourcing: a test that sources lib.sh alone and calls a moved function breaks — fixed in each caller found by grep -w.

### Files changed
docs/sprintbias/lib.sh
docs/sprintbias/scripts/signoff-lib.sh
docs/sprintbias/scripts/flaky-lib.sh
docs/sprintbias/scripts/gate-lib.sh
docs/sprintbias/scripts/polish-lib.sh
docs/sprintbias/scripts/plan-check.sh
docs/sprintbias/scripts/chat.sh
DOCUMENTATION.md
docs/sprintbias/help/work.md
docs/sprintbias/help/polish.md
docs/sprintbias/help/ship.md
docs/sprintbias/help/proof.md
docs/sprintbias/help/chat.md
docs/sprintbias/help/plan.md
docs/sprintbias/help/newplan.md
docs/sprintbias/help/validate.md
docs/sprintbias/help/config.md
docs/sprintbias/help/crew.md
docs/sprintbias/help/profile.md
docs/sprintbias/help/start.md
docs/sprintbias/help/status.md
docs/project.md
CHANGELOG.md
docs/tests/test-chat.sh
docs/tests/test-crew.sh
docs/tests/test-person-only.sh
docs/tests/test-plan-board.sh
docs/tests/test-promote.sh
docs/tests/test-proof.sh
docs/tests/test-human-test.sh

**Proof**: 2026-12-11 · bash docs/tests/test-policy.sh; bash docs/tests/test-manual-lean.sh; bash docs/tests/test-lib-unused.sh; bash docs/tests/test-commands.sh; bash docs/tests/test-docs.sh · pass

**Breaker**: 18 cases tried · polish

**Polished**: 2026-12-11 · 4 fixed · 0 filed
