# Task 516: Every agent session gets the half-context token count crew has, not only crew

**Feature**: none
**Created**: 2026-11-10
**Docs**: none
**Plan**: 43
**From plan**: none
**Depends on**: none
**Dependents**: 593
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-session-handoff.sh, docs/tests/test-crew.sh
**Refined**: 0
**Reworked**: 0

## Problem

Every session must hand off at half its context window (DOCUMENTATION.md rule 9), but only crew counts tokens and tells a session when it has crossed the mark. A solo `work`, `chat`, `plan think` or `polish` session has to judge its own window, which agents do poorly. Late handoffs then lose nuance to auto-compaction.


## Done when (automated)

- [x] A Claude Code session started by `work`, `chat`, `plan think` or `polish` gets one handoff note once its context passes `CREW_HANDOFF_TOKENS`, and none below it, proven per command with a stub `claude` that writes the transcript shape crew's tests use (`bash docs/tests/test-session-handoff.sh`).
- [x] The note names where that session's handoff goes and the command that starts the fresh session, one check per command: `work` and `polish` → the task's `## Notes`, `./sprint.sh work <id>` / `./sprint.sh polish <id>`; `chat` → the `Context from chat` note, `./sprint.sh chat <id>`; `plan think` → the plan file, `./sprint.sh plan think <N>` (`bash docs/tests/test-session-handoff.sh`).
- [x] The note is delivered once per session, and two sessions running at once (a parallel `work` run) each get only their own (`bash docs/tests/test-session-handoff.sh`).
- [x] `CREW_HANDOFF_TOKENS=0` sends no note to any session; Grok Build, emit mode and a missing `python3` start the session normally with no hook and no error, the session judging its own window (`bash docs/tests/test-session-handoff.sh`).
- [x] Crew's member, subagent and orcha handoff notes behave as today (`bash docs/tests/test-crew.sh`).
- [x] `DOCUMENTATION.md` rule 9 no longer says only crew counts, and `docs/guides/provider-reality.md` (KK-46) names which CLIs get the count and for which commands (`grep -n "CREW_HANDOFF_TOKENS" DOCUMENTATION.md docs/guides/provider-reality.md`).
- [x] Tiers 0 and 1 stay green (`./sprint.sh validate --commands`, `bash docs/tests/run-all.sh`).

## Signoff (human)

- [ ] On real Claude Code, a long `./sprint.sh chat <id>` session past the mark shows the handoff note after a tool call, and the session writes its `Context from chat` note and names the command to resume.

## Notes

- Decided: keep the config key `CREW_HANDOFF_TOKENS` (100000) as the one mark for every session, because it is a stored config name users already set and the manual names it; a plainer name belongs to the language pass in #486.
- Decided: `plan think` hands off into the plan file it is thinking about, because that is where its next session reads first; `## Crew` stays the orcha's.
- Decided: the count covers the four named commands and any other Claude Code session the shared launch path starts; short one-shot judges simply never reach the mark, because a note that only fires past the mark costs nothing below it.
- Decided: a new `docs/tests/test-session-handoff.sh` proves the solo sessions, and `test-crew.sh` stays the regression for crew, because the solo path is not crew and a crew test should not grow per-command cases.
- Hint: a Claude Code hook event carries `transcript_path` for the main session (KK-46), so a hook can read the count straight from the transcript with `agents.py`'s `last_context`; that needs no watcher process and no `--name` session record, which headless `-p` runs may not write. Crew's watcher can stay as is (it also counts subagents) or reuse the same path; the implementer decides.
- Hint: the hook command must never fail or slow the session (`exit 0` on any error), as crew's `handoff_hook_settings` does.

## References

docs/sprintbias/scripts/crew.sh (the token watcher, near CREW_HANDOFF_TOKENS)
DOCUMENTATION.md (Rules for AI agents, rule 9)
docs/sprintbias/lib.sh (sprintbias_orient)
docs/sprintbias/lib.sh (sprintbias_run, sprintbias_run_interactive: the shared launch path)
docs/sprintbias/scripts/crew.sh (handoff_limit, watch_context, write_note, handoff_hook_settings)
docs/sprintbias/scripts/agents.py (last_context, contexts_of, hook_note)
docs/tests/test-crew.sh (Test 6g: the stub claude and transcript)
docs/guides/provider-reality.md (KK-46, KU-19a)
docs/sprintbias/help/crew.md (CREW_HANDOFF_TOKENS line)

## Grounding

**Sources:** `DOCUMENTATION.md` (rule 9, the manual users read), `docs/guides/provider-reality.md` (which CLI can count context, KK-46 / KU-19a), `docs/guides/running-tests.md` (unit-script contract for the new test), `CONTRIBUTING.md` (surfaces kept in step), `CLAUDE.md` (human-owned actions).
**Standards:** `CONTRIBUTING.md` → Making a change step 3 (provider behavior → provider-reality.md; user-facing behavior → DOCUMENTATION.md), `docs/sprintbias/guides/doc-style.md` (note and manual wording), `docs/guides/running-tests.md` (new test script shape).
**Terms:**
- None. (The repo has no glossary yet; "handoff" is used as rule 9 of `DOCUMENTATION.md` uses it.)
**Conflicts:**
- `DOCUMENTATION.md` rule 9 says "crew counts it for you" → the work updates it to say SprintBias counts it on Claude Code for every session it starts.
- `docs/sprintbias/help/crew.md` and the `config` comment describe `CREW_HANDOFF_TOKENS` as crew's → updated in the same change to say it is the mark for every session.
- `work`, `plan think` and `polish` run headless (`-p`) with no person to tell → their note names the command that starts the fresh session (a background run where the caller can start one), which rule 9 already allows.

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/agents.py, docs/sprintbias/scripts/work.sh (_run_task), docs/sprintbias/scripts/polish.sh, docs/sprintbias/scripts/polish-judge.sh, docs/sprintbias/scripts/chat.sh, docs/sprintbias/scripts/plan-think.sh, docs/sprintbias/config, docs/sprintbias/help/crew.md, docs/sprintbias/guides/crew.md, DOCUMENTATION.md, docs/guides/provider-reality.md, docs/tests/test-session-handoff.sh, docs/tests/test-cli-hooks.sh, CHANGELOG.md

## Plan Think

- **Verdict:** KEEP — `CREW_HANDOFF_TOKENS` and `handoff_hook_settings` appear only in `crew.sh`, `guides/crew.md`, `help/crew.md` and the config; solo `work`, `chat`, `plan think` and `polish` sessions get no count.

## Questions

**Status: READY**

### Already complete
- Crew counts context and hands a note: `docs/sprintbias/scripts/crew.sh` `watch_context` / `handoff_hook_settings` / `handoff_limit`, with `agents.py --contexts` and `--hook-note`; proven in `docs/tests/test-crew.sh` Test 6g.
- Every AI prompt already carries the self-judged rule-9 line through `sprintbias_orient` (`docs/sprintbias/lib.sh`).
- Nothing counts tokens for `work`, `chat`, `plan think` or `polish`: they launch through `sprintbias_run` / `sprintbias_run_interactive` with no `--settings` hook.

### Remaining work
- Give every Claude Code session SprintBias starts a once-only handoff note past `CREW_HANDOFF_TOKENS`, worded per command (where the handoff goes, the resume command), off at 0 and absent on Grok, emit mode or no `python3`.
- Add `docs/tests/test-session-handoff.sh` covering each command, once-only delivery, parallel sessions and the off/fallback cases; keep `test-crew.sh` green.
- Update rule 9 in `DOCUMENTATION.md`, KK-46 in `docs/guides/provider-reality.md`, the `CREW_HANDOFF_TOKENS` lines in `help/crew.md` and `config`, and add a `CHANGELOG.md` bullet.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Every Claude Code session SprintBias starts now gets one handoff note from an inline `--settings` hook once its context passes `CREW_HANDOFF_TOKENS`. The note names where the handoff goes and the command that starts the fresh session (`work`, `polish`, `chat`, `plan think`).

### Decided
- Decided: the hook reads the main session's count from the event's `transcript_path` (`agents.py --hook-handoff`), so there is no watcher process and no `--name` record and it works under headless `-p`, because KK-46 proves the field and it is the cheapest correct path; crew keeps its watcher, because it also counts subagents.
- Decided: callers pass a provider-neutral `--handoff STEPS`, and `sprintbias_run` / `sprintbias_run_interactive` turn it into the hook on Claude Code and drop it everywhere else (emit, Grok, no python3, mark 0), because one shared launch path keeps the profiles unchanged; a call that already passes `--settings` (crew) keeps its own hook.
- Decided: a run with no `--handoff` gets a generic rule-9 note, because the count covers every session the shared path starts.
- Decided: the sent mark is a unique file name (`mktemp -u`) that the hook creates with O_EXCL only when it delivers, and that is removed after the run, because a session killed below the mark (chat-folder quit/ctrl-c) then leaves nothing behind and parallel sessions never share a mark.
- Decided: a subagent's event (with `agent_id`) gets no solo note, because the transcript path in that event is the parent's and the note belongs to the session.
- Decided: `polish <id>` hands off from `polish-judge.sh`, where it routes, as well as from polish's code audit, salvage and refine runs.

### Edges found
- routing: `./sprint.sh polish <id>` on a review task runs `polish-judge.sh`, not polish.sh's audit; the judge needed its own `--handoff`.
- cleanup: a chat-folder session killed by quit or ctrl-c skips the post-run cleanup; a folder per launch leaked, a lazily created mark file does not.
- config: the repo config pins `PROVIDER=claude-code`, so `SPRINTBIAS_CLI=grok` alone still reads as Claude Code; the Grok case sets `SPRINTBIAS_PROVIDER=grok-build`, as `./sprint.sh -g` does.
- round trips: a per-run `SPRINTBIAS_CLI=grok` under the shipped `PROVIDER=claude-code` read as Claude Code, so `grok.sh` forwarded `--settings '<hook json>'` to the grok binary; the hook now also needs the claude profile (`sprintbias_handoff_counted`), and crew uses the same gate.
- round trips: `CREW_HANDOFF_TOKENS=0  # off` (or CRLF, quotes) fell back to 100000, turning the count on when the person meant off; one parser, `sprintbias_handoff_limit`, now reads the forms people write, for solo sessions and crew alike.
- env: a shell carrying `SPRINTBIAS_FAST=on` fails four `test-crew.sh` steady-orcha checks and one `test-loop.sh` check; both pass with it unset, which is how the suite runs.

### Assumptions
- Claude Code fires `--settings` hooks and returns their `additionalContext` in headless `-p` runs the same way it does in interactive sessions (KK-46 was proven with `claude -p`); the live chat check is under ## Signoff (human).

### Tests run
- `bash docs/tests/test-session-handoff.sh`: 55 passed (12 breaker cases added; the 3 aimed at the fixed defects fail on the old logic)
- `bash docs/tests/test-crew.sh` (SPRINTBIAS_FAST unset): 387 passed
- `bash docs/tests/test-cli-hooks.sh`: 83 passed (new render check for the session hook JSON)
- `bash docs/tests/test-agents.sh`, `test-chat-folder.sh`, `test-manual-lean.sh`, `test-loop.sh`: pass
- `./sprint.sh validate --commands`: every command surfaced
- Tier 1, script by script: green except `test-plan-lifecycle.sh` "a proof line holding a stray byte still counts". That case comes from the proof-line rework in progress in `lib.sh` (task 451, in doing/); it passes on HEAD and fails with HEAD plus the working-tree `lib.sh`, and none of this task's hunks touch proof parsing.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/agents.py
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/polish.sh
- docs/sprintbias/scripts/polish-judge.sh
- docs/sprintbias/scripts/chat.sh
- docs/sprintbias/scripts/plan-think.sh
- docs/sprintbias/scripts/crew.sh
- docs/sprintbias/config
- docs/sprintbias/help/crew.md
- docs/sprintbias/guides/crew.md
- DOCUMENTATION.md
- docs/guides/provider-reality.md
- docs/tests/test-session-handoff.sh
- docs/tests/test-cli-hooks.sh
- docs/tests/test-crew.sh
- CHANGELOG.md

**Breaker**: 12 cases tried · 2 fixed · 0 filed · $1.77

### Rules checked
- Prove each Done when with a test that runs without a person — pass (docs/tests/test-session-handoff.sh:107; the live chat check is under ## Signoff (human))
- Each test sets up its own data, folders and stubs — pass (docs/tests/test-session-handoff.sh:37, sandbox board and stub claude)
- Round trips: every form the docs tell people to write — fail, fixed (docs/sprintbias/lib.sh:6114, docs/sprintbias/lib.sh:6129)
- Again and after: run twice, a half-finished run — pass (docs/tests/test-session-handoff.sh:159, unique mark per launch, removed after; docs/sprintbias/lib.sh:6177)
- Empty, one, many, malformed — pass (docs/tests/test-session-handoff.sh:241)
- Neighbors that read the same data — pass (crew's own --settings kept, docs/tests/test-session-handoff.sh:276; crew reads the mark through the same parser, docs/sprintbias/scripts/crew.sh:279)
- Prompt fragment carries contract + policy line — pass (docs/sprintbias/lib.sh: `sprintbias_handoff_steps` is a hook note the shell reads nothing back from; its judgment lives once in DOCUMENTATION.md rule 9)
- Each Decided: line holds up — pass (docs/sprintbias/scripts/agents.py:412, O_EXCL mark; subagent events skipped per KK-46)

**Proof**: 2026-11-16 · bash docs/tests/test-session-handoff.sh, bash docs/tests/test-crew.sh · pass
