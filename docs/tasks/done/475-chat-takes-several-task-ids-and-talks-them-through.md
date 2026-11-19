# Task 475: chat takes several task ids and talks them through in succession

**Feature**: none
**Created**: 2026-10-13
**Docs**: none
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: none
**Refined**: 2
**Reworked**: 1

## Problem

A person with several backlog tasks to define has to run `./sprint.sh chat <id>`
once per task and come back to start each one. `chat bugs` now ends with one
`./sprint.sh chat <id>` line per new task, and the natural next step is to
define them all in one go. One command should take several ids and talk them
through one after another, each in a fresh session:

    ./sprint.sh chat 1890                # one task (today)
    ./sprint.sh chat 1890 1891 1892      # several, in succession (this task)

Today `chat.sh` reads only `$1` (`TASK_ID="${1:-}"`) and silently ignores every
other id, so `chat 1890 1891` defines 1890 and drops the rest without a word.

## Done when (automated)

- [x] `./sprint.sh chat 11 12 13` runs the full `chat <id>` conversation for 11,
      then 12, then 13, in that order, each in its own `chat.sh` process (fresh
      context) — `bash docs/tests/test-chat-multi.sh`
- [x] Between tasks it shows `[k/N]` progress and the next id; `q` at that
      prompt stops, and the run ends with a one-line tally of the ids done and
      the ids left, the ids left as a copyable `./sprint.sh chat …` line —
      `bash docs/tests/test-chat-multi.sh`
- [x] An id with no task file is reported in one line and skipped; the rest
      still run — `bash docs/tests/test-chat-multi.sh`
- [x] When the first argument is an id, every other argument (after `--model`
      is stripped) must be an id too: `chat 12 bugs` or `chat 12 x` fails with a
      one-line usage message and runs nothing. A single id and every word-first
      form behave exactly as before, arguments included (`chat plan 12`,
      `chat newtask "a name"`, `bugs`, folders, no argument) —
      `bash docs/tests/test-chat-multi.sh`
- [x] A repeated id runs once, in first-seen order (`chat 11 12 11` runs 11,
      12); off a terminal (no TTY) the ids still run in order with no prompt
      between them — `bash docs/tests/test-chat-multi.sh`
- [x] `docs/guides/command-matrix.md` carries the several-ids rule (see
      Grounding → Standards) and its `chat \<id\>` row names the multi-id form —
      `grep -n 'space-separated' docs/guides/command-matrix.md`
- [x] `--model <id>` anywhere in the args applies to every task in the run —
      `bash docs/tests/test-chat-multi.sh`
- [x] In emit mode (`SPRINTBIAS_MODE=emit`), `chat 11 12` prints one prompt
      naming both ids in order and spawns no `chat.sh` child per id —
      `bash docs/tests/test-chat-multi.sh`
- [x] `chat bugs` adds one line after its per-task lines when it filed more
      than one task: `./sprint.sh chat <id> <id> …    # all of them, in order` —
      `bash docs/tests/test-chat-bugs.sh`
- [x] The command surfaces agree: `./sprint.sh validate --commands` and
      `./sprint.sh validate --docs` pass, and `bash docs/tests/run-all.sh` is green
- [x] The interactive leave-session cue in `chat.sh` (the `_EXIT_INSTR` text)
      also names a multi-id run as a place `/quit` returns to —
      `grep` check in `test-chat-multi.sh`

## Signoff (human)

- [ ] On a real terminal with Claude Code, run `./sprint.sh chat <a> <b>` on two
      real backlog tasks: each opens a live session, `/quit` moves to the next,
      and `q` at the between-task prompt stops cleanly.

## Notes

> **Origin:** follow-up to the `chat bugs` rework (2026-10-13). `chat bugs` now
> files every bug report into backlog/ (FIXED → deleted, TASK → fix task, DECIDE
> → task carrying one `### Questions for the developer` item) and ends with a
> "Define each queued task:" list of `./sprint.sh chat <id>` lines. This task
> adds the multi-id form that list can then offer in one line.

How `chat` works today (read these before changing anything):
- `docs/sprintbias/scripts/chat.sh` is the dispatcher and the one-task
  conversation. It first strips `--model <id>` from anywhere in the args and
  exports `SPRINTBIAS_MODEL_DEFAULT` (so a child `chat.sh` inherits it), then
  dispatches on the SHAPE of `$1`: empty → menu or sprint walk; `blocked|next|backlog`
  → `chat-folder.sh`; `sprint`, `newtask`, `newplan`, `bugs`, `plan` → their
  scripts; otherwise a numeric id → the rest of `chat.sh` (find the task, build
  the prompt, `sprintbias_run_interactive`). Put the multi-id branch in that
  dispatch, before the single-id path, and keep the single-id path unchanged.
- The proven pattern for running `chat <id>` from a loop is `chat-folder.sh`
  `[d] define it` (around line 300–320): it runs
  `bash "$(dirname "${BASH_SOURCE[0]}")/chat.sh" "$task_id" <>"$(sprintbias_tty)" || true`.
  The `<>"$(sprintbias_tty)"` matters: Claude and Grok TUIs wedge after one
  turn unless stdin is the real pty slave opened read-write (task 335; see the
  comment on `sprintbias_tty` in `lib.sh`). Use the same line per id, and print
  the same "When finished, type /quit (or quit) to return…" cue before each.
- `chat <id>` can already chain to a task's next unfinished dependency (the
  "FINISH, CLOSE, CHAIN" block in `chat.sh`, `_CONTINUE_INSTR`). Leave that
  as it is; the multi-id loop simply runs the next listed id after `/quit`.
- Off a terminal (exec mode without a TTY) `chat.sh` already degrades to a
  single refinement pass per task, so the loop works there too, with no prompt
  between tasks. In emit mode (an agent is driving), hand the agent one prompt:
  the ids in order, define each with the `chat <id>` method, one at a time.
- Resolve ids with `sprintbias_find_task` (lib.sh), the same lookup the
  single-id path uses.

Decisions already made (change only with a reason):
- Decided: the loop lives in `chat.sh`'s dispatch, not a new command or script,
  because it is the same verb on more than one target (guiding principle: fewer,
  sharper commands; common language).
- Decided: one fresh `chat.sh` process per id, because it keeps each session's
  context small, the same reason `chat` hands off dependency chains.
- Decided: a one-key prompt between tasks (Enter = next, q = stop) rather than
  running straight on, because a person often wants to stop after the decision
  that mattered; Ctrl-C also stops (trap INT and print the ids left).
- Decided: duplicate ids run once, in first-seen order.
- Decided: ids only, no ranges (`chat 11-13`), because each id opens a live conversation and a range invites runs too long to sit through; a range is rejected by the same id-only usage check.
- Decided: Ctrl-C (trap INT) prints the same done/left tally as `q`. The test sends SIGINT to the run's own process group (job control), not through script(1), where signals are flaky; the human signoff covers a real terminal.
- Decided: the id-only check covers id-first runs only; word-first forms keep their current argument parsing, because `chat plan <id>`, `chat newtask <name>` and `chat newplan <name>` already take a second argument and must not break.

Surfaces to keep in step (CONTRIBUTING.md → Making a change, step 3):
- `docs/sprintbias/help/_registry` — the `chat` row's args (`[target]` →
  something like `[target | id…]`) and summary.
- `docs/sprintbias/help/chat.md` — prose and the Usage block
  (`./sprint.sh chat <id> <id> …   # several tasks, one after another`).
- `DOCUMENTATION.md` — the `./sprint.sh chat [target]` line in the command list.
- `docs/guides/command-matrix.md` — the `chat \<id\>` row.
- `docs/sprintbias/scripts/chat-bugs.sh` — the "Define each queued task:" block
  in the summary: add the all-ids line when more than one task was filed.
- `CHANGELOG.md` — one bullet under `## Unreleased` → `### Added`.

Testing: model `docs/tests/test-chat-multi.sh` on `docs/tests/test-chat-bugs.sh`.
It builds a throwaway board, points `SPRINTBIAS_CLI` at a stub script, sets
`SPRINTBIAS_MODE=exec`, and drives the real script through `script(1)` to get a
pseudo-terminal. The stub can append the task id it was handed to a log file, so
the test asserts order, skips, and stop.

## References

docs/sprintbias/scripts/chat.sh
docs/sprintbias/scripts/chat-folder.sh
docs/sprintbias/scripts/chat-bugs.sh
docs/sprintbias/lib.sh
docs/sprintbias/help/_registry
docs/sprintbias/help/chat.md
docs/guides/command-matrix.md
DOCUMENTATION.md
docs/tests/test-chat-bugs.sh
CONTRIBUTING.md

## Refine (round 1)

**Sharpened:** Stress-tested against the current `chat.sh`, `chat-folder.sh`, `chat-bugs.sh`, and `test-chat-bugs.sh` — every path, line, and pattern still holds. Added a Done-when check for the emit-mode branch, which the Notes described but no test covered.

## Refine (round 2)

**Sharpened:** Resolved a contradiction between the mixed-argument check and the "word forms unchanged" promise: the id-only rule now applies only when the first argument is an id, and `chat plan <id>` / `chat newtask <name>` are named as forms that must keep working.

## Grounding

**Sources:** `docs/sprintbias/scripts/chat.sh` (the `chat` dispatcher and one-task conversation), `docs/sprintbias/help/_registry` (command catalog, source of truth for args/summary), `docs/sprintbias/help/chat.md` (chat help), `DOCUMENTATION.md` (user manual command list), `docs/guides/command-matrix.md` (target-state command spec), `docs/sprintbias/lib.sh` (`sprintbias_find_task`, `sprintbias_tty`, `sprintbias_interactive_ok`, `sprintbias_ai_mode`), `docs/sprintbias/scripts/chat-folder.sh` (proven loop-over-`chat.sh` pattern), `docs/sprintbias/scripts/chat-bugs.sh` (the summary that offers the multi-id line), `CHANGELOG.md` (user-facing log)
**Standards:**
- Command surfaces → `CONTRIBUTING.md` → Making a change, step 3 (registry, help, manual and matrix change together; `validate --commands` / `--docs`).
- Running `chat <id>` from a loop → `chat-folder.sh` `[d] define it` (fresh `chat.sh` child, `<>"$(sprintbias_tty)"`, `/quit` cue). Follow it.
- Several ids on one verb → no rule exists; write one in `docs/guides/command-matrix.md` (near the catalog intro): "A command that acts on one task id takes several, space-separated, and handles them one at a time in the order given (repeats once). An id-first argument list is ids only; a word-first form keeps its own arguments." Closest example: `newplan`'s trailing ids.
**Terms:**
- None. The project has no glossary; `task`, `id`, `chat` are used as in `DOCUMENTATION.md`.
**Touching:** docs/sprintbias/scripts/chat.sh, docs/sprintbias/scripts/chat-bugs.sh, docs/tests/test-chat-multi.sh, docs/tests/test-chat-bugs.sh, docs/sprintbias/help/_registry, docs/sprintbias/help/chat.md, DOCUMENTATION.md, docs/guides/command-matrix.md, CHANGELOG.md
**Conflicts:**
- Task Problem vs current code: `chat.sh` reads only `$1` (`TASK_ID="${1:-}"`, line 29) and drops later ids → this task is the fix; the single-id path stays byte-for-byte as is.
- Word-first forms that take a second argument (`chat plan <id>`, `chat newtask <name>`, `chat newplan <name>`) vs a blanket "mixed args fail" rule → Decided (Notes): the id-only check covers id-first runs only.
- `newplan` accepts id ranges vs this task's ids-only → Decided (Notes): no ranges for `chat`; the new matrix rule says "space-separated ids", so both stay true.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `docs/sprintbias/scripts/chat.sh:13-22` strips `--model` and exports `SPRINTBIAS_MODEL_DEFAULT` (reusable as is); `:29` reads only `$1`; `:65-136` word dispatch; `:140-148` non-id usage error; `:151` `sprintbias_find_task`; `:253-258` `_EXIT_INSTR` names folder sweeps only.
- `chat-folder.sh:309-319` holds the loop pattern the Notes cite (cue + `chat.sh "$task_id" <>"$(sprintbias_tty)" || true`).
- `chat-bugs.sh:437-445` prints one `chat <id>` line per task, no all-ids line.
- `_registry:30` args `[target] [--model]`; `DOCUMENTATION.md:232`; `command-matrix.md:92` — none mention several ids. No `docs/tests/test-chat-multi.sh`.

### Remaining work
- Multi-id branch in `chat.sh` dispatch (id-only check, dedupe, missing-id skip, `[k/N]` + Enter/q prompt, INT trap, done/left tally with copyable `chat …` line, no-TTY straight run, emit-mode single prompt).
- `_EXIT_INSTR` names a multi-id run.
- `chat-bugs.sh` all-ids line when more than one task was filed; extend `test-chat-bugs.sh`.
- New `docs/tests/test-chat-multi.sh` covering every Done-when line above.
- Surfaces: `_registry`, `help/chat.md`, `DOCUMENTATION.md`, `command-matrix.md` (row + several-ids rule), `CHANGELOG.md` Unreleased → Added.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `./sprint.sh chat 11 12 13` now talks several tasks through one after another, each in a fresh `chat.sh` session, with an Enter/q prompt between them and a done/left tally; `chat bugs` offers the all-ids line.

Tests run: `bash docs/tests/test-chat-multi.sh` (60 pass after breaker 2; tests 15–18 fail on the code before it), `bash docs/tests/test-chat-bugs.sh` (27 pass), `./sprint.sh validate --commands`, `./sprint.sh validate --docs`, `bash docs/tests/run-all.sh` (41/41 scripts green).

### Assumptions
- Decided: a range or other digit-led token as the first argument (`chat 11-13`) gets the same ids-only usage line, because the task rejects ranges through that check and it reads better than the generic "not a task id" error.
- Decided: a list that dedupes to one id (`chat 12 12`) runs the unchanged single-id path, with no tally, because one task is the single-id case.
- Decided: a missing id is checked at its turn, not up front, because an earlier conversation can split or retire a listed task; it is reported, counted under "Skipped", and not offered again in the "Left" line.
- Decided: the tally is one line — `▸ Done: 11 · Skipped: 99 · Failed: 14 · Left: 12 13 → ./sprint.sh chat 14 12 13` — failed ids lead the copyable part, which carries `--model <id>` when the run was pinned, so resuming keeps the same model. (Breaker: changed from counting a failed chat as done.)
- Decided: the between-task prompt shows whenever exec mode has a terminal (not only for an interactive-capable provider), so a single-pass provider on a terminal can still be stopped with `q`; the `/quit` cue prints only when the live TUI runs.
- Decided: at the between-task prompt any answer starting with q (or /q) and end of input (Ctrl-D) stop; only Enter or other text goes on, because the next step opens a live session and stopping is the safe reading. (Breaker 2: was `q`/`Q` only, and EOF went on.)
- Decided: in emit mode missing ids are reported and dropped before the one prompt, so the agent is handed only real tasks.

### Edges found
- range-first arg: `chat 11-13` fell to the generic non-id error rather than the ids-only usage; routed into the id-only check.
- failed child: a `chat <id>` that exited non-zero (e.g. a broken CLI) was tallied under "Done" and the run exited 0; it is now listed as `Failed:`, offered again in the copyable `./sprint.sh chat …` line, and the run exits 1.
- all missing: `chat 98 99` with no task found exited 0, unlike `chat 98` and the emit path (both 1); it now exits 1.
- prompt words (breaker 2): `quit` at the between-task prompt (the word the `/quit` cue teaches) ran the next session; any q-word (`q`, `quit`, `/quit`) now stops.
- end of input (breaker 2): Ctrl-D at the between-task prompt opened the next live session; end of input now stops with the tally.
- missing id on a terminal (breaker 2): `chat 11 99 12` asked "Next: [2/3] 99 — Enter to continue" only to skip 99; a missing id is now skipped before the prompt, which names the next real task.
- exit status (breaker 2): `q` after a failed chat exited 0; stopping now uses the same rule as the end of the run (non-zero when a chat failed or none ran).
- interrupted chat (rework 1): Ctrl-C during id 12 of `chat 11 12 13` dropped 12 from Left and the resume line, because the id left `_left` before its chat ran; an id now leaves `_left` only once its chat ends or it is skipped. Test 14 sends SIGINT to the run's process group while the stub holds id 12, and asserts `Left: 12 13 → ./sprint.sh chat 12 13 --model m-4` and rc 130.

### Test log
- `bash docs/tests/test-chat-multi.sh` — "rejects: chat 12 bugs (rc 0)": test bug, `RC` was set inside a `$(…)` subshell and never reached the assertion; the helper now returns chat's exit code.
- `bash docs/tests/test-chat-multi.sh` — "newtask … (missing: backlog/14)": test bug, the board copies the repo's id counter; asserts the created file name and its logged id instead.
- `./sprint.sh validate --commands` — "chat — more than 5 fields": the `[target | id…]` args put a pipe in a registry field; now `[target] [id…]`.

### Files changed
- docs/sprintbias/scripts/chat.sh
- docs/sprintbias/scripts/chat-bugs.sh
- docs/tests/test-chat-multi.sh
- docs/tests/test-chat-bugs.sh
- docs/sprintbias/help/_registry
- docs/sprintbias/help/chat.md
- DOCUMENTATION.md
- docs/guides/command-matrix.md (standard written: "Several ids" rule under Target catalog)
- CHANGELOG.md

**Breaker**: 14 cases tried · 2 fixed · 0 filed · $0.84
**Breaker**: 21 cases tried · 4 fixed · 0 filed

**Proof**: 2026-10-28 · bash docs/tests/test-chat-multi.sh · bash docs/tests/test-chat-bugs.sh · pass

## Rework (round 1)

**Why:** Polish (2026-10-27) found a defect while correctness was unproven.
Ctrl-C while a chat is running drops that id from the tally and from the
resume line, because the loop removes the id from `_left` before the child
runs. The task's Notes promise that Ctrl-C prints the ids left.

**Improve:**
- [x] **Interrupted id is resumable** — Ctrl-C during id 12 of `chat 11 12 13` prints 12 and 13 under Left and in the resume command (`bash docs/tests/test-chat-multi.sh`).
      Hint: `docs/sprintbias/scripts/chat.sh:72` (INT trap), `:84` (`_left` removal).
