# Task 704: One rule per call in the work and idea prompts: missing access, sources of truth, draft first

**Feature**: none
**Created**: 2026-11-29
**Docs**: none
**Plan**: 48
**From plan**: none
**Depends on**: none
**Dependents**: 712, 720
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-policy.sh, docs/tests/test-positive-language.sh
**Refined**: 0
**Reworked**: 0
**Touching:** docs/sprintbias/guides/build.md, docs/sprintbias/help/work.md, docs/sprintbias/help/chat.md, docs/sprintbias/help/plan.md, docs/sprintbias/lib.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/chat.sh, docs/sprintbias/scripts/gate-lib.sh, docs/tests/test-create.sh, docs/tests/test-finish-rule.sh, docs/sprintbias/ai/task-creation.md, docs/sprintbias/guides/use_chat.md, docs/sprintbias/scripts/create-idea.sh, docs/sprintbias/ai/feynman-method.md, docs/sprintbias/ai/conversation.md, docs/tests/test-policy.sh

## Problem

The prompts an agent runs under contradict themselves, so under ambiguity the agent picks either path. Missing access reads "cannot start, blocked" in lib.sh:841, lib.sh:1976, work.sh:1612, chat.sh:329, chat-sprint.sh:417, task-creation.md:78 and use_chat.md:110, while chat-folder.sh:287 and gate-lib.sh:223 say build to a stub and file the person's step. The orient line (lib.sh:656) says never change a source of truth while build.md ## Docs in step says update descriptive sources directly. The idea prompts say "ask at least one question per section before writing it" (create-idea.sh:86, feynman-method.md:19) while start.md:27 says draft first, and create-idea.sh:149 "don't repeat what the person said back" contradicts conversation.md:15 "restate the emerging shape".

## Done when (automated)

- [x] Missing access has one rule, one bullet in docs/sprintbias/guides/build.md ## Every change: build to a stub, land, and file an `**Owner**: human` task. Every line that gives missing access as a reason to block (lib.sh:841, lib.sh:1976, work.sh:1612, chat.sh:307, chat.sh:328, chat-sprint.sh:417, task-creation.md:78, task-creation.md:157, use_chat.md:110, help/work.md:162, help/chat.md:91, help/plan.md:83, learning/status.py:123) reads BLOCKED as only "no reasonable reading" and points at the build.md rule or drops the access wording. test-policy.sh fails when `grep -rnE ', or (it )?needs? (your )?access|reading, or access' docs/sprintbias` finds any line
- [x] The orient line (lib.sh:656) and build.md ## Docs in step agree: the orient line says keep each source of truth accurate and points to build.md for which you update and which go under ### Doc follow-ups; test-policy.sh checks the orient text no longer carries "never change one"
- [x] create-idea.sh's prompt is the pointer to feynman-method.md plus the file-writing steps (create-idea.sh:77-152 no longer restates the nine sections); feynman-method.md, start.md and conversation.md all say draft first, then refine with one question at a time; test-policy.sh fails on "at least one question per section"
- [x] `bash docs/tests/test-policy.sh` and `bash docs/tests/test-positive-language.sh` pass, and the work prompt that test-policy.sh renders stays under its word caps (below 1155 words and at most 70% of 1676)

## Signoff (human)

## Notes

Audit (prompts auditor) items 2, 3, 4. create-idea.sh:77-152 restates all nine feynman sections inline; create-idea.sh:149 "don't repeat what the person said back" contradicts conversation.md:15 "restate the emerging shape".

Decided (owner, 2026-11-29): the owner approved the full audit ("All of this looks strong"), command retirements included.

- Decided: the missing-access rule lives in build.md, because build.md is the rule every worker, gate and chat prompt already reads and CONTRIBUTING.md puts a prompt fragment's judgment once in the phase guide; the fragments keep only their output contract.
- Decided: the fix adds grep guards to test-policy.sh, not a new test file, because test-policy.sh already guards prompt wording and a returning contradiction then fails the suite.
- Decided: chat-folder.sh:287's wording is the model for the BLOCKED line, because it already states the stub rule positively.
- Decided: the grep guard matches the blocked-reason phrasing (`, or (it )?needs? (your )?access`, `reading, or access`) instead of every `access or credentials`, because gate-lib.sh:223 and chat-folder.sh:287 already state the stub rule correctly with those words, so a guard on the bare phrase would fail on the right wording.
- Decided: the help pages (work.md:162, chat.md:91, plan.md:83), task-creation.md:157, chat.sh:307 and the status.py label join the fix, because they carry the same "or access" blocked reason the audit missed; one rule only holds when every surface agrees.
- Decided: this task keeps blocked/ and the BLOCKED stamp and only aligns their wording, because retiring blocked/ is task 715's job; 715 then edits lines that already agree.
- Decided: feynman-method.md's "Fill a section only from the person's answers" becomes draft-then-confirm, because it states the same ask-before-writing rule that start.md:27 reverses.

## References

The 2026-11-29 six-auditor review (manual, prompts, commands, demos, engine, scripts).

## Grounding

**Sources:** `DOCUMENTATION.md` (product manual: blocked ≠ dependent, rule 6), `CONTRIBUTING.md` (a prompt fragment's judgment lives once in the phase guide; test-policy.sh word cap), `docs/sprintbias/help/_registry` (command catalog; help pages touched for wording only, no command change)
**Standards:** `CLAUDE.md` → ## Guiding principles (4. Instruct positively), `docs/sprintbias/guides/build.md` → ## Every change and ## Docs in step (where the one rule lives), `docs/sprintbias/guides/doc-style.md` (guide wording)
**Terms:**
- **blocked ≠ dependent** — "*Blocked* = *this* task can't start (no reasonable reading of it); fix with `chat <id>`, then re-gate. A question is decided, not blocked (rule 6). *Dependent* = clear but waiting on another task via `Depends on`; it stays where it is."
**Conflicts:**
- Done when's guard "`access or credentials` outside build.md" vs gate-lib.sh:223 and chat-folder.sh:287, which use those words for the correct stub rule → the guard matches the blocked-reason phrasing instead (Decided in Notes).
- The Problem's line list vs the code: help/work.md:162, help/chat.md:91, help/plan.md:83, task-creation.md:157, chat.sh:307 and learning/status.py:123 carry the same contradiction → added to Done when and Touching.
- The manual (DOCUMENTATION.md blocked ≠ dependent) already says blocked = no reasonable reading → the prompts move to the manual; the manual stays as written.
- The orient line "never change one to make your work fit it" vs build.md ## Docs in step "Descriptive sources … you update directly" → the orient line says keep each source accurate, never bend one to fit the work, and points to build.md for which you update and which go under ### Doc follow-ups.
- Task 715 retires blocked/ later in plan 48 → this task aligns wording only (Decided in Notes).
- learning/status.py and scripts/chat-sprint.sh, named in Done when, no longer exist (removed by earlier plan-48 work) → nothing to fix there; the grep guard covers whatever replaced them.
- The work prompt names `docs/sprintbias/guides/build.md` a governing policy doc that stays as written, while this owner-approved task adds a bullet to it → in this repo build.md is product source (CLAUDE.md), and the owner approved this exact change, so the bullet lands here.

## Questions

**Status: READY**

### Already complete
- gate-lib.sh:220-225 and chat-folder.sh:285-287 already state the stub rule: missing access is built to a placeholder and filed as person work; BLOCKED = no reasonable reading.
- DOCUMENTATION.md (blocked ≠ dependent) already defines blocked as no reasonable reading only.
- start.md:27 and start.sh:136 already say draft first, then one question at a time.
- build.md ## Every change carries no missing-access bullet yet; ## Docs in step splits descriptive sources from governing ones.
- test-policy.sh holds the work-prompt word caps (lines 241-247) and no guards for these phrases yet.

### Remaining work
- Add the missing-access bullet to build.md ## Every change; rewrite the 13 "or access" blocked-reason lines to "no reasonable reading" (pointing at build.md where a prompt needs the rule).
- Rewrite the orient source-of-truth sentence in lib.sh (~656) to agree with build.md ## Docs in step.
- Cut create-idea.sh's APPEND_PROMPT (77-152) to the feynman-method.md pointer plus the file-writing steps; make feynman-method.md (line 19), conversation.md and start.md agree: draft first, then refine with one question at a time.
- Add the three grep guards to test-policy.sh; run test-policy.sh and test-positive-language.sh.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The work, chat, gate and idea prompts now carry one rule per call: blocked means no reasonable reading (missing access is built to a stub, one bullet in build.md), the orient line keeps sources of truth accurate and points at build.md ## Docs in step, and the idea session drafts first, then refines one question at a time.

Tests run: `bash docs/tests/test-policy.sh` (205 passed; work prompt 1147 words), `bash docs/tests/test-positive-language.sh` (27 passed), plus neighbors `test-create.sh`, `test-finish-rule.sh`, `test-start.sh`, `test-chat.sh`, `test-dep-work.sh`, `test-work-resume.sh`, `test-work-landing.sh`.

### Decided
- Decided: the test-loop line in the work prompt reads "Cannot start (no reasonable reading of it)" with no access clause, because the same prompt's rules block already states the stub rule, and the duplicate pushed the prompt one word over its 1155 cap.
- Decided: gate-lib.sh's ## BLOCKED paragraph names "what is missing from its reading" instead of "the reading, or the access", because missing access is no longer a BLOCKED reason.
- Decided: create-idea.sh points at feynman-method.md for the sections and the Ready-to-build checks, and keeps only the file-writing steps, because the protocol already holds both; test-create.sh now checks the pointer and the protocol instead of the restated prompt.
- Decided: the orient line reads "keep each one accurate, and when your work conflicts with one, name the conflict; build.md ## Docs in step says which you update and which go under ### Doc follow-ups", because that is the positive form of "never bend one to fit the work" and it agrees with build.md.

### Edges found
- Stale test: test-finish-rule.sh and test-create.sh pinned the old wording; updated with the change.
- Other agent's file: `./sprint.sh validate --commands` stops on a syntax error at docs/sprintbias/scripts/validate-tasks.sh:360, a file task 710 is changing (not touched here).

### Files changed
- docs/sprintbias/guides/build.md
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/chat.sh
- docs/sprintbias/scripts/gate-lib.sh
- docs/sprintbias/scripts/create-idea.sh
- docs/sprintbias/ai/task-creation.md
- docs/sprintbias/ai/feynman-method.md
- docs/sprintbias/ai/conversation.md
- docs/sprintbias/guides/use_chat.md
- docs/sprintbias/help/work.md
- docs/sprintbias/help/chat.md
- docs/sprintbias/help/plan.md
- docs/tests/test-policy.sh
- docs/tests/test-create.sh
- docs/tests/test-finish-rule.sh
- CHANGELOG.md

**Proof**: 2026-11-29 · bash docs/tests/test-policy.sh && bash docs/tests/test-positive-language.sh · pass


**Polished**: 2026-11-29 · 0 fixed · 0 filed
