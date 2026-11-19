# Plan 42: heavymetal field fixes: plan members, Tests entries, deferred human tests

**Finished**: 2026-11-17 · **Members**: 5

## Goal

A project running SprintBias for months hit four rough edges: plan notes counted
as members, prose Tests fields buried real warnings, a plan's human test could
not wait for a live product, and reworded checks piled up in long-lived tests.
Each fix lands upstream so that project can upgrade and drop its local patches.

## What changed

- #557 — Plan members are read only from the plan's Member tasks section: A plan lists its members only under ## Member tasks, so notes and crew lines that start with "- #N" no longer count as members. (docs/tasks/done/557-plan-members-are-read-only-from-the-plan-s-member.md)
- #558 — Tests field takes whole entries, a bash prefix, and project test roots: A Tests field is read as whole entries with arguments, prose waits for your sign-off instead of failing, and config TEST_ROOTS admits test scripts outside docs/tests/. (docs/tasks/done/558-tests-field-takes-whole-entries-a-bash-prefix-and.md)
- #559 — A plan's human test can be deferred, refreshed in place, and closed on its own: A plan can close now and keep its human test for later with promote plan:N --test-later; the test is refreshed in place and closes on its own with promote --accept. (docs/tasks/done/559-a-plan-s-human-test-can-be-deferred-refreshed-in-p.md)
- #560 — Human-test refresh replaces a reworded check instead of adding a duplicate: A check reworded in its member task replaces the old line in the human test instead of piling up beside it. (docs/tasks/done/560-human-test-refresh-replaces-a-reworded-check-inste.md)
- #561 — Person tasks keep go-live steps out of the plan's human test: The task-writing guide now says go-live steps belong in the person-only task and the check that it works in the agent task that built it. (docs/tasks/done/561-person-tasks-keep-go-live-steps-out-of-the-plan-s.md)
