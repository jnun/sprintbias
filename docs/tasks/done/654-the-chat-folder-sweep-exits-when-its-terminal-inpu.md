# Task 654: The chat-folder sweep exits when its terminal input closes, and its test can never hang

**Feature**: none
**Created**: 2026-11-24
**Docs**: none
**Plan**: 45
**From plan**: 44
**Depends on**: none
**Held**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-chat-folder.sh
**Refined**: 0
**Reworked**: 0

## Problem

A `chat backlog` sweep can outlive its terminal. Three `chat-folder.sh backlog`
processes from a 2026-11-19 suite run were still alive five days later, in the
`three` sandbox of `test-chat-folder.sh`. Their terminal was gone and nothing
stopped them. A person who closes the window mid-sweep leaves the same orphan,
and a test that waits on it with no limit hangs the suite.

## Done when (automated)

- [x] With its input closed (EOF) or its terminal gone, the sweep ends within a
  few seconds, prints how far it got, and leaves no process behind
  (`bash docs/tests/test-chat-folder.sh`, a new case).
- [x] A second new case covers the terminal going away (the pty's `script`
  process killed mid-card): the sweep and its prefetch are gone within a few
  seconds, checked by this run's own sandbox path or unique sleep, never a
  machine-wide match (`bash docs/tests/test-chat-folder.sh`).
- [x] Every wait in `test-chat-folder.sh` has a time limit, so a stuck sweep is
  a named FAIL, never a hang; the `PREFETCHED` step prints a FAIL line and
  counts it when card 2's prefetch never starts (`bash docs/tests/test-chat-folder.sh`).
- [x] The existing cases still pass, 133 or more checks with 0 failed
  (`bash docs/tests/test-chat-folder.sh`), and `bash docs/tests/test-lib-pty.sh`
  still passes.

## Signoff (human)

- [ ] Start `./sprint.sh chat backlog` in a terminal window, close the window
  on the first card, then `ps -ef | grep chat-folder` in another shows no sweep
  left.

## Notes

- The leftover processes came from `script -q /dev/null bash -c … chat-folder.sh backlog`
  (`pty_run` in `docs/tests/lib-pty.sh`). The sweep, not only the test, kept
  running, so check how `chat-folder.sh` reads keys: a read that loops on EOF
  never ends.
- The `PREFETCHED` typist step polls 200 × 0.1 s and then goes on silently;
  make it fail loudly instead.
- Today the card prompt reads `read -r choice </dev/tty || choice="s"`
  (`chat-folder.sh` ~621): EOF reads as [s], so a closed input skips every
  remaining card one by one, each paying its verdict run. A read that never
  sees EOF (a pty master still held open) waits forever. Both need handling.
- Consequence: end of input at the card prompt (Ctrl-D, or a closed input)
  ends the sweep and prints the summary, as [q] does, was "skip this card and
  go on", because a sweep with no one left to answer has nothing to ask.
- Decided: a partial last line (text, then EOF) still counts as that key, and
  only an empty read at EOF ends the sweep, because `read` returns 1 on both.
- Decided: the sweep prints one line naming why it ended ("Input closed,
  ending the sweep") before the summary, because the summary alone looks like
  a normal [q].
- Decided: HUP joins the INT/TERM trap, so a lost terminal stops the prefetch
  and exits through the EXIT cleanup, because a HUP that is ignored or
  missed is how a sweep outlives its window.
- Decided: the follow-up reads ([p] plan pick, [k] confirm, after-[d] prompt)
  keep their safe EOF defaults (cancel, keep, move on); the next card prompt
  then ends the sweep, because one exit point is simpler than four.
- Decided: `help/chat.md` gains one line under the key list (end of input
  ends the sweep like [q]) and `CHANGELOG.md` a Fixed bullet, because it is
  user-facing.
- Task 623 also edits `test-chat-folder.sh` (its machine-wide pgrep); keep
  the new no-process checks scoped to this run so the two do not collide.

## References

## Grounding

**Sources:** `docs/guides/running-tests.md` (unit-script contract, test ladder), `docs/sprintbias/help/_registry` (chat stays one command; no surface change), `DOCUMENTATION.md` (manual; chat sweep keys)
**Standards:** `docs/guides/running-tests.md` → Unit Script Contract, for the new cases and the FAIL count; `docs/sprintbias/guides/doc-style.md` → Terminal Cards, for the end-of-sweep line and summary
**Terms:**
- None.
**Conflicts:**
- The Notes guess "a read that loops on EOF never ends", but the code turns EOF into [s] and moves on; the hang is a read that never gets EOF, or a HUP that does not stop the sweep → the work ends the sweep on EOF and traps HUP, covering both readings.
- Done when 2 mostly holds already (every `pty_run` has `PTY_TIMEOUT`, the pgrep loop caps at 30) → the remaining gap is the silent `PREFETCHED` poll.

**Touching:** docs/sprintbias/scripts/chat-folder.sh, docs/tests/test-chat-folder.sh, docs/sprintbias/help/chat.md, CHANGELOG.md

## Questions

**Status: READY**

### Already complete
- `pty_run` (`docs/tests/lib-pty.sh`) bounds every terminal run with `PTY_TIMEOUT` (120 s default), kills tree, lease holders and marked processes, and counts the timeout as a FAIL via `pty_tally`.
- Test 5's leftover-process poll caps at 30 x 0.1 s; Test 6b runs under `PTY_TIMEOUT=30`.
- `stop_prefetch` plus the EXIT trap already stop the prefetch on [q] and Ctrl-C.

### Remaining work
- `chat-folder.sh`: an empty read at EOF on the card prompt ends the sweep with one reason line and the summary; HUP joins the INT/TERM trap.
- `test-chat-folder.sh`: an EOF case (typist ends on card 1 of several; sweep ends within a few seconds, summary shows, no process left) and a terminal-gone case (kill the run's `script` process); both scoped to this run.
- `PREFETCHED` fails loudly and counts when the prefetch never starts.
- One line in `help/chat.md`, one Fixed bullet in `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.


## Test log

- `bash docs/tests/test-chat-folder.sh` (new Test 13, before the fix) → `eof: sweep ends within seconds (61s)`, `pty_run timed out after 60s`, `card 2 never shown (found: [2/3] )`: Ctrl-D read as [s], then card 3's prompt waited forever (macOS `script` never passes EOF on).
- `bash docs/tests/test-chat-folder.sh` (after the fix, first full run) → `gone: no temp file left (sprintbias-sweep.…)`: a second HUP cut the EXIT cleanup short. Fixed by ignoring signals inside the cleanup; 6 of 6 Test 13 reruns and the full file then clean.
- 2026-11-25 · sent back: Changelog: one plain Fixed bullet under Unreleased — fail (`CHANGELOG.md:18-20`). The bullet is fine, but `## Unreleased` now has an empty `### Fixed` heading immediately followed by a second `### Fixed`. When `ship.sh` rolls the section, the release notes will carry the duplicate. The diff mixes several tasks' work, so I can't tell whether this task added it. The 654 bullet sits under the second heading. → fix #663


## Completed

**Summary**: The chat-folder sweep now ends on end of input (Ctrl-D, closed input) with an "Input closed, ending the sweep" line and the summary, exits through its cleanup on HUP, and its test covers both and fails loudly when a prefetch never starts.

Tests run: `bash docs/tests/test-chat-folder.sh` (146 passed, 0 failed), `bash docs/tests/test-lib-pty.sh` (29 passed, 0 failed), `./sprint.sh validate --commands` (clean).

### Decided
- Consequence: end of input at the card prompt (Ctrl-D, or a closed input) ends the sweep and prints the summary, as [q] does, was "skip this card and go on", because a sweep with no one left to answer has nothing to ask.
- Decided: HUP gets its own silent trap (`exit 129`), not the INT/TERM one, because its "Sweep interrupted." line would go to a terminal that is gone, and 129 is the HUP exit code.
- Decided: the EXIT cleanup ignores HUP/INT/TERM while it runs, because a lost terminal sends HUP twice (the hangup, then the session leader's exit) and the second one cut the temp-folder removal short.
- Decided: the EOF test types Ctrl-D (`\004`) instead of ending the typist, because macOS `script` never passes its input's EOF on to the pty; ending the typist alone leaves the read waiting, which is the terminal-still-held case `PTY_TIMEOUT` bounds.
- Decided: "no process left" is checked by `lsof` on this run's sandbox folder (processes whose cwd is it; `/proc/*/cwd` without lsof) plus the run's unique stub sleep, because the sweep's own command line carries no sandbox path.
- Decided: a typist step that times out appends a line to `$TMP/typist-fails`, and `typist_tally` turns each into a FAIL before the Results line, because the typist's own output is typed into the terminal and cannot reach the test's count directly.

### Edges found
- signal: a lost terminal delivers HUP twice; a cleanup trap must not be re-entered by the second.
- pty: macOS `script` does not forward EOF from its stdin; only a typed Ctrl-D reaches the program as end of input.
- signal: a window closed while a card's own verdict runs (no prefetch yet) left the ticker's `sprintbias-wait.*` capture file in `$TMPDIR`; the HUP kills the `$(…)` subshell before it removes it. The capture now lives in the sweep's own temp folder, which the EXIT cleanup removes (`sweep_dir`, Test 13b).
- signal: a window closed at the [k] confirm left the sweep spinning forever and its temp folder behind. The "Kept" line's write to the lost terminal failed, bash 3.2 kept that text in its output buffer and replayed it into every `$(echo …)` in `sprintbias_kill_tree`, so the cleanup's process walk never ended. The EXIT cleanup now points its output at /dev/null and drains the buffer first (`echo -n`) (Test 13c).

### Assumptions
- Closing a terminal window behaves like killing the pty's `script` process (the master closes, HUP to the foreground group); the Signoff checks a real window.

### Files changed
- docs/sprintbias/scripts/chat-folder.sh
- docs/sprintbias/help/chat.md
- docs/tests/test-chat-folder.sh
- CHANGELOG.md

### Rules checked
- Done when 1: end of input ends the sweep within seconds, shows how far it got, and leaves no process — pass (`docs/sprintbias/scripts/chat-folder.sh:624-631`; Test 13 `eof` at `docs/tests/test-chat-folder.sh:418-440`). An empty read at EOF prints "Input closed, ending the sweep" and `break`s out of the per-card loop (lines 492–711), so the run reaches the summary at :713. A partial line before EOF still counts as its key.
- Done when 1/2: a lost terminal stops the sweep and its prefetch — pass (`chat-folder.sh:122-125`). `trap 'exit 129' HUP` sends the run through the EXIT cleanup, and that cleanup now ignores HUP/INT/TERM, so the second HUP from a closed window can't cut the temp-folder removal short.
- Done when 2: the "no process left" check is scoped to this run — pass (`test-chat-folder.sh:26,66,425-429`). The window close is `pkill -f '^script .*$B'` (this run's sandbox path). `left_in` uses `lsof` on the sandbox folder (falling back to `/proc/*/cwd`). The stub's sleep is `29.$$7`, unique to this run, so it won't collide with task 623's pgrep.
- Done when 3: every wait has a time limit, and `PREFETCHED` fails loudly — pass (`test-chat-folder.sh:106-108,84-90,440`). `pty_wait` and `pty_quiet` are bounded (`docs/tests/lib-pty.sh:51-71`) and `pty_run` carries `PTY_TIMEOUT`. When the prefetch never starts, `PREFETCHED` writes to `$TYPIST_FAILS`, and `typist_tally` counts each line as a FAIL before the Results line. Test 5's pgrep loop is capped at 30 tries.
- Done when 4: existing cases still pass with ≥133 checks, and lib-pty passes — pass. I re-ran both: `test-chat-folder.sh` gave 146 passed, 0 failed (about 51 s); `test-lib-pty.sh` gave 29 passed, 0 failed.
- Decided lines (HUP gets a silent `exit 129`, the cleanup ignores signals, the test types Ctrl-D, checks are scoped with lsof, typist fails go to a file) — pass. Each matches the code and has a stated reason. The follow-up reads keep their safe EOF defaults, and the next card prompt is the single exit point.
- Help surface: one line under the key list — pass (`docs/sprintbias/help/chat.md:116-117`). Grepping the shipped help file finds no `ship.sh`, `src/`, `CONTRIBUTING` or "this repo". No command was added or renamed, so `_registry` and the command matrix stay as they are.
- Changelog: one plain Fixed bullet under Unreleased — fail → #663
- Instruct positively, plain words (doc-style Terminal Cards) — pass (`chat-folder.sh:629`, `help/chat.md:116`). The message is "Input closed, ending the sweep", followed by the usual summary.

**Proof**: 2026-11-25 · bash docs/tests/test-chat-folder.sh · pass
