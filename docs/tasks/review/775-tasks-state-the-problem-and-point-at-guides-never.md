# Task 775: Tasks state the problem and point at guides, never at line numbers

**Feature**: none
**Created**: 2026-12-02
**Plan**: 52
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-task-rules.sh, docs/tests/test-policy.sh, docs/tests/test-positive-language.sh, docs/tests/test-changelog.sh
**Refined**: 0
**Reworked**: 0

## Problem

Some tasks point the worker at a line number. Line numbers go stale with the next edit. The worker then searches for moved code or edits the wrong place. A good task names the problem, what done looks like and the guide to follow. The worker reads the code and decides how.

## Done when (automated)

- [x] `docs/tasks/.TEMPLATE-task.md` holds the task-writing rules in a few short lines: name the problem, name what done looks like, name the guides it rests on, point at code by file or function, and write positive, simple, direct sentences. `bash docs/tests/test-task-rules.sh` checks each rule is there.
- [x] Every prompt that writes or rewrites a task body names `docs/tasks/.TEMPLATE-task.md` as the rules to read first: the readiness check (`gate-lib.sh`), chat (`chat.sh`, `chat-folder.sh`, `chat-plan.sh`, `chat-bugs.sh`), plan think (`plan-think.sh`), and the `lib.sh` fragments that tell an agent to file a new task with `./sprint.sh newtask` and fill it. `bash docs/tests/test-task-rules.sh` renders or reads each one and checks the pointer.
- [x] Those prompts carry no copy of the five rules; each keeps only the output contract the shell reads (section headings, a test in backticks under Done when). `bash docs/tests/test-task-rules.sh` checks a rule phrase from the template is absent from each prompt.
- [x] The readiness check's `### Already complete` asks for file or function, not paths/lines. `bash docs/tests/test-task-rules.sh`
- [x] `docs/sprintbias/ai/task-creation.md` points at the template for the rules and keeps no second copy; the template's closing hint no longer sends readers back to task-creation.md for the rules. `bash docs/tests/test-task-rules.sh`
- [x] Prompt word caps and the positive-language scan still pass. `bash docs/tests/test-policy.sh` and `bash docs/tests/test-positive-language.sh`
- [x] `CHANGELOG.md` has a `### Changed` bullet under `## Unreleased`. `bash docs/tests/test-changelog.sh`

## Signoff (human)

## Notes

- Decided: the rules live in the task template, and agents read it before they write a task, because every task starts from the template and the template keeps its hints.
- Decided: the checks go in a new `docs/tests/test-task-rules.sh`, because `test-docs.sh` only compares help flags with script flags and cannot see prompt text.
- Decided: prompts keep the section headings and the backticked-test rule the shell enforces, and point at the template for how to write, because CONTRIBUTING says a prompt fragment carries the output contract the shell reads.
- Decided: line references in reports shown in the conversation (plan think's reality check, chat plan's DONE ALREADY, the build rules check in `lib.sh`) stay, because they are evidence read now, not a pointer stored in a task body.
- Decided: `newtask` itself runs no AI; "newtask" in the brief means the prompts that tell an agent to file and fill a task.
## References

docs/tasks/.TEMPLATE-task.md
docs/sprintbias/ai/task-creation.md
docs/sprintbias/scripts/gate-lib.sh
docs/sprintbias/scripts/chat.sh
docs/sprintbias/scripts/chat-folder.sh
docs/sprintbias/scripts/chat-plan.sh
docs/sprintbias/scripts/chat-bugs.sh
docs/sprintbias/scripts/plan-think.sh
docs/sprintbias/lib.sh
docs/tests/test-finish-rule.sh — pattern for prompt-text checks

## Grounding

**Touching:** docs/tasks/.TEMPLATE-task.md, docs/sprintbias/ai/task-creation.md, docs/sprintbias/scripts/gate-lib.sh, docs/sprintbias/scripts/chat.sh, docs/sprintbias/scripts/chat-folder.sh, docs/sprintbias/scripts/chat-plan.sh, docs/sprintbias/scripts/chat-bugs.sh, docs/sprintbias/scripts/plan-think.sh, docs/sprintbias/lib.sh, docs/tests/test-task-rules.sh, CHANGELOG.md
**Uses:** docs/tests/test-policy.sh, docs/tests/test-positive-language.sh, docs/sprintbias/scripts/create-task.sh

**Sources:** `docs/tasks/.TEMPLATE-task.md` (shipped task template), `docs/sprintbias/ai/task-creation.md` (task-writing guidance), `docs/sprintbias/scripts/gate-lib.sh` (readiness check prompt), `docs/sprintbias/lib.sh` (prompt fragments), `CHANGELOG.md` (user-facing change log)
**Standards:** `CONTRIBUTING.md` → Making a change, step 3 (a prompt fragment carries the output contract and a policy line; keep `test-policy.sh` under its word cap); `CLAUDE.md` → Guiding principles 2 and 4 (context cost, instruct positively); `docs/sprintbias/guides/doc-style.md` (guide wording)
**Terms:**
- None.
**Conflicts:**
- The gate contract asks for "paths/lines when useful" under ### Already complete, against this rule → the work changes it to file or function.
- The template's last hint points readers to task-creation.md for guidance → the work makes the template the home of the rules and points task-creation.md at it.
- The original Done when named `test-docs.sh`, which checks help flags only → the checks move to the new `test-task-rules.sh`.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `docs/tasks/.TEMPLATE-task.md` has section hints but no line-number, file-or-function or guides rule.
- `ai/task-creation.md` holds the long guidance; no prompt names the template as rules to read (only `chat-bugs.sh` points at task-creation.md).
- `gate-lib.sh` `sprintbias_gate_contract` still asks for "paths/lines" in ### Already complete.
- `create-task.sh` (newtask) copies the template and runs no AI.

### Remaining work
- Write the rules into the template's hints.
- Point each task-writing prompt at the template; trim duplicated rule text to the shell's output contract.
- Change the gate's "paths/lines" to file or function.
- Point task-creation.md at the template.
- Add `docs/tests/test-task-rules.sh`; keep word caps and positive-language passing; add the CHANGELOG bullet.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The five task-writing rules now live once at the top of the task template, and every prompt that writes a task points there instead of carrying its own copy.

Tests run: `bash docs/tests/test-task-rules.sh` (65 pass), `test-positive-language.sh`, `test-changelog.sh`, `test-finish-rule.sh`, `test-consequences.sh`, `test-chat.sh`, `test-create.sh`, `test-scrub-scaffold.sh`, `test-human-test.sh`, `test-edge-cases.sh`, `test-five-steps.sh`, `test-grok-provider.sh`, `test-no-stale-refs.sh`, `test-rules-checked.sh`, `test-commands.sh` all pass. `test-policy.sh`: 256 pass, 2 fail, the same 2 as before this change (work.sh over its 2750-line cap, help words 11072 > 11000); this task adds to neither.

### Files changed
docs/tasks/.TEMPLATE-task.md
docs/sprintbias/ai/task-creation.md
docs/sprintbias/lib.sh
docs/sprintbias/scripts/gate-lib.sh
docs/sprintbias/scripts/chat.sh
docs/sprintbias/scripts/chat-folder.sh
docs/sprintbias/scripts/chat-plan.sh
docs/sprintbias/scripts/chat-bugs.sh
docs/sprintbias/scripts/plan-think.sh
docs/tests/test-task-rules.sh
docs/tests/test-chat.sh
CHANGELOG.md

### Decided
- Decided: one lib.sh helper, `sprintbias_task_rules`, prints the pointer and every prompt splices it, because one sentence in one place keeps the prompts in step.
- Decided: the rules sit in an `sb:hint` block above ## Problem, because the template's hints are what a writer sees first and the scaffold scrubber removes them once the task is worked, so filled tasks carry no extra text.
- Decided: the template's closing hint to task-creation.md is deleted, not reworded, because the rules now live in the template and pruning costs nothing.
- Decided: the worker's proof rule says "fill it by docs/tasks/.TEMPLATE-task.md", because that rule sits at its 181-word cap and the new wording is one word shorter.
- Decided: the handoff fragments (`sprintbias_split_rule`, the work handoff) keep their text, because they copy open Done when items word for word and write no new task body.
- Decided: task-creation.md's "Instruct positively" section becomes "Outcomes and moves" and keeps the examples, because the rule itself now lives in the template.
- Decided: chat-folder's finding step now says "the problem and what it costs a run of next/", because the old wording read as a copy of the task rule.
- Decided: test-chat's "template skipped" check now names the feature and idea templates, because the chat prompt now names the task template on purpose.

### Edges found
- other-agent drift: `test-plan-think-report.sh` fails 3 checks on `help/plan.md` text ("It reads the plan's Shape block", split and sweep lines), a file another task is editing; untouched here.
- pre-existing caps: `test-policy.sh` fails on work.sh line count and help word total, both from other work in this checkout.

**Proof**: 2026-12-04 · bash docs/tests/test-task-rules.sh · pass

**Breaker**: 16 cases tried · polish



**Polished**: 2026-12-10 · 5 fixed · 0 filed
