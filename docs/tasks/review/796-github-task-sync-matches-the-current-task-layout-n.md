# Task 796: GitHub task sync matches the current task layout (no blocked, Done when)

**Feature**: none
**Created**: 2026-12-07
**Plan**: 55
**From plan**: none
**Depends on**: 795
**Dependents**: 797
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-github-sync.sh
**Refined**: 0
**Reworked**: 0

## Problem

The GitHub task sync still models the old task layout. `.github/workflows/sync-tasks-reusable.yml` hardcodes a `blocked` status in its label set, path regex, status cases, reconciliation loops and Projects step, though `setup.sh` retires the `blocked/` folder (`retire_blocked_folder`). It also builds each issue body from `## Success criteria`, a heading the task template no longer has, so every synced issue reads "No criteria" and partners see no definition of done. Its Problem extraction (`awk '/^## Problem$/,/^## /'`) closes the range on the heading line itself, so the issue body's Problem is always empty too.

## Done when (automated)

- [x] The status set the task sync uses is backlog, next, doing, review, done (plus `unknown`), with no `blocked`: `bash docs/tests/test-github-sync.sh`
- [x] The issue body carries the task's `## Done when (automated)` items: `bash docs/tests/test-github-sync.sh`
- [x] The issue body carries the task's `## Problem` text: `bash docs/tests/test-github-sync.sh`
- [x] The extraction runs against a task file built from `docs/tasks/.TEMPLATE-task.md` and returns its checklist with the `sb:hint` comments left out, and a task with no such section reads "No criteria": `bash docs/tests/test-github-sync.sh`

## Signoff (human)

## Notes

- Decided: the folder list lives once, as a job-level env value the steps read, because the label set, path regex, case blocks and loops each repeat it today and a later folder change should edit one line.
- Decided: the criteria extraction is one shell function the create and reconcile steps share, because both copies of the awk line drift otherwise; the test runs that function from the YAML (python3 extracts it).
- Decided: existing `blocked` labels on GitHub stay as they are, because the sync never needs to delete a label a person may use by hand.
- Decided: the shared extraction reads a section from its heading to the next `## ` heading and drops HTML comment blocks, because the range awk ends on its own start line and the template's Done when holds an `sb:hint` comment.
- Decided: Problem joins the fix in the same shared function, because it is the same broken range in the same lines and the issue body is this task's scope.
- The two GitHub guides already describe the Done when issue body and drop the legacy `blocked` folder (uncommitted edits in the working tree); keep them in step if the wording changes.

## References

.github/workflows/sync-tasks-reusable.yml
docs/tasks/.TEMPLATE-task.md
docs/guides/github-projects-setup.md
setup.sh

## Grounding

**Touching:** .github/workflows/sync-tasks-reusable.yml, docs/tests/test-github-sync.sh, CHANGELOG.md
**Uses:** docs/tasks/.TEMPLATE-task.md, docs/guides/github-projects-setup.md, setup.sh
**Sources:** `CONTRIBUTING.md` (repo map: `src/.github/` ships; the reusable workflow runs from this repo's `.github/workflows/` via `jnun/sprintbias/...@main`), `docs/tasks/.TEMPLATE-task.md` (task layout the sync reads), `docs/guides/running-tests.md` (unit-script contract)
**Standards:** `CONTRIBUTING.md` → ## Making a change (log the user-facing fix in `CHANGELOG.md`); `docs/guides/running-tests.md` → unit-script contract for `docs/tests/test-github-sync.sh`
**Terms:**
- None.
**Conflicts:**
- `docs/guides/github-projects-setup.md` says each issue carries Problem and Done when, while the workflow reads `## Success criteria` and an empty Problem range → the workflow follows the guide.
- `setup.sh` `retire_blocked_folder` retires `blocked/`, while the workflow still labels and maps `blocked` → the workflow follows `setup.sh`.

## Questions

**Status: READY**

### Already complete
- `docs/guides/github-projects-setup.md` already says the issue body carries Problem and the Done when checklist ("No criteria" when absent) and lists status labels as one per lifecycle folder plus `unknown`; no `blocked` mention remains in either GitHub guide (working-tree edits).
- `setup.sh` `retire_blocked_folder` retires `blocked/`.
- `sync-status-to-label-reusable.yml` and both caller workflows carry no `blocked`.

### Remaining work
- `.github/workflows/sync-tasks-reusable.yml`: drop `blocked` from the label set, the path regex, both status `case` blocks, the reconcile loops (`for l in …`, `STATUS_LABELS`, `for folder in …`), the expected-label case and the Projects step; hold the folder list once as a job-level env value.
- Replace both `CRITERIA` awk lines (`## Success criteria`) and both `PROBLEM` awk lines with one shared shell function that reads a named section to the next `## ` heading, drops HTML comments, and feeds `## Done when (automated)` into the body (body heading reads "Done when").
- Add cases to `docs/tests/test-github-sync.sh` (created by #795): no `blocked` in the status set; the extracted function returns Problem and the checklist from a template-built task; a task without the section yields "No criteria".
- One `### Fixed` bullet in `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The reusable GitHub task sync reads its folder list from one `STATUS_FOLDERS` value with no `blocked`, and builds every issue body from one shared helper that carries the task's Problem text and Done when checklist.

Tests run: `bash docs/tests/test-github-sync.sh` (27 passed), `./sprint.sh validate`, `bash docs/tests/test-commands.sh`; the workflow YAML loads with Ruby's YAML parser and every edited step's run block passes `bash -n`.

### Decided
- Decided: fixed "Setup labels" checked labels with echo | grep -q under pipefail (actionlint SC2337); now grep -qx <<<"$EXISTING", because a SIGPIPE there re-creates an existing label and stops the step
- Decided: fixed a "## " line inside a code fence ended the Problem and left the fence open, and the 20-line cap could cut a fence; task_section now reads fences as text and closes a cut fence, because an open fence drew the rest of the issue, Done when included, as code
- Decided: fixed tasks written under the earlier template (## Success criteria) synced as "No criteria"; the body now falls back to Success criteria, because existing projects still hold those tasks
- Decided: fixed the issue body read empty for a CRLF task file and for a heading with a trailing space; task_section now drops \r and trailing heading spaces, because a file saved with Windows line endings or a hand-edited heading blanked Problem and Done when
- Decided: `STATUS_FOLDERS: backlog next doing review done` is a job-level env value. The label set, path regex, reconcile loops and Projects step all read it, and the status label comes from the folder the regex matched (`BASH_REMATCH`), so the per-folder `case` blocks are gone.
- Decided: a "Write helpers" step writes `$RUNNER_TEMP/sprintbias-sync.sh` with `task_section` and `issue_body`. The Sync and Reconcile steps source it, and the test runs that step itself, so the code under test is the code that ships.
- Decided: `task_section` is one awk pass with no pipe. It reads from the exact heading to the next `## ` heading, drops HTML comments (whole-line, inline, and multi-line), skips blank lines and keeps at most 20 lines. Without the pipe, `head` cannot end the command early and trip `pipefail`.
- Decided: the body reads `## Done when (automated)`, the template's current heading, and falls back to `## Success criteria`, because tasks written under the earlier template still sit in users' backlogs. A task with neither reads "No criteria", as the guide says.
- Decided: `task_section` drops a trailing `\r` and trailing spaces on the heading, treats a `## ` line inside a code fence as text, and closes a fence the 20-line cap cuts, because a CRLF file or a fenced example otherwise blanked the body or drew the rest of the issue, Done when included, as code.
- Decided: "Setup labels" checks each label with `grep -qx … <<<"$EXISTING"`, because `echo | grep -q` under `pipefail` can fail on SIGPIPE and then re-create a label that exists, which stops the step (actionlint SC2337).
- Consequence: the issue body's Status row shows the folder name (`backlog`, `next`, `doing`, `review`, `done`), was "Backlog"/"Next"/"Doing"/"In Review"/"Done", because it then matches the label and the Project column (which already use the folder name verbatim) and keeps the folder list in one place.
- Decided: labels for new folders get a grey color and a "Task in <folder>/" description. Existing `blocked` labels on GitHub stay as they are.

### Edges found
- Pipe/pipefail: the old `awk | sed | head -20` could fail under `set -o pipefail` on a long section. The single awk avoids it.
- Range awk: `/^## Problem$/,/^## /` closes on its own start line, so the extracted text was always empty. A test covers this through the Problem check.

### Tests guard
- Section 5 of `docs/tests/test-github-sync.sh` checks that the status set is exactly the lifecycle folders, that `blocked` appears nowhere, that the folder list appears once, and that each edited step parses.
- Section 6 checks that `issue_body` run on a template-built task returns its Problem and checklist without `sb:hint`, and that a task without Done when reads "No criteria" with its Problem stopping at the next heading.

### Assumptions
- GitHub's runner bash and awk (gawk/mawk) handle the helper like macOS bash and BSD awk did here. The awk is POSIX-only.

### Notes for others
- `.github/ISSUE_TEMPLATE/task.md` (and its `src/` copy) still lists a `blocked` pipeline step, in another session's uncommitted edit. Drop that line when that work lands.

### Files changed
- .github/workflows/sync-tasks-reusable.yml
- docs/tests/test-github-sync.sh
- CHANGELOG.md

**Proof**: 2026-12-07 · bash docs/tests/test-github-sync.sh · pass

**Breaker**: 14 cases tried · polish

**Polished**: 2026-12-07 · 11 fixed · 0 filed
