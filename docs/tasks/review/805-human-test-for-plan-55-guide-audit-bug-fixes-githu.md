# Task 805: Human test for plan 55: Guide-audit bug fixes: GitHub sync, provider runs, command ids

**Owner**: human
**Created**: 2026-12-07
**Plan**: 55
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 55 on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when `./sprint.sh plan check 55` reads
review (earlier is fine; what you find feeds the agents sooner).

When you finish this test, close the plan: `./sprint.sh ship plan:55`.

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Work top to bottom and check each line that works; for
each one that does not, add one `- fail:` line under Results below.

**1. GitHub task sync reads the retired state file and a mistyped trigger path.**

- [ ] #795: A push to a test repository with GitHub sync on runs "SprintBias Sync" past "Validate structure" with no `not found` error
- [ ] #795: A live `workflow_dispatch` run of Sync Tasks to Issues in a project with sync on passes "Validate structure" and opens issues.
- [ ] #795 assumed: A live GitHub run behaves like the extracted "Validate structure" shell; the person checks it under Signoff.

**2. GitHub task sync matches the current task layout (no blocked, Done when).**

- [ ] #796: A synced issue on a test repository shows the task's Problem and Done when checklist, and no `blocked` label is created
- [ ] #796 assumed: GitHub's runner bash and awk (gawk/mawk) handle the helper like macOS bash and BSD awk did here. The awk is POSIX-only.

**3. Moving a task file updates the GitHub Project board.**

- [ ] #797: On a real repo with a Project board, move a task file from next/ to doing/, push, and see its card move to doing.
- [ ] #797: confirm on a real organization-owned Project that the label workflow and the task sync both set Status — the fake gh models GitHub's partial-error output (data plus NOT_FOUND, exit 1); only a live org board and PAT prove it
- [ ] #797 assumed: A live GitHub run (a real Project, user and organization owners, a real fine-grained PAT) is untested here; the fake `gh` models GitHub's GraphQL `NOT_FOUND` partial-error shape and the `--jq` output. A person confirms on a real board in the plan's human test.

**4. Token type.**

- [ ] The fine-grained PAT the guides describe (Account: Projects read/write) moves a card on a user-owned Project board; if it cannot, note which token type does under Results.

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh ship plan:55 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
