# Plan 29: Plan 28 follow-ups, built by a crew

**Finished**: 2026-11-11 · **Members**: 7

## What changed

- #407 — Plan check calls a held original with proof unproven: `sprintbias_member_standing` now returns `held` for a review/ task with its proof line and a `**Held**:` fix not yet landed; review/ without proof stays `unproven` (held or not); once every fix lands it reads `landed`. (docs/tasks/done/407-plan-check-calls-a-held-original-with-proof-unprov.md)
- #408 — Batch sign-off lists an open fix task twice: The `promote plan:N` "Still open" listing now reads the open fixes once, before the member loop, and skips the plain `#N  open` line for any member that is an open fix; the fix prints once as `fix #N for #M  open — <stage>/`. (docs/tasks/done/408-batch-sign-off-lists-an-open-fix-task-twice.md)
- #409 — Plan close runs the full suite twice: A green `promote plan:N` suite run now writes `docs/tmp/promote-plan-N-suite.pass` ("<fingerprint> <time>"). (docs/tasks/done/409-plan-close-runs-the-full-suite-twice.md)
- #410 — The teamwork demo is too long to follow in one sitting: Split the nine-act `teamwork` demo into three self-contained demos along the ideas, each with its own copy of the house helpers (no shared module) and the API / iOS logout race as the shared story. (docs/tasks/done/410-the-teamwork-demo-is-too-long-to-follow-in-one-sit.md)
- #411 — The manual grew 460 words agents must load every run: DOCUMENTATION.md: 3,410 words before (after signoff's #409 edit), 2,930 after (`wc -w`). (docs/tasks/done/411-the-manual-grew-460-words-agents-must-load-every-r.md)
- #413 — Fix #411: The manual grew 460 words agents must load every run: `cleanup` tests now match stale-only cleanup, and `cleanup` aborts cleanly (exit 0, "Aborted.") when stdin is closed instead of failing. (docs/tasks/done/413-fix-411-the-manual-grew-460-words-agents-must-load.md)
- #530 — Human test for plan 29: Plan 28 follow-ups, built by a crew (docs/tasks/done/530-human-test-for-plan-29-plan-28-follow-ups-built-by.md)

## Follow-ups

- #412 — Crew list says a lead holds nothing right under the plan it leads (docs/tasks/backlog/412-crew-list-says-a-lead-holds-nothing-right-under-th.md)
- #414 — promote plan:N blames a failure that predates the plan on its last member (docs/tasks/backlog/414-promote-plan-n-blames-a-failure-that-predates-the.md)
