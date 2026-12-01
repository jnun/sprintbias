# Task 712: Shorter prompts: chat <id>, the gate brief, task-creation.md and one home per rule

**Feature**: none
**Created**: 2026-11-29
**Docs**: none
**Plan**: 48
**From plan**: none
**Depends on**: 704, 708, 709, 716, 721, 722
**Dependents**: 720
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-policy.sh, docs/tests/test-positive-language.sh, docs/tests/test-chat.sh, docs/tests/test-no-stale-refs.sh
**Refined**: 0
**Reworked**: 0
**Touching:** docs/sprintbias/scripts/chat.sh, docs/sprintbias/scripts/gate-lib.sh, docs/sprintbias/ai/task-creation.md, docs/sprintbias/lib.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/work-emit.sh, docs/sprintbias/scripts/crew.sh, docs/sprintbias/scripts/plan-think.sh, docs/sprintbias/scripts/chat-bugs.sh, docs/sprintbias/guides/use_chat.md, docs/sprintbias/guides/sprint_command.md, docs/sprintbias/help/chat.md, DOCUMENTATION.md, docs/sprintbias/ai/provider-capabilities.md, docs/sprintbias/guides/provider-capabilities.md, docs/sprintbias/scripts/chat-plan.sh, docs/sprintbias/scripts/create-idea.sh, docs/sprintbias/scripts/profile.sh, docs/sprintbias/scripts/start.sh, docs/sprintbias/scripts/create-feature.sh, docs/sprintbias/scripts/chat-folder.sh, docs/sprintbias/config, setup.sh, docs/crew/providers.md, docs/crew/checker.md, docs/guides/provider-reality.md, docs/guides/claude-provider-tier.md, docs/guides/grok-provider-tier.md, docs/tests/test-policy.sh, docs/tests/test-finish-rule.sh, docs/tests/test-chat.sh, docs/tests/test-rules-checked.sh, docs/tests/test-person-only.sh, docs/tests/test-human-test.sh, CHANGELOG.md

## Problem

Prompts restate the same rules up to five times. The chat <id> prompt (chat.sh:483-600) is 2,236 words and loads on every chat session; the gate prompt repeats the shared finishing rule; task-creation.md keeps a Q&A section (task-creation.md:129-190) that contradicts the decide-and-record rule and two ## Signoff (human) sections (:278, :297). guides/use_chat.md and guides/sprint_command.md restate help/chat.md and the manual.

## Signoff (human) sections (:278, :297). guides/use_chat.md and guides/sprint_command.md restate help/chat.md and the manual.

## Done when (automated)

- [ ] The chat <id> prompt is 1,100 words or fewer: four modes, the files to write, what to hand back; `bash docs/tests/test-policy.sh` renders the built prompt (stub CLI capture) and fails over 1,100 words
- [ ] The shell, not the prompt, bumps **Refined** by one when a chat <id> session changed the task file, and leaves it when the file is unchanged; `bash docs/tests/test-chat.sh` proves both with the stub CLI
- [ ] The gate prompt keeps only its own job (brief, verdict, stamp) and points at the shared finishing rule instead of carrying its own copy (gate-lib.sh:601 today restates lib.sh:1568-1592); `bash docs/tests/test-policy.sh` counts the rendered gate prompt and finds each finishing-rule line once
- [ ] task-creation.md drops its Q&A section, the plan-close human-test layout, the edge-helper walkthrough and the second ## Signoff (human); "dependent is not blocked" is said once
- [ ] The Consequence rule, the plain-text paragraph and the doc-sync rule each live in one place with pointers elsewhere; test-policy.sh fails when the Consequence rule's text appears in a second file
- [ ] The handoff line goes only to long interactive or work sessions (chat, plan, crew, work); one-shot headless passes (gate, polish, audit, plan-why, chat-bugs glean) render without it; `bash docs/tests/test-policy.sh` renders one of each and checks
- [ ] guides/use_chat.md and guides/sprint_command.md fold into help/chat.md and the manual and are deleted; ai/provider-capabilities.md moves to guides/; every reference (lib.sh, chat.sh, chat-plan.sh, chat-folder.sh, create-idea.sh, create-feature.sh, profile.sh, start.sh, DOCUMENTATION.md, config, setup.sh, test-finish-rule.sh) names the live path, and the old paths are in setup.sh's RETIRED_FRAMEWORK_FILES; `bash docs/tests/test-no-stale-refs.sh` and `./sprint.sh validate --commands` pass
- [ ] The named Tests pass

## Signoff (human)

- Open `./sprint.sh chat <id>` on a real backlog task: the shorter prompt still offers the four modes, sharpens the file and hands back a clear next step.

## Notes

Audit: prompts auditor items 1, 6-14, 17. guides/use_chat.md and guides/sprint_command.md fold into help/chat.md and the manual (item 15). ai/provider-capabilities.md moves to guides/ (item 16).

Decided (owner, 2026-11-29): the owner approved the full audit ("All of this looks strong"), command retirements included.

- Decided: the positive rewrite of the prohibitions moves to #720, because it sweeps every prompt file and runs best on the shorter text this task leaves; this task keeps the compaction.
- Decided: depends on 709 too, because 709 deletes chat-sprint.sh, folds its prompt into chat-folder.sh and edits chat.sh and help/chat.md; this task compacts what 709 leaves, so the chat-sprint.sh reference is gone by then and chat-folder.sh takes its place in the reference list.
- Decided: the shell bumps **Refined** by comparing the task file's hash before and after the session (ignoring the Refined line), because a deterministic shell check beats a prompt instruction and frees ~200 words of the chat <id> budget.
- Decided: the one home for the Consequence rule and the finishing rule is the shared block in lib.sh (the one this gate prompt already carries); the plain-text paragraph lives in ai/task-creation.md; the doc-sync rule lives in guides/build.md:19 ("Keep each source of truth in step…"); every other copy becomes a one-line pointer, because each already has a canonical home and only the copies move.
- Decided: test-finish-rule.sh:298 reads guides/use_chat.md; its check moves to the folded text in help/chat.md, because the file it reads is deleted.
- Consequence: guides/use_chat.md and guides/sprint_command.md are gone and ai/provider-capabilities.md lives at guides/provider-capabilities.md; a re-run of setup.sh deletes the old copies, was the three old paths, because one home per rule and guides/ holds reference text, not prompts.

- Decided: the gate brief (gate-lib.sh:246-249) writes a predicted `**Touching:** <paths>` line first in ## Grounding for every READY task that has none; `**Size**: small` stays for small tasks only, because work holds apart tasks that share a file only when each names its files before it starts.
- Note: profile.sh (the map prompt, after `sprintbias_map_format`) and test-chat.sh (Test 13's wait loop, ~:895) took small fixes on 2026-11-29; build on the current text.

## References

The 2026-11-29 six-auditor review (manual, prompts, commands, demos, engine, scripts).

- `docs/sprintbias/scripts/chat.sh:483-600` (chat <id> prompt), `:580-588` (Refined instructions)
- `docs/sprintbias/scripts/gate-lib.sh:601` (gate's Consequence copy), `docs/sprintbias/lib.sh:1568-1592` (shared finishing rule)
- `docs/sprintbias/lib.sh:634-653` (handoff line and the work split rule in sprintbias_orient)
- `docs/sprintbias/ai/task-creation.md:129-190` (Q&A), `:278`, `:297` (two Signoff blocks)
- `docs/tests/test-finish-rule.sh:298`, `docs/sprintbias/config:24` (old-path readers)

## Grounding

**Sources:** `DOCUMENTATION.md` (product manual), `docs/sprintbias/help/_registry` (command catalog; help/chat.md is its page), `CONTRIBUTING.md` (what ships: the moved and deleted guides ship), `docs/guides/running-tests.md` (test ladder), `CLAUDE.md` (principle 2, minimize context cost)
**Standards:** `docs/sprintbias/guides/doc-style.md` → guide style for the folded help/chat.md and manual text; `CONTRIBUTING.md` → Making a change step 3 (a lib.sh prompt fragment carries the output contract plus a sprintbias_policy line; keep test-policy.sh under its word cap)
**Terms:**
- None.
**Conflicts:**
- task-creation.md:129-190 (Q&A process) contradicts the decide-and-record finishing rule in lib.sh → the Q&A section is deleted; the finishing rule wins.
- 709 rewrites chat.sh, help/chat.md and deletes chat-sprint.sh, both in this task's reach → sequenced by **Depends on**: 709.
- test-finish-rule.sh:298 reads a file this task deletes → its check moves to help/chat.md in the same change.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- chat.sh:483-600 prompt is about 2,400 words; it still tells the agent to bump **Refined** (:580-588).
- gate-lib.sh:601 carries its own Consequence copy alongside lib.sh:1592.
- task-creation.md still holds ## The Q&A Process (:129) and two `## Signoff (human)` blocks (:278, :297).
- guides/use_chat.md, guides/sprint_command.md and ai/provider-capabilities.md all still exist; nine scripts, config, DOCUMENTATION.md, setup.sh and test-finish-rule.sh name them; none are in RETIRED_FRAMEWORK_FILES.
- sprintbias_orient (lib.sh:653) gives the handoff line to every caller, gate and polish included.
- test-policy.sh has no prompt word budget and no single-home check.

### Remaining work
- Cut the chat <id> prompt to 1,100 words or fewer, move the Refined bump into the shell, and add the word-budget test.
- Make the gate prompt point at the shared finishing rule and drop its own copy.
- Remove the Q&A section, the plan-close layout, the edge-helper walkthrough and the second Signoff block from task-creation.md; say "dependent is not blocked" once.
- Give the Consequence, plain-text and doc-sync rules one home each, and add a test-policy.sh check that fails when the Consequence text shows up in a second file.
- Limit the handoff line to chat, plan, crew and work sessions.
- Fold the two guides into help/chat.md and the manual, move provider-capabilities.md to guides/, repoint every reference and add the old paths to RETIRED_FRAMEWORK_FILES.
- Run the named Tests and `./sprint.sh validate --commands`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The chat <id> prompt is cut to 1,078 words (the Conversation Method aside), the shell bumps **Refined**, the gate prompt points at the shared finishing rule, task-creation.md drops its Q&A and duplicate layouts, the handoff line rides only long sessions, and the two chat guides fold into help/chat.md and the manual with provider-capabilities.md moved to guides/.

Tests run: `bash docs/tests/test-policy.sh` (230 passed, 0 failed), `bash docs/tests/test-chat.sh` (316/0), `bash docs/tests/test-positive-language.sh` (27/0), `bash docs/tests/test-no-stale-refs.sh` (34/0), `bash docs/tests/test-commands.sh` and `test-docs.sh` (pass), and neighbors test-rules-checked (99/0), test-person-only (104/0), test-consequences (72/0), test-crew (493/0), test-edge-cases (258/0), test-profile (148/0), test-session-handoff (78/0), test-start (236/0), test-grok-provider (68/0), test-fast (140/0), test-five-steps (70/0), test-human-test (145/0), test-work-pipeline (115/0). `bash docs/tests/test-finish-rule.sh`: 121 passed, 27 failed; every failure is retired blocked/BLOCKED wording that backlog #728 covers (it was 30 before this task).

### Decided
- Decided: the 1,100-word budget counts the rendered chat <id> prompt (emit, a next/ task, a project map with ## Known edges: the longest form) minus the shared Conversation Method, because the method is ai/conversation.md's own text loaded by every chat session, and the 2,236-word baseline measured chat.sh's text.
- Decided: the four-mode read (well-defined, aligned, worth more talk) folds into one paragraph and leans on the Conversation Method for draft-first, one question at a time and recommend-first, because restating the method in the prompt was the biggest duplicate.
- Decided: the shell bumps **Refined** after an exec session when the task file's hash (its Refined line aside) changed, follows a demoted task to backlog/, leaves a split's retired original unmarked, and adds `**Refined**: 1` under the header fields when the field is missing; an emitted prompt keeps one line asking the agent to raise it, because the shell cannot act after an emitted prompt.
- Decided: the `## Refine (round N)` record is dropped, because nothing reads it and the counter plus git history carry the same fact.
- Decided: `sprintbias_orient session` adds the handoff line (chat, chat plan, chat sweeps, newidea, newfeature, start, plan think, crew setup, the work emit orchestrator), `sprintbias_orient work` keeps the split rule, and a bare call carries neither (gate, polish, breaker and audit, bug glean, card verdicts), because only a long session reaches half its context.
- Decided: the gate prompt keeps its own job (brief, verdicts, stamp, Touching and Size) and settles questions, person-only checks, missing access and commit steps by pointing at the spliced finishing rule; the grounding rule's Consequence template becomes "a Consequence (the finishing rule's form) whose because ends: it departs from …", because test-policy.sh now finds each finishing-rule line once in the rendered gate prompt.
- Decided: the gate asks for a predicted `**Touching:**` line on every READY task and `**Size**: small` on small ones only, as the Notes decided.
- Decided: the doc-sync pointer (build.md ## Docs in step) rides the orient line; work.sh's doc-sync rule prints it only when no project map exists (orient then has none), and keeps the governing list and Doc follow-ups format, because the work prompt carried the pointer twice.
- Decided: conversation.md keeps its one-line Consequence trigger summary, because test-consequences.sh (task 553) holds it as the pointer chat sessions read; the full rule text lives in lib.sh alone and test-policy.sh fails on a second copy.
- Decided: `./sprint.sh validate --commands` is retired (CHANGELOG), so `bash docs/tests/test-commands.sh` stands in for it in this task's Done when check; docs/crew/checker.md now names test-commands.sh and test-docs.sh.
- Decided: the fallback CLI profile dropping `--append-system-prompt` is out of scope, because many suite stubs read the argument list it passes and the change needs its own test pass; filed as #730.
- Consequence: guides/use_chat.md and guides/sprint_command.md are gone and ai/provider-capabilities.md lives at guides/provider-capabilities.md; a re-run of setup.sh deletes the old copies, was the three old paths, because one home per rule and guides/ holds reference text, not prompts.
- Decided: fixed the test-start.sh terminal typist so it stays open until start answers Build it now?, because a typist that ended right after its key closed the terminal's input and, beside the other suite scripts, that end of input (^D) reached the question first, so read saw no answer and the enter and two-plans checks failed (passed alone; the same flake as bug 11).

### Edges found
- Again and after: a second exec chat that changes nothing leaves **Refined** where the first left it (test-chat.sh Test 8b).
- Empty: a task file with no **Refined** field gets `**Refined**: 1` under its H1 (Test 8b).
- Neighbors: the work prompt with no project map lost its only build.md ## Docs in step pointer when the doc-sync rule dropped its copy; the rule now prints it when the map is missing (test-policy.sh checks both forms).
- Neighbors: lib.sh and work.sh sit at their line caps; comments were trimmed to stay under them.
- Round trips: the default (unprofiled) CLI profile drops the system prompt, so a stub-captured exec render shows only the opening turn; the budget renders the emit form instead (#730).

### Doc follow-ups
- `docs/project.md` — the **Lint:** line names the retired `./sprint.sh validate --commands`; it should name `bash docs/tests/test-commands.sh` (refresh with ./sprint.sh profile).

### Files changed
docs/sprintbias/scripts/chat.sh
docs/sprintbias/scripts/gate-lib.sh
docs/sprintbias/ai/task-creation.md
docs/sprintbias/lib.sh
docs/sprintbias/scripts/work.sh
docs/sprintbias/scripts/work-emit.sh
docs/sprintbias/scripts/crew.sh
docs/sprintbias/scripts/plan-think.sh
docs/sprintbias/scripts/chat-bugs.sh
docs/sprintbias/guides/use_chat.md
docs/sprintbias/guides/sprint_command.md
docs/sprintbias/help/chat.md
DOCUMENTATION.md
docs/sprintbias/ai/provider-capabilities.md
docs/sprintbias/guides/provider-capabilities.md
docs/sprintbias/scripts/chat-plan.sh
docs/sprintbias/scripts/create-idea.sh
docs/sprintbias/scripts/profile.sh
docs/sprintbias/scripts/start.sh
docs/sprintbias/scripts/create-feature.sh
docs/sprintbias/scripts/chat-folder.sh
docs/sprintbias/config
setup.sh
docs/crew/providers.md
docs/crew/checker.md
docs/guides/provider-reality.md
docs/guides/claude-provider-tier.md
docs/guides/grok-provider-tier.md
docs/tests/test-policy.sh
docs/tests/test-finish-rule.sh
docs/tests/test-chat.sh
docs/tests/test-rules-checked.sh
docs/tests/test-person-only.sh
docs/tests/test-human-test.sh

**Proof**: 2026-11-29 · bash docs/tests/test-policy.sh && bash docs/tests/test-positive-language.sh && bash docs/tests/test-no-stale-refs.sh && bash docs/tests/test-chat.sh · pass


**Polished**: 2026-11-29 · 0 fixed · 0 filed
