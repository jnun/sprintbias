# Task 573: Write the check for rule: Edge cases: neighbors that read or write the same data

**Feature**: none
**Created**: 2026-11-12
**Docs**: none
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: none
**Refined**: 0
**Reworked**: 0

## Problem

<!-- sb:hint  Clear, simple language. Concisely define the problem at a high
     level — who is stuck, what is wrong, why it matters. 2–5 short sentences.
     User-story height — not a build plan. -->

The test.md rule "Neighbors: other code that reads or writes the same data still
works" has failed twice with no Check: line (#543, then #553: ai/conversation.md
still asked chat for Decided-only lines, and sprintbias_consequence_list printed a
Rework call twice once it was copied into ## Completed). Build a fast check
command a breaker or worker can run, and propose its Check: line under
### Doc follow-ups; a person changes the policy doc.

Again in #585: `sprintbias_flaky_bug` looked up the open `Flaky test: <cmd> (` bug and then filed one with no lock, so two crew members flaking on the same command at once each filed a bug (2 bugs every run). Two writers of the same bug inbox; fixed with a lock around the look-up and the filing.

Again in #584: `promote`'s send-back (and a polish reopen) leaves the earlier pass's **Proof**: line in the task file, and work's new runner proof skipped any task that already had one, so a task whose Tests had just failed landed in review/ as proven and released its dependents. Two writers of the Proof line (proof.sh, the send-back) and one reader that trusted it; fixed by dropping the earlier pass's line when work starts the task from next/ (`_clear_stale_proof` in work.sh).

Again in #593: work's follow-on finder (`_follow_ons` in work.sh) took any next/ or backlog/ task whose **Parent** named the finished task as a follow-on the worker had just filed. **Parent** also links chat and split children, so a READY child filed earlier was moved from backlog/ to next/, added to the plan's members and run. Two writers of **Parent** (chat/split children, the split rule) and a reader that assumed only one; fixed by leaving out every next/ and backlog/ task present when the run starts.

## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [ ]
- [ ]
- [ ]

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
