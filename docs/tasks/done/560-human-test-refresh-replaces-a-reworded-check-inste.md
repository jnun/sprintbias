# Task 560: Human-test refresh replaces a reworded check instead of adding a duplicate

**Feature**: none
**Created**: 2026-11-12
**Docs**: none
**Plan**: 42
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-human-test.sh
**Refined**: 0
**Reworked**: 0

## Problem

<!-- sb:hint  Clear, simple language. Concisely define the problem at a high
     level — who is stuck, what is wrong, why it matters. 2–5 short sentences.
     User-story height — not a build plan. -->

The human-test refresh matches checks by exact text. When a member's Signoff
line is reworded, the refresh adds the new wording and keeps the old, so a
long-lived human test piles up near-duplicate lines.


## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [x] A check reworded in its member task replaces its old line in place, unchecked again; one line remains per check (`bash docs/tests/test-human-test.sh`)
- [x] A line a person reworded inside the human test stays, and the source wording is added beside it (`bash docs/tests/test-human-test.sh`)
- [x] A new check next to a reworded one is still added, and a re-run with nothing new writes nothing (`bash docs/tests/test-human-test.sh`)

## Signoff (human)

<!-- sb:hint  What only a person can judge: user stories to try, screens to
     look at, real hardware to try. Never holds the work: in a plan these
     gather into one human test, run at the end. Leave empty when a machine
     proves everything. -->

## Notes

<!-- sb:hint  Optional helpful hints that assist the developer: constraints, edge
     cases, gotchas. Guidance from answered questions also lives here when it
     shapes how (and is not already a success criterion). Leave empty if none. -->

## References

<!-- sb:hint  Direct paths to docs or files known to be related. One path per
     line. Leave empty if none. -->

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

       **Proof**: 2026-11-12 · <targeted test commands> · pass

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

**Touching:** docs/sprintbias/lib.sh (_sprintbias_human_test_refresh, _sprintbias_was_member_check), docs/sprintbias/ai/task-creation.md

## Completed

**Summary**: A check reworded in its member task replaces the old line in the human test instead of piling up beside it.

### Files changed
docs/sprintbias/lib.sh
docs/sprintbias/ai/task-creation.md
docs/tests/test-human-test.sh
CHANGELOG.md

**Proof**: 2026-11-16 · bash docs/tests/test-human-test.sh · pass

### Decided
- Decided: a stale line is replaced only when git shows it once sat in that member's own task file, because the text alone cannot tell a member's old wording from a person's edit in the test; with no git the refresh adds, as before.
- Decided: a new check pairs with the stale line of its #ID tag that shares the most words, at least half; anything less is a new check and is added.
- Decided: the git and awk pipelines read to the end, because quitting early would SIGPIPE under pipefail.

### Edges found
- Round trips: a Signoff check wrapped across lines in its member task file, then reworded, never matched git history (read one diff line at a time), so the old line stayed and the new one was added beside it; `_sprintbias_was_member_check` now rebuilds both sides of each full-context diff and joins wrapped bullets as `_sprintbias_items` does.

### Rules checked
- Prove each Done when with a test that runs without a person — pass (docs/tests/test-human-test.sh:376)
- Each test sets up what it needs — pass (docs/tests/test-human-test.sh:378, own board and git repo)
- Round trips: every form the docs tell people to write — fail, fixed (docs/sprintbias/lib.sh:5513); failed twice → #606
- Again and after: run twice, hand edits — pass (docs/tests/test-human-test.sh:400, docs/tests/test-human-test.sh:443)
- Neighbors: other code that reads the same data — pass (docs/sprintbias/lib.sh:5615, the deferred-test refresh shares the path; docs/tests/test-human-test.sh:337)
- Each Decided: line holds up — pass (docs/sprintbias/lib.sh:5434)

**Breaker**: 10 cases tried · 1 fixed · 0 filed · $0.91
