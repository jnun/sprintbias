# Task 736: Bare work pulls in a backlog task that queued next/ work depends on

**Feature**: none
**Created**: 2026-11-29
**Plan**: none
**From plan**: 48
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-backlog-prereq.sh
**Refined**: 1
**Reworked**: 0

## Problem

Upgrading moves every file in the retired blocked/ folder to backlog/
(`retire_blocked_folder` in `setup.sh`). A plan already under way keeps its
next/ tasks, so a next/ task can now Depend on a task that just arrived in
backlog/ still carrying its old blocked stamp (`**Status: BLOCKED**`, a
`## BLOCKED` section, open questions). Plain `./sprint.sh work` runs only next/:
the dependent waits forever and nothing gates the prerequisite. Only
`work <id>` (the `_CHAIN` walk in `work.sh`) and `work plan N` (plan start)
bring it in. Seen in an upgrade test (0.0.157 → 0.0.160, 2026-11-29): #3 in
next/ waited on #2 in backlog/ through every run.

The fix: plain `work` (and `work plan N`) brings a backlog/ prerequisite in
through the same readiness check, once per run, and does not pay for that check
again on a file nobody has changed.

## Done when (automated)

- [ ] `bash docs/tests/test-work-backlog-prereq.sh` passes, and it drives the real path end to end:
  - [ ] Seeds a board with `blocked/2-*.md` (`**Status: BLOCKED**`, a `## BLOCKED` section, one open question with a `(Suggestion: …)`, a Done when naming a test) and `next/3-*.md` READY with `**Depends on**: 2`, then runs `retire_blocked_folder` from `setup.sh` (source it the way `docs/tests/test-setup-guard.sh` does) so #2 lands in backlog/ as an upgrade leaves it
  - [ ] Plain `work`, with the `lib-work-stub.sh` stub as the gate and worker, gates #2 once, works #2 and then #3 in the same run, and both end in review/
  - [ ] When the stub gate ends with no JSON result (NOSTAMP), #2 stays in backlog/; the next plain `work` makes no gate call for #2; after an edit to #2's file, the following run gates it again. The test proves "no repeat" from the gate events the stub logs, and writes no state file itself
  - [ ] A backlog/ prerequisite whose Done when names no test, and one with `**Owner**: human`, get no gate call
  - [ ] `work --dry-run` names the backlog/ prerequisites it would gate and moves nothing
- [ ] `bash docs/tests/test-dep-work.sh`, `test-work-parallel.sh` and `test-work-resume.sh` still pass

## Signoff (human)

## Notes

- Hint: the pull-in fits in `work.sh` right after the `── Readiness gate ──` block, before `doing/ resumes run first`; collect from `TASK_FILES` plus `_DOING_RESUME`, walking each prerequisite's own **Depends on** (`sprintbias_unmet_deps`). `work <id>` (`_SINGLE`) already has its `_CHAIN` walk; leave it as is.
- Hint: gate with `sprintbias_promote_to_sprint "$path" work`; a READY one appended to `TASK_FILES` is ordered ahead of its dependent by `_rank_tasks`, and the pipeline releases the dependent when it lands. Define the collector above the dry-run block so `--dry-run` can use it.
- Hint: `help/work.md` says "one in backlog/ holds the dependent"; that line changes with this task. One `### Changed` bullet in `CHANGELOG.md`.
- Hint: a first draft is in `docs/tmp/736-draft.patch` (gitignored). Its code ran, but its test wrote the fingerprint file by hand and never seeded a blocked/-era file, so it never proved the real path; build the test from Done when.
- Decided: the fingerprint is `cksum` of the file plus its name, one line per task in `docs/tmp/gate-backlog.sums`, because it is deterministic, any edit reopens the check, and losing `docs/tmp` costs one extra check at most.
- Decided: NOSTAMP records a fingerprint and FAILED does not, because NOSTAMP is a check that ran and decided nothing (re-running the same file buys the same answer), and FAILED is a tool error worth one retry.
- Decided: `--force` skips the pull-in, because it skips the readiness check, and every way into next/ goes through that check.
- Decided: the stale `**Status: BLOCKED**` stamp needs no special handling: the gate already reads an older BLOCKED as READY with its question (`sprintbias_gate_review`), and the test proves it on a blocked/-era file.

## References

- `setup.sh` `retire_blocked_folder`: the upgrade move
- `docs/sprintbias/scripts/work.sh`: `_CHAIN` walk (work N), `_advise_dep` (today's "Consider: chat N" line), the readiness gate block
- `docs/sprintbias/scripts/gate-lib.sh`: `sprintbias_promote_to_sprint`, `sprintbias_gate_review`, `sprintbias_done_when_testable`
- `docs/tests/lib-work-stub.sh` (stub gate + worker), `docs/tests/test-setup-guard.sh` (sources `setup.sh` functions)

## Grounding

**Touching:** docs/sprintbias/scripts/work.sh, docs/tests/test-work-backlog-prereq.sh, docs/tests/lib-work-stub.sh, docs/sprintbias/help/work.md, CHANGELOG.md
**Sources:** `CONTRIBUTING.md` (change steps: help page and changelog in step), `docs/sprintbias/help/_registry` (no new command or flag), `docs/guides/running-tests.md` (unit-script contract for the new test)
**Standards:** `docs/guides/running-tests.md` → unit-script contract (stub CLI, throwaway board, no live AI)
**Terms:**
- None.
**Conflicts:**
- `help/work.md` says a backlog/ prerequisite holds the dependent → this task changes that rule; the help line is updated in the same change.

## Questions

**Status: READY**

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Plain `work` (and `work plan N`) gates each backlog/ task that queued or resumed work Depends on, once per run, works a READY one ahead of its dependent, and skips the check on a file it already kept in backlog/ until that file changes.

Tests run: `bash docs/tests/test-work-backlog-prereq.sh` (17 passed), `test-dep-work.sh` (147), `test-work-parallel.sh` (180), `test-work-resume.sh` (140), `test-commands.sh`, `test-setup-guard.sh` (69): all pass.

### Decided
- Decided: fixed help/work.md now names person-only as a hold case and says "kept in backlog/ and its file is unchanged"; command-matrix.md (work Depends-on rule, work --dry-run) and DOCUMENTATION.md (Depends on field) now describe plain work bringing a backlog/ prerequisite through the readiness check because they still said only `work N` brings prerequisites in and the help page left out person-only (its test still fails: bash docs/tests/test-docs.sh && bash docs/tests/test-commands.sh && bash docs/tests/test-manual-lean.sh && bash docs/tests/test-work-backlog-prereq.sh), because the docs finding itself was already in place (help/work.md, command-matrix.md, DOCUMENTATION.md) and the test failed only on the old docs/sprintbias/config path left behind by the in-flight #536 rename. All four tests pass.
- Decided: BACKLOG records a fingerprint as NOSTAMP does, because both are a check that ran and kept the file in backlog/; the same file buys the same answer. FAILED records none and retries next run.
- Decided: the test gets its NOSTAMP gate from a `STUB_GATE=NOSTAMP` mode in `lib-work-stub.sh` (no JSON result, no stamp), because Done when asks for the stub gate itself, and other tests can reuse it.
- Decided: the docs name every case that holds the dependent (person-only, no test, kept and unchanged) and the matrix and manual describe the pull-in for plain `work`, because `help/work.md` left out person-only, `docs/guides/command-matrix.md` (work, `--dry-run`) and `DOCUMENTATION.md` (`Depends on`) still said only `work N` brings prerequisites in.

- Decided: the docs finding was already fixed (help/work.md names person-only; command-matrix.md and DOCUMENTATION.md describe the plain-`work` pull-in); the test still failed only because `test-manual-lean.sh` read the renamed `docs/sprintbias/config`, so it now reads `default.conf` and DOCUMENTATION.md names `docs/sprintbias.conf` / `.local.conf`, because the in-flight #536 rename moved those files.
- Decided: `docs/tests/test-config.sh` now runs on the four-layer config (environment > `docs/sprintbias.local.conf` > `docs/sprintbias.conf` > `docs/sprintbias/default.conf`): it seeds a header-only team file, asserts each layer's source name, and checks that `config set` writes personal keys to the local file and leaves the team file unchanged. It still read the old `docs/sprintbias/config` and `config.local` paths, which the in-flight #536 move had retired. 66/66 pass.

### Edges found
- upgrade: a blocked/-era file (BLOCKED stamp, `## BLOCKED` section, suggested question) moved by `retire_blocked_folder` gates READY and works in the same run.
- flags: `work --force --dry-run` named backlog/ prerequisites it "would gate" while the real `--force` run skips the pull-in; the dry run now skips them under `--force` too (fixed, `work.sh:871`).
- mode: in emit mode (an agent session) the pull-in emits the readiness check, then the work prompt still says backlog/ prerequisites stay put, and a prerequisite the check kept in backlog/ is emitted again every run (no verdict reaches the shell, so no fingerprint) → #741.

- Decided: the collector and the pull-in live in `gate-lib.sh` (`sprintbias_backlog_prereqs`, `sprintbias_pull_backlog_prereqs`), with a 4-line call in `work.sh`, because the change took `work.sh` to 2,801 lines, over its 2,750 cap (`docs/tests/test-policy.sh`), and the step is readiness-check logic (moved 2026-12-01). `help/work.md`'s new rule was cut to fit its 1,100-word cap.

### Files changed
- docs/sprintbias/scripts/gate-lib.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/help/work.md
- docs/guides/command-matrix.md
- DOCUMENTATION.md
- docs/tests/test-work-backlog-prereq.sh
- docs/tests/lib-work-stub.sh
- CHANGELOG.md

### Rules checked
- Prove each Done when case with a test that runs without a person — pass (docs/tests/test-work-backlog-prereq.sh:62)
- Each test sets up what it needs (own board, stub CLI) — pass (docs/tests/lib-work-stub.sh:117)
- Write a new test from a real failure — pass (docs/tests/test-work-backlog-prereq.sh:103, breaker cases)
- Keep each source of truth in step (help page, changelog) — pass (docs/sprintbias/help/work.md:38, CHANGELOG.md:15)
- Each Decided: line holds up: "--force skips the pull-in" — fail, fixed: the dry run still named them (docs/sprintbias/scripts/work.sh:871)
- Each Decided: line holds up: fingerprint after BACKLOG/NOSTAMP, not FAILED — pass (docs/sprintbias/scripts/work.sh:986)
- Edge classes (again and after, many, forms, neighbors) — pass in exec mode (docs/tests/test-work-backlog-prereq.sh:103); emit mode fail → #741

**Breaker**: 9 cases tried · 1 fixed · 1 filed · $1.34

**Proof**: 2026-12-01 · bash docs/tests/test-work-backlog-prereq.sh · pass

**Polished**: 2026-12-01 · 2 fixed · 0 filed
