# Plan 52: A plan runs start to finish with no person in the loop and lands clean

**Created**: 2026-12-02
**Crew**: none

## Goal

A person starts a plan and walks away. The plan runs start to finish with no person in the loop. Every AI pass finishes what it starts. Landing checks each task against its declared files. The person comes back to finished work and one human test. One honest line per run shows whether rework is falling.

## Why

Most rework here has four causes. The shell misreads AI-written text; plan 46 fixes that. Tasks miss edge cases. Passes stop at their turn limit. Workers change files they did not declare. This plan fixes the last two and sharpens the brief. It also clears the person out of the run: their checks wait in one task at the end. It leaves one way to run a plan: `work`. Crew keeps only members with powers `work` lacks. It adds nothing new for an agent to learn.

## Member tasks

- #760 — The uses hold rests on shell checks, not the AI alone
- #738 — The run's Cost line is honest and counts rework
- #775 — Tasks state the problem and point at guides, never at line numbers
- #772 — Ship plan:N runs polish itself when the code moved
- #737 — AI passes finish their job instead of stopping at the turn limit
- #756 — Plan start moves every person check into the plan's one human test and names the person's steps up front
- #785 — The file hold runs both ways between work and crew members
- #774 — A landed task's changed files are checked against the files it declared
- #786 — A crew lead routes power tasks and hands the rest of its plan to work
- #787 — Crew sheds what repeats work and the lead handover
- #788 — Human test for plan 52

## Order

The plan starts once plan 53's #778 lands. #778 rewrites the tests that #737, #756, #774 and #785 change.

1. Start at once: #760, #738, #775, #772. They share no prerequisite.
2. Then: #737 after #738 (the Cost line counts its resumes); #756 after #778; #785 after #760 and #778.
3. Then: #774 after #760 and #785 (its landing check reads the same hold); #786 after #785 and #772.
4. Last: #787 after #786. It cuts what #786 leaves unused.

The critical path is #760 → #785 → #786 → #787. Tasks that share a file and no prerequisite run in turn under `work`'s file hold.

## Signoff (human)

<!--
AI: Plan guidance is in DOCUMENTATION.md → The pipeline and ./sprint.sh help plan.
A plan lists task IDs; members stay in their own lifecycle folders, and the
plan's state reads from theirs. Keep it plain text — no emoji, color, or ASCII art.
See docs/sprintbias/guides/doc-style.md
-->

## Polish

Polished 2026-12-10, one fixing run per area.

- docs: 2 fixed · 0 filed
- docs: 2 fixed · 0 filed
- suite: green

## Completed

### Decided
- Decided: fixed help/ship.md is 1116 words (cap 1100), so help/*.md + _registry is 11002 (cap 11000), from an uncommitted help/ship.md edit outside plan 52 (1094 words at HEAD), because the new step-2 prerequisite-hold wording pushed it over the cap; bash docs/tests/test-policy.sh passes 272/0
