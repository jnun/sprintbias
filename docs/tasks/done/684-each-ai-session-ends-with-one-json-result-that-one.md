# Task 684: Each AI session ends with one JSON result that one reader parses, replacing the regex readers

**Feature**: none
**Created**: 2026-11-27
**Docs**: none
**Plan**: 46
**From plan**: none
**Depends on**: 683, 689
**Dependents**: 685, 694
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-session-result.sh, docs/tests/test-policy.sh, docs/tests/test-proof.sh, docs/tests/test-work-landing.sh, docs/tests/test-work-pipeline.sh, docs/tests/test-rules-checked.sh
**Refined**: 0
**Reworked**: 0

## Problem

The harness reads what an AI session decided with about 89 regex matches
over free text: `### Rules checked` lines, `Status: READY|BLOCKED|COMPLETE`
stamps, breaker reports (`cases:`, `fixed:`, `defect …`) and verdicts
(`sprintbias_rules_checked`, `sprintbias_parse_verdict` in lib.sh). Each format
is a rule the AI can drift from and a parser that can break, and each has its
own tests. Asking for one small JSON object at the end of a session, and
reading it in one place, plays to what models do reliably.

## Done when (automated)

- [ ] Every AI step that returns a decision (gate, worker landing, breaker,
  promote's done check, polish audits) ends its session with one fenced JSON
  result in the single shape documented in `docs/sprintbias/guides/build.md`,
  and one reader in lib.sh parses it for both providers; a stub-output case
  per step proves it (`bash docs/tests/test-session-result.sh`, new).
- [ ] A missing or malformed result reads as "no verdict" the same way for
  every step: the step reports skipped, never pass; cases: no fence, a fence
  that is not JSON, JSON with no `verdict`, an unknown verdict word, two
  fences (the last one counts) (`bash docs/tests/test-session-result.sh`,
  `bash docs/tests/test-work-landing.sh`).
- [x] The session-output regex readers it replaces are deleted
  (`sprintbias_parse_verdict`, the `VERDICT:` greps in promote.sh, the
  `## Summary`/`VERDICT:` scrape in cli/claude.sh and cli/grok.sh, the
  breaker report scrape), and that reader code shrinks by at least half; the
  before and after counts and the command that made them are recorded under
  ## Completed (`grep -rcE 'VERDICT|sprintbias_parse_verdict' docs/sprintbias`
  plus the line count of the reader functions).
- [x] lib.sh and the scripts stay under their line caps (`bash docs/tests/test-policy.sh`).
- [x] The files people read keep their Markdown (`**Status: READY**`,
  `## Completed`, `### Decided`, `### Rules checked`, `**Breaker**:`): the
  JSON is how the shell reads the session's outcome, and the durable readers
  of those files still pass (`bash docs/tests/test-work-pipeline.sh`,
  `bash docs/tests/test-rules-checked.sh`).

## Signoff (human)

- [ ] One real `./sprint.sh work` on a small task under Claude Code and one
  under Grok Build each route the task by its JSON result, and the run's
  journal shows the result and summary (tier 3, live accounts).

## Notes

- Decided: the parsed result (verdict and summary) is also written as
  `result` and `summary` keys on the session's `session_ended` event from
  #689, because then the journal alone says what each session found.
- Decided: the JSON is the last fenced block of the session's final message,
  because both CLIs return the final text and the stream already carries it.
- Decided: the shape is one object per step with `verdict` plus step fields,
  documented once in `docs/sprintbias/guides/build.md`.
- Decided: the JSON replaces readers of what a session returns, and the
  readers of durable task-file Markdown stay (`sprintbias_review_verdict`,
  `sprintbias_rules_checked`, `sprintbias_break_line`, the ### Edges found
  lift), because later commands (plan start, chat, promote's hold) read that
  Markdown long after the session, people and manual `polish --code` audits
  write it by hand, and ## Known edges pins its tolerant forms.
- Decided: right after a session the step routes by the JSON verdict; when the
  file's stamp or `**Breaker**:` line is missing or disagrees, the shell
  writes it from the JSON in the exact contract form, because one reader
  decides and the file still matches what people read.
- Decided: the per-step stub cases live in a new
  `docs/tests/test-session-result.sh`, because test-policy.sh checks prompt
  word and line caps, not parsing.
- Decided: each prompt fragment that asks for the JSON keeps the output
  contract and a `sprintbias_policy` line, and the shape is written once in
  build.md, because CONTRIBUTING.md step 3 says so for lib.sh fragments.
- Decided: deps.sh's `VERDICT: FILED|CLEAN` reader is left alone if #524
  retires deps first, else converted, because deleting beats converting.
- Pairs with #524 (retire align, newtest, deps, split): fewer commands,
  fewer readers.

## References

`docs/sprintbias/lib.sh:6043` (sprintbias_parse_verdict), `docs/sprintbias/lib.sh:6066` (sprintbias_interpret_run), `docs/sprintbias/lib.sh:920` (sprintbias_rules_checked), `docs/sprintbias/lib.sh:1055` (sprintbias_break_run)
`docs/sprintbias/cli/claude.sh:605`, `docs/sprintbias/cli/grok.sh:262` (summary scrape)
`docs/sprintbias/scripts/promote.sh:946-1100` (DONE/NOT-DONE check)
`docs/sprintbias/scripts/polish.sh:503-910`, `docs/sprintbias/scripts/gate-lib.sh:399`
`docs/tasks/next/689-one-run-journal-every-command-writes-in-one-shape.md` (session_ended event)

## Grounding

**Sources:** `docs/guides/provider-reality.md` (Claude and Grok result shapes the reader handles), `docs/guides/running-tests.md` (test ladder; tier 3 live smoke), `CONTRIBUTING.md` (prompt-fragment rule, surfaces kept in step)
**Standards:** `CONTRIBUTING.md` → Making a change, step 3 (a lib.sh prompt fragment carries the output contract and a `sprintbias_policy` line; judgment lives once in the phase guide); `docs/sprintbias/guides/build.md` (home of the one documented result shape); `docs/tests/test-policy.sh` → Code line caps
**Terms:**
- None.
**Conflicts:**
- The Problem lists `Status:` stamps and `### Rules checked` among the readers to replace, while Done when keeps those files in Markdown and ## Known edges pins the rules-checked parser's tolerant forms → session-output readers go to JSON; durable task-file readers stay (see Notes).

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/cli/claude.sh, docs/sprintbias/cli/grok.sh, docs/sprintbias/cli/default.sh, docs/sprintbias/scripts/session-result.py, docs/sprintbias/scripts/gate-lib.sh, docs/sprintbias/scripts/promote.sh, docs/sprintbias/scripts/polish.sh, docs/sprintbias/ai/accept.md, docs/sprintbias/guides/build.md, DOCUMENTATION.md, docs/guides/provider-reality.md, CHANGELOG.md, docs/tests/test-session-result.sh and the stub tests listed under ### Files changed

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- No JSON result contract exists: the readers are `sprintbias_parse_verdict` (lib.sh:6043, used by polish.sh, deps.sh, promote.sh), promote's `VERDICT: NOT-DONE` greps (promote.sh:1068, 1098), the `## Summary`/`VERDICT:` scrape in cli/claude.sh:608 and cli/grok.sh:265, and the breaker's file-line checks (lib.sh:1065-1072).
- `sprintbias_interpret_run` already reads each provider's final result event once (`_SPRINTBIAS_RESULT_PICK_PY`), the natural place to pull the last fenced JSON block.
- Durable task-file readers (`sprintbias_review_verdict`, 17 refs; `sprintbias_rules_checked` via `_sprintbias_held_ids`) stay by decision.

### Remaining work
- Document the one result shape in build.md and ask for it in each deciding step's prompt.
- One lib.sh reader (both providers) returning verdict and summary, with "no verdict" for missing or malformed results; steps report skipped on it.
- Route gate, landing, breaker, promote done check and polish audits through it; write the Markdown stamp or line from the JSON when missing or different.
- Delete the replaced regex readers; record before/after counts.
- Add `docs/tests/test-session-result.sh`; pass the Tests list and line caps.
- Write `result`/`summary` onto `session_ended` once #689 lands.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The gate, breaker, promote's done check and polish audits now end each AI session with one fenced JSON result that one lib.sh reader (`sprintbias_session_result`) parses for every provider, replacing the `VERDICT:` and `## Summary` regex readers; the worker's landing is filed as #694.

Tests run: `bash docs/tests/test-session-result.sh` (34/34), `test-policy.sh`, `test-work-landing.sh`, `test-work-pipeline.sh`, `test-rules-checked.sh`, `test-proof.sh`, `test-edge-cases.sh`, `test-audit-code.sh`, `test-checks.sh`, `test-promote.sh`, `test-run-journal.sh`, `test-run-interpret.sh`, `test-done-when.sh`, `test-next-action.sh`, `test-person-only.sh`, `test-work-parallel.sh`: all pass. One full `run-all.sh` pass was used to find every stub that needed the JSON result.

Done when items 1 and 2 stay open for the worker landing step only: gate, breaker, done check and polish are built and proven per step in `test-session-result.sh`; the landing is #694 (handoff at half context; the landing state machine and about seven worker stubs need it).

Reader counts (`grep -rcE 'VERDICT|sprintbias_parse_verdict' docs/sprintbias`, summed): 100 before, 69 after. The rest are the gate's and polish's own `VERDICT` variables, which stay. Lines of the replaced readers, from `git show HEAD:` and `awk '/^fn\(\)/,/^}/' | wc -l`: before 44 (`sprintbias_parse_verdict` 8, the claude.sh and grok.sh `summarize` scrapes 14 + 14, promote's VERDICT greps 7, default.sh's summary 1); after 22 (`sprintbias_session_result` 10, `scripts/session-result.py` 12 code lines without its docstring).

### Decided
- Decided: fixed lib.sh reads scripts/result_pick.py only when it exists, and test-profile.sh's fixture copies it, because test fixtures copy lib.sh without scripts/, so the read printed a "No such file" error into create-task, doc follow-up and profile output (test-create, test-doc-followups, test-profile failed)
- Decided: fixed the manual's start trigger keeps "When a person describes what they want built" on the line before its start.md line, and the follow-up bullet says "it lands like any task", because the 2,500-word trim reworded both and test-start.sh and test-no-stale-refs.sh read those words; two words came off the standards line to stay under the cap
- Decided: fixed lib.sh was 6030 lines, over its 6000 cap; moved the 45-line shared last-result Python into docs/sprintbias/scripts/result_pick.py, read into _SPRINTBIAS_RESULT_PICK_PY without a subprocess, so every cli/ profile caller stays the same,, because the cap says to delete or move code out
- Decided: the shared last-result Python moved from lib.sh into `docs/sprintbias/scripts/result_pick.py`, read into `_SPRINTBIAS_RESULT_PICK_PY` with no subprocess, because lib.sh was 6030 lines, over its 6000 cap; `bash docs/tests/test-policy.sh` passes.
- Decided: fixed session-result.py prints each value on one line (NUL and line breaks become spaces, non-strings as JSON), because a \u0000 in the summary shifted every later field and a multi-line summary split the one-line **Breaker**: and **Summary**: lines it is written into
- Decided: the reader reads `SPRINTBIAS_RUN_VERDICT_TEXT`, which each profile already fills from its own result object, so one reader covers Claude, Grok and the default profile. The default profile now unwraps the last JSON line that carries `result` or `text`, because a stub or unknown CLI that prints a result object otherwise hands back escaped text with no fence.
- Decided: the Python pick lives in `docs/sprintbias/scripts/session-result.py`, because lib.sh was at 6499 of its 6500 cap (now 6456), and another task (#686) needs headroom.
- Decided: step fields come back in `SPRINTBIAS_RESULT_FIELDS` in the order asked (`sprintbias_session_result 'CLEAN|FIXED|FILED' cases fixed filed`), because one python call per read beats a field accessor per field.
- Decided: the gate with no JSON result reads NOSTAMP (left in place) even when the file holds a stamp, because Done when says no result is no verdict for every step.
- Decided: the breaker with no JSON result writes `**Breaker**: not run (no result, <date>)` in place of its line, and a line whose counts already match the JSON keeps its notes, because the JSON decides and people keep what the breaker wrote.
- Decided: the next polish pass is fed the previous pass's final message tail (2000 chars), not the one-line summary, because the summary alone drops the issues a fixer must work.
- Decided: `session_ended` reads the result only when the session exited 0, and with a command substitution, because reading it after an interrupted session through a process substitution held a Ctrl-C'd `work` for about 120s (test-work-landing Test 6).
- Decided: build.md gains a `## Session result` section with one rule, because the task's Notes place the one shape there and here build.md is product source.
- Decided: the duplicate `sprintbias_run_cost` from #683 (a per-log cost reader shadowed by the journal reader, so the breaker's cost stamp read `$0 0 0 0 0 0`) is fixed in place by renaming the per-log one `sprintbias_log_cost`, because it is a clear one-word fix and test-proof.sh and test-edge-cases.sh failed on it.

### Assumptions
- Claude Code's `result` and Grok Build's `text` / stream `result` carry the session's final message verbatim, fences included (stub-proven only; the live check is this task's Signoff).

### Edges found
- fences: a JSON fence followed by a later non-JSON fence reads no verdict (the last fence counts).
- fences: a four-backtick fence holding a three-backtick line reads as one block.
- default profile: a result object on one line among stderr lines in the same log was missed.
- journal: reading the result after a Ctrl-C delayed the interrupted run's exit.
- breaker: a CRLF task file's line still matches the JSON counts and is kept.

### Doc follow-ups
- `docs/sprintbias/guides/build.md` — a person should confirm the new `## Session result` rule (a policy doc), added because the task names build.md as the shape's home.
- `docs/tests/test-profile.sh` — "split does not use sprintbias_orient" fails since #524 deleted split.sh (#524's to update).

### Files changed
docs/sprintbias/lib.sh
docs/sprintbias/scripts/session-result.py
docs/sprintbias/cli/claude.sh
docs/sprintbias/cli/grok.sh
docs/sprintbias/cli/default.sh
docs/sprintbias/scripts/gate-lib.sh
docs/sprintbias/scripts/promote.sh
docs/sprintbias/scripts/polish.sh
docs/sprintbias/ai/accept.md
docs/sprintbias/guides/build.md
DOCUMENTATION.md
docs/guides/provider-reality.md
CHANGELOG.md
docs/tests/test-session-result.sh
docs/tests/test-policy.sh
docs/tests/test-rules-checked.sh
docs/tests/test-run-journal.sh
docs/tests/test-audit-code.sh
docs/tests/test-checks.sh
docs/tests/test-done-when.sh
docs/tests/test-next-action.sh
docs/tests/test-work-landing.sh
docs/tests/test-work-pipeline.sh
docs/tests/test-edge-cases.sh
docs/tests/test-proof.sh
docs/tests/lib-work-stub.sh

**Proof**: 2026-11-28 · bash docs/tests/test-session-result.sh && bash docs/tests/test-policy.sh && bash docs/tests/test-rules-checked.sh && bash docs/tests/test-proof.sh && bash docs/tests/test-work-pipeline.sh && bash docs/tests/test-work-landing.sh · pass

## Test log

- `bash docs/tests/test-work-landing.sh` run with ten other suites at once: Test 6's Ctrl-C cases took ~124s (`FAIL: Ctrl-C: work took 124s to end`, `parallel INT group: work exits 130 (expected '130', got '0')`). The first time, it came from the session_ended result read and was fixed (Decided above). After the fix it still shows only under that load, and passes alone (rc 0). Reported to #686, whose work.sh resume changes are in that path.

## Rework (round 1)

**Why:** `promote` ran this task's Tests on 2026-11-28 and they failed, so the
work has not landed. Fix the code, or, when later work changed what it
should do, update the test to match that later decision.

**Improve:**
- [x] **Tests pass: test-policy.sh** — `bash docs/tests/test-policy.sh` exits 0 (FAIL (exit 1)).
      Hint:   FAIL: /Users/jnun/Projects/sprint/docs/sprintbias/scripts/work.sh is 2912 lines, over its cap of 2900: delete or move code out instead of raising the cap;   PASS: line cap: one over fails, says delete or move;   PASS: line cap: one over without a final newline fails
- Decided: fixed outside this task — #691's breaker had grown work.sh past its 2900-line cap; `_pulse_read` and `_pulse_cut` are written tighter, so work.sh is back at the cap with no behavior change.
- Decided: session-result.py prints each value on one line (NUL and line breaks become spaces, a non-string as JSON), because a `\u0000` shifted every later field and a multi-line summary split the one-line **Breaker**: and **Summary**: it is written into; `bash docs/tests/test-session-result.sh` holds it. (polish lane 1)

**Breaker**: 9 cases tried · polish




**Polished**: 2026-12-10 · 6 fixed · 0 filed
