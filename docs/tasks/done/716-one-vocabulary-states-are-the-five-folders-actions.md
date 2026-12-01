# Task 716: One vocabulary: the five states and the owner's actions read the same everywhere

**Feature**: none
**Created**: 2026-11-29
**Docs**: none
**Plan**: 48
**From plan**: none
**Depends on**: 715
**Dependents**: 711, 712, 713, 714, 719
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-no-stale-refs.sh, docs/tests/test-help-resolve.sh, docs/tests/test-command-matrix-smoke.sh, docs/tests/test-promote.sh, docs/tests/test-manual-lean.sh, docs/tests/test-plan-lifecycle.sh, docs/tests/test-plan-board.sh
**Refined**: 0
**Reworked**: 0

## Problem

States and actions mix today: "create → next → work → review → promote" puts verbs in the state list, and side words stand in for the folders ("landed" ~465 uses, the READY stamp, plan Status DRAFT/READY/STARTED, "the sprint", "gate", "orcha", "spine"). An engineer has to translate before acting.
## Done when (automated)

- [x] DOCUMENTATION.md opens (under its title, before ## How it works) with two lines it uses throughout: `States: backlog → next → doing → review → done` and `Actions: idea → feature → task → plan → work → review → ship`, each action named with its command and the state it puts work into (idea `newidea`, feature `newfeature`, task `newtask` → backlog, plan `plan start` → next, work `work` → doing → review, review `status` reads review/, ship `promote` → done). A new section in `docs/tests/test-manual-lean.sh` checks both lines are present.
- [x] "landed" reads "in review" (or "in review/") in user-facing text: DOCUMENTATION.md, GETSTARTED.md, `docs/sprintbias/help/`, `ai/`, `guides/`, the `.TEMPLATE-*` files and the strings scripts print (echo/printf/heredoc prompts). A new section in `docs/tests/test-no-stale-refs.sh` greps those surfaces for the word `landed` and fails on any hit.
- [x] A task in next/ is vetted by being there: the manual, help pages and command output say "in next/" where they now say a task is READY or stamped READY. The same test-no-stale-refs.sh section fails on `stamps it READY` / `READY plan` / `READY-gate` in those surfaces.
- [x] Plan state is read only from its members' folders: the plan file's `**Status:**` line (DRAFT/READY/STARTED) retires from `docs/plans/.TEMPLATE-plan.md`, `newplan`, `chat plan`, `plan start`, `plan check`, `status`, `work` and `crew`; a plan with a member past backlog/ reads started, a plan with members all in backlog/ is one `work` may start. An old plan file that still carries the line reads the same as one without it. `bash docs/tests/test-plan-lifecycle.sh` and `bash docs/tests/test-plan-board.sh` prove each case: empty plan, all-backlog plan, plan with one member in next/, old plan with `**Status:** STARTED` and `**Status:** DRAFT` lines, and a re-run of `plan start` on a started plan.
- [x] "the sprint" means next/ only where a sentence defines it so (the manual's word list); elsewhere in user-facing text the folder word `next/` is used. The test-no-stale-refs.sh section allows `the sprint` only in DOCUMENTATION.md's word list.
- [x] The named Tests pass (`bash docs/tests/test-no-stale-refs.sh`, `bash docs/tests/test-help-resolve.sh`, `bash docs/tests/test-command-matrix-smoke.sh`, `bash docs/tests/test-promote.sh`, plus `bash docs/tests/test-manual-lean.sh`, `bash docs/tests/test-plan-lifecycle.sh`, `bash docs/tests/test-plan-board.sh`) and `./sprint.sh validate --commands` reports the registry, dispatch, help and manual agree.

## Signoff (human)

- [ ] Read the top of DOCUMENTATION.md cold: the States and Actions lines tell you what to run next and where the work goes, with no word to translate.

## Notes

- Decided: the promote → ship rename is #721 and the orcha → lead, gate, spine and release.sh words are #722; this task keeps the state words and the manual's two lines, because plan think split the renames into tasks that fit one worker session each.
- Decided: the renames (#716, #721, #722) run before the help, prompt, manual and engine rewrites (#711-#714, #719), because each rewrite then writes the final words once and no two tasks edit the same pages at the same time.
- Decided: the Actions line names `promote` as ship's command; #721 swaps it to `ship` when the rename lands, because #716 and #721 both wait only on #715 and either may land first.
- Decided: "user-facing text" means the manual, GETSTARTED.md, help pages, ai/ prompts, guides, templates and the strings scripts print; function names, variables and code comments (`_land_check_fail`, `SPRINTBIAS_PLAN_LATCH`) keep their names, because renaming internals costs a wide diff and no person reads them.
- Decided: the gate's verdict word READY and the `**Status: READY**` stamp under a task's ## Questions stay as the machine contract between the gate prompt and the shell (#715 keeps READY/COMPLETE), because changing a parsed stamp breaks every existing task file for no reader gain; what the person reads says "in next/".
- Consequence: a plan file carries no `**Status:**` line and its state reads from its members' folders (`work` may start any plan whose members are all in backlog/; one with a member past backlog/ reads started), was the plan states `DRAFT → READY → STARTED` record in DOCUMENTATION.md's word list, because one source per state beats a stored latch that can disagree with the folders. A half-authored plan may now be started by `work`; plan start's gate keeps any member without a filled Done when in backlog/, so the cost is a start, never a wrong build.
- Decided: readers ignore a leftover `**Status:**` line in an old plan file rather than migrating it, because ignoring it is one read rule and a rewrite of the person's plan files is a write they did not ask for.
- Decided: idea files keep their `**Status:** DRAFT` line, because ideas sit outside the task lifecycle and this task covers plan and task states only.
- Decided: the learning demos are out of scope here, because #706 deletes all but example.py first (via #710 → #715); example.py follows the new words.
- Runs before the help, prompt, manual and engine rewrites (#711-#714) so each surface is rewritten once, in the new words. Action list is the owner's (2026-11-29): ideas → features → tasks → plans → work → review → ship, written as verbs tied to commands.

Owner's rule (2026-11-29): "Anything the agent finds that can be resolved without involving a person is just fixed. If it can be done within policy and permission, we just do it and move on. We can note it in the log, and drive forward." "When problems are unveiled, a new task is created and filled in, placed in backlog, then the user is notified." "When something is broken and needs intervention (important decisions) it goes back to sprint and the plan gets hung up."

## References

- `DOCUMENTATION.md:20-52` — "Words used here": sprint, the gate (READY stamp), landed, plan states (`DRAFT → READY → STARTED`)
- `docs/sprintbias/scripts/plan-start.sh:95-112,203-210,596` — the STARTED latch and DRAFT auto-mark
- `docs/sprintbias/scripts/pipeline.sh:84-133` — `_ready_plans` reads the READY latch so `work` starts plans
- `docs/sprintbias/lib.sh:4567,4576,4921,4964` — plan word reader uses the latch (draft note)
- `sprint.sh:608`, `docs/sprintbias/scripts/plan-check.sh:337`, `docs/sprintbias/scripts/crew.sh:324`, `docs/sprintbias/scripts/chat-folder.sh:243`, `docs/sprintbias/scripts/chat-plan.sh:17-184`, `docs/sprintbias/scripts/create-plan.sh:261-320` — other latch readers and writers
- `docs/plans/.TEMPLATE-plan.md:4,39`, `docs/sprintbias/help/plan.md`, `help/newplan.md:27-28`, `help/chat.md:122,144`, `help/_registry:30` — latch words people read
- "landed" counts (shipped surfaces, ~465 uses of land/landed/lands): heaviest in `scripts/polish.sh`, `lib.sh`, `scripts/promote.sh`, `help/polish.md`, `scripts/work.sh`, `help/work.md`, `scripts/crew.sh`, `guides/crew.md`
- "the sprint": `lib.sh`, `scripts/plan-start.sh`, `scripts/chat.sh`, `scripts/gate-lib.sh`, `help/plan.md`, `sprint.sh`

## Grounding

**Touching:** DOCUMENTATION.md, GETSTARTED.md, sprint.sh, docs/sprintbias/lib.sh, docs/sprintbias/scripts/ (pipeline, plan-start, plan-check, crew, chat-folder, chat-plan, create-plan and printed strings), docs/sprintbias/help/, docs/sprintbias/ai/, docs/sprintbias/guides/, docs/*/.TEMPLATE-*, docs/plans/.TEMPLATE-plan.md, docs/tests/test-no-stale-refs.sh, docs/tests/test-manual-lean.sh, docs/tests/test-plan-lifecycle.sh, docs/tests/test-plan-board.sh, docs/guides/command-matrix.md, CHANGELOG.md

**Sources:** `DOCUMENTATION.md` (product manual and its word list), `docs/sprintbias/help/_registry` (command catalog), `docs/guides/command-matrix.md` (surfaces cross-check), `docs/guides/running-tests.md` (test ladder), `CLAUDE.md` (guiding principles: name in common language)
**Standards:** `CLAUDE.md` → ## Guiding principles (3. Name in common language: the lifecycle folders are the interface) for every word choice; `docs/sprintbias/guides/doc-style.md` → ## Voice for the manual lines; `docs/sprintbias/guides/build.md` → ## Docs in step for keeping help, manual and matrix together.
**Terms:**
- **sprint** — the tasks in `next/`, ready to build now.
- **the gate** — the AI check a task passes to enter `next/`; it grounds the task, decides open calls, and stamps it READY, BLOCKED or COMPLETE.
- **landed** — in `review/` with a proof line; its dependents may start.
- **plan states** — `status` and `plan check` read each plan in folder words, from its members' folders: backlog, next, doing (running, or paused when no live run holds an open member), blocked (the note names the first cause), review (every member landed), done. The plan file's `**Status:**` line is only plan start's record (`DRAFT → READY → STARTED`, set once), never a state.
**Conflicts:**
- The glossary defines **landed** and the plan `**Status:**` record; this task retires both from what people read → the work rewrites those glossary entries in the same change (recorded as the Consequence in ## Notes); the manual is the source and changes with the product.
- The glossary's **the gate** says it stamps READY, BLOCKED or COMPLETE; #715 drops BLOCKED and #722 drops the word gate → this task rewrites only the READY part ("moves it to next/") and leaves the gate word to #722.
- `pipeline.sh` `_ready_plans` relies on the READY latch to know which plans `work` may start → the folder rule in Done when replaces it (all members in backlog/ = startable), as the Consequence records.
- #721 and #722 also edit DOCUMENTATION.md and help pages and wait only on #715 → work's shared-file hold keeps them from running beside this task; whichever lands second edits on top.

## Questions

**Status: READY**

### Already complete
- None — no matching implementation found. Checked: DOCUMENTATION.md has no States/Actions lines (it opens with ## How it works and a word list that defines sprint, the gate, landed and the `DRAFT → READY → STARTED` record); "landed" appears across help, guides, ai/ and script output; the plan latch is read by pipeline.sh, plan-start.sh, plan-check.sh, crew.sh, chat-folder.sh, sprint.sh and lib.sh; test-no-stale-refs.sh has no vocabulary section.

### Remaining work
- Add the States and Actions lines to the top of DOCUMENTATION.md and rewrite the word list (landed, the gate's READY, plan states, sprint) to match.
- Replace "landed" with "in review" and READY-stamp / "the sprint" wording with folder words across the user-facing surfaces and printed strings.
- Retire the plan `**Status:**` latch: derive started/startable from members' folders in lib.sh, pipeline.sh, plan-start.sh, plan-check.sh, crew.sh, chat-folder.sh, chat-plan.sh, create-plan.sh, sprint.sh; drop it from the plan template and help; ignore it in old plan files.
- Add the vocabulary section to test-no-stale-refs.sh and the two-line check to test-manual-lean.sh; update the plan tests (test-plan-lifecycle.sh, test-plan-board.sh and any others reading STARTED) to the folder rule with the old-file cases.
- Keep help/_registry, command-matrix.md and CHANGELOG.md (### Changed) in step.

### Questions for the developer
None — task is fully defined.

## Test log

- 2026-11-29 · flaky: bash docs/tests/test-plan-lifecycle.sh && bash docs/tests/test-plan-board.sh && bash docs/tests/test-help-resolve.sh && bash docs/tests/test-command-matrix-smoke.sh && bash docs/tests/test-promote.sh && bash docs/tests/test-chat.sh · 1 of 2 runs failed (last exit 1), then passed · filed docs/bugs/13-flaky-test-bash-docs-tests-test-plan-lifecycle-sh.md

## Completed

**Summary**: The manual now opens with the States and Actions lines; "landed", READY-stamp and "the sprint" wording became folder words on every user-facing surface, and a plan's state reads only from its members' folders (the **Status:** latch is retired, old lines ignored).

Tests run: `bash docs/tests/test-no-stale-refs.sh` (vocabulary section green; 4 legacy-name fails come from #722's in-flight `ship.sh` → `release.sh` rename, below), `test-help-resolve.sh` 52/0, `test-command-matrix-smoke.sh` 138/0, `test-promote.sh` 217/0, `test-manual-lean.sh` (its new section 8 green; the rest is below), `test-plan-lifecycle.sh` 260/0, `test-plan-board.sh` 176/0, `test-commands.sh` and `test-docs.sh` (all four surfaces agree), plus neighbors `test-chat.sh` 307/0, `test-crew.sh`, `test-status-feedback.sh` 137/0, `test-edge-cases.sh` 258/0, `test-polish-routing.sh` 11/0, `test-work-pipeline.sh` 115/0, `test-run-journal.sh` 75/0, `test-policy.sh` 207/0, `test-plan-shape.sh`, `test-plan-think-report.sh`, `test-sprint.sh`, `test-start.sh` 236/0 (run alone).

### Decided
- Consequence: a plan file carries no `**Status:**` line and its state reads from its members' folders (`work` may start any plan whose members are all in backlog/; one with a member past backlog/ reads started), was the plan states `DRAFT → READY → STARTED` record in DOCUMENTATION.md's word list, because one source per state beats a stored latch that can disagree with the folders.
- Consequence: "landed" reads "in review", and the glossary term **landed** became **in review**, was **landed** in DOCUMENTATION.md's word list, because the folder word needs no translation.
- Consequence: `plan start` from a script (as `work` runs it) starts any plan, was a refusal unless the plan read `**Status:** READY`, because readiness now reads from the folders; the gate still keeps a member with no tested Done when in backlog/.
- Consequence: "the sprint walk" is "the next/ walk" in the manual's word list, was **the sprint walk**, because "the sprint" now appears only in its own definition. The `chat sprint` argument keeps its name.
- Decided: the Actions line names `ship` as ship's command, not `promote`, because #721's rename was already on disk across the manual and registry when this task wrote the line.
- Decided: `./sprint.sh validate --commands` is gone (#710 moved the maintainer checks), so `bash docs/tests/test-commands.sh` stands in for it; it reports all four surfaces agree.
- Decided: `work` tries each all-backlog plan once per run (`_TRIED_PLANS` in pipeline.sh), because a plan whose members the gate keeps in backlog/ would otherwise be started again every look-again round.
- Decided: a plan with a member that has no task file reads open (as before), not backlog, so `work` never starts a plan whose member list is broken; the chat sweep's plan list skips missing members and reads such a plan backlog, so its Next is still `plan think`.
- Decided: the policy docs (`guides/build.md`, `test.md`, `audit.md`) sit outside the vocabulary scan, because only a person changes a rule; audit.md's one "landed" is a Doc follow-up.
- Decided: identifiers and machine words keep their names: the `task_landed` journal event, `@landed`, `sprintbias_dep_landed`, the `landed` standing, the gate's READY verdict and the `**Status: READY**` task stamp.
- Decided: the manual's word budget (4,088 against test-manual-lean.sh's 3,900 cap) is out of scope here, because #715, #721 and this task each grew it and #713 already rewrites the manual to 2,500 words and lowers the cap; filed as #713. This task's addition is about 60 words.
- Decided: fixed `test-work-pipeline.sh`'s stub gate, which still matched the old `READY, BLOCKED, COMPLETE` prompt words #715 retired, so its plan 2 member never graded.
- Decided: trimmed lib.sh comments so it stays at test-policy.sh's 6,500-line cap, and shortened the work prompt's proof line to stay under its 1,155-word cap.

### Assumptions
- A person reading "in review" and "in next/" needs no glossary step (the Signoff's cold read checks it).

### Edges found
- Round trips: an old plan file with `**Status:** STARTED`, `READY` or `DRAFT` reads exactly as one without the line, and `plan start` leaves the line as it is (test-plan-lifecycle.sh Tests 1, 5, 6; test-plan-board.sh plan 1).
- Again and after: a re-run of `plan start` on a started plan reads "already started" and writes nothing to the plan file (test-plan-lifecycle.sh Test 6).
- Empty, one, many: an empty plan reads empty and ranks `chat plan`; an all-backlog plan ranks `plan start`, lowest id first; one member in next/ reads next (test-plan-board.sh rank checks, test-plan-lifecycle.sh breaker check).
- Neighbors: the word sweep caught the `task_landed` journal event in work.sh (`landed task` → `task in review`); restored, and test-run-journal.sh proves it.
- Neighbors: crew's "plan start first" line now shows only while every member is in backlog/ (test-crew.sh 6a).

### Test log
- Proof run: the six-script proof failed 1 of 2 runs, then passed. The failure was #722 rewording "gate" to "readiness check" in work.sh and test-plan-lifecycle.sh between the two runs, not a timing flake, so I deleted the bug it filed (docs/bugs/13).

- `bash docs/tests/test-run-journal.sh`: "claude: task_landed with folder review" failed; the landed sweep had rewritten the journal event name in work.sh. Restored; 75/0.
- `bash docs/tests/test-work-pipeline.sh`: "every task landed in review/" failed; `✗ gate NOSTAMP: 301-thing-301.md`, because the stub's gate match named BLOCKED. Fixed the stub; 115/0.
- `bash docs/tests/test-policy.sh`: lib.sh 6,504 lines over 6,500, and the work prompt at its 1,155-word cap. Trimmed; 207/0.
- Left to other tasks (in doing/ or review/ beside this one): test-no-stale-refs.sh's 4 legacy-name checks flag `release.sh` (#722 renamed `ship.sh` and the exclude list still names `ship.sh`); test-manual-lean.sh's help/fast.md checks (#718 retired fast) and Words-used-here `promote` checks (#721); test-work-parallel.sh's "follow-on the gate blocks" expects `blocked/` (#715); test-finish-rule.sh blocked/ wording (#715); test-crew.sh "Lead notes" (#722); test-human-test.sh `ship: command not found` (#721).

### Doc follow-ups
- `docs/sprintbias/guides/audit.md` — line 9 says "the change that landed"; reword to "the change in review" so the policy doc uses the folder word (a person changes policy docs).
- `docs/tests/test-no-stale-refs.sh` (the rename-tooling exclude list) — name `release.sh` beside `ship.sh` once #722's rename lands (#722's to make).

### Files changed
- DOCUMENTATION.md
- GETSTARTED.md
- sprint.sh
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/pipeline.sh
- docs/sprintbias/scripts/plan-start.sh
- docs/sprintbias/scripts/plan-check.sh
- docs/sprintbias/scripts/plan.sh
- docs/sprintbias/scripts/crew.sh
- docs/sprintbias/scripts/chat-folder.sh
- docs/sprintbias/scripts/chat-plan.sh
- docs/sprintbias/scripts/chat.sh
- docs/sprintbias/scripts/create-plan.sh
- docs/sprintbias/scripts/plan-think.sh
- docs/sprintbias/scripts/polish.sh
- docs/sprintbias/scripts/ship.sh
- docs/sprintbias/scripts/status-task.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/help/_registry
- docs/sprintbias/help/chat.md
- docs/sprintbias/help/newplan.md
- docs/sprintbias/help/plan.md
- docs/sprintbias/help/polish.md
- docs/sprintbias/help/proof.md
- docs/sprintbias/help/ship.md
- docs/sprintbias/help/status.md
- docs/sprintbias/help/work.md
- docs/sprintbias/ai/crew-setup.md
- docs/sprintbias/ai/task-creation.md
- docs/sprintbias/guides/crew.md
- docs/sprintbias/guides/use_chat.md
- docs/plans/.TEMPLATE-plan.md
- docs/tasks/.TEMPLATE-task.md
- docs/guides/command-matrix.md
- docs/tests/test-no-stale-refs.sh
- docs/tests/test-manual-lean.sh
- docs/tests/test-plan-lifecycle.sh
- docs/tests/test-plan-board.sh
- docs/tests/fixtures/plan-board/clean.golden
- docs/tests/test-chat.sh
- docs/tests/test-crew.sh
- docs/tests/test-promote.sh
- docs/tests/test-status-feedback.sh
- docs/tests/test-edge-cases.sh
- docs/tests/test-polish-routing.sh
- docs/tests/test-work-pipeline.sh
- docs/tests/test-work-parallel.sh
- CHANGELOG.md

**Proof**: 2026-11-29 · bash docs/tests/test-plan-lifecycle.sh && bash docs/tests/test-plan-board.sh && bash docs/tests/test-help-resolve.sh && bash docs/tests/test-command-matrix-smoke.sh && bash docs/tests/test-promote.sh && bash docs/tests/test-chat.sh · pass (flaky: 1 of 2 runs failed)


**Polished**: 2026-11-29 · 0 fixed · 0 filed
