# Task 486: Organize and streamline SprintBias's language and define it in one LEXICON.md

**Feature**: none
**Created**: 2026-10-25
**Docs**: none
**Plan**: none
**From plan**: none
**Depends on**: 485
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: none
**Refined**: 0
**Reworked**: 0

## Problem

SprintBias's words are defined in many places (the manual's "Words used here",
guides/crew.md, help pages, command-matrix.md) and some drift: lane, sprint,
the sprint walk, landed, orcha/orchestrator, pass member, waves, frontier.
Agents and people need one short, authoritative list so every doc, prompt and
command output uses each word one way.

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

- Suggestion: put it at docs/sprintbias/LEXICON.md so it ships, and have the
  manual's "Words used here" point to it instead of repeating it (Suggestion:
  keep the manual's list to the ~6 words a new agent needs first).
- Start from task 485's "Other cold-read findings" list and the manual's
  "Words used here"; grep docs/sprintbias, DOCUMENTATION.md and the scripts'
  output strings for each term, pick one meaning, rename the outliers.
- Follow CLAUDE.md principle 3 (common language) and the project map's
  glossary rule (terms word for word).
- Terms LEXICON.md must define (handed over from #495's doc follow-ups):
  - RELEVANT/OUTDATED (person-facing judgment) next to the STATUS value STALE
    (routing), and WORKABLE/NEEDS UPDATE, so the two vocabularies stay
    distinct. (from #492)
  - "plan", "member" and "orcha". (from #493)
  - "warm-route": file a finding straight into `next/` instead of `backlog/`.
    (from #380)
  - The `## Outcome` results `failed`, `incomplete`, `budget`, `blocked`.
    (from #382)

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

       **Proof**: 2026-10-25 · <targeted test commands> · pass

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
