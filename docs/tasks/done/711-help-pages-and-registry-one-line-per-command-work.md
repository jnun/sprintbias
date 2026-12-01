# Task 711: Help pages and registry: one line per command, work/plan/promote/chat near 1,100 words each

**Feature**: none
**Created**: 2026-11-29
**Docs**: none
**Plan**: 48
**From plan**: none
**Depends on**: 710, 716, 721, 722
**Dependents**: 713
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-help-resolve.sh, docs/tests/test-command-matrix-smoke.sh, docs/tests/test-positive-language.sh, docs/tests/test-commands.sh, docs/tests/test-policy.sh
**Refined**: 0
**Reworked**: 0
**Touching:** docs/sprintbias/help/_registry, docs/sprintbias/help/work.md, docs/sprintbias/help/plan.md, docs/sprintbias/help/ship.md, docs/sprintbias/help/chat.md, docs/sprintbias/help/crew.md, docs/sprintbias/help/polish.md, docs/sprintbias/help/newtask.md, docs/sprintbias/help/newplan.md, docs/sprintbias/help/newidea.md, docs/sprintbias/help/newfeature.md, docs/sprintbias/help/proof.md, docs/sprintbias/help/profile.md, docs/sprintbias/help/sync.md, docs/sprintbias/help/validate.md, docs/sprintbias/help/status.md, docs/tests/test-policy.sh, docs/tests/test-help-resolve.sh, sprint.sh, CHANGELOG.md

## Problem

The registry's summaries run to paragraphs (plan 117 words, promote 95; _registry is 1,403 words) and `./sprint.sh help` prints 1,219 words. work.md (3,052), plan.md (2,832), promote.md (2,528) and chat.md (2,276) hold over half of all help, each stating the same facts up to three times and explaining internals a user does not need.

## Done when (automated)

- [x] Every registry summary (the fourth field of each row, sub-form rows included) is one line of 12 words or fewer, in plain words; `bash docs/tests/test-policy.sh` counts each one and fails over 12
- [x] work.md, plan.md, chat.md and the page that holds promote's jobs (ship.md after #721) are each 1,100 words or fewer (`wc -w`), held by `bash docs/tests/test-policy.sh`: what each verb does, its inputs, usage, one example; a fact repeated across pages lives once (the manual or the page) with a pointer elsewhere
- [x] help/*.md plus _registry total 11,000 words or fewer, about 40% under the 18,700 the pages left after the retirements hold today; test-policy.sh holds both budgets
- [x] Negations with a positive form in help pages are rewritten (help auditor item 18); test-positive-language.sh passes
- [x] help/newtask.md's feature argument is in the registry usage (`bash docs/tests/test-help-resolve.sh`); each model example in help/ names a model the current config resolves (an alias such as `opus`, or a current full id)
- [x] `bash docs/tests/test-commands.sh` (built by #710), `bash docs/tests/test-help-resolve.sh`, `bash docs/tests/test-command-matrix-smoke.sh`, `bash docs/tests/test-positive-language.sh` and `bash docs/tests/test-policy.sh` pass

## Signoff (human)

- Read `./sprint.sh help` and `./sprint.sh help work` cold: each command reads clearly in one line, and the work page tells a newcomer what to type without a second page.

## Notes

Audit: help auditor items 1-3, 8, 14, 17, 18, 20. Runs after the retirements so pages for retired commands are already gone.

Decided (owner, 2026-11-29): the owner approved the full audit ("All of this looks strong"), command retirements included.

- Decided: the 40% target is an absolute budget of 11,000 words, because the 21,314 words today include pages the retirements delete (gate, shell, agents, fast, model: 2,629), and a fixed number is a check that cannot drift with its baseline.
- Decided: **Depends on** names #710, #716, #721 and #722, because #710 waits on every retirement and builds test-commands.sh, and #716/#721/#722 change the words and the promote page name these pages are rewritten in; trimming before them would mean a second rewrite.
- Decided: the 1,100-word cap follows promote's jobs to ship.md once #721 lands, because the budget is about the page a user reads for that verb, not its old file name.
- Decided: model examples may use an alias (`opus`, `sonnet`), because an alias resolves to the current model and never goes stale; a full id written out must be current.
- Decided: `./sprint.sh help` output gets no separate cap, because it is generated from the registry and shrinks with the 12-word summaries.

## References

The 2026-11-29 six-auditor review (manual, prompts, commands, demos, engine, scripts).

## Grounding

**Sources:** `docs/sprintbias/help/_registry` (command catalog), `DOCUMENTATION.md` (manual; where a fact repeated across pages lives once), `docs/guides/command-matrix.md` (surfaces cross-check), `docs/guides/running-tests.md` (test ladder)
**Standards:** `docs/sprintbias/guides/doc-style.md` → help page shape and plain words; root `CLAUDE.md` → Guiding principles 2 (minimize context cost) and 4 (instruct positively)
**Terms:**
- None. (The manual has no glossary yet; #713 writes one. Use the folder words backlog/next/doing/review/done as #716 leaves them.)
**Conflicts:**
- The Notes said **Depends on** names #710 only; the field lists 710, 716, 721, 722 → the field holds and the Decided line now says why.
- `docs/tests/test-commands.sh` does not exist yet → #710 creates it when it moves the command check; this task waits on #710.
- #721 renames promote.md to ship.md → the 1,100-word cap applies to the page holding promote's jobs.
- model.md retires under #718 (via #710) → the model-example check covers the pages that remain (chat.md, config.md, …).

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `_registry` is 1,403 words; summaries run to paragraphs (plan, chat, newplan, start well over 12 words).
- work.md 3,052, plan.md 2,832, promote.md 2,528, chat.md 2,276 words; help/*.md total 19,911 (before retirements).
- `./sprint.sh help` prints 1,219 words.
- newtask's registry usage is `<description> [--from-plan N]`; the feature argument from newtask.md:8 is missing.
- test-policy.sh holds no help word budget or summary cap yet; test-commands.sh is not built yet (#710).

### Remaining work
- Cut each registry summary to 12 words or fewer; add newtask's feature argument to its usage.
- Rewrite work/plan/chat/ship pages to 1,100 words or fewer each; move a fact repeated across pages to one home with a pointer.
- Bring help/*.md plus _registry to 11,000 words or fewer.
- Rewrite help-page negations that have a positive form.
- Add the 12-word summary check, the four page caps and the 11,000 total to test-policy.sh.
- Run the named Tests and `./sprint.sh validate --commands`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The registry's summaries are one line of 12 words or fewer, the work, plan, chat and ship help pages are rewritten to about 1,040 words each, and test-policy.sh holds both budgets.

Tests run: `bash docs/tests/test-help-resolve.sh` (52/0), `test-command-matrix-smoke.sh` (138/0), `test-positive-language.sh` (27/0), `test-commands.sh` (every command surfaced), `test-policy.sh` (241/0). Neighbours that read help pages were run before and after; none gained a failure from this change (see below).

Numbers: work.md 3,234 → 1,039 words, plan.md 2,856 → 1,046, ship.md 2,279 → 1,025, chat.md 2,158 → 1,068; `_registry` 1,136 → 509; help/*.md plus `_registry` 17,877 → 10,822; `./sprint.sh help` prints 509 words (was 1,219).

### Decided
- Decided: provider flags (`-g`/`-c`) and the model order live once in `help config`, and work/plan/chat/polish point there, because the four pages repeated the same order block word for word.
- Decided: each page keeps the full usage block (every flag its script parses), because test-docs.sh holds help and script flags in step; prose that repeated the usage lines went instead.
- Decided: the lead's in-session exec-mode recipe (`SPRINTBIAS_MODE=exec ./sprint.sh work --parallel plan:N`) leaves help/work.md, because the lead prompt in crew.sh and guides/crew.md carry it and only the lead uses it.
- Decided: the ship and polish summaries name "fix", because `help fix` resolves by registry keywords and should still list both; test-help-resolve.sh's summary check now matches polish's new summary.
- Decided: the model example in `./sprint.sh help` (sprint.sh line 118) is `opus`, because `claude-opus-4-8` is no longer current and an alias stays current; this is the only line changed in sprint.sh, which #719 also edits.
- Decided: work.md drops "blocked/ holds work that cannot start", because #716 retired blocked/ (validate.md: task states are five), though test-finish-rule.sh still pins it.

### Edges found
- help resolver: shortening a summary drops its keywords, so `help <word>` stops listing that command (`help fix` lost ship and polish until both summaries named "fix").

### Notes for other tasks
- test-docs.sh fails: `--model` reads stale on chat/config/plan/polish/work because model parsing moved from scripts/*.sh into lib.sh (#719's work). Reported to the live session; it is not caused by this task.
- test-finish-rule.sh still pins the retired blocked/ wording (`help/work: blocked/ = cannot start`, `help/status: **Blocked** — …`) plus gate/emit lines; those failed before this task and belong with #716's vocabulary change.
- Failing before and after, unrelated: test-manual-lean.sh (manual over 3,900 words, help/fast.md checks for a retired page), test-plan-think-report.sh (3 checks), test-work-parallel.sh (follow-on gate checks).

### Files changed
- docs/sprintbias/help/_registry
- docs/sprintbias/help/work.md
- docs/sprintbias/help/plan.md
- docs/sprintbias/help/ship.md
- docs/sprintbias/help/chat.md
- docs/sprintbias/help/polish.md
- docs/sprintbias/help/crew.md
- docs/sprintbias/help/newtask.md
- docs/sprintbias/help/newplan.md
- docs/sprintbias/help/newidea.md
- docs/sprintbias/help/newfeature.md
- docs/sprintbias/help/proof.md
- docs/sprintbias/help/profile.md
- docs/sprintbias/help/sync.md
- docs/sprintbias/help/validate.md
- docs/sprintbias/help/status.md
- docs/tests/test-policy.sh
- docs/tests/test-help-resolve.sh
- sprint.sh
- CHANGELOG.md

**Proof**: 2026-11-29 · bash docs/tests/test-help-resolve.sh; bash docs/tests/test-command-matrix-smoke.sh; bash docs/tests/test-positive-language.sh; bash docs/tests/test-commands.sh; bash docs/tests/test-policy.sh · pass


**Polished**: 2026-11-29 · 0 fixed · 0 filed
