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

- [ ] When a worker exits with `## Completed` written and no Proof line, `work` runs `./sprint.sh proof <id>` on the task's **Tests**; green lands it in `review/` proven, in both sequential and parallel runs (`bash docs/tests/test-work-parallel.sh`, `bash docs/tests/test-proof-loop.sh`)
- [ ] A task with `**Tests**: none` and no Proof line lands in `review/` unproven, and the run summary names it with the one `./sprint.sh proof <id> "<cmd>"` line that proves it (`bash docs/tests/test-proof-loop.sh`)
- [ ] `sprintbias_proof_rule`, `sprintbias_break_rule` and the crew prompts tell the agent to run `./sprint.sh proof <id> "<targeted test command>"` and no longer spell out the line's format; the task template's hint says the same; `docs/tests/test-policy.sh` stays under its word cap (`bash docs/tests/test-policy.sh`)
- [ ] Landing a task in `review/` (work's `_land_completed`, and `./sprint.sh validate --fix` on a `review/` task) repairs its structure in place and prints one line per repair, plain `validate` reports the same issue without writing, and a second repair run changes nothing: a second `## Completed` merges into the first, and a `##` section found inside `## Completed` moves after it (`bash docs/tests/test-validate-tasks.sh`)

## Signoff (human)

None — a machine proves everything.

## Notes

- The repair is deterministic shell or python3 work; an AI pass only steps in when the file cannot be parsed.
- Keep the proof run inside the worker's `--jobs` slot so it does not add parallel load.
- Decided: the runner's proof runs right after the worker exits and before `_post_land` (breaker, audits, checks), because the breaker then works on a proven task and keeps its Proof line current as it does today. In the parallel runner it runs inside the background post-land job (the job keeps the slot), and when `_post_land_on` is off it still runs in a job, never in the parent's poll loop, so one slow suite never stalls the other launches.
- Decided: the runner calls `./sprint.sh proof <id>` with no command, so #583's reading of **Tests** (through `sprintbias_tests_entries`) is the one place that builds the commands; exit 2 ("neither") is the `**Tests**: none` case and lands unproven with the hint line.
- Decided: a failing runner proof lands the task in `review/` unproven, the way a no-proof task lands today. `proof` has already written the failure to `## Test log`, and the summary names it with the same `./sprint.sh proof <id>` hint. Reruns of a flake belong to #585.
- Decided: a task that already carries a Proof line is not re-proved, because the worker proved it and a second suite run only costs time.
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
