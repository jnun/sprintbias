# Task 552: Our project map and pass-member files point at the policy docs: docs/project.md moves its **Invariants:** line to ## Policy (Build: CLAUDE.md (## Human-owned actions), Test, Audit) and drops its 7 dead paths so profile check is quiet, and docs/crew/checker.md Reads first names the map's Audit doc (docs/sprintbias/guides/audit.md), closing #540's Doc follow-up

**Feature**: none
**Created**: 2026-11-12
**Docs**: none
**Plan**: 41
**From plan**: 41
**Depends on**: 542
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: profile
**Tests**: none
**Refined**: 0
**Reworked**: 0

## Problem

<!-- sb:hint  Clear, simple language. Concisely define the problem at a high
     level — who is stuck, what is wrong, why it matters. 2–5 short sentences.
     User-story height — not a build plan. -->

Our own project map names 7 paths that do not exist (short folder names like
ai/ and cli/ written in backticks), so profile check is never quiet and a real
dead pointer hides in the noise. The checker's member file does not name the
audit doc it audits by, so #540's Doc follow-up is still open.


## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [x] `./sprint.sh profile check` lists no dead paths and no Invariants nudge for docs/project.md
- [x] docs/crew/checker.md ## Reads first names docs/sprintbias/guides/audit.md, and no crew pointer leads nowhere (`./sprint.sh profile check`)
- [x] The map and profile tests still pass (`bash docs/tests/test-profile.sh`)

## Signoff (human)

<!-- sb:hint  What only a person can judge: user stories to try, screens to
     look at, real hardware to try. Never holds the work: in a plan these
     gather into one human test, run at the end. Leave empty when a machine
     proves everything. -->

- [ ]

## Notes

<!-- sb:hint  Optional helpful hints that assist the developer: constraints, edge
     cases, gotchas. Guidance from answered questions also lives here when it
     shapes how (and is not already a success criterion). Leave empty if none. -->

## References

<!-- sb:hint  Direct paths to docs or files known to be related. One path per
     line. Leave empty if none. -->

docs/project.md
docs/crew/checker.md
docs/sprintbias/lib.sh (profile check, listed paths)

## Grounding

**Touching:** docs/project.md, docs/crew/checker.md
**Standards:** docs/sprintbias/guides/doc-style.md; the map format in docs/sprintbias/lib.sh (backticked tokens are paths)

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

## Completed

**Summary**: Our project map no longer names 7 dead paths (short folder names now sit outside backticks) and the checker's member file reads the framework audit guide first.

Tests run: ./sprint.sh profile check (no dead paths, no Invariants nudge, no dead crew pointers; it still exits 1 on the staleness line only, see Decided); bash docs/tests/test-profile.sh (118 passed, 0 failed).

### Files changed
docs/project.md
docs/crew/checker.md
docs/sprintbias/lib.sh
docs/tests/test-edge-cases.sh

### Decided
- Decided: the short subfolder names in the map's Language and Structure lines lose their backticks rather than grow full paths, because backticked tokens are read as paths and the full parent paths are already backticked beside them.
- Decided: our map gets no **Audit:** line, because this repo has no audit doc of its own and pointing it at docs/sprintbias/guides/audit.md would make every audit prompt name the same guide twice; the checker reads that framework guide directly.
- Decided: the remaining "map may be out of date" line is left to the next commit, because it compares the **Checked:** commit to uncommitted work in the shared checkout and a commit is the person's; the map's contents were checked against the changed sources and still hold.

### Edges found
- neighbors: a case wrapped onto indented lines under ### Edges found kept only its first line in ## Known edges (two #541 cases cut mid-sentence); lifting now joins it (`test-edge-cases.sh`).
- neighbors: our map's ## Known edges had grown to 30 lines, so profile check still nudged for a prune; merged by class to 13, each naming the test that covers it, the #541 lines restored whole.

### Rules checked
- Prove each Done when case with a test — pass (docs/tests/test-profile.sh:503, docs/tests/test-edge-cases.sh:299)
- Each test sets up what it needs — pass (docs/tests/test-edge-cases.sh:270)
- Fix each known bug in any code the change reaches — fail, fixed (docs/sprintbias/lib.sh:3028)
- Again and after — pass (docs/tests/test-edge-cases.sh:299, a second lift adds nothing)
- Neighbors: code that reads or writes the same data — fail, fixed (docs/sprintbias/lib.sh:3028, docs/project.md:39)
- Done when met by the landed change — pass (docs/project.md:28, docs/crew/checker.md:21)
- Each Decided: line holds up — pass (docs/project.md:28; sprintbias_policy audit names the framework guide once)

**Breaker**: 13 cases tried · 2 fixed · 0 filed · $1.04

**Proof**: 2026-11-12 · bash docs/tests/test-profile.sh; bash docs/tests/test-edge-cases.sh · pass
