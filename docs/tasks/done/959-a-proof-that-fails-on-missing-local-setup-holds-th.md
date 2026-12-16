# Task 959: A proof that fails on missing local setup holds the task and names the setting, with no repair round

**Feature**: none
**Created**: 2026-12-14
**Plan**: 75
**From plan**: none
**Depends on**: none
**Dependents**: 963, 966
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-landing.sh
**Refined**: 0
**Reworked**: 0

## Problem

`_proof_step` in `work.sh` sends every failing proof to one repair session, then runs the proof again. A failure from missing local setup is one no code change can fix. A client's #222 failed its proof on `SEED_PASSWORD is not set. Add SEED_PASSWORD=local_seed_password to api/.env.`, then spent an 11-minute repair session and a 7-minute second proof, and was held in doing/ as failed with a generic reason. Its code was fine. Local settings and secrets are the person's to set, so the person needs the setup line, at once.

## Done when (automated)

- [x] Goal (a proof that fails on missing local setup is recognized): one `flaky-lib.sh` function, beside `sprintbias_tail_block`, reads a proof's failure lines (the file `_step_proof` writes) and prints the line that names missing local setup: an unset or required variable (`X is not set`, `X is required`), `command not found`, a refused connection, no simulator or device. It prints nothing for an assertion, a compile error, a crash, or a missing or empty file. A unit case calls it on each kind. `bash docs/tests/test-work-landing.sh`
- [x] Goal (held with the missing setting named, no repair it cannot win): a proof that fails on a setup line gets no repair round: the task stays in doing/ held, its result line names the setup line, and the next command is `./sprint.sh proof <id>` once the setting is in place. A re-run of `work <id>` on that held task runs the proof first with no worker session: passing, it lands in review/; still failing on setup, it is held the same way with no repair round and no session (the stub CLI's call count for that id stays unchanged). `bash docs/tests/test-work-landing.sh`
- [x] A proof that fails any other way still gets its one repair round (the existing "failing proof: one repair round" check passes unchanged). `bash docs/tests/test-work-landing.sh`

## Signoff (human)

None — the scripts prove it.

## Notes

- Decided: a short fixed list of phrasings, read from the failure lines only, because a false match costs one skipped repair the person sees named, and a miss costs only today's behavior.
- Decided: the hold reuses the unproven hold in doing/ with the setup line as its reason, so no new folder or state word.
- Decided: the detector lives in `flaky-lib.sh`, not `lib.sh`, because that file already owns reading failure lines (`sprintbias_tail_block`, the rerun rules) and `work.sh` sources it for `_step_proof`; `lib.sh` loads in every command.
- Decided: the setup hold stamps the same `_UNPROVEN_WHY` reason words (`work.sh:283`) with the setup line after them, because `_held_for_tests` and the doing/ sweeps then resume it with no new branch, and a passing `./sprint.sh proof <id>` already prints the `work <id>` that lands it (`proof.sh:215`).
- Decided: a re-run of a task held on setup runs its proof with no worker session first (in `_work_task`, beside the `sprintbias_proven_complete` branch), because today a held task that is not yet proven gets a resume session (`_work_sessions`), and the code was fine: only the setting was missing. A proof that now fails some other way goes through the normal landing (one repair round).
- Decided: the setup reason reads `its **Tests** failed on local setup: <the setup line>`, because it keeps `_UNPROVEN_WHY` as its prefix (so `_held_for_tests` matches) and `on local setup` is the marker `_work_task` reads for the no-session re-run.
- `help work`'s landing paragraph and the manual's proof sentence say it in one line each.
- #897 (plan 68) also changes `work.sh`; their Touching lines keep a run from building both at once, and whichever lands second reads the other's change, so neither waits on the other.
- Source: client feedback on plan 4 (2026-12-14): "Read the failure before repairing. If the failing output is about missing setup, hold the task and say what's missing, with no repair round."

## References

docs/sprintbias/scripts/work.sh (`_proof_step`, `_step_proof`, `_proof_nudge`)
docs/sprintbias/scripts/flaky-lib.sh (`sprintbias_tail_block`: the failure lines; the new function's home)
docs/sprintbias/help/work.md (landing), DOCUMENTATION.md (the repair round)

## Grounding

**Touching:** docs/sprintbias/scripts/flaky-lib.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/help/work.md, DOCUMENTATION.md, docs/tests/test-work-landing.sh, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/proof.sh, docs/tests/lib-work-landing.sh, docs/tests/lib-work-stub.sh

**Sources:** `DOCUMENTATION.md` (the manual's repair-round sentence), `docs/sprintbias/help/_registry` (command catalog; `help/work.md` is the work page, no new command or flag), `docs/guides/running-tests.md` (how we prove work)
**Standards:** None — no design calls (the hold reuses the existing doing/ hold, its result line and next-command form).
**Terms:**
- None.
**Conflicts:**
- `DOCUMENTATION.md` line 165 and `help/work.md` lines 63 and 77 say every failing proof gets one repair round → the work updates each in the same task with the setup exception, in one line each (descriptive sources, build.md ## Docs in step).
- The task's first draft let a re-run of a setup-held task start a worker resume session (`_work_task` → `_work_sessions`) → decided above: proof first, no session.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `flaky-lib.sh` has `sprintbias_tail_block` (failure lines) and the rerun helpers; no setup detector.
- `work.sh` `_step_proof` writes `proof-fail-NAME` (failing command plus tail block); `_proof_step` sends every failure after a clean end to one repair round (`_proof_nudge`), then holds via `.unproven-NAME-PID` → `_hold_unproven` with the reason `its **Tests** failed after one repair round: <cmd>`.
- `_work_task` lands a held task with no session only once `sprintbias_proven_complete`; an unproven held task gets a resume session.
- `test-work-landing.sh` Test 9 covers the one repair round ("failing proof: one repair round"); no setup case.

### Remaining work
- Add the setup-line detector to `flaky-lib.sh`, with a unit case per kind (unset/required variable, `command not found`, refused connection, no simulator/device; and assertion, compile error, crash, empty/missing file print nothing).
- In `_proof_step`, read `proof-fail-NAME` with the detector; on a setup line skip the repair round and hold in doing/ with `its **Tests** failed on local setup: <line>`, next command `./sprint.sh proof <id>`.
- In `_work_task`, a task held on local setup runs its proof with no session: pass lands it, setup failure holds it again.
- Landing cases in `test-work-landing.sh`: first hold, re-run held again with no session, re-run landing once fixed; the existing repair-round check unchanged.
- One line each in `help/work.md` and `DOCUMENTATION.md`; a `### Changed` bullet in `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: A harness proof that fails on missing local setup now skips the repair round and holds the task in doing/ with the setup line named and `./sprint.sh proof <id>` as the next command, and a re-run of `work <id>` reruns that proof with no session.

### Decided
- Decided: the detector is `sprintbias_setup_line FILE` in `flaky-lib.sh`, printing the first matching failure line trimmed to 200 characters, because one named line is what the person needs and a long log line would flood the result line.
- Decided: an unset variable counts when its name is in capitals, and a required one only when the name is shaped like an environment variable (`$X`, an underscore, or `env` on the line), because `name is required` and `ID is required` are validation messages a test checks, not missing setup. (Breaker: was capitals alone for both, which took `Error: ID is required` for setup.)
- Decided: a failing test's own title line (`●`, `✕`, `✗`, `×`, `not ok`, `FAIL`, `--- FAIL`, `1) `) never counts, and `no device` needs `no` as a word, because a test named `throws when API_KEY is not set` is an assertion and must keep its repair round. (Breaker addition.)
- Decided: a line that says `assert` or `expected` never counts, because a test that checks an error message (`expected "API_KEY is not set"`) is an assertion, and a false match would cost that task its repair round.
- Decided: `_proof_step` carries the setup line as the second line of `.unproven-NAME-PID`, because `_hold_unproven` already reads that file and the run's cleanup trap already removes it, so no new marker file is needed.
- Decided: the hold's Reason is `its **Tests** failed on local setup: <line>` (`_SETUP_WHY`), and `_held_on_setup` reads it in `_work_task`, the doing/ resume listing, the run recap and `Next:`, because the Notes chose those words as the marker.
- Decided: a session that ended early and whose proof fails on setup keeps today's `_fail_unproven` hold, because no repair round runs after an early end anyway, so there is nothing to skip.
- Consequence: a task held on local setup ends the run with `Next: ./sprint.sh proof <id>   # once the setting is in place` and its recap line points at proof, was `./sprint.sh work <id>   # resume what did not finish`, because rerunning work first would only repeat the failing proof; a passing proof then prints the `work <id>` that lands it.

### Edges found
- false match: a test asserting on a setup message (`AssertionError: expected "API_KEY is not set"`) must still get its repair round; skipped by the assert/expected rule.
- false match: a lower-case validation message (`Error: name is required`) is not setup; skipped by the capitals rule.
- test wording: the hold line itself says "no repair round", so a test that checks no round ran has to match the round's marker `Proof: repair round`.
- false match (breaker, fixed): a failing test's title naming a setup message (`● config › throws when API_KEY is not set`, `not ok 3 errors when DATABASE_URL is required`, `✕ … when no devices`) held the task with no repair round.
- false match (breaker, fixed): a capitals validation field (`Error: ID is required`), a word ending in no (`casino devices`) and a non-Xcode `no destination` read as setup.
- miss (breaker, fixed): `error: no devices/emulators found` was not named.

### Checks run
- `bash docs/tests/test-work-landing.sh`: 98 passed, 0 failed (Test 9 unchanged and passing; new Test 10).
- `bash docs/tests/test-commands.sh`: every command fully surfaced. `bash docs/tests/test-docs.sh`: no flag drift.
- `shellcheck -x` on `work.sh` and `flaky-lib.sh`: no new warnings on the changed lines.

### Tests added
- `test-work-landing.sh` Test 10, detector cases: guards that `sprintbias_setup_line` names an unset or required variable, `command not found`, a refused connection (ECONNREFUSED and in words), no simulator, no device, and prints nothing for an assertion, an assertion that quotes a setup message, a compile error, a crash, a lower-case validation message, and an empty or missing file.
- Test 10, landing cases: guards that a setup failure is held in doing/ after one worker session with no repair round, the line in its Reason and result line, and `Next: ./sprint.sh proof 200`; that a re-run still failing is held again with no session and no repair round; and that a re-run once the setting is in place lands in review/ proven, with no session and the hold removed.

### Files changed
- docs/sprintbias/scripts/flaky-lib.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/help/work.md
- DOCUMENTATION.md
- docs/tests/test-work-landing.sh
- CHANGELOG.md

### Rules checked
- Prove each Done when line with the fewest, fastest checks — pass (docs/tests/test-work-landing.sh:257)
- Each check fails when the behavior breaks — fail, fixed: the detector cases missed test titles and capitals validation fields (docs/tests/test-work-landing.sh:281)
- Each test sets up what it needs, no local .env — pass (docs/tests/test-work-landing.sh:298)
- Each test case names the failure it guards — pass (docs/tests/test-work-landing.sh:281)
- Scratch and probes in the scratch folder — pass (docs/tmp/scratch/break-959/)
- Edge cases: round trips, again and after, empty/one/many, neighbors — pass (docs/tests/test-work-landing.sh:318)
- Each Decided: line holds up — fail, fixed: the capitals rule re-decided (docs/sprintbias/scripts/flaky-lib.sh:59)

**Breaker**: 38 cases tried · 3 fixed · 0 filed · $1.05

**Proof**: 2026-12-14 · bash docs/tests/test-work-landing.sh · pass
