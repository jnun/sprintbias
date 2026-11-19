# Task 501: Crew hands off at half context, with the successor vetted before the predecessor ends

**Feature**: none
**Created**: 2026-11-09
**Docs**: none
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-crew.sh
**Refined**: 0
**Reworked**: 0

## Problem

<!-- sb:hint  Clear, simple language. Concisely define the problem at a high
     level — who is stuck, what is wrong, why it matters. 2–5 short sentences.
     User-story height — not a build plan. -->

Crew sessions hand off by a fixed token count or a quarter-window self-estimate, and the
handoff is sequential: the outgoing orcha stops, waits for its subagents, and ends before
the new one reads a line. Nothing checks that the successor understood the plan, and work
pauses during the swap. The rule is: hand off at half the context window used (50%
remaining), and let the predecessor end only once its successor is registered, briefed and
working.

## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [x] Every self-estimate in the crew rules reads half the window used (half still free); none says a quarter. `bash docs/tests/test-crew.sh`
- [x] The outgoing orcha keeps running subagents going, sets **Handoff:** ready, answers the new orcha's read-back, and sets **Handoff:** done once its subagents returned and the read-back checks out; only done (or the overlap cap) ends it. `bash docs/tests/test-crew.sh`
- [x] Inside tmux, crew opens the new orcha in its own window while the outgoing one still runs; outside tmux it keeps the in-place restart. `bash docs/tests/test-crew.sh`
- [x] The orcha checks a returned subagent's Notes before starting its successor and asks the returned subagent to fill gaps. `bash docs/tests/test-crew.sh`

## Signoff (human)

<!-- sb:hint  What only a person can judge: user stories to try, screens to
     look at, real hardware to try. Never holds the work: in a plan these
     gather into one human test, run at the end. Leave empty when a machine
     proves everything. -->

- [ ] On a real `crew up` plan, watch an orcha pass the mark: a second orcha window opens, messages the first, and the first window closes after it sets done

## Notes

<!-- sb:hint  Optional helpful hints that assist the developer: constraints, edge
     cases, gotchas. Guidance from answered questions also lives here when it
     shapes how (and is not already a success criterion). Leave empty if none. -->

- Decided: CREW_HANDOFF_TOKENS stays 100000, now framed as half of the ~200k where Claude Code auto-compacts at the earliest; the window size is not recorded (KK-46), so the smallest seen window sets the mark.
- Decided: overlap needs two live sessions, so it runs in tmux (the `crew up` path); a single plain terminal keeps the in-place restart.
- Decided: terminal members (not subagents, not orchas) keep asking the person to rerun crew <name>; out of the stated scope.

## References

<!-- sb:hint  Direct paths to docs or files known to be related. One path per
     line. Leave empty if none. -->

docs/sprintbias/scripts/crew.sh
docs/sprintbias/config
docs/sprintbias/guides/crew.md
docs/sprintbias/help/crew.md
DOCUMENTATION.md
docs/tests/test-crew.sh

<!-- sb:hint  The gate adds ## Grounding here before work (sources, standards,
     terms, conflicts). The worker keeps one line in it current: the files it
     expects to change, full repo-relative paths, comma-separated, so
     parallel runs let tasks that share a file take turns,
     for example **Touching:** src/auth/login.ts, src/auth/session.ts -->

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

       **Proof**: 2026-11-09 · <targeted test commands> · pass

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

## Completed

**Summary**: Crew sessions hand off at half their context window, and on Claude Code in tmux the outgoing orcha stays until its successor is online, read back and vetted, then ends on **Handoff:** done.

### Files changed
docs/sprintbias/scripts/crew.sh
docs/sprintbias/config
docs/sprintbias/guides/crew.md
docs/sprintbias/help/crew.md
DOCUMENTATION.md
docs/guides/provider-reality.md
docs/tests/test-crew.sh
CHANGELOG.md

### Edges found
- liveness: a successor that died after its window opened left the plan with no orcha; one not online within CREW_HANDOFF_ONLINE (300s) is closed and the orcha restarts in place
- ordering: the old window was renamed before new-window was known to succeed; it is renamed only after
- settings: a non-numeric CREW_HANDOFF_POLL or GRACE fired a handoff at once and could cascade windows; both are validated
- forwarding: fast mode and other SPRINTBIAS_*/CREW_* settings were dropped for the successor; every set one is forwarded
- config: CREW_HANDOFF_OVERLAP in the config file was never read; it is now
- Decided: the microsecond gap between new-window and the .next marker (a /quit landing exactly there) stays open, because closing it needs a second marker for a case no person can hit on purpose.

**Proof**: 2026-11-10 · bash docs/tests/test-crew.sh (365 passed), bash docs/tests/run-all.sh (53 of 53 scripts), ./sprint.sh validate --commands · pass

### Decided
- Decided: CREW_HANDOFF_TOKENS stays 100000 as half of the ~200k earliest auto-compaction, because Claude Code does not record the window size.
- Decided: overlap runs on Claude Code inside tmux only, because the read-back travels by session message and two live sessions need two windows; elsewhere the in-place restart stays.
- Decided: a 1800-second CREW_HANDOFF_OVERLAP cap ends an outgoing orcha that never sets done, so a stuck predecessor cannot run on to compaction.
- Decided: subagent vetting is orcha-mediated (check Notes, message the returned subagent to fill gaps), because subagents cannot message each other.
