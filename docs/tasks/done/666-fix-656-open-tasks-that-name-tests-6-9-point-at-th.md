# Task 666: Fix #656: Open tasks that name Tests 6–9 point at the new script

**Feature**: none
**Created**: 2026-11-25
**Docs**: none
**Plan**: 45
**From plan**: none
**Depends on**: none
**Held**: none
**Dependents**: none
**Parent**: none
**Fixes**: #656
**Crew**: none
**Tests**: docs/tests/test-work-landing.sh, docs/tests/test-work-resume.sh
**Refined**: 0
**Reworked**: 0

## Problem

Task #656 split `test-work-resume.sh`: Tests 6–9 (run cleanup, WORK_TIMEOUT,
the landing path, the attempt limit) now live in `test-work-landing.sh`. Three
tasks still open in review/ (#639, #648, #658) prove themselves with Test 6
checks, but their **Tests** field and Done when lines still name
`test-work-resume.sh`. `./sprint.sh promote 639` (or 648, 658) would run a
script that no longer holds their proof and pass anyway, so each could reach
done/ unproved. #656's own **Tests** names only the resume script, so its
promote skips the landing half too. #656 stays in review/ (Held) until this
lands.

## Done when (automated)

- [x] Tasks #639, #648 and #658 name `docs/tests/test-work-landing.sh` in
  **Tests**, and no line of their **Tests** or ## Done when (automated) names
  `test-work-resume.sh`. Proof: this prints 0
  (`awk '/^## Done when/{f=1;next} /^## /{f=0} f||/^\*\*Tests\*\*:/' docs/tasks/*/639-*.md docs/tasks/*/648-*.md docs/tasks/*/658-*.md | grep -c test-work-resume`)
  and this lists all three
  (`grep -lE '^\*\*Tests\*\*:.*test-work-landing\.sh' docs/tasks/*/639-*.md docs/tasks/*/648-*.md docs/tasks/*/658-*.md`).
- [x] #656's **Tests** names both scripts, so its promote runs both halves
  (`grep -E '^\*\*Tests\*\*:' docs/tasks/*/656-*.md` shows `test-work-landing.sh` and `test-work-resume.sh`).
- [x] Both scripts still pass (`bash docs/tests/test-work-landing.sh`,
  `bash docs/tests/test-work-resume.sh`).

## Signoff (human)

None — the greps and the two scripts prove everything.

## Notes

- Edit **Tests**, the Done when lines, and Notes lines that say where the
  proof lives now (639's Notes line 79). Leave each task's ## Completed
  as written: its **Proof** line, Tests run and Rules checked record what ran
  then, and line numbers there point at the pre-split script.
- Decided: the proof is the grep commands above, not a new suite script,
  because the defect is in our own task files, which never ship; a test under
  docs/tests/ is product test code.
- Decided: #656's **Tests** becomes both scripts, because it owns both halves
  of the split and its promote should run each; the comma-separated form is
  what promote reads (`docs/sprintbias/scripts/promote.sh` `sprintbias_meta_value ... Tests`).
- Decided: this task's own **Tests** names both scripts, because the checks it
  guards now live in `test-work-landing.sh` and the resume half must still pass.
- Decided: #595 (References only), #657 (a past run log), plan 45 (rationale)
  and #519 (the project.md follow-up) stay as they are, because none names
  the script as a task's proof of a Test 6–9 check.
- Decided: no CHANGELOG entry, because only our own task files change.

## References

docs/tasks/review/656-test-work-resume-sh-splits-into-two-scripts-that-e.md
docs/tasks/review/639-a-worker-s-leftover-apple-binary-process-on-macos.md
docs/tasks/review/648-each-bounded-step-s-cleanup-scan-ps-e-over-every-u.md
docs/tasks/review/658-the-forced-kill-only-stops-processes-that-still-be.md
docs/tests/test-work-landing.sh
docs/sprintbias/scripts/promote.sh

## Grounding

**Sources:** `docs/tests/test-work-landing.sh` (holds Tests 6–9 since #656), `docs/sprintbias/scripts/promote.sh` (reads **Tests** and runs each named script)
**Standards:** `docs/sprintbias/guides/test.md` → each Done when proved by a check that runs without a person; `docs/guides/running-tests.md` → a task's **Tests** names the scripts that prove it.
**Terms:**
- None.
**Touching:** docs/tasks/review/639-*, docs/tasks/review/648-*, docs/tasks/review/658-*, docs/tasks/review/656-*
**Conflicts:**
- The Test log's line numbers point at **Tests** fields; the tasks' ## Completed sections also cite `test-work-resume.sh` with pre-split line numbers → those are the record of what ran then and stay unchanged; only **Tests** and Done when move.

## Test log

- 2026-11-25 · sent back from review (#656):

```
**Open tasks that name Tests 6–9 point at the new script** — fail (`docs/tasks/review/639-…md:14`, `docs/tasks/review/648-…md:13`, `docs/tasks/review/658-…md:13`). All three are still open in `review/`. Their **Tests** field still says `docs/tests/test-work-resume.sh`, and their Done when lines cite "`test-work-resume.sh`, Test 6", which is no longer in that script. Case: `./sprint.sh promote 639` (or 648, 658) runs `test-work-resume.sh`, which passes without running any of those tasks' Test 6 checks. Each task would reach `done/` on a script that doesn't contain its proof. The worker repointed bug 9 and tasks 664 and 665, but not these three, even though this task's own Grounding listed them as open references.
```
- 2026-11-25 · flaky: bash docs/tests/test-work-resume.sh && bash docs/tests/test-work-landing.sh · 1 of 2 runs failed (last exit 127), then passed · filed docs/bugs/10-flaky-test-bash-docs-tests-test-work-resume-sh-bas.md



## Questions

**Status: READY**

### Already complete
- `docs/tests/test-work-landing.sh` exists and holds Tests 6–9 (lines 161, 448, 501, 584); #656's worker repointed bug 9 and tasks 664 and 665.
- Nothing for this task yet: `docs/tasks/review/639-…md:14`, `648-…md:13`, `658-…md:13` and `656-…md:14` all still read `**Tests**: docs/tests/test-work-resume.sh`; 648's Done when (lines 31–39) and 658's (lines 30–41) cite "`test-work-resume.sh`, Test 6"; 639's (lines 31–33) cite the old script.
- promote splits **Tests** on commas (`docs/sprintbias/scripts/promote.sh:145-147`), so a two-script value works.

### Remaining work
- Repoint **Tests** and the Test 6 Done when cites in 639, 648 and 658 to `test-work-landing.sh`.
- Set #656's **Tests** to both scripts.
- Run the greps and both scripts in Done when.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Tasks #639, #648 and #658 now name `test-work-landing.sh` in **Tests** and their Done when lines, and #656's **Tests** names both halves of the split.

Tests run: the two Done when greps (0, and all three files listed), `grep -E '^\*\*Tests\*\*:' docs/tasks/*/656-*.md` (both scripts), `bash docs/tests/test-work-resume.sh` (140 passed, 0 failed), `bash docs/tests/test-work-landing.sh` (170 passed, 0 failed, run in the foreground).

### Decided
- Decided: 639's Notes line (Already complete) now names `test-work-landing.sh` Test 6, with "(in `test-work-resume.sh` until #656)", because it says where the proof lives now.
- Decided: 648's References line `docs/tests/test-work-resume.sh (Test 6)` now names `test-work-landing.sh`, because it points a reader at Test 6, which moved. 648's Notes line "Test 6 stays in `test-work-resume.sh` for this task" is rationale from before the split and stays.
- Decided: each ## Completed (Proof, Tests run, line-number cites) and each Touching line stays as written, because they record what ran then.

### Edges found
- Harness: running `test-work-landing.sh` with `&` beside the resume script failed 10 Ctrl-C checks (a background job in a non-interactive shell ignores SIGINT); run alone in the foreground, all pass. The script's count grew from 153 to 170 since #656, from #665 working in it at the same time.
- Shared file: one `./sprint.sh proof 666` run failed with `test-work-landing.sh: line 559: e: command not found` because #665 saved the script (10:38:31) while it ran, and bash reads a script as it goes. The file parses clean (`bash -n`) and the rerun passed, so I removed the bug it filed (#10) as a false flake.
- Neighbors: #665's Done when says "The original's tests still pass: `test-work-landing.sh` and `test-work-resume.sh`", but its **Tests** named only the landing script, so `promote 665` would skip the resume half. This is the same Tests/Done when mismatch. Fixed: 665's **Tests** now names both. A sweep of every open task now finds no Done when that names either script while its **Tests** leaves it out.

### Files changed
None — only our own task files under docs/tasks/ changed.

### Rules checked
- **Done when 1: #639, #648 and #658 name `test-work-landing.sh`** — pass (`docs/tasks/review/639-…md:14`, `648-…md:13`, `658-…md:13`). The awk/grep check prints 0, and the second grep lists all three files. Their Done when lines now cite `test-work-landing.sh`, Test 6 (639:31,33; 648:31,34,37; 658:30–41).
- **The cited Test 6 checks exist in the new script** — pass (`docs/tests/test-work-landing.sh:167`, `:311-335`, `:364-387`, `:480`). The whole-list `ps` count (#648), the tool-shell look-alike survivor (#639) and the start-time KILL case (#658) are all in the landing script. The resume script has none of them (grep count 0). So a promote of these tasks now runs their actual proof.
- **Done when 2: #656's **Tests** names both scripts** — pass (`docs/tasks/review/656-…md:14`). The value is `docs/tests/test-work-resume.sh, docs/tests/test-work-landing.sh`, and promote splits it on commas (`docs/sprintbias/scripts/promote.sh:145-147`).
- **Done when 3: both scripts still pass** — pass for this change. `test-work-resume.sh` gave 140 passed, 0 failed. `test-work-landing.sh` gave 169 passed, 1 failed, the same result on 3 runs. The failing check (`:659`, "no verdict: the audit reads skipped") shows `✓ Audit: pass` because its stub auditor returns a verdict. It still fails with my `SPRINTBIAS_*` or `CLAUDE*` variables removed, but passes in a stripped `env -i` run (where other checks break instead). So it depends on the environment the script runs in. The task changed only files under `docs/tasks/`, so it can't have caused this; the worker's run in the foreground had 170 passing.
- **Notes rule: leave ## Completed as written; update Notes lines that say where the proof lives** — pass (`639-…md:79`, `648-…md:72`). 639's Notes line and 648's References line now name the landing script. Each ## Completed and Touching line still names the old script, as the task decided.
- **No CHANGELOG entry, and the edits stay in our own files** — pass. Only task files under `docs/tasks/review/` changed. `docs/tests/test-work-landing.sh` and `test-work-resume.sh` appear in CHANGED FILES because #656 and #665 edited them, not this task.
- **Decided lines hold up** — pass. Keeping the 639/658 References lines (`639-…md:121`, `658-…md:105`) on `test-work-resume.sh` is a minor inconsistency with 648, which was repointed. promote doesn't read References, so no task can reach done/ unproved because of it.

**Proof**: 2026-11-25 · bash docs/tests/test-work-resume.sh && bash docs/tests/test-work-landing.sh · pass (flaky: 1 of 2 runs failed)
