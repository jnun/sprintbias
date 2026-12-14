# Task 905: Harness rules ride in the system prompt and workers load no user-level instructions

**Feature**: none
**Created**: 2026-12-11
**Plan**: 67
**From plan**: none
**Depends on**: 906, 888
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-grok-provider.sh
**Refined**: 0
**Reworked**: 0

## Problem

Work sends its task rules as the opening message, while the project's CLAUDE.md and the person's user-level instructions and auto-memory load as system context. So what an agent picked up in one project, or a project's own habits, can outrank the harness, and a badly set-up project bleeds into the next. chat, profile and crew already pass their rules with `--append-system-prompt`; work does not. A worker should get the harness rules at system level, the project's own instruction files as the project's, and nothing carried over from other projects.

## Done when (automated)

- [x] Work (single task, batch, repair rounds and the breaker) passes its rules (the orient line, task rules, proof rule, result rule) through `--append-system-prompt` on the Claude profile and the Grok profile's equivalent, and the opening message carries the task itself. `bash docs/tests/test-grok-provider.sh` asserts both on the stub-captured command lines.
- [x] Headless worker sessions on the Claude profile load project and local settings only (`--setting-sources project,local`), so user-level instructions and auto-memory stay out; the project's CLAUDE.md still loads. `bash docs/tests/test-grok-provider.sh`
- [x] provider-reality.md records, from a real headless run, what `--setting-sources project,local` drops (user CLAUDE.md, user hooks, auto-memory) and keeps (OAuth sign-in, project CLAUDE.md), and the Grok equivalent or its absence. `bash docs/tests/test-docs.sh`
- [x] The rules read as direct, positive steps: each line states the action to take, by doc-style.md ## Instructions. `bash docs/tests/test-policy.sh`

## Signoff (human)

## Notes

- Decided: system-level rules for every work session, because the harness's sequence must hold in any project, however its instruction files are written.
- Decided: the opening message carries the task file block (path, scratch line, TASK body, any nudge) and the system prompt carries the rest (orient line, task rules, parallel rule, proof rule, fast rules, result rule), because the task is the turn's subject and the rules are standing policy.
- Decided: the batch prompt splits the same way: its rules once in the system prompt, each task's file block in the opening message, because the batch shares one rule set.
- Decided: the breaker (`sprintbias_break_run`) sends `sprintbias_orient`, its policy and `sprintbias_break_rule` as the system prompt and a one-line opening message naming the task file, because it is a worker session like the rest.
- Consequence: every headless Claude Code exec session the harness starts (`sprintbias_provider_exec` with `-p`: work, the breaker, gate, audit, test) runs with `--setting-sources project,local`, so the person's `~/.claude/CLAUDE.md`, user settings, user hooks and auto-memory stay out; was every headless session loading the person's user-level setup, because a harness run must behave the same on every machine and in every project. Interactive commands (chat, plan, profile, crew through `sprintbias_run_interactive`) keep the person's own setup, because the person is present there. The one place is `cli/claude.sh`, so no caller passes a new flag.
- Decided: Grok keeps `--rules` (KK-12) as its system-level carrier; when no Grok flag limits user-level instructions, the profile adds nothing and provider-reality.md records the gap, because a guessed flag risks dropping sign-in or hooks.
- Decided: the default profile (`cli/default.sh`) keeps folding the system prompt into `-p`, because a generic CLI has no system flag; provider-reality.md notes it.
- Decided: the inline `--settings` handoff hook (KK-46) still rides on every session, because `--setting-sources` governs settings files, not the `--settings` flag; the real run confirms the hook still fires.
- Decided: a person who signs in through `apiKeyHelper` or an `env` key in `~/.claude/settings.json` loses it in headless runs; provider-reality.md names `ANTHROPIC_API_KEY` in the environment as their path, because OAuth and the environment stay the supported sign-ins.
- Known unknown: whether `--setting-sources` also excludes auto-memory; the real run settles it. If it does not, record the gap and the flag that does, provided OAuth still works (`--bare` drops OAuth, so it is out).
- Depends on #888 because both edit the work prompt; on #906 because doc-style.md ## Instructions and the test-policy.sh clarity check come from it.

## References

docs/sprintbias/cli/claude.sh (sprintbias_provider_exec, --append-system-prompt)
docs/sprintbias/cli/grok.sh (--rules)
docs/sprintbias/cli/default.sh
docs/sprintbias/scripts/work.sh (_task_prompt, _batch_prompt, _run_task, _run_cli)
docs/sprintbias/lib.sh (sprintbias_break_run, _sprintbias_break_exec, _sprintbias_continue, sprintbias_emit_prompt)
docs/sprintbias/guides/doc-style.md (## Instructions, from #906)
docs/guides/provider-reality.md (KK-12, KK-46)
docs/tests/test-grok-provider.sh
docs/tests/test-policy.sh

## Grounding

**Touching:** docs/sprintbias/cli/claude.sh, docs/sprintbias/cli/grok.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/lib.sh, docs/guides/provider-reality.md, docs/tests/test-grok-provider.sh, docs/tests/test-session-result.sh, docs/tests/test-session-handoff.sh, DOCUMENTATION.md, CHANGELOG.md
**Uses:** docs/sprintbias/cli/default.sh, docs/sprintbias/scripts/work-lib.sh, docs/tests/test-policy.sh, docs/tests/test-docs.sh, docs/sprintbias/guides/doc-style.md
**Sources:** `docs/guides/provider-reality.md` (Claude/Grok behavior and proven unknowns), `DOCUMENTATION.md` (product manual), `CONTRIBUTING.md` (change steps: provider behavior → provider-reality.md; prompt fragment in lib.sh → output contract plus `sprintbias_policy` line)
**Standards:** `docs/sprintbias/guides/doc-style.md` → ## Instructions (rule wording, from #906); `docs/guides/provider-reality.md` → ## Maintain this file (the new KK row); `CONTRIBUTING.md` → Making a change step 3 (surfaces in step)
**Terms:**
- None. (The project map lists no glossary.)
**Conflicts:**
- doc-style.md has no ## Instructions section today, and CONTRIBUTING.md still speaks of a test-policy.sh word cap → #906 adds the section and the clarity check; this task depends on #906 and is proven by the test-policy.sh it leaves.
- The task names "headless worker sessions" while the one clean place for the flag (`cli/claude.sh` exec with `-p`) covers every headless session → the work proceeds at that one place, recorded as the Consequence in ## Notes.
- The default profile has no system-prompt flag, so its rules stay in the turn → kept as is and recorded in provider-reality.md.

## Questions

**Status: READY**

### Already complete
- `cli/claude.sh` `sprintbias_provider_exec` already maps `--append-system-prompt` to Claude's flag on a fresh pass and leaves it off a resumed one (the session holds it).
- `cli/grok.sh` already maps `--append-system-prompt` to `--rules` (KK-12); `cli/default.sh` folds it into `-p`; emit mode (`sprintbias_emit_prompt`) prints it ahead of the prompt.
- `_sprintbias_continue` keeps every argument but `-p`, so a continuation pass keeps the system prompt.
- chat, profile, crew, start, create-idea, create-feature and help-ask already pass rules with `--append-system-prompt`.
- Not yet: `work.sh` `_task_prompt` and `_batch_prompt` put every rule in the opening message; `_run_cli` passes no system prompt; `sprintbias_break_run` sends orient, policy and break rule as `-p`; no profile passes `--setting-sources`; test-grok-provider.sh asserts neither.

### Remaining work
- Split `_task_prompt` and `_batch_prompt` into a rules part and a task part; `_run_cli` passes the rules with `--append-system-prompt` (single, batch, resume and repair rounds go through it).
- `sprintbias_break_run` passes its rules with `--append-system-prompt` and a short opening message naming the task file.
- `cli/claude.sh` adds `--setting-sources project,local` to headless (`-p`) exec runs.
- test-grok-provider.sh: stub-captured argv shows the rules under `--append-system-prompt` (Claude) and `--rules` (Grok), the task body in `-p`, and `--setting-sources project,local` on Claude only.
- One real headless `claude -p` run with a marker in user CLAUDE.md and auto-memory; record what drops and stays (OAuth, project CLAUDE.md, the `--settings` hook) as a KK row in provider-reality.md, plus the Grok equivalent or its absence.
- Rule lines read as direct positive steps (doc-style.md ## Instructions); one DOCUMENTATION.md sentence on what a headless run loads; one CHANGELOG.md bullet under ### Changed.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `work` (single, batch, resume and repair rounds) and the breaker now send their rules as the system prompt and the task as the opening message, and every headless Claude Code run loads project and local settings only with auto-memory off (Grok: `--no-memory`), proven by a real headless run recorded as KK-50.

Tests run: `bash docs/tests/test-grok-provider.sh` (129 pass, new Test 18), `test-policy.sh`, `test-docs.sh`, `test-cli-hooks.sh`, `test-session-result.sh`, `test-session-handoff.sh`, `test-ai-stub.sh`, `test-turn-limit.sh`, `test-proof.sh`, `test-proof-route.sh`, `test-edge-cases.sh`, `test-edge-cases-signoff.sh`, `test-work-pipeline-bounds.sh`, `test-work-landing.sh`, `test-work-landing-path.sh`, `test-work-landing-route.sh`, `test-checks.sh`, `test-live-progress.sh`, `test-manual-lean.sh`, `test-files-only.sh`, `test-run-journal.sh`, `test-promote-break.sh`, `test-finish-rule.sh`, `test-commands.sh`: all pass.

### Decided
- Decided: fixed the test-dep-work loop stub now reads its task from the `Task file:` line, because default.sh puts the system prompt ahead of the turn, and that prompt's "In doing/ when you started" list named another task first. The stub wrote #101's work into #100, so #100 left doing/ when it should have been held
- Decided: fixed the edge-case and shared work stubs now choose their step from -p plus --append-system-prompt, because #905 moved "You are the breaker" and the Test loop rules into the system prompt. Before the fix the stubs never ran the breaker or the worker step, so work ended with no JSON result and the breaker caps went unchecked
- Decided: fixed the manual's headless-run line now says "the readiness check" in place of "gate", because the manual's term for that step is the readiness check, and test-no-stale-refs holds the manual to it
- Consequence: every headless Claude Code exec session (`sprintbias_provider_exec` with `-p`: work, the breaker, gate, audit, polish, test, one-shot fallbacks) runs with `--setting-sources project,local` and `CLAUDE_CODE_DISABLE_AUTO_MEMORY=1`, so the person's `~/.claude/CLAUDE.md`, user settings, user hooks and auto-memory stay out; was every headless session loading the person's user-level setup, because a harness run must behave the same on every machine and in every project. Interactive commands keep the person's setup.
- Consequence: a person's user-level safety hook (here `~/.claude/hooks/block-git-mutations.sh`, which blocks `git push`) no longer fires in headless runs; such a hook belongs in the project's `.claude/settings.json` (DOCUMENTATION.md ## Provider and model says so), was every user hook firing in harness runs, because `--setting-sources` drops user settings whole and the task requires the flag. Human-owned actions stay walled by the prompt rules.
- Decided: auto-memory is turned off with `CLAUDE_CODE_DISABLE_AUTO_MEMORY=1` set as a function-local export in `cli/claude.sh`, because the real run showed `--setting-sources project,local` still loads auto-memory, and the env var leaves the handoff hook's `--settings` JSON alone (`--settings '{"autoMemoryEnabled":false}'` also works but would need merging with that hook).
- Decided: Grok headless runs add `--no-memory`, because it is Grok's direct counterpart for cross-session memory and a real `grok -p --no-memory` run works; Grok has no flag that drops global instructions (`grok inspect` lists `~/.claude/CLAUDE.md` as global), recorded as a gap in KK-50.
- Decided: the opening message carries the task file block and its targeted checks (`sprintbias_task_checks`), and the batch's scratch line once, because the checks name this task's own **Tests**; the rules part is standing policy.
- Decided: `_sprintbias_break_exec` takes the rules as an optional third argument, so the polish lane callers in polish-lib.sh keep their one-prompt form unchanged, because they are not worker sessions and live in another task's file.
- Decided: the resume nudge (`_NUDGE`) now points at "the rules in your system prompt" in place of "the rules above", because the rules no longer sit above it.
- Decided: the user-facing manual names "an API key in your shell environment" rather than `ANTHROPIC_API_KEY`, because test-manual-lean.sh reads every uppercase key in the manual as a config key.

### Edges found
- Round trip: `--setting-sources project,local` keeps auto-memory loading (real run); fixed with `CLAUDE_CODE_DISABLE_AUTO_MEMORY=1`.
- Neighbors: test-session-handoff.sh asserted the work handoff text from before #888 ("run ./sprint.sh proof 11", "land this task in review/ and end"); updated to the current handoff steps.
- Neighbors: test-session-result.sh asserted the rules end the folded prompt; with the task now after the rules, it checks the rules part ends with the contract.

### Files changed
- docs/sprintbias/cli/claude.sh
- docs/sprintbias/cli/grok.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/lib.sh
- docs/guides/provider-reality.md
- docs/tests/test-grok-provider.sh
- docs/tests/test-session-result.sh
- docs/tests/test-session-handoff.sh
- DOCUMENTATION.md
- CHANGELOG.md

### Assumptions
- A project's `CLAUDE.md` loads in a headless run inside a git checkout (proven); in a bare `/private/tmp` folder outside any checkout it did not load even without the flag, which is Claude Code's own behavior and unchanged by this task.

**Proof**: 2026-12-11 · bash docs/tests/test-grok-provider.sh · pass

## Test log

- `bash docs/tests/test-grok-provider.sh` — Test 18 resume cases — the fake CLI ended with no result event, so work never resumed; the fake now ends clean through `stub_result --raw stopped`.
- `bash docs/tests/test-ai-stub.sh` — the guard "one file writes session result lines" — test-grok-provider.sh printed its own result JSON; now uses the shared stub.
- `bash docs/tests/test-session-result.sh` — "the prompt ends with the shared contract" — the task now follows the rules; the check reads the rules part.
- `bash docs/tests/test-manual-lean.sh` — "config key missing from config: ANTHROPIC_API_KEY" — reworded the manual sentence.


**Breaker**: 22 cases tried · polish

**Polished**: 2026-12-13 · 8 fixed · 0 filed
