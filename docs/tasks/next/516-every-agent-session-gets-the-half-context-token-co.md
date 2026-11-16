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

<!-- sb:hint  Clear, simple language. Concisely define the problem at a high
     level — who is stuck, what is wrong, why it matters. 2–5 short sentences.
     User-story height — not a build plan. -->

Every session must hand off at half its context window (DOCUMENTATION.md rule 9), but only crew counts tokens and tells a session when it has crossed the mark. A solo `work`, `chat`, `plan think` or `polish` session has to judge its own window, which agents do poorly. Late handoffs then lose nuance to auto-compaction.


## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [ ] A Claude Code session started by `work`, `chat`, `plan think` or `polish` gets one handoff note once its context passes `CREW_HANDOFF_TOKENS`, and none below it, proven per command with a stub `claude` that writes the transcript shape crew's tests use (`bash docs/tests/test-session-handoff.sh`).
- [ ] The note names where that session's handoff goes and the command that starts the fresh session, one check per command: `work` and `polish` → the task's `## Notes`, `./sprint.sh work <id>` / `./sprint.sh polish <id>`; `chat` → the `Context from chat` note, `./sprint.sh chat <id>`; `plan think` → the plan file, `./sprint.sh plan think <N>` (`bash docs/tests/test-session-handoff.sh`).
- [ ] The note is delivered once per session, and two sessions running at once (a parallel `work` run) each get only their own (`bash docs/tests/test-session-handoff.sh`).
- [ ] `CREW_HANDOFF_TOKENS=0` sends no note to any session; Grok Build, emit mode and a missing `python3` start the session normally with no hook and no error, the session judging its own window (`bash docs/tests/test-session-handoff.sh`).
- [ ] Crew's member, subagent and orcha handoff notes behave as today (`bash docs/tests/test-crew.sh`).
- [ ] `DOCUMENTATION.md` rule 9 no longer says only crew counts, and `docs/guides/provider-reality.md` (KK-46) names which CLIs get the count and for which commands (`grep -n "CREW_HANDOFF_TOKENS" DOCUMENTATION.md docs/guides/provider-reality.md`).
- [ ] Tiers 0 and 1 stay green (`./sprint.sh validate --commands`, `bash docs/tests/run-all.sh`).

## Signoff (human)

<!-- sb:hint  What only a person can judge: user stories to try, screens to
     look at, real hardware to try. Never holds the work: in a plan these
     gather into one human test, run at the end. Leave empty when a machine
     proves everything. -->

- [ ] On real Claude Code, a long `./sprint.sh chat <id>` session past the mark shows the handoff note after a tool call, and the session writes its `Context from chat` note and names the command to resume.

## Notes

<!-- sb:hint  Optional helpful hints that assist the developer: constraints, edge
     cases, gotchas. Guidance from answered questions also lives here when it
     shapes how (and is not already a success criterion). Leave empty if none. -->

- Decided: keep the config key `CREW_HANDOFF_TOKENS` (100000) as the one mark for every session, because it is a stored config name users already set and the manual names it; a plainer name belongs to the language pass in #486.
- Decided: `plan think` hands off into the plan file it is thinking about, because that is where its next session reads first; `## Crew` stays the orcha's.
- Decided: the count covers the four named commands and any other Claude Code session the shared launch path starts; short one-shot judges simply never reach the mark, because a note that only fires past the mark costs nothing below it.
- Decided: a new `docs/tests/test-session-handoff.sh` proves the solo sessions, and `test-crew.sh` stays the regression for crew, because the solo path is not crew and a crew test should not grow per-command cases.
- Hint: a Claude Code hook event carries `transcript_path` for the main session (KK-46), so a hook can read the count straight from the transcript with `agents.py`'s `last_context`; that needs no watcher process and no `--name` session record, which headless `-p` runs may not write. Crew's watcher can stay as is (it also counts subagents) or reuse the same path; the implementer decides.
- Hint: the hook command must never fail or slow the session (`exit 0` on any error), as crew's `handoff_hook_settings` does.

## References

<!-- sb:hint  Direct paths to docs or files known to be related. One path per
     line. Leave empty if none. -->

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

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/agents.py, docs/sprintbias/scripts/crew.sh, docs/sprintbias/config, docs/sprintbias/help/crew.md, DOCUMENTATION.md, docs/guides/provider-reality.md, docs/tests/test-session-handoff.sh, CHANGELOG.md

<!-- sb:hint  The gate adds ## Grounding here before work (sources, standards,
     terms, conflicts). The worker keeps one line in it current: the files it
     expects to change, full repo-relative paths, comma-separated, so
     parallel runs let tasks that share a file take turns,
     for example **Touching:** src/auth/login.ts, src/auth/session.ts -->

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

<!-- sb:hint  After work only — audit trail of what was touched. Helps committers,
     later audits, and "what broke?" recovery. List the product files you
     edited to complete the task — one repo-relative path per line. Leave this
     task file out: its folder location and git history already track it. Copy
     the two headings below to column 0
     (UNINDENTED — they are indented here only so a fresh, unworked task is not
     mistaken for a finished one), then list the paths under "Files changed":

       ## Completed

       **Summary**: <one plain sentence: what changed, for someone reading
       the project's history>

       ### Files changed
       src/auth/login.ts
       docs/tests/test-login.sh

       **Proof**: 2026-11-10 · <targeted test commands> · pass

     The **Proof** line means the task has landed: its tests passed and the
     tasks waiting on it may start. Leave it out while a test still fails.

     Each call you made while working (a format, a limit, a reading of the
     task) goes under ## Completed; the person sees it at the end of the run:

       ### Decided
       one bullet per call: - Decided: X, because Y

     What only a person can confirm (a device, a live account) goes under
     ## Completed too; it joins the plan's human test:

       ### Assumptions
       - The scanner sends one line per barcode

     When the work made a source of truth wrong and updating it is out of
     scope (or it is a governing source), add under ## Completed:

       ### Doc follow-ups
       - `docs/GLOSSARY.md` — add "plan"; the code now uses it

     Keep the headings and **Proof** wording exact: the runner reads them
     word for word. Fill this in after work. -->

<!-- sb:hint
AI: Full task-writing guidance is in docs/sprintbias/ai/task-creation.md
Keep it plain text — no emoji, color, or ASCII art. See docs/sprintbias/guides/doc-style.md
-->
