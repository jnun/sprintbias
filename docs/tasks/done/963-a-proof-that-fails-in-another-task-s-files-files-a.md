# Task 963: A proof that fails in another task's files files a fix on that task and waits on it, with no repair round

**Feature**: none
**Created**: 2026-12-14
**Plan**: 76
**From plan**: none
**Depends on**: 959, 966
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-landing.sh
**Refined**: 0
**Reworked**: 0

## Problem

A task's proof can fail on code another task changed. In a client's plan run, #222's proof failed in `TwoFactorModel.swift` and `TwoFactorAPI.swift`, files #171 had changed and landed; `_proof_step` in `work.sh` still sent it to a repair session on #222, whose worker diagnosed #171 in prose and rightly left #171's files alone, and #222 was marked failed. A repair round on the wrong task cannot win, and the right task never hears of the failure. The fix pass already blames by files: `_sprintbias_fix_owner` in `signoff-lib.sh` matches the failure's file names against each member's ### Files changed, and `sprintbias_fix_pass` files the fix there. The per-task proof never asks it.

## Done when (automated)

Delivers plan 76's Goal: a proof that fails in another task's files files a fix on that task and waits on it.

- [x] Before the repair round, when the proof's failure lines name files that another member of the task's plan, in review/ or done/, changed (its ### Files changed) and the failing task did not, the harness files a fix on that member through `sprintbias_fix_pass --among <that member>` with the failing command and lines, and runs no repair round. A fixture where #A's proof fails on a file only #B (landed) changed proves it: one fix task on #B, no repair session on #A. `bash docs/tests/test-work-landing.sh`
- [x] The owner is picked by files alone: a landed member whose **Tests** runs the same command but whose files the failure does not name is not blamed. `bash docs/tests/test-work-landing.sh`
- [x] The failing task keeps its work in doing/, held with the `_UNPROVEN_WHY` reason, and waits on the fix: its result line reads `held: fix #N on #B`, and the fix id joins its **Depends on** (the fix's **Dependents** names it). A re-run of `work` before the fix lands runs no proof and no session for it and names the wait; once the fix lands, `work` proves it first (#966) and lands it on a pass. `bash docs/tests/test-work-landing.sh`
- [x] A failure that names the failing task's own files, no other member's files, or a task outside any plan gets its one repair round as today; a missing-setup failure is #959's hold. When the fix pass cannot file (it returns non-zero), the task gets its repair round and one plain line says the fix could not be filed. `bash docs/tests/test-work-landing.sh`

## Signoff (human)

None — the scripts prove it.

## Notes

- Decided: blame by files changed, through `_sprintbias_fix_owner`, not by rerunning the suite on the code from before the task, because the framework keeps git to the person (no stash or worktree of its own), a second suite run doubles the slowest step, and the files named already say whose code failed.
- Decided: the failing task waits on the fix rather than landing with a note, because a task lands only on a passing proof; the wait costs no AI time and the fix is filed at once.
- Decided: no repair worker edits another task's files, landed or not; the fix task on the owner is the one way that code changes, so it has a record, a proof and the owner's **Tests**.
- Order in `_proof_step`: #959's setup check first, then this one, then the repair round.
- Decided: candidates are the other members of the failing task's plan in review/ or done/, because in a long-lived project nearly every shared file was changed by some old done/ task, and the client case (#222 on #171) was one plan run; a task outside a plan keeps its repair round.
- Decided: split the files half of `_sprintbias_fix_owner` (signoff-lib.sh:264) into its own function that both the fix pass and `_proof_step` call, because its first rule (a member whose **Tests** runs the same command) blames the wrong task when members share a test script, as most members here share `test-work-landing.sh`.
- Decided: call `sprintbias_fix_pass --among <owner>` rather than `--owner`, because `--owner` writes "it ran as #N's own test" into the fix's Problem (signoff-lib.sh:533), which is false here; `--among` writes the true reason and still records a `- Round N` line under the plan's ## Fix pass, so the 10-round cap guards this path too.
- Decided: the wait is the fix id added to the held task's **Depends on**, because `sprintbias_unmet_deps` already holds a task on an unlanded id in every queue path (work.sh `_is_runnable`) and status already names the wait; no new hold state.
- Consequence: a held task's result line can read `held: fix #N on #B` and its **Depends on** gains the fix id, was a repair round on the failing task and `held: … after one repair round`, because the code that failed is #B's and only a fix on #B can change it.
- Decided: depends on #966, because the held task's re-proof once the fix lands is #966's proof-first resume; this task adds only the blame and the wait.
- Source: client feedback on plan 4 (2026-12-14), items 2, 4 and 6.

## References

docs/sprintbias/scripts/work.sh (`_proof_step`, `_step_proof`)
docs/sprintbias/scripts/signoff-lib.sh (`_sprintbias_fix_owner`, `sprintbias_fix_pass`, `_sprintbias_fail_files`)
docs/sprintbias/lib.sh (`sprintbias_dep_landed`, `sprintbias_held_open_fixes`: the **Held**: fix #N hold)

## Grounding

**Touching:** docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/signoff-lib.sh, docs/sprintbias/help/work.md, DOCUMENTATION.md, docs/tests/test-work-landing.sh, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/flaky-lib.sh, docs/sprintbias/scripts/proof.sh, docs/tests/lib-work-landing.sh

**Sources:** `DOCUMENTATION.md` (product manual: how work holds and lands a task), `docs/sprintbias/help/_registry` (command catalog; no command or flag changes here), `docs/guides/running-tests.md` (unit-script contract for the new cases)
**Standards:** None — no design calls beyond the Decided lines; the result-line wording follows the existing `held:` lines in work.sh.
**Terms:**
- None.
**Conflicts:**
- `_sprintbias_fix_owner` blames the first member whose **Tests** runs the failing command before it looks at files, so most members of a plan sharing `test-work-landing.sh` would be blamed wrongly → split the files half into its own function and call that from `_proof_step` (Decided in ## Notes); the fix pass keeps both rules.
- The project map has no glossary → no terms to copy; the `held: fix #N on #B` wording is the Consequence in ## Notes.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `_proof_step` (work.sh:1697) runs #959's setup check, then always a repair round; it never consults an owner.
- `_sprintbias_fix_owner` (signoff-lib.sh:264) mixes the **Tests**-command rule and the files rule in one function; `_sprintbias_fail_files` (signoff-lib.sh:251) already extracts file names from failure lines.
- `sprintbias_fix_pass --among` (signoff-lib.sh:412) exists and records a fix-pass round; `_hold_unproven` (work.sh:1939) stamps the `_UNPROVEN_WHY` reason; `_is_runnable` (work.sh:2128) already holds on unmet **Depends on**.
- Dependencies: #959 is in done/; #966 (proof-first resume) is in next/.

### Remaining work
- Split the files-match half of `_sprintbias_fix_owner` into its own function; the fix pass calls both halves, `_proof_step` only the files half, over the plan's other members in review/ or done/, excluding a member when the failing task's own ### Files changed also names the file.
- In `_proof_step`, after the setup check and before the repair round: on an owner, call `sprintbias_fix_pass --plan … --among <owner>` with the failing command and lines, add the fix id to the task's **Depends on** (and the task to the fix's **Dependents**), and leave the hold marker so `_hold_unproven` prints `held: fix #N on #B`; on a non-zero fix pass, print one plain line and run the repair round.
- Cases in `docs/tests/test-work-landing.sh`: blame by files to a landed member with one fix and no repair session; no blame by shared **Tests** alone; own-file / no-member / no-plan failures keep the repair round; fix-pass failure falls back to the repair round; a re-run before the fix lands starts no proof or session and names the wait.
- Update `docs/sprintbias/help/work.md` and `DOCUMENTATION.md` where they describe the repair round, and add a `### Changed` bullet to `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: A harness proof that fails only in files another plan member in review/ or done/ changed now files a fix on that member and holds the task in doing/ on it (`held: fix #N on #B`, the fix in its **Depends on**), with no repair round.

### Decided
- Decided: blame by files changed, not by rerunning the suite on the code from before the task, because the framework keeps git to the person and the files named already say whose code failed.
- Decided: the failing task waits on the fix rather than landing with a note, because a task lands only on a passing proof.
- Decided: no repair worker edits another task's files; the fix task on the owner is the one way that code changes.
- Decided: candidates are the other members of the failing task's plan in review/ or done/; a task outside a plan keeps its repair round.
- Decided: split the files half of `_sprintbias_fix_owner` into `_sprintbias_files_owner` (with `_sprintbias_files_overlap` and `_sprintbias_changed_files`), because the **Tests**-command rule blames the wrong member when members share a test script; the fix pass keeps both rules.
- Decided: call `sprintbias_fix_pass --among <owner>`, because `--owner` writes a false reason and `--among` still records a `- Round N` line, so the plan's 10-round cap guards this path.
- Decided: the wait is the fix id in **Depends on** (and the task in the fix's **Dependents**), because `sprintbias_unmet_deps` already holds it in every queue path; no new hold state.
- Decided: a failure that names any of the failing task's own files gets its repair round, even if it also names another member's files, because its own code is implicated and its worker can fix that.
- Decided: the harness's own rerun lines (`↻ … rerun …: CMD`, `■ same failure`) are left out before blaming, because they name the test script, which the failing task usually changed too, and would turn every blame into a repair round.
- Decided: the lookup and filing live in signoff-lib.sh as `sprintbias_proof_blame`, with only a small `_proof_blame` wrapper in work.sh, because work.sh is over its line cap.
- Decided: depends on #966 (in review/): the held task's re-proof once the fix lands is #966's proof-first resume.
- Consequence: a held task's result line can read `held: fix #N on #B — its **Tests** failed in #B's files: CMD` and its **Depends on** gains the fix id, was a repair round on the failing task and `held: … after one repair round`, because the code that failed is #B's and only a fix on #B can change it.

### Assumptions
- A fix filed on a member in done/ lands in backlog/ (the fix pass's existing place); a re-run of `work <id>` brings it in as the held task's prerequisite through the normal readiness check.

### Edges found
- Failure lines: the harness's rerun lines name the test script itself; dropped before the files match.
- Failure names both the failing task's file and another member's: repair round on the failing task.
- Owner not yet landed (next/ or doing/): not a candidate; repair round.
- Fix pass cannot file (no task template): repair round plus one plain line.
- Neighbors: the failing task is itself the open fix for its failing command (a fix-pass task, **Found by**: agent, same **Tests**) and fails only in a landed member's files: the fix pass noted the failure on that task and it gained `**Depends on**: <itself>`, held forever. Fixed: `sprintbias_proof_blame` returns 2 (repair round) when the open fix for the command is the failing task (signoff-lib.sh:342); Test 12 case "the open fix itself".

### Files changed
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/signoff-lib.sh
- docs/sprintbias/help/work.md
- DOCUMENTATION.md
- docs/tests/test-work-landing.sh
- CHANGELOG.md

### Checks run
- `bash docs/tests/test-work-landing.sh` — 160 passed, 0 failed after the breaker's case (158 before it; also under /bin/bash 3.2). New Test 12 guards: blame by files to a landed member (one fix on #201, no repair session on #200); no blame by a shared **Tests** alone (#202); the hold, its **Depends on**/**Dependents** and result line; a re-run (`work 200` and the queue) before the fix lands runs no proof and no session for #200 and names the wait; proof-first landing once the fix is done; own-file, no-member, no-plan and owner-not-landed failures keep the repair round; a fix that cannot be filed falls back with one plain line.
- `bash docs/tests/test-work-plan-close.sh` (153/0), `bash docs/tests/test-promote.sh` (117/0): the fix pass after the `_sprintbias_fix_owner` split.
- `bash docs/tests/test-commands.sh`, `bash docs/tests/test-docs.sh`, `bash docs/tests/test-no-stale-refs.sh` (41/0): pass.
- `bash docs/tests/test-policy.sh`: 2 failures, neither mine to fix here: work.sh is 2791 lines over its 2750 cap (it was about 2764 from other doing/ tasks' uncommitted changes before this one; this task adds about 27 net lines after moving its logic into signoff-lib.sh), filed as #986; and a 4-line comment block at lib.sh:3306, which this task did not touch (#968 is changing lib.sh).

### Overlap
- work.sh is shared with #968 (run journal); this task (lower id) changed only `_proof_step`, a new `_proof_blame` above it and `_hold_unproven`.

### Rules checked
- Build the smallest change that meets Done when — pass (docs/sprintbias/scripts/signoff-lib.sh:322, docs/sprintbias/scripts/work.sh:1714)
- Keep each source of truth in step — pass (docs/sprintbias/help/work.md:82, DOCUMENTATION.md:165, CHANGELOG.md:23)
- Record each call as a Decided: line — pass (## Completed ### Decided)
- A new problem found is filed as a task — pass (docs/tasks/backlog/986-work-sh-is-over-its-2750-line-cap-in-test-policy-s.md)
- Each check fails when the behavior it proves breaks — pass (docs/tests/test-work-landing.sh:455: failed 2 cases before the fix, passes after)
- Each test case names the failure it guards — pass (docs/tests/test-work-landing.sh:382)
- Bash 3.2 safe (running-tests.md Unit Script Contract) — pass (/bin/bash test-work-plan-close.sh 153/0)
- work.sh line cap 2750 (docs/tests/test-policy.sh:78) — fail → #986

**Breaker**: 11 cases tried · 1 fixed · 0 filed · $1.67

**Proof**: 2026-12-15 · bash docs/tests/test-work-landing.sh · pass
