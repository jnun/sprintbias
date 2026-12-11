# Task 737: AI passes on a large plan finish their job instead of stopping at the turn limit

**Feature**: none
**Created**: 2026-11-29
**Plan**: 52
**From plan**: none
**Depends on**: 738, 778
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-turn-limit.sh, docs/tests/test-run-interpret.sh, docs/tests/test-session-handoff.sh
**Refined**: 0
**Reworked**: 0

## Problem

An AI pass can hit its turn limit mid-job. Its files stay half edited. A person then finishes the job by hand. Every AI pass should finish what it starts.

## Done when (automated)

- [x] A headless AI pass that ends at its turn limit (`error_max_turns` on Claude, `stopReason: cancelled` on Grok) continues from its saved work and finishes, with at most two continuations. This holds in every command that sets a turn limit: the gate (`plan start`, `refine`), `plan think`, the `chat` folder and bugs sweeps, and the breaker. `bash docs/tests/test-turn-limit.sh`
- [x] A continuation keeps the pass's work: on Claude it resumes the same session; where a provider has no proven resume (Grok, KU-30), it starts a fresh pass whose prompt says the earlier pass hit its turn limit and its edits stand in the files. `bash docs/tests/test-turn-limit.sh`
- [x] A pass still at its turn limit after two continuations prints one line naming the command, the task or item, and the work left, and leaves that work where the command's next run picks it up (a gated task stays unstamped in backlog/, a swept item stays in its folder). `bash docs/tests/test-turn-limit.sh`
- [x] Cases stay as they are: a spent budget (`error_max_budget*`) never continues; a transient crash keeps the existing retry; a pass that finishes in its turns runs once; emit mode starts no pass. `bash docs/tests/test-turn-limit.sh` and `bash docs/tests/test-run-interpret.sh`
- [x] The Cost line counts a continuation as part of its pass: its journal step is its own (not `resume`), so `reruns` stays unchanged while its seconds add to AI time. `bash docs/tests/test-turn-limit.sh` and `bash docs/tests/test-work-cost.sh`
- [x] Neighbors keep passing. `bash docs/tests/test-session-handoff.sh`, `bash docs/tests/test-run-journal.sh`, `bash docs/tests/test-commands.sh`

## Signoff (human)

## Notes

- Today `cli/claude.sh` treats a turn cap as a deterministic wall (`_SPRINTBIAS_NONRETRY_RE`, subtype `error_max_turns`) and returns it; each caller then drops the half-done pass. `cli/grok.sh` has no retry loop at all.
- Turn limits today: `gate-lib.sh` (`SPRINTBIAS_GATE_MAX_TURNS` 40), `plan-think.sh` (50), `chat-folder.sh` and `chat-bugs.sh` (15), the breaker in `lib.sh` (`BREAK_MAX_TURNS` 50). A `work` worker session sets none; its stops route through `_route_result` as before.
- Decided: the continuation lives once in the provider-neutral run layer (`sprintbias_run` / `_sprintbias_session` in `lib.sh`, reading `sprintbias_interpret_run`), with the Claude profile supplying session resume, because one place covers every command that sets a turn limit, now and later.
- Decided: two continuations, the same turn limit each time, because the task asks for at most two and a fixed rule beats a growing cap.
- Decided: the continuation's journal step is `continue`, because `resume` already means a rerun in the Cost reader and a continuation is part of the same pass.
- Decided: the test is a new `docs/tests/test-turn-limit.sh` built on the shared stub (#778), because `test-session-handoff.sh` covers the half-context note, a different stop.
- Decided: the one-line message reads `⚠ <command> stopped at its turn limit after 2 continuations: <work left>; the next run picks it up`, because it names the work and the next step in plain words.

## References

- docs/sprintbias/lib.sh (`sprintbias_run`, `_sprintbias_session`, `sprintbias_interpret_run`, `sprintbias_run_cost`, `_sprintbias_break_exec`)
- docs/sprintbias/cli/claude.sh (retry loop, `_SPRINTBIAS_NONRETRY_RE`)
- docs/sprintbias/cli/grok.sh (`profile_interpret_run`: `cancelled` → `max_turns`)
- docs/sprintbias/scripts/gate-lib.sh, plan-think.sh, chat-folder.sh, chat-bugs.sh
- docs/guides/provider-reality.md (KK-19d, KU-30)

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/cli/claude.sh, docs/sprintbias/cli/grok.sh, docs/sprintbias/scripts/plan-think.sh, docs/sprintbias/scripts/chat-folder.sh, docs/sprintbias/scripts/chat-bugs.sh, docs/tests/test-turn-limit.sh, docs/guides/provider-reality.md, CHANGELOG.md
**Uses:** docs/tests/lib-work-stub.sh, docs/sprintbias/cli/default.sh, docs/tests/test-work-cost.sh, docs/tests/test-run-interpret.sh
**Sources:** `docs/guides/provider-reality.md` (Claude/Grok stop and resume behavior), `docs/guides/running-tests.md` (test ladder), `DOCUMENTATION.md` (manual, if it names what a turn limit does)
**Standards:** `docs/sprintbias/guides/build.md` → ## Docs in step (provider behavior goes in provider-reality.md). `docs/sprintbias/guides/test.md` → ## Edge cases (budget, transient crash, emit, finished-in-turns). `CONTRIBUTING.md` → Making a change, step 3 (provider behavior → provider-reality.md).
**Terms:**
- None.
**Conflicts:**
- provider-reality.md and `cli/claude.sh` call a turn cap "the same wall next time" and never retry it → a turn cap now continues up to twice; budget stays never-retried; the provider-reality entry is updated in the same change.
- The task's original Tests named only `test-session-handoff.sh`, which covers the half-context note → the new `test-turn-limit.sh` proves this work; the handoff test stays as a neighbor.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `cli/claude.sh`: `error_max_turns` and the turn-cap text pattern are explicitly non-retry; the loop resumes only transient failures.
- `cli/grok.sh`: maps `cancelled` → `max_turns`; no retry or resume loop.
- `gate-lib.sh` resumes once only for a ## Grounding gap, not a turn cap; plan-think, chat-folder, chat-bugs and the breaker do not continue after `max_turns`.
- `sprintbias_run_cost` counts step `resume` as a rerun; no continuation step exists.

### Remaining work
- One provider-neutral continuation after a `max_turns` outcome, at most two, in every command that sets a turn limit (Claude: resume the session; Grok: fresh pass told its earlier edits stand).
- The one-line message when work remains, with the work left where the next run finds it.
- Journal step `continue`, counted as AI time and never as a rerun.
- `docs/tests/test-turn-limit.sh` on the shared stub; provider-reality.md and CHANGELOG.md in step.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: An AI pass that stops at its turn limit now continues up to twice from its saved work (Claude resumes its session, Grok starts a fresh pass told its edits stand), then prints one line naming the work left.

Tests run: `bash docs/tests/test-turn-limit.sh` (39/39), `test-run-interpret.sh` (31/31), `test-session-handoff.sh` (78/78), `test-run-journal.sh` (77/77), `test-commands.sh`, `test-work-cost.sh` (78/78), `test-ai-stub.sh` (42/42), `test-grok-provider.sh` (68/68), `test-profile.sh` (215/215), `test-chat.sh` (320/320).

`test-turn-limit.sh` guards: the continuation and its cap of two on Claude and Grok, the one ⚠ line, the unchanged cases (budget, transient crash, finished in its turns, emit, no `--max-turns`), the `continue` journal step in the Cost line, and that every command setting a turn limit reaches the AI through `sprintbias_run`.

### Decided
- Decided: the continuation lives once in `sprintbias_run` (`_sprintbias_continue` in `lib.sh`), and each profile reports what stopped the pass (`SPRINTBIAS_EXEC_STOP`, `SPRINTBIAS_EXEC_SESSION`), because the caller owns stdout (a log, a pipe, a `$(…)`), so only the profile sees the pass's output, and the run layer stays provider-neutral.
- Decided: Claude takes a provider-neutral `--resume-session ID` and advertises it with `SPRINTBIAS_PROVIDER_RESUME=1`, because Grok has no proven resume (KU-30) and gets the fresh-pass prompt instead, as does a Claude text-mode pass that carries no session id.
- Decided: a continuation does not add to the Cost line's session count, because it is part of its pass; its seconds still add to AI time.
- Decided: the shared result pick (`_SPRINTBIAS_RESULT_PICK_PY`) reads the last of several buffered JSON objects, because a continued `json` log (the gate) holds one object per pass and its final pass decides.
- Decided: the work left in the ⚠ line is `SPRINTBIAS_SESSION_TASK`, now set by the chat folder and bug sweeps (the item file) and plan think (the plan file), because the gate and breaker already set it.
- Decided: the Grok profile tees its output to read the stop only when `--max-turns` is set, and replays stderr after the pass, as the Claude profile does, because a call with no turn limit needs no reading.

### Assumptions
- A live `claude --resume ID -p …` after `error_max_turns` gets a fresh `--max-turns` budget; stubbed here, checked by the sign-off on the next large plan.

### Edges found
- shared pick: a stream with no result event must stay `error`; the multi-object read runs only when the log is not a stream (caught by `test-run-interpret.sh`).
- Claude text mode (chat sweeps' verdicts): no result object, so the stop comes from the CLI's turn-cap line; claude.sh's own loop may first treat that text as transient and retry it (unchanged behavior).

### Notes for review
- `test-plan-think-report.sh` fails 3 checks on manual wording about plan think's Shape block, and `test-policy.sh` fails on `work.sh` (2799 lines, cap 2750) and help word count (11072); those files carry other agents' uncommitted changes, not this task's.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/cli/claude.sh
- docs/sprintbias/cli/grok.sh
- docs/sprintbias/scripts/chat-folder.sh
- docs/sprintbias/scripts/chat-bugs.sh
- docs/sprintbias/scripts/plan-think.sh
- docs/tests/test-turn-limit.sh
- docs/guides/provider-reality.md
- CHANGELOG.md

**Proof**: 2026-12-04 · bash docs/tests/test-turn-limit.sh · pass

**Breaker**: 16 cases tried · polish



**Polished**: 2026-12-10 · 5 fixed · 0 filed
