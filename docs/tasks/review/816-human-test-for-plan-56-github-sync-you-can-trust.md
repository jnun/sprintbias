# Task 816: Human test for plan 56: GitHub sync you can trust

**Owner**: human
**Created**: 2026-12-07
**Plan**: 56
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 56 on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when `./sprint.sh plan check 56` reads
review (earlier is fine; what you find feeds the agents sooner).

When you finish this test, close the plan: `./sprint.sh ship plan:56`.

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Work top to bottom and check each line that works; for
each one that does not, add one `- fail:` line under Results below.

**1. GitHub label sync updates the board for every status label.**

- [ ] #812: On a real board, applying a label for a folder the board has no column for adds that column, and every existing card stays in its column.
- [ ] #812: On a real repo with a board, apply a `qa`-style label for a folder the board has no option for: the option appears in gray, existing cards stay in their columns, and the issue moves to it.
- [ ] #812: on a real repo, add `bug` within seconds of `doing` and confirm the board still moves — whether GitHub lets a job skipped by its if: still cancel the per-issue concurrency group shows only on GitHub; the fake gh cannot model it
- [ ] #812 assumed: GitHub's live `updateProjectV2Field` accepts `singleSelectOptions` entries with `id`, `name`, `color`, `description` and keeps cards on options sent with their id (per the task's schema check); the fake `gh` proves the request shape, not GitHub's behavior.
- [ ] #812 assumed: Job outputs of a failed `sync-status` job reach the summary job; when they do not, the summary falls back to "failed (see the sync-status job log)".

**New since the last pass.**

- [ ] #807 assumed: `gh api --paginate` prints each page's JSON array one after another, and jq reads them as a stream (documented gh behavior; the fake gh does the same).
- [ ] #807 assumed: `gh label create` answers an existing label with an "already exists" message.
- [ ] #815: A push to a repo with the sync installed shows the "Sync issues with task files" step on GitHub, a re-run makes no issue edits, and the Summary shows one table with a Left for the next run row.
- [ ] #815 assumed: `gh issue close --reason "not planned"` is the gh spelling of the not-planned reason (the old step passed `not_planned` under `|| true`, so a wrong spelling never showed).

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh ship plan:56 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
