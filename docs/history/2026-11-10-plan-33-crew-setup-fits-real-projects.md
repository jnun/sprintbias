# Plan 33: Crew setup fits real projects

**Finished**: 2026-11-10 · **Members**: 4

## Goal

Let crew setup build a crew for a real multi-lane project: a member file for
every lane, a small active set per plan, the project's invariants named through
the project map, and passes (stress, security) as lanes. Task 445 first, since
444 points crew members at the map's Invariants line.

## What changed

- #444 — crew setup builds the full member list and names invariants: crew setup writes a member for every lane (passes included), names the active set per plan and points members at the project's invariants; the lead writes Active:, adds a member for an unowned lane and feeds landings to pass members. (docs/tasks/done/444-crew-setup-builds-the-full-member-list-and-names-i.md)
- #445 — Project map points at the project's invariants: The project map format gains an optional Invariants pointer under Sources of truth, and profile looks for the document that holds the rules every change keeps. (docs/tasks/done/445-project-map-points-at-the-project-s-invariants.md)
- #446 — crew setup prints usage when given extra arguments: crew setup now prints usage and exits 1 when given extra arguments instead of silently starting an AI session. (docs/tasks/done/446-crew-setup-prints-usage-when-given-extra-arguments.md)
- #448 — Human test for plan 33: Crew setup fits real projects (docs/tasks/done/448-human-test-for-plan-33-crew-setup-fits-real-projec.md)
