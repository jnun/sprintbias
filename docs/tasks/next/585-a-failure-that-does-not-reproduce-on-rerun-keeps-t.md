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

- [ ] `proof` re-runs a failing command up to `PROOF_RERUNS` more times (config key, default 2). A pass on a rerun writes the Proof line as `**Proof**: YYYY-MM-DD · <cmd> · pass (flaky: 1 of 3 runs failed)` (the real counts), adds one `## Test log` line naming the flake and the bug, and files one bug with `./sprint.sh newbug "Flaky test: <cmd> (#<id>)"` whose ## Problem carries the failing run's exit code and last 20 output lines (`bash docs/tests/test-proof-command.sh`)
- [ ] A second flake of the same command, on this task or another, files no new bug: it appends one dated line (task id, run counts) to the existing bug's ## Notes (`bash docs/tests/test-proof-command.sh`)
- [ ] A command that fails on every run removes the proof, logs the last failure and exits with its code, as before; with several commands, each one reruns on its own and the line reads flaky when any of them flaked (`bash docs/tests/test-proof-command.sh`)
- [ ] `PROOF_RERUNS=0` turns reruns off (one failure removes the proof); an empty key reads as 2, and a value that is not a whole number reads as 2 with one warning line (`bash docs/tests/test-proof-command.sh`)
- [ ] `--dry-run` prints the rerun count it would use and runs nothing (`bash docs/tests/test-proof-command.sh`)
- [ ] The plan's full suite at `promote plan:N` follows the same rule: a red run that passes on a rerun files one `Flaky test: <suite> (plan N)` bug (or notes the existing one), files no fix task, writes the green suite stamp, and the sign-off goes on; a suite red on every run files fix tasks as today (`bash docs/tests/test-promote.sh`)
- [ ] `sprintbias_break_rule` states the rule in one line: a failure that does not reproduce on rerun is filed as a flaky-test bug, never fixed by removing the Proof line; `docs/tests/test-policy.sh` stays under its word cap (`bash docs/tests/test-proof-loop.sh`, `bash docs/tests/test-policy.sh`)
- [ ] `docs/sprintbias/config` carries `PROOF_RERUNS=2` with a comment, and `help/proof.md` describes reruns and the key; `./sprint.sh validate --docs` and `./sprint.sh validate --commands` pass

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

<!-- sb:hint  The gate adds ## Grounding here before work (sources, standards,
     terms, conflicts). The worker keeps one line in it current: the files it
     expects to change, full repo-relative paths, comma-separated, so
     parallel runs let tasks that share a file take turns,
     for example **Touching:** src/auth/login.ts, src/auth/session.ts -->

<!-- sb:hint  After work only — audit trail of what was touched. Helps committers,
     later audits, and "what broke?" recovery. List the product files you
     edited to complete the task — one repo-relative path per line. Leave this
     task file out: its folder location and git history already track it. Copy
     the two headings below to column 0
     (UNINDENTED — they are indented here only so a fresh, unworked task is not
     mistaken for a finished one), then list the paths under "Files changed":

       ## Completed

       **Summary**: <one plain sentence: what changed, for someone reading
       the project's history>

       ### Files changed
       src/auth/login.ts
       docs/tests/test-login.sh

       **Proof**: 2026-11-16 · <targeted test commands> · pass

     The **Proof** line means the task has landed: its tests passed and the
     tasks waiting on it may start. Leave it out while a test still fails.

     Each call you made while working (a format, a limit, a reading of the
     task) goes under ## Completed; the person sees it at the end of the run:

       ### Decided
       one bullet per call: - Decided: X, because Y

     What only a person can confirm (a device, a live account) goes under
     ## Completed too; it joins the plan's human test:

       ### Assumptions
       - The scanner sends one line per barcode

     When the work made a source of truth wrong and updating it is out of
     scope (or it is a governing source), add under ## Completed:

       ### Doc follow-ups
       - `docs/GLOSSARY.md` — add "plan"; the code now uses it

     Keep the headings and **Proof** wording exact: the runner reads them
     word for word. Fill this in after work. -->

<!-- sb:hint
AI: Full task-writing guidance is in docs/sprintbias/ai/task-creation.md
Keep it plain text — no emoji, color, or ASCII art. See docs/sprintbias/guides/doc-style.md
-->
