# Task 528: DOCUMENTATION.md Installing says python3 is a suggestion and every command warns and goes on without it, but status --edges (edges.sh:35) and learn <demo> (learn.sh:71) exit without python3: name python3 as needed for status --edges and the learn demos, the way gh is named for sync --all

**Feature**: none
**Created**: 2026-11-10
**Docs**: none
**Plan**: none
**From plan**: 38
**Depends on**: 520
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: demos
**Tests**: docs/tests/test-no-stale-refs.sh, docs/tests/test-python3-needs.sh
**Refined**: 0
**Reworked**: 0

## Problem

<!-- sb:hint  Clear, simple language. Concisely define the problem at a high
     level — who is stuck, what is wrong, why it matters. 2–5 short sentences.
     User-story height — not a build plan. -->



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

## Grounding

**Touching:** DOCUMENTATION.md, CHANGELOG.md
**Standards:** docs/sprintbias/guides/doc-style.md

## Completed

**Summary**: The manual's Installing section now names python3 as needed for `agents`, the demos (`learn <demo>`, `<cmd> --demo`) and `status --edges` (each exits without it), and calls only tmux a suggestion.

Tests run: `./sprint.sh validate --commands --docs`, `bash docs/tests/test-no-stale-refs.sh`, `bash docs/tests/test-learning-demos.sh`, `bash docs/tests/test-help-resolve.sh`, `bash docs/tests/test-setup-detection.sh`, `bash docs/tests/test-crew.sh`, `bash docs/tests/test-fast.sh`, `bash docs/tests/test-finish-rule.sh`, `bash docs/tests/test-human-test.sh`, `bash docs/tests/test-person-only.sh`, `bash docs/tests/test-proof-loop.sh` (all pass). `wc -w DOCUMENTATION.md` = 3889; "never a state" kept.

### Edges found
- same class: `agents` (agents.sh:26) also exits without python3; named alongside the other two. Bare `learn` (the demo list) runs without python3, so the manual says "the `learn` demos". Other python3 uses (chat-folder, crew handoff, plan-why, polish) fall back softly.
- same class (breaker): `<cmd> --demo` (e.g. `status --demo`, `newtask --demo`) routes to learn.sh:71 and exits without python3 too, but the manual said only "the `learn` demos"; it now says "the demos (`learn <demo>`, `<cmd> --demo`)". GETSTARTED's python3 line gained `status --edges`, and the CHANGELOG bullet follows the new wording.
- neighbors (breaker, checked, no defect): gate/chat/polish python3 calls in lib.sh (accept_suggestions, set_review_status, currency_block, stream filter, run cost) are all `|| true` or guarded, so no other command exits without python3.

### Decided
- Decided: corrected the existing Unreleased ### Changed bullet instead of adding a ### Fixed bullet, because the "python3 is a suggestion" wording never shipped (src/DOCUMENTATION.md has no python3 line), so there is no released behavior to fix.
- Decided: named `agents` too, because it exits without python3 exactly like the two the task names.

### Files changed
DOCUMENTATION.md
CHANGELOG.md
GETSTARTED.md
docs/tests/test-python3-needs.sh

**Proof**: 2026-11-10 · ./sprint.sh validate --commands --docs; bash docs/tests/test-no-stale-refs.sh; bash docs/tests/test-python3-needs.sh; bash docs/tests/test-learning-demos.sh; bash docs/tests/test-help-resolve.sh; bash docs/tests/test-setup-detection.sh · pass

**Breaker**: 19 cases tried · 1 fixed · 0 filed · $0.68
