# Task 585: A failure that does not reproduce on rerun keeps the proof and files a flaky-test bug

**Feature**: none
**Created**: 2026-11-16
**Docs**: none
**Plan**: 43
**From plan**: none
**Depends on**: 451, 583
**Dependents**: 588, 595
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-proof-command.sh, docs/tests/test-promote.sh, docs/tests/test-proof-loop.sh, docs/tests/test-policy.sh
**Refined**: 0
**Reworked**: 0

## Problem

One test teardown failure that never came back in 9 reruns cost a task its proof, and it held two dependents for hours. A failure that does not reproduce is a flaky test to fix later. It should not stop the plan.

## Done when (automated)

- [x] `proof` re-runs a failing command up to `PROOF_RERUNS` more times (config key, default 2). A pass on a rerun writes the Proof line as `**Proof**: YYYY-MM-DD · <cmd> · pass (flaky: 1 of 3 runs failed)` (the real counts), adds one `## Test log` line naming the flake and the bug, and files one bug with `./sprint.sh newbug "Flaky test: <cmd> (#<id>)"` whose ## Problem carries the failing run's exit code and last 20 output lines (`bash docs/tests/test-proof-command.sh`)
- [x] A second flake of the same command, on this task or another, files no new bug: it appends one dated line (task id, run counts) to the existing bug's ## Notes (`bash docs/tests/test-proof-command.sh`)
- [x] A command that fails on every run removes the proof, logs the last failure and exits with its code, as before; with several commands, each one reruns on its own and the line reads flaky when any of them flaked (`bash docs/tests/test-proof-command.sh`)
- [x] `PROOF_RERUNS=0` turns reruns off (one failure removes the proof); an empty key reads as 2, and a value that is not a whole number reads as 2 with one warning line (`bash docs/tests/test-proof-command.sh`)
- [x] `--dry-run` prints the rerun count it would use and runs nothing (`bash docs/tests/test-proof-command.sh`)
- [x] The plan's full suite at `promote plan:N` follows the same rule: a red run that passes on a rerun files one `Flaky test: <suite> (plan N)` bug (or notes the existing one), files no fix task, writes the green suite stamp, and the sign-off goes on; a suite red on every run files fix tasks as today (`bash docs/tests/test-promote.sh`)
- [x] `sprintbias_break_rule` states the rule in one line: a failure that does not reproduce on rerun is filed as a flaky-test bug, never fixed by removing the Proof line; `docs/tests/test-policy.sh` stays under its word cap (`bash docs/tests/test-proof-loop.sh`, `bash docs/tests/test-policy.sh`)
- [x] `docs/sprintbias/config` carries `PROOF_RERUNS=2` with a comment, and `help/proof.md` describes reruns and the key; `./sprint.sh validate --docs` and `./sprint.sh validate --commands` pass

## Signoff (human)

None — a machine proves everything.

## Notes

- Decided: default 2 reruns (3 runs total), because it is cheap for targeted tests and catches most timing flakes.
- Consequence: projects gain the config key `PROOF_RERUNS` (whole number, default 2, 0 = off), and a Proof line may end `pass (flaky: N of M runs failed)`, was a single run whose failure always removed the proof, because a failure that never reproduces is a flaky test to fix later, not a reason to hold dependents.
- Decided: the key is documented in the config file's comment and in `help/proof.md`, not `help/config.md`, because `help config` covers only the interactive provider/model walk and lists no other keys (BREAK, TEST_SUITE live in the config file the same way).
- Decided: the flaky Proof line still reads as landed, because #451's reader accepts a last field that starts with the word `pass` followed by ` (`; this is why #451 is a prerequisite.
- Decided: duplicates are found by command, not by task: any `docs/bugs/*.md` whose title starts `Flaky test: <cmd> (` is the same flake, because the title carries the first task id and the same command flaking from another task is the same bug.
- Decided: the full suite reruns with the same `PROOF_RERUNS` count, because one rule for proof and sign-off is simpler than two keys; a person with a slow suite sets it lower.
- Decided: a flaky full-suite pass writes the suite stamp, because the sign-off goes on and an unchanged tree should not rerun a suite that proved green.
- Decided: bug filing failure (no `DOC_STATE.md`, no template) prints one warning and keeps the proof, because a helper step never blocks the main flow.
- #583 builds `proof.sh`; this task adds the rerun loop to it. #588 reads this rule for its break pass, so build it as one lib helper both `proof.sh` and `promote.sh` call.

## References

docs/sprintbias/scripts/proof.sh (from #583)
docs/sprintbias/scripts/promote.sh (the full-suite block near `SUITE_RC`, ~780-845)
docs/sprintbias/scripts/create-bug.sh (newbug; one argument, prints the created path)
docs/bugs/.TEMPLATE-bug.md
docs/sprintbias/lib.sh (sprintbias_break_rule, sprintbias_add_test_log, sprintbias_has_proof, sprintbias_cfg)
docs/sprintbias/config
docs/sprintbias/help/proof.md (from #583)

## Grounding

**Sources:** `docs/sprintbias/config` (config keys and their comments), `DOCUMENTATION.md` (manual: the Proof line and the **landed** term), `docs/guides/running-tests.md` (test ladder and unit-script contract), `CLAUDE.md` (## Human-owned actions; prompt fragments in `lib.sh` stay under the `test-policy.sh` word cap, per `CONTRIBUTING.md` step 3)
**Standards:** `docs/sprintbias/guides/test.md` → ## Edge cases, for reruns (zero, one, many, malformed key) and dedupe (round trip: a second flake adds no bug); `CONTRIBUTING.md` → ## Making a change, step 3, for the `lib.sh` prompt line and the help page; `docs/sprintbias/guides/doc-style.md`, for `help/proof.md` and the config comment.
**Terms:**
- **landed** — in `review/` with a proof line; its dependents may start.
**Conflicts:**
- The manual says a Proof line "ends in `pass`", while a flaky pass ends `pass (flaky: …)` → #451 widens the reader to accept it; #596 owns the manual's wording for the four stages.
- The original Done when named `help config` for the key, but `help/config.md` documents only the interactive command → the key is described in the config file and `help/proof.md`.

**Touching:** docs/sprintbias/scripts/proof.sh, docs/sprintbias/scripts/promote.sh, docs/sprintbias/lib.sh, docs/sprintbias/config, docs/sprintbias/help/proof.md, docs/tests/test-proof-command.sh, docs/tests/test-promote.sh, docs/tests/test-proof-loop.sh, CHANGELOG.md

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `docs/sprintbias/scripts/proof.sh` and `docs/tests/test-proof-command.sh` do not exist yet; #583 (next/) builds them.
- `promote.sh` ~800 runs `bash -c "$SUITE"` once; any non-zero exit files fix tasks (~810-845) with no rerun.
- `docs/sprintbias/config` has no `PROOF_RERUNS`; `sprintbias_cfg` returns empty for a missing key, so the default lives in the caller.
- `sprintbias_has_proof` (`lib.sh` ~2923) still requires the line to end in `pass`; #451 widens it.
- `sprintbias_break_rule` (`lib.sh` ~1216) says nothing about flaky failures.
- `create-bug.sh` takes one description and fills the template; it has no body argument and no duplicate check, so the flaky helper edits the created file.

### Remaining work
- One lib helper: run a command with up to `PROOF_RERUNS` reruns, report runs and failures, and file or note the flaky bug (dedupe by command).
- `proof.sh` uses it: flaky Proof line, Test log line, all-fail path unchanged, `--dry-run` shows the count.
- `promote.sh` full-suite block uses it: flaky pass files the bug, writes the stamp, goes on; all-fail files fix tasks as today.
- `PROOF_RERUNS=2` with a comment in `docs/sprintbias/config`; reruns in `help/proof.md`.
- One flaky line in `sprintbias_break_rule`, under the `test-policy.sh` cap.
- Cases in `test-proof-command.sh` (fail-then-pass stub, all-fail, `0`, empty, malformed key, second flake no duplicate, several commands) and `test-promote.sh` (flaky suite, red suite); a prompt assertion in `test-proof-loop.sh`.
- A `### Changed` bullet under `## Unreleased` in `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.

## Plan Think

- **Verdict:** KEEP — `promote.sh` runs the suite once (~800) and files fix tasks on any red; there is no rerun anywhere and no `PROOF_RERUNS` in `docs/sprintbias/config`.


## Completed

**Summary**: `proof` and the plan's full suite now rerun a failing command up to `PROOF_RERUNS` more times (default 2), and a pass on a rerun keeps the pass and files or notes one `Flaky test: <cmd>` bug.

Tests run: `bash docs/tests/test-proof-command.sh` (114 pass), `bash docs/tests/test-promote.sh` (249 pass), `bash docs/tests/test-proof-loop.sh` (211 pass), `bash docs/tests/test-policy.sh` (184 pass), `./sprint.sh validate --docs`, `./sprint.sh validate --commands`.

### Decided
- Decided: reruns stop at the first pass, and the flaky counts are summed over every run of every command (`1 of 2` for one fail then pass; `3 of 6` across three commands), because a rerun after a pass costs time and proves nothing more, and one line that sums the runs is the honest total.
- Decided: one helper set in `lib.sh` (`sprintbias_proof_reruns`, `sprintbias_run_reruns`, `sprintbias_flaky_bug`, plus `sprintbias_tail_block`, now shared by the proof log and the bug), because proof, promote and #588's break pass need one rule.
- Decided: the filed bug drops the template's HTML comments, fills Problem, Steps to reproduce and Success criteria, sets Severity LOW and opens ## Notes with the first dated line, because the bug is complete when filed and holds nothing.
- Decided: one `## Test log` line per flaky command, written with the pass, and a steady failure's log line adds `· failed all N runs` when it ran more than once, because the log should say whether a rerun was tried.
- Decided: an out-of-range value (more than 9 digits) reads as malformed (2 with the warning), the same as the break caps.

### Edges found
- Malformed config: `abc`, `-1`, `2.5` each read 2 with one warning; `1   # comment` reads 1; empty reads 2.
- Again and after: a second flake of the same command on another task adds a note and no bug; the same script with different arguments is a different command and gets its own bug.
- Missing bug template: `newbug` fails, a `set -e` command substitution would have killed `proof`; it now warns once and keeps the proof.
- Many: a flake followed by a steady failure in a later command still fails and removes the proof.
- Neighbors: two tasks flaking on the same command at once (crew members in parallel) each found no open bug and each filed one; `sprintbias_flaky_bug` now holds its own lock (`docs/sprintbias/.sprint-flaky.lock`, stale after ~10s) around the look-up and the filing, so they file one bug with two notes.

### Rules checked
- Edge cases: neighbors that read the same data — fail, fixed (docs/sprintbias/lib.sh `sprintbias_flaky_bug` lock; docs/tests/test-proof-command.sh "two tasks flake on the same command at once"); evidence added to #573. Readers of the flaky line pass: `sb_proof` takes `pass (flaky: …)` (docs/sprintbias/lib.sh:206), status prints it (test-proof-command.sh "flaky line reads proven").
- Edge cases: round trips — pass (sed and glob characters in the command keep one bug: test-proof-command.sh "sed and glob characters…").
- Edge cases: again and after — pass (a hand-edited bug with no ## Notes gains one; a stale lock is taken: test-proof-command.sh).
- Edge cases: empty, one, many, malformed — pass (PROOF_RERUNS 0/empty/abc/-1/2.5, several commands: test-proof-command.sh "PROOF_RERUNS").
- Before release: person steps join the plan's human test — pass (no person step; ## Signoff (human) is None).
- Follow the project's written standards (prompt fragment carries contract + policy line) — pass (docs/sprintbias/lib.sh `sprintbias_break_rule` keeps its `sprintbias_policy test` / `audit` lines; test-policy.sh under its cap).
- Each Decided: line holds up — pass (dedupe by command holds once the look-up is locked; filing failure still warns and keeps the proof: test-proof-command.sh "bug filing fails").

**Breaker**: 7 cases tried · 1 fixed · 0 filed · $1.56

### Files changed
docs/sprintbias/lib.sh
docs/sprintbias/scripts/proof.sh
docs/sprintbias/scripts/promote.sh
docs/sprintbias/config
docs/sprintbias/help/proof.md
docs/tests/test-proof-command.sh
docs/tests/test-promote.sh
docs/tests/test-proof-loop.sh
CHANGELOG.md

Full suite (`bash docs/tests/run-all.sh`, ran past 10 minutes): failures outside this change, in code it does not touch: `test-loop.sh` "one pause between the two passes" (`loop.sh --cooldown`), and in `test-crew.sh` / `test-fast.sh` the steady-orcha prompt checks ("Leave product code to the members", no builder rules, no claim rule, shared-checkout rule); those prompts are #584's crew.sh area in this checkout.

Overlap: #584 also edits `sprintbias_break_rule` and `proof.sh`; this task added one line to the break rule and left #584's parts as they were (#584 was told).

**Proof**: 2026-11-17 · bash docs/tests/test-proof-command.sh; bash docs/tests/test-promote.sh; bash docs/tests/test-proof-loop.sh; bash docs/tests/test-policy.sh · pass
