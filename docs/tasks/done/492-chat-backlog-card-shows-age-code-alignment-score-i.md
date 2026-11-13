# Task 492: chat backlog card shows age, code alignment score, impact, and workable or needs update

**Feature**: none
**Created**: 2026-10-27
**Docs**: none
**Plan**: 37
**From plan**: none
**Depends on**: none
**Dependents**: 493
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-chat-folder.sh
**Refined**: 1
**Reworked**: 0

## Problem

`chat <folder>` (`docs/sprintbias/scripts/chat-folder.sh`) asks the TRIAGE
model for three lines (STATUS, SUMMARY, RECOMMENDATION, lines 198-223) and the
card prints only those (lines 247-277). A person lining work up for a crew
cannot tell from the card how old a task is, whether it still matches the
code, what landing it would change, or whether it can be worked as written, so
they open every file. Each card also waits on its own foreground model call
("thinking, wait just a minute", line 195), so a 30-task walk spends most of
its time waiting. Drifted tasks slip through to the orcha.

## Done when (automated)

- [x] Each card in the exec-mode sweep shows, in this order:
      1. **Created** date read from the task header with its age in days
         (`Created 2026-09-10 (47 days)`), a **code alignment** score
         `N/10`, and **RELEVANT** or **OUTDATED**.
      2. **Solves**: one sentence on what the task does or fixes.
      3. **Impact**: one sentence on what landing it changes today (the files
         or behavior it touches).
      4. **WORKABLE**, or **NEEDS UPDATE** with the one thing to change.
      Then the existing STATUS, recommendation and action keys.
      `bash docs/tests/test-chat-folder.sh` drives the sweep through a
      pseudo-terminal with a stub CLI and asserts every field appears in that
      order.
- [x] A missing or malformed model field prints a plain fallback
      (`alignment ?/10`, `Solves: ?`, and so on), a missing Created header
      prints `Created ?`, and the sweep carries on to the next card.
      `bash docs/tests/test-chat-folder.sh` covers a stub reply with fields
      missing and one with an out-of-range score.
- [x] The card marks one key `(suggested)`: STATUS COMPLETE on backlog/ or
      blocked/ suggests `[w]` (the gate files it to review/), otherwise
      OUTDATED suggests `[k]`, NEEDS UPDATE suggests `[d]`, and WORKABLE
      suggests `[w]`. `bash docs/tests/test-chat-folder.sh` asserts each case.
- [x] While the person reads card N, the verdict for card N+1 is fetched in
      the background into a temp file, with no terminal output (a nested `[d]`
      session owns the terminal). When card N+1's file changed since the
      prefetch started, or the prefetch failed or timed out, the sweep fetches
      it again in the foreground. `[q]`, Ctrl-C and the end of the sweep stop
      any running prefetch and remove its temp file.
      `bash docs/tests/test-chat-folder.sh` asserts the stub received card 2's
      prompt before card 1's key was read, that editing card 2's file during
      card 1 forces a fresh fetch, and that no prefetch process or temp file
      outlives the sweep.
- [x] The verdict prompt names its sources for alignment and OUTDATED: the
      code, `docs/sprintbias/project.md` when present, and `- Decided:` lines
      in `docs/tasks/review/` and `docs/tasks/done/` that touch the same files
      (searched, not loaded whole). The emit-mode prompt asks for the same card
      and the same suggested-key rule. `bash docs/tests/test-chat-folder.sh`
      greps both prompts for each field name and source.
- [x] `help/chat.md` and the `chat` section of `DOCUMENTATION.md` describe
      the new card; `./sprint.sh validate --commands` and
      `./sprint.sh validate --docs` pass.
- [x] `docs/sprintbias/guides/doc-style.md` gains a short `## Terminal Cards`
      section (the rule under Grounding: Standards), and the card follows it.
      `grep -n '## Terminal Cards' docs/sprintbias/guides/doc-style.md` finds it.
- [x] `CHANGELOG.md` has a `### Changed` bullet under `## Unreleased`.
- [x] `bash docs/tests/run-all.sh` passes.

## Signoff (human)

- [ ] Read five cards from `./sprint.sh chat backlog` on this repo. Each tells
      you, without opening the file, whether to keep, define, or kill the
      task, and the second card onward shows up without the wait line.

## Notes

- Applies to every folder `chat` sweeps (backlog, next, blocked); one card
  shape for all three.
- Decided: alignment is a 1-10 score, not a percent, because a cheap model
  cannot judge to the percent and a 10-point scale reads at a glance.
- Decided: RELEVANT/OUTDATED is its own field; OUTDATED means the work is
  already done, the problem is not real in the code, or another task or
  decision superseded it. A task that is relevant but drifted is RELEVANT
  with NEEDS UPDATE.
- Decided: keep the existing STATUS values for routing (`[w]` and the gate use
  them); WORKABLE / NEEDS UPDATE is the person-facing line.
- Speed: today each card waits on its own model call ("thinking, wait just a
  minute"). Fetch the next card's verdict in the background while the person
  reads the current one, so the sweep never makes them wait twice. A failed
  prefetch falls back to fetching in the foreground.
- Alignment and OUTDATED are judged against the code, the project map
  (`docs/sprintbias/project.md` when present), and `- Decided:` lines in
  `review/` and `done/` tasks, so a task that would undo a settled call reads
  OUTDATED or NEEDS UPDATE and names the call.
- There is no `test-chat-folder.sh` yet; `test-chat-bugs.sh` and
  `test-audit-code.sh` show the stub-CLI pattern.
- Decided: Created and age come from the file in shell (age via `python3`,
  bash 3.2 has no portable date math), because a fact the shell can read
  should not cost a model guess.
- Decided: the suggested key is marked on the existing key row as
  `(suggested)`, because one more line of text costs less than a new prompt.
- Decided: COMPLETE suggests `[w]`, not `[k]`, on backlog/ and blocked/,
  because the gate files finished work to review/ and killing it would erase
  the record that the work landed.
- Decided: prefetch runs one card ahead only, because that removes the wait
  for a person reading at normal speed and bounds the extra model spend to one
  call the person may skip.
- Decided: a changed file invalidates its prefetched verdict, because `[d]`
  on card N can rewrite card N+1 (a dependency) and a stale card misleads.
- Decided: the prefetch calls `run_with_timeout` (not `run_with_timeout_dots`,
  which writes dots to /dev/tty), because the background call must stay silent.
- Decided: when no field yields a suggestion (timed out, all fields missing),
  the key row carries no `(suggested)` mark, because a guess the model never
  made misleads more than no hint.
- Decided: a Created value that is missing, not a YYYY-MM-DD date, or in the
  future prints `Created ?`, because a negative or invented age misleads.
- Decided: the existing INT/TERM trap (`chat-folder.sh:60`) also stops the
  prefetch and removes its temp file, because Ctrl-C must leave nothing behind.
- Decided: a new `## Terminal Cards` rule in `docs/sprintbias/guides/doc-style.md`,
  because no standard governs a per-item terminal card and later sweeps
  (`polish`, task 493's `[p]`) should follow the same shape.

## References

docs/sprintbias/scripts/chat-folder.sh
docs/sprintbias/help/chat.md
DOCUMENTATION.md
docs/tests/test-chat-bugs.sh
docs/tests/test-audit-code.sh
docs/tests/test-chat-multi.sh
docs/sprintbias/lib.sh (run_with_timeout, run_with_timeout_dots, sprintbias_tty)
docs/sprintbias/guides/doc-style.md

## Grounding

**Sources:** `docs/sprintbias/scripts/chat-folder.sh` (the sweep: emit prompt at lines 133-170, wait line 195, exec verdict prompt 198-223, foreground call 225, card 247-277, key loop to 348), `docs/sprintbias/lib.sh` (run_with_timeout, run_with_timeout_dots, sprintbias_run, sprintbias_tty), `docs/sprintbias/help/_registry` and `docs/sprintbias/help/chat.md` (command catalog and help), `DOCUMENTATION.md` (manual, chat section), `docs/guides/command-matrix.md` (chat <folder> row), `docs/tests/run-all.sh` (picks up any new `test-*.sh`), `CLAUDE.md` (guiding principles: plain words, context cost)
**Standards:** `docs/sprintbias/guides/doc-style.md` → Voice and Plain, Not Decorated (plain words, no icons; the existing `⚠` line is left as is, out of scope). No rule governs a terminal card, so the work writes `## Terminal Cards` there: one item per card; header line first (position, name, the facts the shell reads); then one labeled line per field, label first (`Solves:`, `Impact:`), one sentence each; a missing value prints `?`, never an empty line; the action row last, with one key marked `(suggested)`; status words in capitals. Closest example: the current card in `chat-folder.sh:247-277`.
**Terms:**
- None. The project has no glossary or lexicon yet (`docs/LEXICON.md` is task 486).
**Conflicts:**
- `docs/sprintbias/project.md` does not exist in this repo → the prompt names it "when present"; the test stubs it both present and absent.
- No terminal-card standard exists → written as `## Terminal Cards` in doc-style.md (Done when line added).
- RELEVANT/OUTDATED overlaps the existing STATUS value STALE → keep both: STATUS routes `[w]` and the gate, OUTDATED is the person-facing judgment (per the Notes Decided line); suggest adding both to LEXICON.md when task 486 lands (Doc follow-up).

**Touching:** docs/sprintbias/scripts/chat-folder.sh, docs/tests/test-chat-folder.sh, docs/sprintbias/help/chat.md, DOCUMENTATION.md, docs/sprintbias/guides/doc-style.md, CHANGELOG.md

## Refine (round 1)

**Sharpened:** Written from the backlog-workhorse conversation (task 374 chat):
the card the person reads per task, and the calls already settled.

## Plan Think

**Verdict: KEEP.** The card really is three model lines
(`docs/sprintbias/scripts/chat-folder.sh:207-209`, printed at 247-277), and each
verdict is a foreground call (line 195, `run_with_timeout_dots` at 225).
`docs/tests/test-chat-folder.sh` does not exist yet.

The architect wanted every new field to fail soft and the facts the shell can
read (Created, age) kept out of the model's hands; the experience officer
wanted the card to answer "keep, define or kill" at a glance and the wait
gone. The tension was the prefetch: it was only a note, and a background call
risks stale cards and stray terminal output during a nested `[d]`. It
resolved by making the prefetch a tested Done when that is one card ahead,
silent, and invalidated when the file changes. Antifragility drove that
change; best practice drove routing a COMPLETE task to `[w]` (the gate files
it to review/) instead of `[k]`, which would erase finished work. Problem and
Done when were rewritten; the intent and the settled Notes are unchanged.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `chat-folder.sh:198-223` asks for STATUS/SUMMARY/RECOMMENDATION only; no Created, age, alignment, RELEVANT/OUTDATED, Solves, Impact or WORKABLE fields.
- `chat-folder.sh:225` runs each verdict in the foreground through `run_with_timeout_dots`; no prefetch.
- Key row at `chat-folder.sh:277` has no `(suggested)` mark.
- Emit prompt (`chat-folder.sh:144`) asks for the old three-field verdict.
- `docs/tests/test-chat-folder.sh` does not exist; `run-all.sh` will pick it up by name.
- `docs/sprintbias/project.md` is absent in this repo.

### Remaining work
- New verdict prompt (exec and emit) with the card fields, sources (code, project.md when present, searched `- Decided:` lines in review/ and done/) and the suggested-key rule.
- Shell-read Created and age (python3), fail-soft parsing with `?` fallbacks and a 1-10 range check.
- `(suggested)` mark on the key row per the rule in Done when.
- One-ahead silent prefetch to a temp file, invalidated by a file change, fallback to foreground on failure or timeout, cleaned up on `[q]`, Ctrl-C and sweep end.
- `docs/tests/test-chat-folder.sh` (pty + stub CLI) covering order, fallbacks, each suggested-key case, prefetch timing, invalidation and cleanup.
- help/chat.md, DOCUMENTATION.md, doc-style.md `## Terminal Cards`, CHANGELOG `### Changed`.

### Questions for the developer
None — task is fully defined.


## Test log

- `bash docs/tests/test-chat-folder.sh` with `start_prefetch` disabled (mutation check): 5 prefetch assertions fail, as they should.
- `bash docs/tests/test-chat-folder.sh` with the prefetch kill removed (mutation check): first passed 55/55, because cleanup then waited out the slow stub (29s) instead of stopping it. Audited the test: it only checked that nothing was left over, not that nothing was waited on. Added "sweep ends without waiting on the prefetch" (< 15s); the mutation now fails 2 checks and the real code passes.

## Completed

**Summary**: The `chat <folder>` sweep now shows a card per task (Created and age, alignment N/10, RELEVANT/OUTDATED, Solves, Impact, WORKABLE or NEEDS UPDATE, one `(suggested)` key) and fetches the next card's verdict silently in the background while the person reads the current one.

**Proof**: 2026-10-27 · bash docs/tests/test-chat-folder.sh · ./sprint.sh validate --commands · ./sprint.sh validate --docs · bash docs/tests/run-all.sh (50/50 scripts) · pass

Tests run: `bash docs/tests/test-chat-folder.sh` (61 pass), `./sprint.sh validate --commands`, `./sprint.sh validate --docs`, `bash docs/tests/run-all.sh`.

### Decided
- Decided: the card's header line is `[n/total] <file>  <stage>/` and the old `Stage:` line is gone, because the Terminal Cards rule puts position, name and shell facts on the first line, and one fewer line per card costs less to read.
- Decided: SUMMARY is dropped from the verdict and SOLVES takes its place, because the two said the same thing and the card has one line per field.
- Decided: the prefetch for card N+1 starts before card N's own foreground call (not after it), because on card 1 that runs both calls at once and card 2 is ready sooner; invalidation by checksum still covers a `[d]` edit.
- Decided: a changed file is detected by `cksum` of its contents, not its mtime, because an edit within the same second as the prefetch start would keep the same mtime.
- Decided: when the person reaches a card whose prefetch is still running, the sweep waits for it (with the wait line) rather than starting a second call, because the running call is the freshest answer and a second call doubles the spend.
- Decided: the prefetch subshell sets `_SPRINTBIAS_HEARTBEAT_ON=1` and `_SPRINTBIAS_PROVIDER_ANNOUNCED=1` and runs with stdin and output off the terminal, because the heartbeat dots and the provider banner write `/dev/tty`, which a nested `[d]` session owns.
- Decided: cleanup kills the prefetch's whole process tree (children listed first, then killed), because killing only the subshell leaves the CLI and the watchdog `sleep` re-parented and running.
- Decided: a missing recommendation prints `Recommendation: ?`, because the Terminal Cards rule says a missing value prints `?`, never an empty line; a present one stays the existing unlabeled dim line.
- Decided: a missing WORKABLE field prints `Workable: ?`, and a lone `NEEDS UPDATE: …` line from the model is read as the field, because models sometimes drop the `WORKABLE:` prefix.

### Edges found
- Cleanup: a prefetch whose kill fails was waited out silently (29s) and the old test passed; the test now times the sweep's exit.
- Created: `**Created:** date` (colon inside the bold) also reads; a date with trailing text, an impossible date (2026-13-40) or a future date reads `Created ?`.
- Alignment: values outside 1-10, non-numbers and huge numbers read `?/10`; `7/10` from the model reads 7.

### Assumptions
- A person reads a card for at least as long as one cheap-model verdict takes, so the second card onward shows without the wait line (the Signoff check confirms this on a real provider).

### Files changed
- docs/sprintbias/scripts/chat-folder.sh
- docs/tests/test-chat-folder.sh
- docs/sprintbias/help/chat.md
- DOCUMENTATION.md
- docs/sprintbias/guides/doc-style.md
- CHANGELOG.md

### Doc follow-ups
- `docs/LEXICON.md` (task 486) — add RELEVANT/OUTDATED (person-facing judgment) next to the STATUS value STALE (routing), and WORKABLE/NEEDS UPDATE, so the two vocabularies stay distinct.

**Breaker**: not run (timed out after 900s, 2026-10-27) — re-run: ./sprint.sh polish --break 492
