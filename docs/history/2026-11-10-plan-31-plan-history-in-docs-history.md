# Plan 31: Plan history in docs/history

**Finished**: 2026-11-10 · **Members**: 4

## Goal

Finished plans become a lasting, readable record. `plan done` writes one
history record per plan into `docs/history/` (goal, decisions, one line per
task, follow-ups) instead of only deleting the plan; `history record` writes
down finished work outside any plan; `./sprint.sh history` lists the records
and turns them into release notes; and the manual and AI guidance send readers
to `docs/history/` first. Ordered so the record format lands first.

## Decided

- Decided: each member's line in a record comes from a new `**Summary**:` line the work agent writes under `## Completed` (#421), because recent `## Completed` sections open with `### Assumptions` and carry no prose to quote.
- Decided: records carry the plan's `## Decided` section, because the calls a plan made are the history git cannot reconstruct.
- Decided: drop the changelog setting (old #422); `plan done` prints a paste-ready line instead (#421), because a user's changelog is theirs.
- Decided: records hold no file lists or proof lines, and #421 points the manual and AI guidance at `docs/history/`, because the records exist to be read.
- Decided: `history --since <ref>` compares trees, not dates (#423), because two releases can land on one day.
- Decided: add #439, `history record`, for `done/` tasks with no plan or whose plan file is gone, because they are over half of `done/`; members of open plans wait for `plan done`, so no task is recorded twice.
- Order: 421, then 423, then 439.

## What changed

- #421 — plan done writes a history record to docs/history instead of deleting the plan: `plan done` now writes a readable history record of each finished plan to `docs/history/` before removing the plan file, and prints a changelog line to paste. (docs/tasks/done/421-plan-done-writes-a-history-record-to-docs-history.md)
- #423 — Generate release notes from docs/history records: New `./sprint.sh history` lists finished plans from `docs/history/` newest first, and `history --since <date or git ref>` prints Markdown release notes for the plans finished since then. (docs/tasks/done/423-generate-release-notes-from-docs-history-records.md)
- #439 — history record writes finished tasks into docs/history: `./sprint.sh history record` writes every finished task no record covers (planless, or in a retired plan) into a dated `docs/history/YYYY-MM-DD-tasks.md`, and `history` / `history --since` read those records beside the plan records. (docs/tasks/done/439-history-record-writes-finished-tasks-into-docs-hi.md)
- #441 — Human test for plan 31: Plan history in docs/history (docs/tasks/done/441-human-test-for-plan-31-plan-history-in-docs-histor.md)
