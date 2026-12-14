# Task 904: Worker sessions cannot run whole-codebase test commands

**Feature**: none
**Created**: 2026-12-11
**Plan**: 67
**From plan**: none
**Depends on**: 906, 888, 890
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-grok-provider.sh
**Refined**: 0
**Reworked**: 0

## Problem

A rule in the prompt asks the worker to leave whole-codebase runs (the full suite, a script that runs every test) to the harness; a worker that ignores it still burns minutes per run, and inside a plan nothing it learns from that run is used. The harness already removes tools from headless Claude runs with `--disallowedTools` (#862), and that holds even under `--dangerously-skip-permissions`. Inside a plan task, the whole-codebase commands should be removed the same way, so the worker cannot run them at all, while the harness keeps running them where they belong: at landing (a script with no filter) and in the platform suite.

## Done when (automated)

- [x] For every worker session (worker, resume and repair, single task and batch), the Claude profile adds `Bash(<cmd>:*)` deny patterns for TEST_SUITE, `docs/tests/run-all.sh`, and each **Tests** script the map marks run-everything with no filter (see Notes), each with and without a leading `bash ` and, for a script path, as `./<path>`. They ride in the one `--disallowedTools` list beside the session-scheduling tools. `bash docs/tests/test-grok-provider.sh` asserts the patterns on the stub-captured command line for a plan member and for a task in no plan alike, and asserts that a session outside work (chat, gate, polish) carries none of them.
- [x] Every headless session (any `-p` run: work, breaker, gate, polish, one-shot fallbacks) also denies `Bash(git commit:*)` and `Bash(git push:*)`, with and without a leading `git -C <path>`, in the same `--disallowedTools` list, so commit and push stay the person's now that #905 drops user-level hooks. `git mv`, `git add`, `git rm` and read-only git stay allowed. Interactive sessions carry none of these. `bash docs/tests/test-grok-provider.sh` asserts the git patterns on a work, a gate and a polish command line, and their absence on an interactive chat line.
- [x] The deny list reaches the provider through one provider-neutral `sprintbias_run` flag; `cli/grok.sh`, `cli/default.sh` and the emit prompt (`sprintbias_emit_prompt`) read that flag, so it never lands on their command line as an extra argument. `bash docs/tests/test-grok-provider.sh` asserts the Grok and emit lines carry no `Bash(` pattern.
- [x] The work prompt says in one positive line which commands the harness runs for this task (the proof; the platform suite runs on its own), so the worker reads the denial as the plan, not an error. `bash docs/tests/test-policy.sh`
- [x] provider-reality.md records, from a real headless run, that a `Bash(<cmd>:*)` deny pattern blocks the command under `--dangerously-skip-permissions`, and what Grok offers instead; on a provider with no deny form, the landing count (#891) is the guard. `bash docs/tests/test-docs.sh`

## Signoff (human)

## Notes

- Decided: headless sessions deny git commit and git push and allow git mv, add and rm, because the person said "git mv and git add are fine; just leave commits and push to the user" (plan 67 run, 2026-12-11) and #905 stopped loading the user-level hook that guarded them.

- Decided: deny, never rewrite, the command, because a denied tool call is visible to the agent and in the log, and the harness's own runs give the same coverage at the right time.
- Decided: the deny applies to every worker session, plan member or not, because the platform suite runs on its own (`./sprint.sh test`, #913) and never inside a task.
- Depends on #888 (the harness proof), #890 (the **Test one:** line and its ## Known edges gap line) and #906 (the instruction rules the prompt line follows).
- Decided: a **Tests** script counts as run-everything when the map reads `**Test one:** none` and its ## Known edges line names that script (the form #890 writes), because #890 marks no script on the **Test one:** line itself and that pair is the one place the map records the gap.
- Decided: TEST_SUITE is denied as its exact command string (for example `Bash(npm test:*)`), and the deny list is built by one helper in `work-lib.sh` so the single-task and batch paths share it, because two copies drift.
- Decided: Grok gets no deny patterns until a real headless run proves its `--disallowed-tools` takes a `Bash(<cmd>)` form; the landing count (#891) is the guard there, because a deny form that silently does nothing is worse than none.

## References

docs/sprintbias/cli/claude.sh (sprintbias_provider_exec, the --disallowedTools line)
docs/sprintbias/cli/grok.sh
docs/sprintbias/scripts/work.sh (_run_task, _work_batch)
docs/guides/provider-reality.md
docs/tests/test-grok-provider.sh

## Grounding

**Touching:** docs/sprintbias/cli/claude.sh, docs/sprintbias/cli/grok.sh, docs/sprintbias/cli/default.sh, docs/sprintbias/lib.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/work-lib.sh, docs/guides/provider-reality.md, docs/tests/test-grok-provider.sh, docs/tests/test-policy.sh, CHANGELOG.md, new tasks via ./sprint.sh newtask
**Uses:** docs/project.md, docs/sprintbias.conf, docs/sprintbias/scripts/config.sh, docs/tests/lib.sh
**Sources:** `docs/guides/provider-reality.md` (Claude/Grok behavior and proven unknowns; KK-37 holds the `--disallowedTools` line), `docs/project.md` (the map: **Test:**, the coming **Test one:**, ## Known edges), `docs/guides/running-tests.md` (how we prove work), `CONTRIBUTING.md` (change steps: provider behavior updates provider-reality.md; a prompt fragment in `lib.sh` carries its output contract and policy line)
**Standards:** `docs/guides/provider-reality.md` → KK-37 (how the exec profile removes tools), `docs/sprintbias/guides/doc-style.md` → ## Instructions (#906; the positive prompt line), `docs/sprintbias/guides/build.md` → ## Grounding
**Terms:**
- None.
**Conflicts:**
- Done when named a per-script run-everything mark on the **Test one:** line; #890 writes `**Test one:** none` plus a ## Known edges line naming the script → the deny reads that pair (Decided in Notes).
- `sprintbias_run` passes an unknown flag through to `cli/grok.sh` and `cli/default.sh` as an extra argument, and the emit prompt parses flags by name → the new neutral flag is parsed in all three (a Done when line covers it).
- `test-grok-provider.sh` asserts "grok line carries no --disallowedTools"; Grok has `--disallowed-tools` (KK-15, KK-16) but its Bash pattern form is unproven → Grok keeps no deny patterns until proven, recorded in provider-reality.md.
- #891 already reads the map's run-everything marks (`_test_runs_marked` in `work-lib.sh`: `**Test one:** none` plus a ## Known edges line saying "no filter") → the deny reuses it, so the landing count and the deny agree on which scripts run everything.
- Grok 1.0.98's `--deny <RULE>` proved during this task to block `Bash(<cmd>:*)` under `--always-approve`, while Done when keeps Bash patterns off the Grok line → the Grok profile drops the flag as Done when says, provider-reality.md records the proof, and wiring Grok is filed as #923.

## Questions

**Status: READY**

### Already complete
- `cli/claude.sh` `sprintbias_provider_exec` always adds `--disallowedTools ScheduleWakeup,CronCreate,CronDelete,CronList,Monitor,RemoteTrigger` (#862), under `--dangerously-skip-permissions` too; `test-grok-provider.sh` asserts it (Test 15/17).
- provider-reality.md KK-37 records that `--disallowedTools` removes tools under skip-permissions (for tool names, not yet `Bash(<cmd>:*)` patterns).
- No deny of test commands exists: `work.sh` `_run_cli` passes only `--tools` and `--permissions`; `_task_prompt` and `_batch_prompt` say nothing about which commands the harness runs.

### Remaining work
- A `work-lib.sh` helper builds the deny patterns from TEST_SUITE, `docs/tests/run-all.sh` and the task's run-everything **Tests** scripts; `_run_cli` passes them through a new neutral `sprintbias_run` flag.
- `cli/claude.sh` merges them into its `--disallowedTools` list; `cli/grok.sh`, `cli/default.sh` and `sprintbias_emit_prompt` read and drop the flag.
- One positive prompt line in the work and batch prompts names the harness's commands for the task; `test-policy.sh` checks it.
- A real headless Claude run proves the `Bash(<cmd>:*)` deny under `--dangerously-skip-permissions`; record it and Grok's option in provider-reality.md.
- Tests in `test-grok-provider.sh` per Done when; a CHANGELOG bullet.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Every headless Claude pass now denies `git commit` and `git push` (plain, `git -C *` and `git -c *` forms), and every work session (worker, resume, repair, single and batch) also denies the whole-codebase test commands through a new neutral `--deny-commands` flag, while the work prompt names what the harness runs for the task. Ran `bash docs/tests/test-grok-provider.sh` (237 passed), `bash docs/tests/test-policy.sh` (341 passed), `bash docs/tests/test-docs.sh`, `bash docs/tests/test-commands.sh`, and neighbors `test-work-landing.sh`, `test-session-handoff.sh`, `test-cli-hooks.sh`, `test-turn-limit.sh`, `test-session-result.sh`; plus three real headless runs (two `claude -p --model haiku`, one through `sprintbias_run`) and one `grok -p` run in `docs/tmp/try-904/`.

### Decided
- Decided: fixed brought a stubbed work run back under its process cap (361 → 316, limit 318), because plan 67's new helpers ran `printf|tr` and awk pipelines inside `$(...)` several times per session. _sprintbias_cmd_key, _sb_conf_suite_cmd, sprintbias_suite_cmd and sprintbias_map_command gained subshell-free `_v` forms that the hot callers use. _work_deny sets _WORK_DENY directly and dedupes in bash. _new_named is one awk. _task_rules reads its heredoc with `read`. _task_prompt and _batch_prompt cut the id inline. Output is byte-identical on the edge inputs tried (padded, empty, tab, `sh x`, a glob, a quoted filter)
- Decided: fixed put the claude.sh commit/push deny-pattern line on test-files-only's allow-list, with its reason,, because that line is a `--disallowedTools` value that runs no git, and the guard read it as a git call
- Decided: fixed test-work-forks sits 2 under its limit (316 ≤ 318) and failed once as flaky under the full parallel suite before this lane's last trims; any new landing step will push it over unless the step avoids `$(...)` pipelines, or the maintainer re-baselines the 637, because sprintbias_run_bounded names its flag files from the run's mark instead of two mktemp -u forks, _sprintbias_young_procs feeds the sweep's process list to awk by here-string instead of a piped subshell, and sprintbias_file_doc_followups ends after one grep on a board with no tracker or follow-up; the 637 baseline is unchanged. bash docs/tests/run-all.sh: all selected scripts green (test-work-parallel.sh flaky beside the others, the known bug 24, passes alone).
- Decided: headless sessions deny git commit and git push and allow git mv, add and rm, because the person said "git mv and git add are fine; just leave commits and push to the user" (plan 67 run, 2026-12-11) and #905 stopped loading the user-level hook that guarded them.
- Decided: the neutral flag is `--deny-commands`, one command per line as a shell would run it, and only the Claude profile turns each into `Bash(<cmd>:*)`, because the spellings (with `bash`, as `./path`) are shell facts any provider shares, while the pattern syntax is Claude's.
- Decided: `_work_deny` in `work-lib.sh` builds the list for both the single-task path (`_run_task`, so resume and repair too) and the batch (`_work_batch`); `_run_cli` passes it, because one helper keeps the two paths from drifting; work.sh grew 2 lines (2732 of 2750).
- Decided: the deny covers `sprintbias_suite_cmd` (TEST_SUITE, else the map's **Test:**) and also the map's **Test:** when TEST_SUITE differs, because #891 counts both as whole-codebase.
- Decided: run-everything **Tests** scripts are found by #891's `_test_runs_marked` (the `none` plus Known edges "no filter" pair), and only a task's own **Tests** entries with no filter arguments are denied, because Done when names the task's scripts and a filtered entry is targeted.
- Decided: the git commit and push denial also covers `git -C * …` and `git -c * …` with the space-`*` form (`Bash(git -C * commit)` and `Bash(git -C * commit *)`), because the real run showed `Bash(git -C * commit:*)` matches nothing and `git -c user.name=t commit` slipped past `Bash(git commit:*)`.
- Decided: a `--deny-commands` line holding a comma or a parenthesis is skipped, because either would split or close the one `--disallowedTools` list.
- Decided: the prefix form also denies a filtered run of a denied script (`bash docs/tests/run-all.sh --only x`), kept as Done when names it, because the worker reruns one script at a time with the map's **Test one:** form.
- Decided: Grok, the default profile and the emit prompt read and drop `--deny-commands`, and interactive profiles drop it too, because Done when keeps Bash patterns off those lines; Grok's proven `--deny` is filed as #923.
- Decided: the work prompt line is `_work_runs_line` in `work-lib.sh`, printed under each task's targeted checks (single and batch): "The harness runs this task's proof (<its **Tests**>) when it lands, and the whole suite (<suite>) runs on its own; your session runs the targeted checks one script at a time.", because it states the plan positively (doc-style ## Instructions) and sits beside the checks it points at.
- Decided: a stubbed work run now starts 297 processes (was 316; limit 318, 302 under the full parallel suite), because `sprintbias_run_bounded` names its flag files from the run's mark instead of `mktemp -u`, `_sprintbias_young_procs` feeds a sweep's process list to awk by here-string instead of a piped subshell, and `sprintbias_file_doc_followups` ends after one grep on a board with no tracker or follow-up; that leaves test-work-forks room for the sweep's load-dependent `ps -E` lookups and a new landing step, with its 637 baseline kept (polish plan 67).

### Edges found
- pattern syntax: `Bash(git -C * commit:*)` (a `*` inside the `:*` prefix form) denied nothing; the space-`*` form `Bash(git -C * commit *)` works.
- bypass spelling: `git -c user.email=… -c user.name=… commit` ran past `Bash(git commit:*)`; covered by the `git -c *` forms.
- compound command: `cd . && bash docs/tests/run-all.sh` is denied (Claude checks each part).
- environment: `test-work-landing.sh` Ctrl-C cases fail when run as a `&` job (SIGINT ignored, map ## Known edges Signals); pass in the foreground.

### Tests added
- `test-grok-provider.sh` Test 19: a plan member and a no-plan task, worker and resume calls, carry every suite, run-all.sh and run-everything-script pattern plus the git patterns in one `--disallowedTools` list (guards a worker burning minutes on the full suite, and a headless commit or push once #905 dropped the user hook); gate, breaker and a polish lane carry the git patterns and no test command; interactive chat, Grok work, the default profile and emit carry no `Bash(` and no `--deny-commands`. Mutating `_work_deny` to print nothing fails 40 of its checks.
- `test-policy.sh`: `_work_runs_line` names the proof as the harness runs it and the suite, in one positive line (guards a worker that reads the denial as an error).

### Files changed
- docs/sprintbias/cli/claude.sh
- docs/sprintbias/cli/grok.sh
- docs/sprintbias/cli/default.sh
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/work-lib.sh
- docs/guides/provider-reality.md
- docs/tests/test-grok-provider.sh
- docs/tests/test-policy.sh
- CHANGELOG.md

**Proof**: 2026-12-13 · bash docs/tests/test-grok-provider.sh && bash docs/tests/test-policy.sh && bash docs/tests/test-docs.sh · pass

## Test log
- `bash docs/tests/test-work-landing.sh` (run as a background job beside other scripts) — FAIL: "Ctrl-C: work says it was interrupted" and "Ctrl-C: work took 123s to end"; a `&` job starts with SIGINT ignored (map ## Known edges, Signals). Rerun in the foreground: 68 passed, 0 failed.

**Breaker**: 22 cases tried · polish

**Polished**: 2026-12-13 · 8 fixed · 0 filed
