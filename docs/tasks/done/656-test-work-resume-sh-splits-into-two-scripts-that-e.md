# Task 656: test-work-resume.sh splits into two scripts that each run under 100 s

**Feature**: none
**Created**: 2026-11-24
**Docs**: none
**Plan**: 45
**From plan**: 44
**Depends on**: 639, 648, 658
**Held**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-resume.sh, docs/tests/test-work-landing.sh
**Refined**: 0
**Reworked**: 0

## Problem

`test-work-resume.sh` is the slowest script in the suite (120 to 190 s, 847
lines, Tests 1 through 9). It sets the suite's floor, and its Ctrl-C checks
failed once when nine scripts ran beside it. A task that touches only the
landing path still has to run all of the resume cases to prove itself.

## Done when (automated)

- [x] The cases split by subject into two scripts: resume and stall (Tests 1–5h)
  in `test-work-resume.sh`, and run cleanup, timeouts and the landing path
  (Tests 6–9) in a new `test-work-landing.sh`. Each runs under 100 s alone
  (`time bash docs/tests/test-work-resume.sh`, `time bash docs/tests/test-work-landing.sh`).
- [x] No check is lost: the two scripts' PASS counts add up to the count before
  the split, 248 on 2026-11-24 plus any checks 639, 648 and 658 add, with 0
  failed (`bash docs/tests/test-work-resume.sh`, `bash docs/tests/test-work-landing.sh`).
- [x] `bash docs/tests/run-all.sh` picks up the new script, and the tasks that
  name Tests 6–9 in **Tests** point at the new script where they are still
  open.
- [x] Each script's header comment lists only its own Tests, and the
  `docs/guides/provider-reality.md` rows that cite `test-work-resume.sh`
  Test 6 and Test 9 (KK-19c, KK-19d) cite `test-work-landing.sh`
  (`grep -n 'test-work-landing' docs/guides/provider-reality.md`).

## Signoff (human)

None — the two scripts and run-all prove everything.

## Notes

- Shared setup (stub CLI, sandbox) moves into a small sourced helper only if
  both scripts need it. Copying ten lines is fine.
- Grep open tasks and `docs/guides/running-tests.md` for `test-work-resume.sh`
  Test 6–9 references.
- Decided: the check-count baseline is the count measured before the split
  (248 passed, 0 failed, 118 s on 2026-11-24), not the 244 first written,
  because the script has grown since and 639, 648 and 658 add Test 6 checks
  before this task runs.
- Decided: this task waits on 639, 648 and 658, because all three edit
  Test 6 in `test-work-resume.sh`; splitting after they land avoids a move
  that collides with their edits.
- Decided: the dated history entry in `provider-reality.md` (2026-10-27,
  #382) keeps its old script name, because it records what ran then; only the
  KK-19c and KK-19d rows, which say where the proof lives now, change.

## References

docs/tests/test-work-resume.sh
docs/tests/run-all.sh
docs/guides/running-tests.md
docs/guides/provider-reality.md
docs/project.md

## Grounding

**Sources:** `docs/guides/running-tests.md` (unit-script contract, run-all discovery), `docs/guides/provider-reality.md` (KK-19c and KK-19d cite the proof script), `docs/project.md` (Known edges names the Ctrl-C case)
**Standards:** `docs/guides/running-tests.md` → unit-script contract (a `test-*.sh` under docs/tests/ is discovered; PASS/FAIL lines and a Results line); `docs/sprintbias/guides/test.md` → each Done when proved by a test that runs without a person.
**Terms:**
- None.
**Conflicts:**
- `docs/project.md` Known edges names "`test-work-resume.sh`'s Ctrl-C case", which moves to `test-work-landing.sh` → list it under ### Doc follow-ups (the map is refreshed with ./sprint.sh profile), not edited in this task.
- The task's baseline of 244 checks disagrees with today's 248 → the baseline is the pre-split count (see Decided).

**Touching:** docs/tests/test-work-resume.sh, docs/tests/test-work-landing.sh, docs/guides/provider-reality.md, docs/tasks/backlog/664-*, docs/tasks/backlog/665-*, docs/bugs/9-*

### Doc follow-ups
- `docs/project.md` — ## Known edges (Signals) names "`test-work-resume.sh`'s Ctrl-C case"; that case is now in `test-work-landing.sh` Test 6. Refresh with `./sprint.sh profile`.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `docs/tests/test-work-landing.sh` does not exist; `test-work-resume.sh` still holds Tests 1–9 (Test 6 at line 522, 7 at 626, 8 at 679, 9 at 762).
- Baseline run 2026-11-24: 248 passed, 0 failed, 118 s wall (run-all-times last recorded 156 s).
- `run-all.sh` discovers every `docs/tests/test-*.sh` (line 87), so a new script is picked up with no edit.
- Open references to Tests 6–9: tasks 639, 648, 658 (in next/, the prerequisites); 595 names the script in References only; `provider-reality.md` KK-19c/KK-19d rows; `project.md` Known edges.

### Remaining work
- Move Tests 6–9 with the setup they use (stub CLI, `BG` marker, cleanup trap, helpers) into `docs/tests/test-work-landing.sh`; trim the setup and header in each script to what it uses.
- Show each script under 100 s alone and the PASS counts summing to the pre-split count with 0 failed.
- Repoint the KK-19c and KK-19d rows, and any still-open task's **Tests** that names Tests 6–9; add the `project.md` Known edges line as a Doc follow-up.

### Questions for the developer
None — task is fully defined.

## Test log

- 2026-11-25 · plan 45 sign-off suite failure fixed in place (lib.sh line cap, test-work-parallel.sh timing); prerequisites #639, #648, #658 need no re-check.
- 2026-11-25 · sent back: **Open tasks that name Tests 6–9 point at the new script** — fail (`docs/tasks/review/639-…md:14`, `docs/tasks/review/648-…md:13`, `docs/tasks/review/658-…md:13`). All three are still open in `review/`. Their **Tests** field still says `docs/tests/test-work-resume.sh`, and their Done when lines cite "`test-work-resume.sh`, Test 6", which is no longer in that script. Case: `./sprint.sh promote 639` (or 648, 658) runs `test-work-resume.sh`, which passes without running any of those tasks' Test 6 checks. Each task would reach `done/` on a script that doesn't contain its proof. The worker repointed bug 9 and tasks 664 and 665, but not these three, even though this task's own Grounding listed them as open references. → fix #666








## Completed

**Summary**: Tests 6–9 (run cleanup, WORK_TIMEOUT, the landing path, the attempt limit) moved out of `test-work-resume.sh` into a new `test-work-landing.sh`, each script with its own trimmed stub and header, no check lost.

Tests run (macOS, each alone):
- Baseline, pre-split script after 639/648/658 landed: 293 passed, 0 failed, 139 s.
- `time bash docs/tests/test-work-resume.sh`: 140 passed, 0 failed, 43 s.
- `time bash docs/tests/test-work-landing.sh`: 153 passed, 0 failed, 93 s.
- 140 + 153 = 293. The PASS lines of the two scripts, concatenated, diff clean against the baseline's PASS lines.
- `bash -n` and `shellcheck -S warning` on both: only warnings that were already in the original (SC1010 on `for … done`, SC1007, SC2010).
- `run-all.sh` finds every `docs/tests/test-*.sh` with `find` (line 87), so the new script is picked up without an edit.

### Decided
- Decided: the moved tests keep their numbers (Tests 6–9 in `test-work-landing.sh`), because provider-reality, bug 9 and tasks 664/665 cite them by number, and renumbering would break those citations for no gain.
- Decided: each script gets its own copy of the stub CLI, trimmed to the modes it uses, and there is no shared sourced helper, because the two stubs now differ (resume: done/crash/slow/silent/wrote/bare plus STUB_AFTER; landing adds hang/barehang/files, STUB_BG, STUB_TOOL and the breaker) and a shared helper would carry both scripts' modes into each.
- Decided: `docs/bugs/9` (Test 8 on Debian) and backlog tasks 664 and 665 (both about Test 6's group record) now point at `test-work-landing.sh`. Bug 9 keeps its title and its observed run, with a note that the run predates the split. Task 595 lists the script only in References and still matches, so it stays as is. The Decided line in plan 45 is rationale, so it stays.
- Decided: no CHANGELOG entry, because the split is internal to the test suite.

### Edges found
- Path: a copy of a test script run from outside `docs/tests/` resolves REPO from `$0` and runs against a missing `work.sh`. The baseline has to run from inside `docs/tests/`.
- Timing: `test-work-landing.sh` runs in 93 s, close to the 100 s bound. Test 6's Ctrl-C/TERM cases and Test 9's silence waits take most of that time.

### Files changed
docs/tests/test-work-resume.sh
docs/tests/test-work-landing.sh
docs/guides/provider-reality.md

### Rules checked
- **Split by subject** — pass (`docs/tests/test-work-resume.sh:122-446`, `docs/tests/test-work-landing.sh:161-584`). Tests 1–5h, including 2b–2e, stay in `test-work-resume.sh`. Tests 6–9 moved to `test-work-landing.sh` and keep their numbers.
- **Each script under 100 s alone** — pass, but with little headroom. My runs on macOS: resume 46 s, landing 92 s.
- **No check lost** — pass. Resume gave 140 passed and 0 failed. Landing gave 153 passed and 0 failed once `SPRINTBIAS_AUDIT_READONLY` was unset. 140 + 153 = 293, the worker's pre-split baseline.
- **run-all picks up the new script** — pass. `run-all.sh` finds every `docs/tests/test-*.sh` with `find`, so it needs no edit.
- Open tasks that name Tests 6–9 point at the new script — fail → #666
- **Each header lists only its own Tests** — pass (`docs/tests/test-work-resume.sh:1-27`, `docs/tests/test-work-landing.sh:1-39`). Each header points to the other script for the rest. The resume header doesn't describe Tests 2b–2e, which was already true before the split.
- **KK-19c and KK-19d rows cite `test-work-landing.sh`** — pass (`docs/guides/provider-reality.md:77`, `:78`). The dated 2026-10-27 entry keeps its old script name, as the Decided line says (`:232`).
- **The `project.md` Known edges conflict is named, not edited** — pass. It is listed under ### Doc follow-ups, and `docs/project.md:254` is unchanged.
- **Decided: no shared helper, each script gets its own trimmed stub** — pass. The two stubs really do differ (`test-work-landing.sh:70-139` adds hang, barehang, files, STUB_BG, STUB_TOOL and the breaker). Two nits:
- **Decided: no CHANGELOG entry** — pass. The split is internal to the test suite.

**Proof**: 2026-11-25 · bash docs/tests/test-work-resume.sh && bash docs/tests/test-work-landing.sh · pass
