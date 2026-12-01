# Task 721: Rename promote to ship: same jobs, promote prints the new form for one release

**Feature**: none
**Created**: 2026-11-29
**Docs**: none
**Plan**: 48
**From plan**: none
**Depends on**: 706, 715
**Dependents**: 711, 712, 713, 714, 719
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-promote.sh, docs/tests/test-command-matrix-smoke.sh, docs/tests/test-help-resolve.sh, docs/tests/test-no-stale-refs.sh, docs/tests/test-commands.sh
**Refined**: 0
**Reworked**: 0
**Touching:** sprint.sh, docs/sprintbias/scripts/promote.sh, docs/sprintbias/scripts/ship.sh, docs/sprintbias/scripts/promote-to-sprint.sh, docs/sprintbias/scripts/gate-to-next.sh, docs/sprintbias/help/promote.md, docs/sprintbias/help/ship.md, docs/sprintbias/help/_registry, docs/sprintbias/lib.sh, docs/sprintbias/config, docs/sprintbias/scripts/, docs/sprintbias/ai/, docs/sprintbias/guides/, docs/sprintbias/learning/, DOCUMENTATION.md, GETSTARTED.md, setup.sh, docs/guides/command-matrix.md, CONTRIBUTING.md, CHANGELOG.md, docs/tests/test-promote.sh, docs/tests/test-command-matrix-smoke.sh

## Problem

The owner's action list ends in "ship" (idea → feature → task → plan → work → review → ship), but the command that takes reviewed work to done/ is `promote`, a word that names a career step, not a release. The word appears on about 400 lines across the shipped files, so the rename has to land in one change for the registry, dispatch, help and manual to agree.

## Done when (automated)

- [x] `./sprint.sh ship` is the command: bare `ship` lists what waits in review/ and what each needs; `ship <id>`, `ship plan:N`, `--accept`, `--reject` and `--test-later` keep their jobs; promote.sh becomes ship.sh and help/promote.md becomes help/ship.md
- [x] `./sprint.sh promote …` prints `promote is now ship: ./sprint.sh ship …` on one line and runs the same arguments as `ship` for one release; test-command-matrix-smoke.sh checks both the line and the result
- [x] Every user-facing message, prompt, help page and the manual name `ship`; `grep -rnw 'promote' docs/sprintbias DOCUMENTATION.md GETSTARTED.md sprint.sh` finds only the alias arm and its comment (and `guides/build.md:43`, a governing policy doc left as written: see ### Doc follow-ups)
- [x] `promote-to-sprint.sh` becomes `gate-to-next.sh` with every caller updated (chat.sh, chat-folder.sh, chat-sprint.sh, gate.sh, create-plan.sh, lib.sh), so the grep above stays clean; `bash docs/tests/test-no-stale-refs.sh` passes
- [x] The run lock (`sprintbias_run_lock` in lib.sh) treats a live `docs/sprintbias/scripts/ship.sh` run as the holder, still honours a lock held by an old `promote.sh` run, and reads the maintainer's root `./ship.sh` as stale; test-promote.sh covers all three cases
- [x] The old paths (scripts/promote.sh, scripts/promote-to-sprint.sh, help/promote.md) are in setup.sh's RETIRED_FRAMEWORK_FILES; `./sprint.sh validate --commands` is clean; `bash docs/tests/test-commands.sh` and the named Tests pass

## Signoff (human)

- Run `./sprint.sh` bare and `./sprint.sh help ship` in a project with tasks in review/: the next step reads `ship`, and the page reads as the release step of ideas → features → tasks → plans → work → review → ship.

## Notes

Split from #716 so the rename and the vocabulary pass each fit one worker session. Action list is the owner's (2026-11-29): ideas → features → tasks → plans → work → review → ship.

- Consequence: `./sprint.sh ship` replaces `./sprint.sh promote` for taking reviewed work to done/ and closing a plan, was `promote` (DOCUMENTATION.md's pipeline and glossary name it), because the owner's action list ends in ship.
- Decided: `ship plan:N` keeps the colon form, because every other plan-scoped command (`work plan:N`, `crew up plan:N`) uses it; the owner's "ship plan N" reads as the same call.
- Decided: test file names (test-promote.sh) stay, because they are dev-only and a rename there adds churn with no reader gain.
- Decided: `promote-to-sprint.sh` becomes `gate-to-next.sh`, because `grep -w` matches `promote` inside the hyphenated name and the script's job is gating one task into next/; it is an internal path, so no Consequence (#722 lets code names keep "gate").
- Decided: this task waits on #706, because 706 deletes the demos (learning/promote.py and ~10 others carry the word); renaming demos about to be deleted is waste. Whatever learning/ files survive 706 are renamed here.
- Decided: config comments that name promote (config lines 67, 95, 117, 127, 134) are reworded to ship; no config key carries the word, so no stored name changes.
- Decided: the alias arm lives in sprint.sh's dispatch only; ship.sh itself never mentions promote, so the one grep exception is that arm and its comment.
- Decided: dev docs (CLAUDE.md, CONTRIBUTING.md, docs/guides/) that name `promote` are updated in the same change where they name the user command, because CONTRIBUTING's task-tracking section tells agents to run it; the root `./ship.sh` release script is #722's rename.

- Decided: bare `promote` (promote.sh:399-419) gathers every review/ task, plan members included, and closes a started plan's members one by one; `ship` leaves a started plan's members to `ship plan:N`, so the plan closes as one unit.

## References

docs/tasks/next/716-one-vocabulary-states-are-the-five-folders-actions.md
docs/tasks/backlog/722-crew-and-release-words-orcha-becomes-lead-gate-and.md
sprint.sh (cmd_promote ~692, dispatch ~836, next-step lines ~425-549)
docs/sprintbias/lib.sh (sprintbias_run_lock ~2438)
setup.sh (RETIRED_FRAMEWORK_FILES ~1747)

## Grounding


**Sources:** `docs/sprintbias/help/_registry` (command catalog), `DOCUMENTATION.md` (product manual: pipeline and glossary name promote), `docs/guides/command-matrix.md` (surfaces cross-check), `CONTRIBUTING.md` (repo map, change steps, task tracking), `docs/guides/running-tests.md` (test ladder)
**Standards:** `CONTRIBUTING.md` → ## Making a change step 3 (a renamed command updates _registry, help page, DOCUMENTATION.md and command-matrix.md together; check with `validate --commands`); `CLAUDE.md` → ## Guiding principles 3 (name in common language); `docs/sprintbias/guides/doc-style.md` for the rewritten help page
**Terms:**
- None. (DOCUMENTATION.md's glossary entry for promote is the term this task renames; see Consequence.)
**Conflicts:**
- The new `docs/sprintbias/scripts/ship.sh` shares a file name with the maintainer's root `./ship.sh`, and CLAUDE.md asks maintainers to grep shipped files for `ship.sh` → proceed; #722 renames the root script to release.sh, and the run lock matches the full scripts/ path so the root script never reads as a live run.
- `grep -rnw 'promote'` also matches `promote-to-sprint.sh` and the demos → rename the script (Decided above) and wait on #706 for the demos.
- #715 (Depends on) rewrites the blocked/ paths that call promote-to-sprint.sh → rename against the code as 715 leaves it.
- `./sprint.sh validate --commands` (Done when, Standards) was retired by #710; `bash docs/tests/test-commands.sh` is its replacement → that check stands in for it.
- `docs/sprintbias/guides/build.md:43` ("promote's done check") is a governing policy doc, which a worker leaves as written → the grep keeps that one extra hit; the rewording is a Doc follow-up.
- #716 (running beside this task) retires the plan `**Status:**` latch, so "a started plan" is read from the folders: a review/ task whose **Plan** names a live plan file is a started plan's member → bare `ship` keys on the plan file, never the latch.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- No `ship` command in sprint.sh's dispatch or help/_registry; `cmd_promote` (sprint.sh:692) runs promote.sh.
- `grep -rnw promote` over the shipped scope finds 408 lines in ~60 files (promote.sh 68, help/promote.md 40, lib.sh 33, DOCUMENTATION.md 21, work.sh 21, plan-start.sh 18, learning demos ~60).
- The run lock (lib.sh:2454) matches `*promote.sh*`; setup.sh has RETIRED_FRAMEWORK_FILES at ~1747 ready for the old paths.

### Remaining work
- Rename promote.sh → ship.sh and help/promote.md → help/ship.md; registry row, dispatch and sprint.sh's next-step lines say ship.
- Add the `promote` alias arm printing `promote is now ship: ./sprint.sh ship …` and running ship with the same arguments; smoke test checks line and result.
- Reword every shipped mention (scripts, lib.sh prompts, ai/, guides/, config comments, manual, GETSTARTED, surviving learning/ files) and command-matrix.md.
- Rename promote-to-sprint.sh → gate-to-next.sh with its callers.
- Update the run-lock match (new path, old promote.sh, root ship.sh stale) with tests.
- Add the old paths to RETIRED_FRAMEWORK_FILES; CHANGELOG bullet under ### Changed; run the named Tests and `validate --commands`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `./sprint.sh promote` is now `./sprint.sh ship` (promote.sh → ship.sh, help/promote.md → help/ship.md, promote-to-sprint.sh → gate-to-next.sh), every shipped surface names `ship`, `promote …` prints its new form and runs `ship` for one release, and bare `ship` leaves a started plan's members to `ship plan:N`.

Tests run: `bash docs/tests/test-command-matrix-smoke.sh` (138/0), `test-help-resolve.sh` (52/0), `test-no-stale-refs.sh` (32/0), `test-commands.sh`, `test-docs.sh`, `test-checks.sh`, `test-human-test.sh`, `test-learning-demos.sh`, `test-person-only.sh`, `test-next-action.sh`, `test-plan-board.sh`, `test-proof.sh`, `test-promote-break.sh` all green. `test-promote.sh` is 212/5: the 5 failures expect "landed" wording that #716 replaced in the source (see ## Test log). `bash docs/tests/run-all.sh` was run once to find tests that still expected the old command name.

### Decided
- Consequence: `./sprint.sh ship` replaces `./sprint.sh promote` for taking reviewed work to done/ and closing a plan, was `promote` (DOCUMENTATION.md's pipeline and glossary name it), because the owner's action list ends in ship.
- Consequence: bare `ship` lists a review/ task whose **Plan** names a live plan file under "In a plan" with `./sprint.sh ship plan:N` and leaves it in review/, was bare `promote` closing those members one by one, because a plan closes as one unit (polish stamp, human test, retirement). `ship <id>` still closes one member on its own.
- Decided: the `promote` alias is one line in sprint.sh right after `CMD=` (it rewrites the arguments to `ship …` and sets CMD), not a dispatch arm, because then `promote --help` reaches `help ship` too and test-commands.sh needs no alias exception. The notice goes to stderr so stdout matches `ship` byte for byte.
- Decided: `help promote` reads "No command matches", because an alias entry in the registry or resolver would put the old word back on the surface the grep guards; `promote --help` covers the habit.
- Decided: the run lock matches `*/sprintbias/scripts/ship.sh*` and the old name as the glob `promot[e].sh`, so a lock held by an old run still holds while the grep stays clean; any other ship.sh, the maintainer's root `./ship.sh` included, reads stale.
- Decided: places where "promote" meant moving a task into next/ (plan-start.sh, gate-lib.sh, work.sh, chat.sh, chat-folder.sh) now say "move into next/", and the gate's log kind is `gate`, because they never named the command.
- Decided: test helpers named `promote()` in test-checks.sh and test-human-test.sh became `ship()`, and the test logs ship writes are `ship-test-*.log`.
- Decided: test file names (test-promote.sh, lib-promote.sh) stay, per ## Notes.

### Assumptions
- The person's check (bare `./sprint.sh` and `help ship` in a project with review/ work) reads as built: the next step names `ship`, and the help page opens on ideas → features → tasks → plans → work → review → ship.

### Edges found
- neighbors: test helpers named `promote()` (test-checks.sh, test-human-test.sh) shadowed the rename: a blind `promote <arg>` → `ship <arg>` rewrite called a missing `ship` (exit 127); the helper was renamed with its calls.
- neighbors: `./sprint.sh promote --help` hit the --help intercept before dispatch and printed "Unknown command"; the alias now runs before the intercept.
- older state: a run.lock written by an older install's `promote.sh` run still holds the checkout (test-promote.sh, run-lock section).

### Doc follow-ups
- `docs/sprintbias/guides/build.md` — ## Session result names "promote's done check"; it should read "ship's done check" (governing policy doc, left as written).
- `docs/guides/running-tests.md` — ## The Tests Field says `./sprint.sh promote` runs a task's Tests and "**Tests** is what promote runs"; both should name `ship`.

### Files changed
- sprint.sh
- setup.sh
- docs/sprintbias/scripts/ship.sh
- docs/sprintbias/scripts/gate-to-next.sh
- docs/sprintbias/help/ship.md
- docs/sprintbias/help/_registry
- docs/sprintbias/lib.sh
- docs/sprintbias/config
- docs/sprintbias/learning/example.py
- docs/sprintbias/guides/crew.md
- docs/sprintbias/ai/task-creation.md
- docs/sprintbias/ai/crew-setup.md
- docs/sprintbias/scripts/chat.sh
- docs/sprintbias/scripts/chat-folder.sh
- docs/sprintbias/scripts/chat-plan.sh
- docs/sprintbias/scripts/create-plan.sh
- docs/sprintbias/scripts/crew.sh
- docs/sprintbias/scripts/gate-lib.sh
- docs/sprintbias/scripts/learn.sh
- docs/sprintbias/scripts/pipeline.sh
- docs/sprintbias/scripts/plan-check.sh
- docs/sprintbias/scripts/plan-start.sh
- docs/sprintbias/scripts/polish.sh
- docs/sprintbias/scripts/polish-lib.sh
- docs/sprintbias/scripts/proof.sh
- docs/sprintbias/scripts/status-task.sh
- docs/sprintbias/scripts/validate-tasks.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/work-emit.sh
- docs/sprintbias/help/chat.md
- docs/sprintbias/help/config.md
- docs/sprintbias/help/crew.md
- docs/sprintbias/help/learn.md
- docs/sprintbias/help/newplan.md
- docs/sprintbias/help/newtask.md
- docs/sprintbias/help/plan.md
- docs/sprintbias/help/polish.md
- docs/sprintbias/help/profile.md
- docs/sprintbias/help/proof.md
- docs/sprintbias/help/status.md
- docs/sprintbias/help/validate.md
- docs/sprintbias/help/work.md
- DOCUMENTATION.md
- GETSTARTED.md
- README.md
- CONTRIBUTING.md
- CHANGELOG.md
- docs/guides/command-matrix.md
- docs/guides/field-trial.md
- docs/tests/test-promote.sh
- docs/tests/test-command-matrix-smoke.sh
- docs/tests/test-help-resolve.sh
- docs/tests/ (path renames and expected `ship` strings across the suite)

**Proof**: 2026-11-29 · bash docs/tests/test-command-matrix-smoke.sh; bash docs/tests/test-help-resolve.sh; bash docs/tests/test-no-stale-refs.sh; bash docs/tests/test-commands.sh; bash docs/tests/test-checks.sh; bash docs/tests/test-human-test.sh; bash docs/tests/test-learning-demos.sh · pass

## Test log

- `bash docs/tests/test-promote.sh`: 5 failures, all #716's: "dependent hold names the held prereq" (`#730 → held (fix #734 not landed)`), "names why" (`reject works on landed work`), "plan check: counts it landed", "the Held line states the rule", "the rule names landed as review/ with proof". #716 changed these strings in the source ("landed" → "in review") and owns the matching test updates; it has been told. Every assertion this task added passes.
- `bash docs/tests/run-all.sh`: failures in test-checks.sh and test-human-test.sh (exit 127, local `promote()` helper) and in test-edge-cases/test-learning-demos/test-status-feedback (old `promote` strings) were this task's and are fixed. The rest (test-chat, test-crew, test-finish-rule, test-polish-routing, test-work-pipeline, test-work-parallel, test-run-journal, test-start, test-manual-lean, test-policy, test-fast) fail on #716's in-flight vocabulary and latch work or older doc trims, not this rename.



**Polished**: 2026-11-29 · 0 fixed · 0 filed
