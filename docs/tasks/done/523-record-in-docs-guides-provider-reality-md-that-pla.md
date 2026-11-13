# Task 523: Record in docs/guides/provider-reality.md that plan check's running/stalled reading (lib.sh sprintbias_crew_live) sees Claude Code sessions only: a Grok Build crew member's doing/ claim reads stalled, and its plan blocked, after SPRINTBIAS_STALL_MIN with no run journal (ties to KU-19a). Found by checker gating #507.

**Feature**: none
**Created**: 2026-11-10
**Docs**: none
**Plan**: none
**From plan**: 38
**Depends on**: 522
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: core
**Tests**: docs/tests/test-no-stale-refs.sh, docs/tests/test-ku19b-grok-stall.sh
**Refined**: 0
**Reworked**: 0

## Problem

A maintainer running a crew on Grok Build cannot tell from `docs/guides/provider-reality.md` that plan check's stalled reading is Claude-only. `sprintbias_crew_live` (lib.sh) finds a member's live session in Claude Code's session registry only, so a Grok Build member's `doing/` claim with no run journal reads `stalled` after `SPRINTBIAS_STALL_MIN` minutes untouched, and its plan reads blocked while the member is still working. The guide's job is to hold this kind of provider edge so no one re-derives it.

## Done when (automated)

- [x] `provider-reality.md` has a KU row (KU-19b) stating that `sprintbias_crew_live` reads `$CLAUDE_CONFIG_DIR`/`~/.claude/sessions` only, that a Grok Build crew claim with no live `work` run reads `stalled` after `SPRINTBIAS_STALL_MIN` and its plan blocked, the workaround, and that it ties to KU-19a: `grep -n 'KU-19b' docs/guides/provider-reality.md | grep -q sprintbias_crew_live`
- [x] The finding is logged under Surfaced unknowns with a disposition: `grep -n 'sprintbias_crew_live' docs/guides/provider-reality.md | grep -q documented`
- [x] Doc reference checks stay green: `bash docs/tests/test-no-stale-refs.sh` and `./sprint.sh validate --commands`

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

docs/guides/provider-reality.md
docs/sprintbias/lib.sh
docs/plans/38-plan-check-and-status-one-story-fast-robust.md

## Grounding

**Touching:** docs/guides/provider-reality.md
**Standards:** docs/guides/provider-reality.md (## Maintain this file: stamp a KU row, append under Surfaced unknowns)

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

## Completed

**Summary**: provider-reality.md now records (KU-19b and a Surfaced unknowns entry) that plan check's stalled reading sees Claude Code sessions only, so a Grok Build crew claim can read stalled and its plan blocked while the member works.

Tests run: the two Done-when greps, `bash docs/tests/test-no-stale-refs.sh` (22 passed), `./sprint.sh validate --commands` (30 commands, all surfaced).

### Files changed
docs/guides/provider-reality.md
docs/tests/test-ku19b-grok-stall.sh

### Decided
- Decided: filed as a new KU row KU-19b beside KU-19a rather than a KK row, because the fix waits on the same unproven Grok session record, and the stalled behavior itself is stated in the row with its code path
- Decided: the row names the Grok workaround (save the task file within the hour, or raise SPRINTBIAS_STALL_MIN, and read stalled against the ## Crew board), because the guide exists so maintainers act on the edge without re-deriving it; no code change, because a Grok session match is KU-19a's open question

**Proof**: 2026-11-10 · grep KU-19b/sprintbias_crew_live in docs/guides/provider-reality.md, bash docs/tests/test-no-stale-refs.sh, bash docs/tests/test-ku19b-grok-stall.sh, ./sprint.sh validate --commands · pass

### Edges found
- none: every KU-19b claim and both workarounds held under test (Grok session record ignored, ~/.claude fallback, SPRINTBIAS_STALL_MIN raised directly and through ./sprint.sh plan check and status, malformed value falls back to 60, a fresh task-file save clears stalled, a same-name live Claude session holds the claim)

**Breaker**: 9 cases tried · 0 fixed · 0 filed · $0.66
