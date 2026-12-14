# Task 895: Proof stops rerunning a failure that repeats, and names a failure another task caused

**Feature**: none
**Created**: 2026-12-11
**Plan**: 67
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-proof-command.sh
**Refined**: 0
**Reworked**: 0

## Problem

Proof reruns a failing command up to PROOF_RERUNS (2) more times to catch a flaky test. In a client project, #182 left a counting bug in the shared `docs/tests/ios_test.sh`; #179's proof then ran the 7-minute iOS script three times and failed each time on #182's check: 23 minutes, and the next iOS task would have paid the same. A failure that repeats with the same failing lines is deterministic, and one in a check another doing/ task is changing is that task's to fix.

## Done when (automated)

- [x] Proof compares the failing lines (`sprintbias_tail_block`) of each failed run; when a rerun fails with the same lines as the run before it, proof stops rerunning, fails, and logs the failure as deterministic in ## Test log and its output. Reruns continue only while the failure lines differ, until a run passes or PROOF_RERUNS is spent. `bash docs/tests/test-proof-command.sh` drives a stub that fails the same way every run and sees 2 runs, not 3, with "deterministic" in ## Test log; a stub that fails once then passes still takes the flaky path (flaky Proof line, flaky bug); a stub whose failure lines change each run still reruns up to PROOF_RERUNS.
- [x] When the failed command or a failing line names a file that another task in doing/ declares (its **Touching:** line or its ### Files changed list, read through `sprintbias_declared_files`), proof does not rerun, fails, and names that task in its output and in ## Test log ("fails in docs/tests/x.sh, which #182 is changing"). The task's own declarations never count, and a file no other doing/ task declares keeps the rerun rule. `bash docs/tests/test-proof-command.sh` covers: another doing/ task touching the failing script (1 run, task named), the same file declared only by the task itself (normal reruns), and a task in review/ declaring it (normal reruns).
- [x] `help proof` states the rerun rule in one line (same failure twice stops; a file another doing/ task changes stops with that task named), and `--dry-run` prints it. `bash docs/tests/test-proof-command.sh` asserts the help line and the dry-run line; `bash docs/tests/test-docs.sh` stays green.

## Signoff (human)

None: the shell tests prove every outcome.

## Notes

- Decided: two identical failures prove a deterministic failure, because a flaky test rarely fails the same lines twice and each rerun of a slow script costs minutes.
- Decided: the other task is named and this task stays unproven; fixing another task's file in place stays the worker's choice under build.md's fix-in-place rule.
- Decided: the comparison lives in `sprintbias_run_reruns` (flaky-lib.sh), so every caller gets it; polish calls it with 0 reruns, so polish is unchanged.
- Decided: the other-task check runs after the first failure and reads the failed command text plus the failing lines, because in the client case (#179 running `docs/tests/ios_test.sh`, which #182 changed) the command itself names the file.
- Decided: the existing flaky.sh stub in `docs/tests/lib-proof-command.sh` prints the same lines every failed run, so tests that expect three runs or a pass after two failures switch to a stub (or flag) that prints its run number among the failing lines; "fails on every run" now expects 2 runs.
- Decided: `docs/guides/command-matrix.md` (the proof row) and CHANGELOG.md (### Changed) move in step in this task.

## References

docs/sprintbias/scripts/proof.sh
docs/sprintbias/scripts/flaky-lib.sh
docs/sprintbias/help/proof.md
docs/tests/test-proof.sh

## Grounding

**Touching:** docs/sprintbias/scripts/flaky-lib.sh, docs/sprintbias/scripts/proof.sh, docs/sprintbias/help/proof.md, docs/tests/test-proof-command.sh, docs/tests/lib-proof-command.sh, docs/guides/command-matrix.md, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/polish-lib.sh
**Sources:** `docs/sprintbias/help/_registry` (command catalog; the proof help page), `docs/guides/command-matrix.md` (proof row), `docs/guides/running-tests.md` (test ladder), `CONTRIBUTING.md` (change steps)
**Standards:** `docs/sprintbias/guides/test.md` → ## Edge cases and ## Proving work, for the rerun cases; `docs/sprintbias/guides/doc-style.md` for the help line.
**Terms:**
- None.
**Conflicts:**
- The task named `bash docs/tests/test-proof.sh`, but proof's rerun and flaky cases live in `docs/tests/test-proof-command.sh` (split from test-proof.sh, task 583) → Done when and **Tests** cite test-proof-command.sh.
- The shared flaky.sh stub repeats identical failure lines, so the existing "fails on every run: 3 runs" and "fails twice then passes" cases read as deterministic under the new rule → those cases move to a stub whose lines change per run, and "fails on every run" expects 2 runs.
- `docs/guides/command-matrix.md` describes the proof rerun rule without the new stops → updated in this task.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `sprintbias_run_reruns` (flaky-lib.sh) reruns until a pass or 1+RERUNS runs, stopping early only on a hang; it keeps only the last `SB_FAIL_TAIL` and never compares runs.
- proof.sh logs "failed all N runs" and reads no other task's files.
- `sprintbias_declared_files FILE all` (lib.sh) already returns Touching (T) and Files changed (F) paths, ready for the other-task check.
- help/proof.md's Rerun bullet and the dry-run line state the plain rerun count only.

### Remaining work
- flaky-lib.sh `sprintbias_run_reruns`: compare each failure's tail with the previous one; stop on a match and set a flag (e.g. SB_SAME) proof reads.
- proof.sh: after a first failure, match the command and failing lines against other doing/ tasks' declared files; stop and name the task; log "deterministic" or "fails in X, which #N is changing" in ## Test log and output.
- help/proof.md rerun line and dry-run text; command-matrix.md proof row; CHANGELOG.md bullet.
- test-proof-command.sh / lib-proof-command.sh: a varying-lines stub, the cases in Done when, and the updated run counts.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Proof now stops rerunning when a rerun fails with the same failure lines as the run before (logged deterministic), and stops at once, naming the task, when the failing command or its failure lines name a file another doing/ task declares. Tests run: `bash docs/tests/test-proof-command.sh` (192 pass), plus neighbors `test-proof-command-lock.sh`, `test-polish-routing.sh`, `test-proof.sh`, `test-docs.sh`, `test-commands.sh`, `test-policy.sh`, all green.

### Decided

- Decided: the repeat compare and the other-task stop both live in `sprintbias_run_reruns` (flaky-lib.sh); proof hands in the other-task check as a function name (`SB_RERUN_OWNER=owner_of`), so the lib stays free of task-folder reads and polish (0 reruns, no hook) is unchanged, because one loop owns every rerun decision.
- Decided: the other-task check runs once, after the first failure, and before the PROOF_RERUNS limit, so the task is named even with reruns off, because naming who changes the file is the useful part of the message.
- Decided: a declared path counts only as a whole path in the command or failure lines (the project root prefix and a leading `./` are dropped first; the neighbor characters must not extend the name), because a bare substring would blame `lib.sh` for `docs/sprintbias/lib.sh` or `shared.sh` for `shared.shx`.
- Decided: a file both this task and another doing/ task declare still names the other task, because the task's own declarations never count and the client case (#179 running `ios_test.sh`, which #182 changed) may well have both tasks touching the shared test script.
- Decided: shared append-only files (PARALLEL_SHARED_FILES, CHANGELOG.md by default) and task files under docs/tasks/ never count, because `sprintbias_declared_files` already drops the shared ones and a task file is no test's subject.
- Decided: `flaky.sh` gains an optional `vary` argument that adds the run number to its failure lines, and `race.sh` names its slot, so the existing cases that expect three runs or a pass after two failures keep their meaning.

### Edges found

- Neighbors: `race.sh` in the two-tasks-at-once case printed nothing on its failures, so one task taking both failing slots would now read as deterministic; it names its slot.
- Malformed: a command naming `docs/tests/shared.shx` does not match a declared `docs/tests/shared.sh`.
- Empty: PROOF_RERUNS=0 still runs the other-task check and names the task.

### Files changed

docs/sprintbias/scripts/flaky-lib.sh
docs/sprintbias/scripts/proof.sh
docs/sprintbias/help/proof.md
docs/tests/test-proof-command.sh
docs/tests/lib-proof-command.sh
docs/guides/command-matrix.md
CHANGELOG.md

New tests guard: "#895 fails the same way every run" (the client's 23-minute triple run of a steady iOS failure), "#895 failure lines change each run" (a varying failure keeps its reruns), "#895 a failure in a file another doing/ task changes" (#179 rerunning #182's broken `ios_test.sh`; review/ and self-declared cases keep reruns), and the help and dry-run rule lines.

**Proof**: 2026-12-13 · bash docs/tests/test-proof-command.sh · pass

**Breaker**: 22 cases tried · polish

**Polished**: 2026-12-13 · 8 fixed · 0 filed
