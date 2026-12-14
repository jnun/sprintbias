# Task 888: The harness runs each task's tests; the worker builds, checks its pieces and fixes

**Feature**: none
**Created**: 2026-12-11
**Plan**: 67
**From plan**: none
**Depends on**: 906
**Dependents**: 890, 894, 904, 907
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-landing.sh, bash docs/tests/test-work-landing-route.sh, bash docs/tests/test-policy.sh, bash docs/tests/test-docs.sh
**Refined**: 0
**Reworked**: 0

## Problem

The test sequence lives in the agent's instructions, and the agent follows it unevenly. Workers in a client project ran the whole `ios_test.sh` (builds plus every unit test on a simulator) 4–13 times per task and `api_pytest.sh` 6–12 times. Others backgrounded `./sprint.sh proof`, ended with no JSON result, and were resumed again and again (#182, #226, #246, 40 minutes on one task). Prompt text competes with whatever the project's own instruction files and memory teach, and a badly set-up project pulls the agent away from it. The sequence must belong to the harness: the worker builds and checks each piece with the targeted commands the harness gives it; the harness runs the proof at landing and sends the failures back for a fix.

## Done when (automated)

- [x] The work prompt lists, by exact command, the targeted checks for the task: each **Tests** entry as written, and for an entry that is the whole-codebase command (TEST_SUITE or the map's **Test:** command) the map's **Test one:** form beside it when the map has that line. The batch prompt does the same per member. The prompt's test section is three numbered steps: build each Done when item and run its targeted check as soon as it is built; fix each failure and rerun that check; end with the JSON result, and the harness runs the proof. `bash docs/tests/test-policy.sh` checks the three steps and that the prompt no longer asks the worker to run `./sprint.sh proof`.
- [x] Landing's Proof step always runs `./sprint.sh proof <id>` itself, with the run's TEST_TIMEOUT and no AI, whether or not the session wrote a Proof line; the step is bounded by proof's own per-run TEST_TIMEOUT, not BREAK_TIMEOUT. `bash docs/tests/test-work-landing.sh` sees the step run on a stub session that wrote a Proof line and on one that did not.
- [x] A failing harness proof sends one repair round with the failing command and its failure lines (the same shape as the Checks repair), then reruns proof; still failing, the task is held in doing/ with the failure under ## Test log. `bash docs/tests/test-work-landing.sh`
- [x] A session that ends with no JSON result while its task has ## Completed and every Done when ticked goes to the Proof step, never to a resume. `bash docs/tests/test-work-landing-route.sh`
- [x] `test.md` ## Test loop states the same three steps and drops "Build the smallest testable outcome first, then grow it" and "Re-run until green"; `sprintbias_proof_rule harness` and the work handoff text (`sprintbias_split_rule`, `sprintbias_handoff_steps work` and `batch`) name the harness proof, while `sprintbias_proof_rule` with no argument (crew.sh, work-emit.sh) keeps the agent-run `./sprint.sh proof <id>` step. `bash docs/tests/test-policy.sh`.
- [x] help/work.md's Landing steps and DOCUMENTATION.md's **Test loop** line describe the harness proof and its one repair round. `bash docs/tests/test-docs.sh`

## Signoff (human)

## Notes

- Decided: targeted checks run as each piece is built, because a wrong piece cascades into later tasks and costs more to find there; the harness lists them so the worker never has to choose.
- Decided: the harness runs the proof, because a command the harness runs happens every time, whatever the project's instruction files or memory say, and a long proof no longer meets the agent's command limit.
- Decided: one repair round on a failing proof, matching Checks and New files, because agents fix their own glitches before a person is asked.
- Consequence: workers no longer run `./sprint.sh proof`, was the last step of every task, because the harness owns it.
- Decided: the **Test one:** form is read from the map when the line exists, and entries run as written otherwise, because #890 (which adds the line to the map format) depends on this task; this task needs only the line reader.
- Decided: `sprintbias_proof_rule` takes a `harness` argument for work's prompts, and crew.sh and work-emit.sh keep the agent-run proof, because those paths have no harness landing step to prove the task.
- Decided: the Proof step runs outside BREAK_TIMEOUT, bounded by proof's own TEST_TIMEOUT per run, because a slow but healthy proof must not read skipped.
- Decided: the in-run route only (a session that ends without its JSON result) is in scope; a proven task held in doing/ by an older stamp is #894, which depends on this task.
- Field cases: client project `work plan 4 --fast`, tasks 172 and 218–227 (counts above); #182, #226, #246 ended "incomplete" waiting on proof.

## References

docs/sprintbias/scripts/work.sh (_task_prompt, _batch_prompt, _post_land, _step_proof, _done_in_doing, _route_result)
docs/sprintbias/lib.sh (sprintbias_proof_rule, sprintbias_handoff_steps, sprintbias_tests_entries)
docs/sprintbias/guides/test.md (## Test loop)
docs/sprintbias/scripts/proof.sh (TEST_TIMEOUT, PROOF_RERUNS)
docs/sprintbias/help/work.md (Landing steps), DOCUMENTATION.md (**Test loop**)
docs/tests/test-work-landing.sh, docs/tests/test-work-landing-route.sh, docs/tests/test-policy.sh

## Grounding

**Touching:** docs/sprintbias/scripts/work.sh, docs/sprintbias/lib.sh, docs/sprintbias/guides/test.md, docs/sprintbias/help/work.md, DOCUMENTATION.md, docs/tests/test-work-landing.sh, docs/tests/test-work-landing-route.sh, docs/tests/test-policy.sh, docs/tests/lib-work-landing.sh, docs/tests/test-proof.sh, docs/tests/test-work-landing-path.sh, docs/tests/test-manual-lean.sh, docs/tests/lib-work-parallel.sh, docs/tests/test-work-plan-close.sh, CHANGELOG.md
**Uses:** docs/sprintbias/scripts/proof.sh, docs/sprintbias/scripts/work-lib.sh, docs/tests/lib-work-landing.sh, docs/sprintbias/scripts/crew.sh, docs/sprintbias/scripts/work-emit.sh
**Sources:** `docs/guides/running-tests.md` (how we prove work), `DOCUMENTATION.md` (product manual), `docs/sprintbias/help/_registry` (command catalog; help/work.md), `CONTRIBUTING.md` (change steps: prompt fragments in lib.sh)
**Standards:** `CONTRIBUTING.md` → ## Making a change step 3 (a lib.sh prompt fragment carries the output contract and a `sprintbias_policy` line; the judgment lives once in test.md), `docs/sprintbias/guides/doc-style.md` → ## Instructions (#906: numbered steps, exact commands, positive form)
**Terms:**
- None.
**Conflicts:**
- The task cited the map's **Test one:** form from #890, but #890 depends on this task → read the line when the map has it, entries as written otherwise; no dependency on #890.
- `sprintbias_proof_rule` is shared with crew.sh and work-emit.sh, which have no harness landing → a `harness` argument for work only; the default keeps the agent-run proof.
- `_step` bounds every landing step at BREAK_TIMEOUT (2400 s), shorter than a proof whose runs each get TEST_TIMEOUT → the Proof step is bounded by proof's own TEST_TIMEOUT.
- `test-policy.sh` caps the proof rule at 181 words and the work prompt below 1155 words → #906 removes the caps; this task waits on it.
- help/work.md Landing steps and DOCUMENTATION.md's **Test loop** describe the worker's own proof → updated in this change.
- `test.md` is a governing policy doc (worker rules: a rule change is a Doc follow-up), but this task's own Done when names the exact ## Test loop change → made here, recorded as a Consequence.
- `test-policy.sh` "each rule sentence lives in one fragment or guide" forbids the prompt repeating test.md word for word → the prompt and test.md state the same three steps in different sentences.
- `test-proof.sh`, `test-work-landing-path.sh` and `test-manual-lean.sh` assert the worker-run proof, the six-step loop phrase and "the worker proved it" → updated to the harness proof in this change.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `_task_prompt`/`_batch_prompt` embed `sprintbias_proof_rule`, which tells the worker to run `./sprint.sh proof <id>`; no per-task list of targeted checks.
- `_post_land` skips the Proof step when the worker already wrote a Proof line ("the worker proved it"); `_step_proof` has no repair round; `_step` bounds it at BREAK_TIMEOUT.
- `_work_task` resumes with `_NUDGE` on any missing JSON result, even with ## Completed present; `_run_completed` rejects a `none` verdict.
- test.md ## Test loop still holds "Build the smallest testable outcome first, then grow it" and "Re-run until green"; `sprintbias_split_rule` and `sprintbias_handoff_steps work` tell the worker to run proof.
- proof.sh already honors TEST_TIMEOUT and PROOF_RERUNS from the environment.

### Remaining work
- Work prompt (solo and batch): list the targeted checks by command; three numbered test steps; drop the worker's proof step (`sprintbias_proof_rule harness`).
- `_post_land`: always run `_step_proof`, bounded by TEST_TIMEOUT; on failure one repair round with the failing command and lines (shape of `_checks_nudge`), rerun proof; still failing, hold in doing/ with ## Test log.
- `_work_task`/`_run_completed`: a session with no JSON result whose task has ## Completed and every Done when ticked goes to landing, no resume.
- test.md ## Test loop, handoff text, help/work.md, DOCUMENTATION.md, CHANGELOG.md in step.
- Tests in test-work-landing.sh, test-work-landing-route.sh, test-policy.sh.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `work` now runs every task's proof itself at landing (with one repair round on a failure and a hold in doing/ if it still fails), and the work prompt lists the task's targeted checks and gives three test steps in place of the worker's own proof step.

Tests run: `bash docs/tests/test-work-landing.sh`, `bash docs/tests/test-work-landing-route.sh`, `bash docs/tests/test-policy.sh`, `bash docs/tests/test-docs.sh`; neighbors whose assertions this change moves: `test-proof.sh`, `test-work-landing-path.sh`, `test-manual-lean.sh`, `test-edge-cases.sh`, `test-edge-cases-caps.sh`, `test-work-parallel.sh`, `test-work-plan-close.sh`, `test-work-forks.sh`, plus every other `test-work-*`, `test-proof*`, `test-crew*`, `test-dep-work*` script.

### Decided
- Consequence: workers no longer run `./sprint.sh proof`; the harness runs it at landing on every task with **Tests** checks, was the worker's last step, because a harness step happens every time whatever the project's own instructions say.
- Consequence: a task whose harness proof still fails after its one repair round stays in doing/ stamped failed (`its **Tests** failed after one repair round: <cmd>`) and the next `work` resumes it, was "lands in review/, unproven", because the Done when holds it; it departs from "Only a failure still unexplained lands without **Proof**" in `docs/sprintbias/guides/test.md`, which this task's own Done when removes.
- Consequence: `test.md` ## Test loop now states the three steps (build and check each piece, fix and rerun, end; the harness proves), was "Build the smallest testable outcome first, then grow it" and "Re-run until green", because the task's Done when names that change; it departs from "governing sources stay as written" in the worker rules, and the person's own Done when is the rule change.
- Decided: a task with no **Tests** checks skips the Proof step with "no **Tests** checks to run" and lands as before (proven only if the worker wrote a line), because proof.sh has no command to run and holding every Tests-less task would strand person-signoff work.
- Decided: the repair round and the hold apply only after a clean session end; an early end (crash, timeout) keeps its existing path (`_fail_unproven`), because a crashed session is resumed, not repaired.
- Decided: a held task runs no Files, New files, Checks or Breaker step, because it is not landing and those steps would spend an AI session on code that fails its own tests.
- Decided: "every Done when ticked" needs at least one ticked item and none open, because a task with no checkboxes gives no evidence the write-up is whole; it keeps its one resume.
- Decided: the map's **Test one:** line is read from ## Commands by a new `sprintbias_map_command KEY` (lib.sh), and a **Tests** entry counts as the whole suite when it equals TEST_SUITE or the map's **Test:** after dropping a leading bash/sh and ./, because work.sh does not load polish-lib.sh and the two spellings must compare equal.
- Decided: the prompt's three steps and test.md's three steps use different sentences for the same steps, because `test-policy.sh` keeps each rule sentence in one fragment or guide.
- Decided: the harness rule keeps the `Test loop:` lead, because test stubs across the suite key their worker on it.
- Decided: the repair round's failure lines are proof.sh's test output with its own ▸/✗/⚠ lines left out, read through `sprintbias_tail_block` (flaky-lib.sh, sourced in a subshell), because that is the same failure excerpt proof writes to ## Test log.
- Decided: `test-work-plan-close.sh` Test 10's seeded bug now shows only once the suite has started, and `lib-work-parallel.sh` s2c expects #264 (a missing Tests script) held, because the harness proof now catches both at landing; each test still guards what it guarded.

### Edges found
- again: a worker's own Proof line is replaced by the harness line (proof.sh rewrites it); the stale-line drop for sent-back tasks still runs first.
- empty: no **Tests** line, or only prose / a folder, gives no check, so the Proof step skips and the prompt asks the worker to name its scripts.
- malformed: a **Tests** script that does not exist fails proof (exit 127), gets its repair round, then holds the task.
- neighbors: a task the worker moved to review/ itself is proven there; held, it moves back to doing/.
- time: a proof slower than BREAK_TIMEOUT passes (Proof runs unbounded by `_step`; proof.sh stops each run at TEST_TIMEOUT).
- process cost: the checks list and Proof skip read **Tests** without subshells, so `test-work-forks.sh` stays under its process limit (316 ≤ 318). Under a loaded parallel sweep it read 321 once: the known flake, bug #25.

### New tests (what each guards)
- `test-work-landing.sh` Test 9: workers that skipped, repeated or backgrounded proof (client tasks 182, 226, 246); a slow proof read skipped at BREAK_TIMEOUT; a failing proof landed unproven with no fix tried.
- `test-work-landing-route.sh` Test 14: sessions with ## Completed and every item ticked but no JSON result were resumed again and again.
- `test-policy.sh` harness block: the prompt kept asking the worker to run `./sprint.sh proof`; the checks list and **Test one:** form.

### Files changed
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/lib.sh
- docs/sprintbias/guides/test.md
- docs/sprintbias/help/work.md
- DOCUMENTATION.md
- CHANGELOG.md
- docs/tests/test-work-landing.sh
- docs/tests/test-work-landing-route.sh
- docs/tests/test-policy.sh
- docs/tests/lib-work-landing.sh
- docs/tests/test-proof.sh
- docs/tests/test-work-landing-path.sh
- docs/tests/test-manual-lean.sh
- docs/tests/lib-work-parallel.sh
- docs/tests/test-work-plan-close.sh

**Proof**: 2026-12-11 · bash docs/tests/test-work-landing.sh; bash docs/tests/test-work-landing-route.sh; bash docs/tests/test-policy.sh; bash docs/tests/test-docs.sh · pass

**Breaker**: 22 cases tried · polish

**Polished**: 2026-12-13 · 8 fixed · 0 filed
