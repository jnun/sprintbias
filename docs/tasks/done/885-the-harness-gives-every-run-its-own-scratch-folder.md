# Task 885: The harness gives every run its own scratch folder in docs/tmp and keeps throwaway files out of the tree

**Feature**: none
**Created**: 2026-12-11
**Plan**: 66
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-landing.sh
**Refined**: 0
**Reworked**: 0

## Problem

Agents try things while they build and test: a trial install, a throwaway script, a fixture, a probe's output. Today nothing in the harness says where that goes, so it lands in the tracked tree and a later commit keeps it. A trial app (three features and seven tasks) reached this repo's history that way. The test guide now names `docs/tmp/` as the place, but a rule an agent must remember is weaker than a folder the harness hands it and a landing step that catches what was left behind. Root `tmp/` belongs to the developer's own app, so the harness keeps to `docs/tmp/`.

## Done when (automated)

- [x] Every worker, polish lane and breaker session starts with its own scratch folder, `docs/tmp/scratch/<task id or lane>/`, created by the harness and passed as `SPRINTBIAS_SCRATCH`; the work and polish prompts say in one line to try things there; `bash docs/tests/test-work-landing.sh` checks the folder exists and the variable reaches the stub session.
- [x] At landing, a file the task added that is outside `docs/tmp/` and not named by its Tests, Done when or ### Files changed stops the task from landing, naming the file and the two choices: name it as kept work, or move it to the scratch folder; `bash docs/tests/test-work-landing.sh` lands a task that leaves an unnamed `scratch.sh` in the tree and sees it held.
- [x] A scratch folder is removed when its task lands in review/ or done/, and `./sprint.sh cleanup` removes scratch folders older than its stale age; `bash docs/tests/test-cleanup-tmp.sh`.
- [x] setup.sh keeps `docs/tmp/` ignored in a project whose own .gitignore lacks it (the merge adds the line), and never adds root `tmp/`; `bash docs/tests/test-setup-detection.sh`.
- [x] The test guide's docs/tmp rule names the scratch folder, and help work names `SPRINTBIAS_SCRATCH` in one line within the help caps; `bash docs/tests/test-policy.sh` and `bash docs/tests/test-docs.sh`.

## Signoff (human)

## Notes

- The existing Files step (work-lib.sh `_files_line`) reports undeclared files as a finding; this task turns an undeclared *new* file outside docs/tmp into a hold, and leaves edits to existing files as findings.
- Root `tmp/` is the developer's: never write, clean or ignore it.
- Consequence: agent sessions get a new environment variable `SPRINTBIAS_SCRATCH` and a folder `docs/tmp/scratch/<task id or lane>/`, was none, because a folder the harness hands over beats a rule the agent must remember.
- Consequence: landing holds a task that leaves a new, unnamed file outside `docs/tmp/`, was a Files finding only, because a stray trial file otherwise reaches a commit.
- Decided: "a file the task added" means a path that is untracked (`git ls-files --others --exclude-standard`) after the session and was not before it; outside git the check is skipped with one warning line, because the file system plus git's untracked list is the cheapest exact source and a missing tool warns, never blocks.
- Decided: the hold sends one repair round, like `_files_step`'s, telling the agent to name the file under ### Files changed or move it to `$SPRINTBIAS_SCRATCH`; still unnamed after it, the task stays in doing/ with the file named, because agents fix their own glitches before a person is asked.
- Decided: `cleanup` reaches scratch folders through its existing rule (files older than STALE_DAYS are removed, then empty folders); the test adds a stale scratch folder case, because a second age rule would duplicate the first.
- Decided: `src/.gitignore.template` already carries `docs/tmp/*`, and `gitignore_merge` adds missing lines; the work adds the test case that proves it and that root `tmp/` is never added.
- Field case: a room-booking trial (3 features, tasks #761–#767) was committed with a release on 2026-12-02 and removed 2026-12-11.

## References

docs/sprintbias/scripts/work-lib.sh (_files_line, landing steps)
docs/sprintbias/scripts/polish-lib.sh
docs/sprintbias/scripts/cleanup-tmp.sh
setup.sh (gitignore_merge)
src/.gitignore.template
docs/sprintbias/guides/test.md
docs/sprintbias/scripts/work.sh (_run_task, the landing sequence that calls _files_step)
docs/sprintbias/lib.sh (sprintbias_break_run, _sprintbias_session)
docs/sprintbias/help/work.md

## Grounding

**Touching:** docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/work-lib.sh, docs/sprintbias/scripts/polish-lib.sh, docs/sprintbias/lib.sh, docs/sprintbias/guides/test.md, docs/sprintbias/help/work.md, docs/tests/test-work-landing.sh, docs/tests/lib-work-landing.sh, docs/tests/test-cleanup-tmp.sh, docs/tests/test-setup-detection.sh, CHANGELOG.md
**Uses:** docs/tests/lib-work-landing.sh, setup.sh, src/.gitignore.template, docs/tests/test-policy.sh, docs/tests/test-docs.sh
**Sources:** `docs/guides/running-tests.md` (how we prove work), `docs/sprintbias/help/_registry` (command catalog; no new command or flag here), `CONTRIBUTING.md` (what ships: `docs/tmp/` is ignored and stays out of commits)
**Standards:** `docs/sprintbias/guides/test.md` → its docs/tmp rule (scratch goes in `docs/tmp/`); `docs/sprintbias/guides/build.md` → ## Every change (fix and keep going; one repair round before a hold)
**Terms:**
- None.
**Conflicts:**
- The current Files step (`_files_extra`) compares ### Files changed with Touching and never sees a file the agent made but left unlisted → the new check reads the untracked list before and after the session instead.
- `CONTRIBUTING.md` reserves root `tmp/` for the developer → the harness writes, cleans and ignores only `docs/tmp/`.

## Questions

**Status: READY**

### Already complete
- `src/.gitignore.template` ignores `docs/tmp/*` (keeps `.gitkeep`), and `setup.sh` `gitignore_merge` adds each missing line; no test yet checks the `docs/tmp` line or that root `tmp/` stays out.
- `cleanup-tmp.sh` removes files older than STALE_DAYS (7) and then empty folders, so stale scratch folders already go; no test names a scratch folder.
- `docs/sprintbias/guides/test.md` names `docs/tmp/` for trial runs, but not a per-run scratch folder.
- Nothing creates `docs/tmp/scratch/` or sets `SPRINTBIAS_SCRATCH`; `_files_line` only reports undeclared files as a finding.

### Remaining work
- Create `docs/tmp/scratch/<id or lane>/` and export `SPRINTBIAS_SCRATCH` in `_run_task` (work.sh), the polish lane (polish-lib.sh) and `sprintbias_break_run` (lib.sh); add one line to the work and polish prompts.
- Snapshot untracked files before the session; at landing, hold a new untracked file outside `docs/tmp/` that Tests, Done when and ### Files changed do not name, with one repair round; test it in `test-work-landing.sh` with a stray `scratch.sh`.
- Remove the scratch folder when the task lands in review/ or done/; add a stale scratch folder case to `test-cleanup-tmp.sh`.
- Add the `docs/tmp` merge and no-root-`tmp/` case to `test-setup-detection.sh`.
- Name the scratch folder in test.md's docs/tmp rule and `SPRINTBIAS_SCRATCH` in one line of help work; keep `test-policy.sh` and `test-docs.sh` green; add a CHANGELOG bullet.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Every worker, polish lane and breaker session now gets its own `docs/tmp/scratch/<id or lane>/` folder as `SPRINTBIAS_SCRATCH`. A new **New files** landing step holds a task in doing/ when its session left an unnamed new file outside `docs/tmp/`, after one repair round. The scratch folder is removed when the task lands in review/ or done/.

Tests run: `bash docs/tests/test-work-landing.sh` (45/0), `bash docs/tests/test-cleanup-tmp.sh` (65/0), `bash docs/tests/test-setup-detection.sh` (238/0), `bash docs/tests/test-policy.sh` (302/0), `bash docs/tests/test-docs.sh` (no drift), `bash docs/tests/test-commands.sh`. Neighbors for the touched landing, polish and move code: test-work-landing-{route,path,attempt,parallel,limits,silence,tools}.sh, test-polish-lanes.sh, test-polish-routing.sh, test-promote-break.sh, all green.

New tests and what each guards:
- test-work-landing.sh Test 7, scratch: a worker session gets no scratch folder, so its trial install lands in the tracked tree.
- Test 7, stray: an agent leaves `scratch.sh` at the root and names it nowhere, and the run lands it for a later commit (the room-booking trial, #761–#767).
- Test 7, strayfix and strayok: the hold traps a task whose agent moved the file to scratch or named it as kept work.
- Test 7, no git: outside git the check must warn in one line and never block.
- test-cleanup-tmp.sh Test 18: a stale scratch folder from a crashed run is left in docs/tmp/ forever.
- test-setup-detection.sh Test 10b: a project whose .gitignore lacks `docs/tmp/*` gets scratch files committed, or the merge adds root `tmp/`, which is the developer's own.

### Decided
- Decided: fixed test.md scratch path reads docs/tmp/scratch/<task id or lane>/, because polish lanes and breakers get polish-<scope>-lane-<n> and break-<id> folders, not a task id
- Decided: fixed docs/guides/command-matrix.md work --no-break landing path now lists the New files step, because it named only proof, files, checks, breaker and drifted from help work and the code
- Consequence: agent sessions get a new environment variable `SPRINTBIAS_SCRATCH` and a folder `docs/tmp/scratch/<task id or lane>/`, was none, because a folder the harness hands over beats a rule the agent must remember.
- Consequence: landing holds a task that leaves a new, unnamed file outside `docs/tmp/`, was a Files finding only, because a stray trial file otherwise reaches a commit.
- Decided: folder names are the task id for a worker (a batch uses its first member's id), `break-<id>` for the breaker and `polish-<scope>-lane-<n>` for a polish lane. A breaker or lane folder is removed when that session ends, because neither has a landing of its own.
- Decided: `move_file` drops the task's scratch folder whenever it moves a task file into tasks/review/ or tasks/done/, so every landing path (work, ship, `_route_done`) cleans up through one place. `_land_completed` also drops it for a worker that moved itself.
- Decided: the untracked snapshot is kept per task (`docs/tmp/.untracked-<name>`) from its first session until it lands, so a resume, a repair or the next run of a held task compares against the same start; cleanup ages out one a crashed run left.
- Decided: "named" means the path, or a folder above it, appears in the task's **Tests**, **Touching:**, ## Done when or ### Files changed. A path that another doing/ or review/ task file mentions also counts as named, because in a parallel run that file is the neighbor's own work. Touching is included because the Files step already treats it as declared.
- Decided: fixed the New files step's process cost (one git call, no fork, when nothing new appeared; no rev-parse or sort; ids by parameter expansion; scratch mkdir/rm only when needed), because test-work-forks counted 329 starts against a 318 cap.
- Decided: fixed the untracked lister to sit on the test-files-only allow-list with its reason and reworded the outside-git skip line to "outside git", because the guard admits only listed git calls and read "not a git checkout" as a git command.
- Decided: fixed help work to keep "(build, test, adjust, resolve, fix, submit)" and "A known bug is fixed now, in any code the change reaches", because test-proof and test-edge-cases-signoff pin those phrases and the polish trim dropped them.
- Decided: files under `docs/tasks/` are exempt, because filing a task with `./sprint.sh newtask` is expected work.
- Decided: a held task is stamped `incomplete` with a Reason that names each file and both ways out. `_done_in_doing` reads that Reason and resumes the task instead of routing it to review/. The queue keeps going (no hard stop), because the fix is the agent's to make.
- Decided: cleanup-tmp.sh needs no change. Its age rule plus the empty-folder prune already removes stale scratch folders, and Test 18 proves it.
- Decided: the work prompt carries the scratch line as `Throwaway files go in docs/tmp/scratch/<id>/ ($SPRINTBIAS_SCRATCH).` (7 words; the prompt cap left 8). The polish rule carries one bullet with the lane's path.
- Decided: test.md is a policy doc, and its docs/tmp rule is edited because this task's Done when names that change.
- Decided: help/work.md sat at its 1,100-word cap, so the New files step and the scratch line were paid for by tightening four existing sentences, now 1,098 words.
- Decided: I condensed the comment block above `sprintbias_profile_check`'s listed-path loop in lib.sh to 3 lines, comment-only. Task #877's uncommitted edit had made it 4 lines and failed test-policy.sh's comment-contract check, which this task's Done when runs.
- Decided: fixed docs/guides/command-matrix.md's `work --no-break` landing path to list the new files step, and test.md's scratch path to `<task id or lane>`, because the matrix must match help work and lanes and breakers get `polish-…-lane-N` and `break-<id>` folders.

### Edges found
- parallel run: a neighbor task's new file shows up in this task's untracked diff. When the neighbor's file names it, it counts as named; when the neighbor has not written it down yet, this task gets one repair round and the nudge says "files you added".
- outside git: there is no untracked list, so the step reads skipped and the task lands.
- a named folder (`docs/new/` under Files changed) covers every new file inside it.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/work-lib.sh
- docs/sprintbias/scripts/polish-lib.sh
- docs/sprintbias/guides/test.md
- docs/sprintbias/help/work.md
- docs/tests/test-work-landing.sh
- docs/tests/lib-work-landing.sh
- docs/tests/test-cleanup-tmp.sh
- docs/tests/test-setup-detection.sh
- CHANGELOG.md

**Proof**: 2026-12-11 · bash docs/tests/test-work-landing.sh · pass

**Breaker**: 9 cases tried · polish


**Polished**: 2026-12-11 · 3 fixed · 0 filed
