# Task 602: A task claimed by moving it into doing/ during a work run reads stalled at once and is resumed (mv keeps the file's mtime)

**Feature**: none
**Created**: 2026-11-16
**Docs**: none
**Plan**: 43
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: 586
**Crew**: none
**Tests**: docs/tests/test-work-resume.sh
**Refined**: 0
**Reworked**: 0

## Problem

The manual tells people and agents to claim a task by moving its file into `doing/`. `mv` and `git mv` keep the file's modified time, so a task that was last edited days ago reads "untouched for days" the moment it is claimed. During a `work` run whose scope includes it, the mid-run stall check (#586) resumes it within a minute, so two workers end up on one task. `plan check` and `status <id>` also call the fresh claim stalled. The file's change time (ctime) does record the move, but a test cannot backdate ctime, so the fix needs a claim clock the tests can still drive.

## Done when (automated)

- [x] A task moved into `doing/` (`mv` or `git mv`) while a `work` run goes is not read stalled until STALL_MIN minutes after the move; `bash docs/tests/test-work-resume.sh` Test 5h "hand claim" passes with its expected-failure mark removed
- [x] One claim-age helper in `lib.sh` reads the later of the file's modified and changed times; `sprintbias_task_stalled` (work's mid-run check and `plan check`) and the `doing` line of `status <id>` both read it, so a fresh hand claim reads neither stalled in `plan check` nor "last change" days ago in `status <id>` (`bash docs/tests/test-plan-lifecycle.sh`)
- [x] The existing stall tests in `test-work-resume.sh` and `test-plan-lifecycle.sh` still drive an old claim with `touch -t`, through a test-only clock knob that reads the modified time alone, without waiting real minutes (`bash docs/tests/test-work-resume.sh`)

## Signoff (human)

None.

## Notes

- Found by the breaker on #586. Repro: `d=$(mktemp -d); echo x > $d/f; touch -t 202601010000 $d/f; mv $d/f $d/g; stat -f 'm=%m c=%c' $d/g` shows mtime in January and ctime now.
- Decided: the claim clock is the later of modified and changed time, because `rename` updates the changed time on macOS and Linux, so it marks the claim in every reader (work, plan check, status), where a first-sighting record would live only inside one `work` run.
- Decided: tests backdate through a test-only knob (an `_SPRINTBIAS_*` variable, like `_SPRINTBIAS_STALL_EVERY`) that reads the modified time alone, because `touch -t` sets the changed time to now and no test can backdate it.
- Decided: `sprintbias_file_age_min` stays on the modified time, because its other caller, the pid-reuse check (lib.sh:5116), compares a process's age with the file's last write, not its claim.
- Decided: the start-of-run resume (#382) is unchanged, because a doing/ task no live run or session holds when `work` starts is exactly what that resume exists for, and a person who claims by hand and then starts `work` wants it worked.
- Decided: a changed time that moves for other reasons (chmod, a checkout) only delays a stall reading, never causes a false one, so the clock errs on the safe side.
- Decided: the help and config wording ("untouched for `STALL_MIN` minutes", help/plan.md:152, help/config.md:47, config:49) stays, because a move into `doing/` is a touch in plain reading and no word people read changes meaning.
- Decided: the changed time is read with the same probe-first pattern as `sprintbias_file_age_min` (`stat -f %c` on BSD/macOS, `stat -c %Z` on GNU), because GNU `stat -f` prints file-system data to stdout.

## References

docs/sprintbias/lib.sh (sprintbias_task_stalled, sprintbias_file_age_min)
docs/sprintbias/scripts/work.sh (_stall_check)
docs/tests/test-work-resume.sh (Test 5h)

## Grounding

**Sources:** `docs/sprintbias/lib.sh` (shared helpers: the stall reading and status `<id>` text), `DOCUMENTATION.md` (manual: claiming by moving into `doing/`, DOCUMENTATION.md:326), `docs/guides/running-tests.md` (unit-script contract), `docs/guides/provider-reality.md` (KU-19b names the stall reading for Grok crew members)
**Standards:** `docs/guides/running-tests.md` → unit-script contract, for the new test knob and the Test 5h assertion; `docs/project.md` → Style (bash 3.2 safe, macOS + Linux) for the `stat` probe.
**Terms:**
- **claim** — None. (no glossary in the project map; DOCUMENTATION.md:326 reads "Moving it into `doing/` with `Crew` set to your own name is the claim")
- **stalled** — None. (no glossary; lib.sh:5139-5144 is the one reading)
**Conflicts:**
- The existing stall fixtures rewrite or `touch -t` a `doing/` file (test-work-resume.sh:72, 235, 261, 276, 362; test-plan-lifecycle.sh:814, 919 and the plan-line cases near 1065-1072); with a ctime clock they read fresh → they set the test-only knob so they keep driving an old claim (Done when 3).
- provider-reality.md KU-19b says a Grok member's claim reads stalled "once the file sits untouched past STALL_MIN"; still true (a claim's move now also counts as a touch) → no doc change.

**Touching:** docs/sprintbias/lib.sh, docs/tests/test-work-resume.sh, docs/tests/test-plan-lifecycle.sh, docs/tests/test-status-feedback.sh, docs/tests/test-loop.sh, docs/tests/test-ku19b-grok-stall.sh, CHANGELOG.md

## Plan Think

- Verdict: KEEP. test-work-resume.sh carries the XFAIL "hand claim moved in mid-run is resumed at once (fails until #602)", which pins the defect in #586's stall check. Unchanged.
- 2026-11-17 third pass: KEEP, rewritten Done when. The defect is real: `sprintbias_task_stalled` (lib.sh:5145-5153) ages a claim by `sprintbias_file_age_min`, which reads the modified time only (lib.sh:5060-5067), and test-work-resume.sh:368-378 pins it as an XFAIL. The open options in Notes are now decided calls.
- Architect: one clock for every reader, safe-side failure mode. Experience: a person who claims by hand never sees a second worker on their task. Step: simplify (one helper instead of a per-run sighting record).

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `sprintbias_file_age_min` (lib.sh:5059-5067) reads only the modified time (`stat -f %m` / `stat -c %Y`).
- `sprintbias_task_stalled` (lib.sh:5145-5153) and the status `<id>` doing line (lib.sh:5321-5323, "last change Nm ago") both call it, so a hand claim of an old file reads stalled and days old at once.
- test-work-resume.sh:368-378 still carries the XFAIL "hand claim moved in mid-run is resumed at once (fails until #602)".
- No `_SPRINTBIAS_*` clock knob exists yet; work.sh:2625 `_SPRINTBIAS_STALL_EVERY` is the pattern to follow.

### Remaining work
- One claim-age helper in lib.sh: minutes since the later of modified and changed time, with a test-only `_SPRINTBIAS_*` knob that reads modified time alone.
- `sprintbias_task_stalled` and the status `<id>` doing line read it; `sprintbias_file_age_min` and the pid-reuse check stay as they are.
- Test 5h's hand-claim case turns into a real `ok`/`fail` assertion with its XFAIL mark dropped; test-plan-lifecycle.sh adds a fresh hand claim of an old file that reads neither stalled in `plan check` nor days old in `status <id>`.
- The existing stall fixtures set the knob and pass unchanged in `bash docs/tests/test-work-resume.sh` and `bash docs/tests/test-plan-lifecycle.sh`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: A doing/ claim's age now reads the later of the file's modified and changed times, so a task moved into doing/ by hand reads fresh to work's mid-run stall check, `plan check` and `status <id>`.

Tests run: `bash docs/tests/test-work-resume.sh` (89 pass), `bash docs/tests/test-plan-lifecycle.sh` (404 pass), `bash docs/tests/test-status-feedback.sh`, `bash docs/tests/test-loop.sh`, `./sprint.sh validate --commands`, `bash docs/tests/run-all.sh` (66 of 66 green after the fix; its first pass failed test-ku19b-grok-stall.sh on the same backdated fixture, fixed with the knob). Both new hand-claim cases were checked to fail with the knob forced to the old mtime-only clock.

### Decided

- Decided: the helper is `sprintbias_claim_age_min`, next to `sprintbias_file_age_min`, reading `stat -f '%m'/'%c'` (BSD) or `stat -c '%Y'/'%Z'` (GNU) behind the same probe, because one stat probe covers both stamps and keeps the pid-reuse check on the modified time.
- Decided: the test knob is `_SPRINTBIAS_CLAIM_MTIME=1`, exported near the top of each suite that backdates a doing/ claim with `touch -t` (test-work-resume.sh from Test 5 on, test-plan-lifecycle.sh, test-status-feedback.sh, test-loop.sh, test-ku19b-grok-stall.sh), because those fixtures all drive an old claim; the hand-claim cases clear it (`_SPRINTBIAS_CLAIM_MTIME=`) to read the real clock.
- Decided: test-status-feedback.sh, test-loop.sh and test-ku19b-grok-stall.sh also set the knob, though the task named only two suites, because their stall fixtures backdate the same way and broke on the new clock.

### Rules checked
- Done when 1: a hand claim mid-run reads fresh — pass (docs/tests/test-work-resume.sh:372-381). The XFAIL mark is gone and Test 5h "hand claim" passes (89/0). In a scratch copy with the lib forced back to the modified-time-only clock, all 3 of its assertions fail, so the test catches the bug.
- Done when 2: one claim-age helper reads the later of modified and changed time — pass (docs/sprintbias/lib.sh:5074-5083). `sprintbias_task_stalled` (lib.sh:5167) and the `status <id>` doing line (lib.sh:5337) both read it. The new hand-claim cases in test-plan-lifecycle.sh:917-934 pass (404/0), and all 4 fail on the old clock.
- Done when 3: the old stall fixtures still use `touch -t` through a test-only knob — pass (`_SPRINTBIAS_CLAIM_MTIME=1` at test-work-resume.sh:244, test-plan-lifecycle.sh:13, test-status-feedback.sh:25, test-loop.sh:23, test-ku19b-grok-stall.sh:14). All five suites are green with no real-minute waits.
- Decided: `sprintbias_file_age_min` stays on the modified time for the pid-reuse check — pass (lib.sh:5132 still calls it).
- Decided: same probe-first `stat` pattern for BSD and GNU — pass (lib.sh:5078-5080). It probes `-f %m` before `-c %Y`, so GNU `stat -f` output never gets parsed as a time.
- Decided: a changed time that moves for other reasons errs on the safe side — pass (lib.sh:5081). Taking the max can only make a claim look younger, so it can delay a stall reading but never create a false one.
- Decided: the start-of-run resume (#382) is unchanged and the help/config wording stays — pass. The diff touches no help, config or work.sh start-of-run code.
- Test knob naming follows the `_SPRINTBIAS_*` test-only pattern — pass (lib.sh:5076, like `_SPRINTBIAS_STALL_EVERY`).
- Shipped-file hygiene (no `ship.sh`, `src/`, `CONTRIBUTING` or "this repo" in the new lib.sh text) — pass (lib.sh:5070-5085).
- Changelog: one plain-language bullet under Unreleased — pass (CHANGELOG.md, the "A task claimed by moving its file into `doing/`…" bullet).
- Command surfaces still agree — pass (`./sprint.sh validate --commands`: "Every command is fully surfaced").
- Unit-script contract: tests are sandboxed, use no live AI, and exit non-zero on a failure — pass (test-work-resume.sh:384-386; the five suites run under `set -euo pipefail`).

**Proof**: 2026-11-17 · bash docs/tests/test-work-resume.sh · pass

### Edges found

- git mv: `rename` sets the changed time under `git mv` too (checked in a scratch repo on macOS), so both claim paths read fresh.
- fixtures: every stall fixture across five suites read fresh on the ctime clock until it set the knob.

### Files changed

- docs/sprintbias/lib.sh
- docs/tests/test-work-resume.sh
- docs/tests/test-plan-lifecycle.sh
- docs/tests/test-status-feedback.sh
- docs/tests/test-loop.sh
- docs/tests/test-ku19b-grok-stall.sh
- CHANGELOG.md

## Test log

- `bash docs/tests/run-all.sh` → test-ku19b-grok-stall.sh: "FAIL: Grok member's claim reads stalled" — its `touch -t` fixture read fresh on the ctime clock; set the knob.

