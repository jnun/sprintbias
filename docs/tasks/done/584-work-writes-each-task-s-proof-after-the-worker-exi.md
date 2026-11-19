# Task 584: work writes each task's proof after the worker exits, and landing tidies the task file

**Feature**: none
**Created**: 2026-11-16
**Docs**: none
**Plan**: 43
**From plan**: none
**Depends on**: 583
**Dependents**: 587, 593, 595
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-proof-loop.sh, docs/tests/test-work-parallel.sh, docs/tests/test-validate-tasks.sh, docs/tests/test-policy.sh
**Refined**: 0
**Reworked**: 0

## Problem

Even with a proof command, a worker that forgets to run it leaves a passing task unproven, and the prompts still spend words teaching the line's exact format. The runner already knows each task's **Tests**, so it can prove the task itself when the worker exits. It can also tidy the task file on the way to `review/`, where a breaker or worker has misplaced a heading.

## Done when (automated)

- [x] When a worker exits with `## Completed` written and no Proof line, `work` runs `./sprint.sh proof <id>` on the task's **Tests**; green lands it in `review/` proven, in both sequential and parallel runs (`bash docs/tests/test-work-parallel.sh`, `bash docs/tests/test-proof-loop.sh`)
- [x] A task with `**Tests**: none` and no Proof line lands in `review/` unproven, and the run summary names it with the one `./sprint.sh proof <id> "<cmd>"` line that proves it (`bash docs/tests/test-proof-loop.sh`)
- [x] `sprintbias_proof_rule`, `sprintbias_break_rule` and the crew prompts tell the agent to run `./sprint.sh proof <id> "<targeted test command>"` and no longer spell out the line's format; the task template's hint says the same; `docs/tests/test-policy.sh` stays under its word cap (`bash docs/tests/test-policy.sh`)
- [x] Landing a task in `review/` (work's `_land_completed`, and `./sprint.sh validate --fix` on a `review/` task) repairs its structure in place and prints one line per repair, plain `validate` reports the same issue without writing, and a second repair run changes nothing: a second `## Completed` merges into the first, and a `##` section found inside `## Completed` moves after it (`bash docs/tests/test-validate-tasks.sh`)

## Signoff (human)

None — a machine proves everything.

## Notes

- The repair is deterministic shell or python3 work; an AI pass only steps in when the file cannot be parsed.
- Keep the proof run inside the worker's `--jobs` slot so it does not add parallel load.
- Decided: the runner's proof runs right after the worker exits and before `_post_land` (breaker, audits, checks), because the breaker then works on a proven task and keeps its Proof line current as it does today. In the parallel runner it runs inside the background post-land job (the job keeps the slot), and when `_post_land_on` is off it still runs in a job, never in the parent's poll loop, so one slow suite never stalls the other launches.
- Decided: the runner calls `./sprint.sh proof <id>` with no command, so #583's reading of **Tests** (through `sprintbias_tests_entries`) is the one place that builds the commands; exit 2 ("neither") is the `**Tests**: none` case and lands unproven with the hint line.
- Decided: a failing runner proof lands the task in `review/` unproven, the way a no-proof task lands today. `proof` has already written the failure to `## Test log`, and the summary names it with the same `./sprint.sh proof <id>` hint. Reruns of a flake belong to #585.
- Decided (re-decided by the breaker): a task that already carries a Proof line is not re-proved, because the worker proved it and a second suite run only costs time. That holds only for a line this pass wrote, so when work starts a task from next/ it drops any earlier pass's Proof line (`_clear_stale_proof`). Before, a task `promote` sent back with failing Tests kept its old line, skipped the runner proof, and landed as proven.
- Decided: the end-of-run recap gains one line per task this run landed unproven: `#<id> in review, unproven → ./sprint.sh proof <id> "<cmd>"`, with the literal `<cmd>` placeholder when **Tests** is `none`, because the person or agent knows which command proves it and the runner does not.
- Decided: the prompts keep one short sentence of what the line means (landed: tests pass, dependents may start) and drop the format line and the "ends in pass, nothing after" wording; the manual's description of the line stays, and #596 rewords the manual's how-to-prove guidance.
- Decided: the structural repair is one shared lib function (used by `_land_completed` and by `validate-tasks.sh`) that ignores fenced blocks and `<!-- -->` hint comments, keeps every line (a merged second `## Completed` keeps its body, in order, under the first), and prints `  Repaired: <what> (<file>)` per repair; a file with nothing to repair is left byte-identical, because landing must be safe to run twice.
- Decided: "a `##` section inside `## Completed`" means a column-0 `##` heading that sits between `## Completed` and a `### ` subsection or Proof line belonging to `## Completed` below it; the stray section and its body move after the end of `## Completed`. `## Test log`, `## Outcome`, `## Questions` and other known trailing sections already after `## Completed` with nothing of Completed's below them are left in place.
- Decided: `validate` follows its existing title-fix contract: plain `validate` reports the structure issue, `--fix` repairs it in place, `--dry-run` shows the repair without writing; it repairs only files in `review/`, because the Done when names landing there and a `doing/` file may be mid-edit by a worker.

## References

docs/sprintbias/scripts/work.sh (_land_completed, _post_land, _route_result, the parallel poll loop near `_post_land_on`, the closing recap from TO_REVIEW)
docs/sprintbias/lib.sh (sprintbias_proof_rule, sprintbias_break_rule, sprintbias_has_proof, SPRINTBIAS_UNPROVEN_LABEL)
docs/sprintbias/scripts/crew.sh (member rule 4, orcha subagent rule)
docs/sprintbias/scripts/validate-tasks.sh
docs/sprintbias/scripts/proof.sh (from #583)
docs/tasks/.TEMPLATE-task.md
docs/tests/test-proof-loop.sh (asserts the prompt's format line today)

## Grounding

**Sources:** `DOCUMENTATION.md` (manual: the **landed** term and the Proof line), `docs/guides/running-tests.md` (test ladder and unit-script contract), `CLAUDE.md` (## Human-owned actions; prompt fragments in `lib.sh` keep under the `test-policy.sh` word cap, per `CONTRIBUTING.md` step 3)
**Standards:** `CONTRIBUTING.md` → ## Making a change, step 3, for a `lib.sh` prompt fragment (output contract plus a `sprintbias_policy` line, word cap); `docs/sprintbias/guides/test.md` → ## Edge cases, for the repair cases (none, one, many, malformed, round trip: repair twice is a no-op); `docs/sprintbias/guides/doc-style.md`, for the template hint.
**Terms:**
- **landed** — in `review/` with a proof line; its dependents may start.
**Touching:** docs/sprintbias/scripts/work.sh, docs/sprintbias/lib.sh (sprintbias_proof_rule, sprintbias_break_rule, sprintbias_tidy_task), docs/sprintbias/scripts/crew.sh, docs/sprintbias/scripts/validate-tasks.sh, docs/sprintbias/scripts/proof.sh (project-root line only), docs/tasks/.TEMPLATE-task.md, docs/tests/test-proof-loop.sh, docs/tests/test-work-parallel.sh, docs/tests/test-validate-tasks.sh, docs/tests/test-crew.sh, CHANGELOG.md
**Conflicts:**
- `docs/tests/test-proof-loop.sh` asserts the prompts carry `**Proof**: YYYY-MM-DD · <targeted test commands> · pass` and "ends in pass, nothing after" → those assertions are the old contract this task replaces; rewrite them to assert the `./sprint.sh proof` instruction and the format's absence.
- `DOCUMENTATION.md` still teaches writing the Proof line by hand → this task leaves the manual's wording alone; #596 rewords it for the four stages.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `work.sh` `_land_completed` (~1965) only prints `No **Proof**: line — in review, unproven` when the proof is missing; nothing runs the task's **Tests** after the worker exits. `_route_result` (~2025) and the parallel poll loop (~2563) call `_post_land` / `_land_completed` with no proof step.
- `sprintbias_proof_rule` (`lib.sh` ~1081) and the template hint (`.TEMPLATE-task.md` ~82) still spell out `**Proof**: YYYY-MM-DD · <targeted test commands> · pass`; `sprintbias_break_rule` (~1216) says "keep the **Proof**: line current"; crew member rule 4 (`crew.sh` ~327) says "fill its ## Completed section with its proof line".
- `validate-tasks.sh` repairs only titles under `--fix`; it has no check for a second `## Completed` or a `##` section inside it.
- `scripts/proof.sh` does not exist yet; #583 (in next/) builds it.

### Remaining work
- Run `./sprint.sh proof <id>` when a worker exits with `## Completed` and no Proof line, in the sequential and parallel paths (inside the job's slot), before the post-land steps.
- Recap line per task landed unproven, naming `./sprint.sh proof <id> "<cmd>"`; cover `**Tests**: none` and a failing proof in `test-proof-loop.sh`, and the parallel path in `test-work-parallel.sh`.
- Reword `sprintbias_proof_rule`, `sprintbias_break_rule`, crew rule 4 and the orcha subagent line, and the template hint, to the `proof` command; update `test-proof-loop.sh`'s format assertions; keep `test-policy.sh` under its cap.
- One shared structure-repair function used by `_land_completed` and `validate --fix`; cases in `test-validate-tasks.sh` (none, duplicate Completed, stray section, fenced or hint-comment headings untouched, second run no-op).
- A `### Changed` bullet under `## Unreleased` in `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.

## Plan Think

- **Verdict:** KEEP — `work.sh:1965` `_land_completed` only prints the unproven note; nothing runs **Tests** after the worker exits, and `validate-tasks.sh` repairs only titles.

## Completed

**Summary**: `work` now proves each finished task that has no Proof line by running `./sprint.sh proof <id>` on its **Tests** inside the job slot. Tasks it cannot prove land unproven, and the recap prints the proof line that would prove them. Landing in review/ and `validate --fix` repair a duplicated `## Completed` or a stray `##` section inside it. The prompts and the template now name the proof command instead of spelling out the line's format.

Tests run: `bash docs/tests/test-proof-loop.sh` (232 pass), `bash docs/tests/test-work-parallel.sh` (90), `bash docs/tests/test-validate-tasks.sh` (78), `bash docs/tests/test-policy.sh` (184), `bash docs/tests/test-crew.sh` (388), `./sprint.sh validate --commands`, `./sprint.sh validate --docs`, and `bash docs/tests/run-all.sh`. Each was run with `SPRINTBIAS_FAST` unset; see Edges found.

### Decided
- Decided: when **Tests** names checks, the recap line for an unproven task is `./sprint.sh proof <id>`, which reruns those checks. It is `./sprint.sh proof <id> "<cmd>"` only when proof.sh has no command to run, and the runner asks `proof --dry-run` which case applies. That keeps proof.sh the one place that reads **Tests**.
- Decided: the recap prints its unproven lines in their own block after the review checklist (`_report_unproven`). It reads the files on disk at the end of the run, so background jobs pass no state back to the parent.
- Decided: in the parallel pool, a completed task goes to a background job when it still needs a proof or any `_post_land` step is on (`_landing_job`). The job runs `_land_proof` first, then `_post_land` only when `_post_land_on` is true. The progress line now reads "post-landing (proof / breaker / audits)".
- Decided: proof.sh uses the working directory as the project root when that directory holds `docs/tasks`, and otherwise falls back to its own location. `work` runs from the project root just as sprint.sh does, so a sandboxed run proves the sandbox's task, never the framework checkout's.
- Decided: the structure repair is awk, not python3, and reuses `SPRINTBIAS_AWK_FENCE`, so fences read the same as they do for every proof reader. Content that belongs to `## Completed` is a known `###` subsection (Files changed, Decided, Edges found, Assumptions, Doc follow-ups, Rules checked), a `**Summary**:` line, or a Proof line in any outcome.
- Decided: `validate` repairs structure only under `--fix`; `--fix --dry-run` prints `[DRY RUN] Would repair: …`. This follows the title fix's contract. A file whose only issues are repairable counts as fully repaired.
- Decided: work's own `_unproven_note` hold hint now points at `./sprint.sh proof <id> "<targeted test command>"` instead of the hand-written format. promote's matching note belongs to promote.sh (#585 is touching it) and is left alone.

### Edges found
- Round trips: a `## Completed` inside a column-0 `<!-- -->` hint comment, or a `##`/`###` heading inside a fence, is text and is never moved (test-validate-tasks Test 19).
- Again and after: a second repair run, through `validate --fix` and through landing, leaves the file byte-identical.
- Empty, one, many, malformed: a clean review/ task is untouched; three `## Completed` merge in order; CRLF headings merge; a doing/ task with the same mess is left to its worker.
- Neighbors: in the sandboxed tests, work.sh runs from the repo while the working directory is the sandbox. Before the PROJECT_ROOT change, proof.sh would have proved (and written to) the real checkout's task with the same id. Fixed in proof.sh.
- Neighbors: a double quote inside crew.sh's double-quoted member rule 4 broke the crew prompts for a few minutes during this work. Fixed by escaping it. Task #592's breaker saw this as a flaky `test-policy.sh` and filed `docs/bugs/5-flaky-test-bash-docs-tests-test-policy-sh-592.md`. The cause is gone, so that bug can be closed.
- Neighbors (breaker): `promote`'s send-back and a polish reopen leave the earlier pass's Proof line in the file, and the runner skipped any task that had one, so a task whose Tests had just failed landed in review/ as proven and released its dependents. Fixed: `_clear_stale_proof` in work.sh drops it when the task enters doing/ from next/, in both sequential and parallel runs (test-proof-loop Test 3b, "sent back").
- Round trips (breaker): reworked tasks carry a labeled `## Completed (round 2)`. The repair read it as a stray section, moved its `### Files changed` up into the first Completed, and left its summary under the orphaned heading at the bottom. Fixed: a labeled `## Completed …` merges whole, keeping its label as a `### ` line (test-validate-tasks Test 19, "labeled Completed"). Repairing a copy of every task in this repo twice now leaves the second run byte-identical, with no line lost.
- Environment: this session exports `SPRINTBIAS_FAST=on`, which fails test-crew.sh's steady-orcha cases whether or not this change is present. Run the suite with it unset.

### Files changed
docs/sprintbias/scripts/work.sh
docs/sprintbias/lib.sh
docs/sprintbias/scripts/crew.sh
docs/sprintbias/scripts/validate-tasks.sh
docs/sprintbias/scripts/proof.sh
docs/tasks/.TEMPLATE-task.md
docs/sprintbias/help/work.md
docs/sprintbias/help/validate.md
docs/tests/test-proof-loop.sh
docs/tests/test-work-parallel.sh
docs/tests/test-validate-tasks.sh
docs/tests/test-crew.sh
CHANGELOG.md
docs/tasks/backlog/573-write-the-check-for-rule-edge-cases-neighbors-that.md
docs/tasks/backlog/613-write-the-check-for-rule-each-decided-line-holds-u.md

### Rules checked
- Prove each Done when case with a test that runs without a person — pass (docs/tests/test-proof-loop.sh:302)
- Each test sets up what it needs — pass (docs/tests/test-proof-loop.sh:305, sandbox and stub scripts)
- Only a failure still unexplained lands without Proof — pass (docs/sprintbias/scripts/work.sh:2044 `_land_proof`; the failure goes to ## Test log)
- Edge cases: round trips — fail, fixed (docs/sprintbias/lib.sh:2996, labeled `## Completed (round N)`)
- Edge cases: again and after — pass (docs/tests/test-validate-tasks.sh:411, second repair byte-identical)
- Edge cases: empty, one, many, malformed — pass (docs/tests/test-validate-tasks.sh:417-440)
- Edge cases: neighbors that read the same data — fail, fixed (docs/sprintbias/scripts/work.sh `_clear_stale_proof`; evidence added to #573)
- Follow the project's written standards (prompt fragment carries contract + policy line) — pass (docs/sprintbias/lib.sh:1108 `sprintbias_policy test`; test-policy.sh under its cap)
- Each Decided: line holds up — fail, fixed (the not-re-proved Decided line, re-decided under ## Notes; filed the check as #613)
- Before release: person steps join the plan's human test — pass (task has no person steps; ## Signoff (human) is None)
- Done when met and its Proof passed — pass (the Proof line below)

### Doc follow-ups
- `DOCUMENTATION.md` — still teaches writing the Proof line by hand; #596 rewords it for the four stages (named in this task's Grounding).

**Breaker**: 9 cases tried · 2 fixed · 0 filed · $2.12

**Proof**: 2026-11-17 · bash docs/tests/test-proof-loop.sh; bash docs/tests/test-work-parallel.sh; bash docs/tests/test-validate-tasks.sh; bash docs/tests/test-policy.sh · pass
