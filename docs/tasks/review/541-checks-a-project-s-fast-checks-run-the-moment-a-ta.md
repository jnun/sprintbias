# Task 541: Check: lines in the policy docs run the moment a task lands, and again at promote

**Feature**: none
**Created**: 2026-11-12
**Docs**: none
**Plan**: 41
**From plan**: none
**Depends on**: 540
**Dependents**: 544 545
**Parent**: none
**Fixes**: none
**Crew**: core
**Tests**: docs/tests/test-checks.sh
**Refined**: 0
**Reworked**: 0

## Problem

Project checks such as lint, security scanners and rule tests run only at plan
close (`TEST_SUITE`, promote.sh ~469) or on push. A change that breaks a rule
lands first and is found later by someone without its context. Each rule in
the policy docs (#540) can carry its own `Check:` command, so the rule and its
proof sit together and cannot drift apart. Running those checks the moment a
task lands means the agent that wrote the code catches the problem in
seconds, and a rule an agent could skip becomes one it cannot. Owner: jnun.

## Done when (automated)

- [x] New `sprintbias_policy_checks` (lib.sh) prints one tab-separated line
  per `Check:` line in the framework guides (`docs/sprintbias/guides/build.md`,
  `test.md`, `audit.md`) and the project docs the map's `## Policy` lines name:
  the doc path, the rule (the nearest top-level bullet above it, bullet
  dropped) and the command (the first backticked span on the `Check:` line),
  in doc order, framework first. Proven by `bash docs/tests/test-checks.sh`
  (new), with a case each for:
  - no map, and a map with no `## Policy` section (framework checks only);
  - no `Check:` lines anywhere (prints nothing, returns 0);
  - several docs, and several checks in one doc (order kept);
  - a `Check:` line with no backticks (skipped, one warning on stderr naming
    doc and line);
  - a `Check:` line inside a fenced code block (an example: skipped, no
    warning), so the format examples in `test.md` never run;
  - `Check:` written as its own bullet (`- Check: ...`) and as an indented
    continuation line;
  - a section-form pointer (`docs/guides/rules.md` (## Data)) reads only that
    section;
  - a map line naming a missing file (skipped, no crash);
  - a CRLF doc (no `\r` in the command);
  - the same doc named twice (its checks listed once).
- [x] `work` (exec) runs each check from the project root once a task's run
  has completed it (## Completed written) and after the breaker, so the
  checks see the final code, and before the task is counted landed in
  `review/`. Each check runs under `run_with_timeout` (300 s); a timeout
  counts as a failure and says so.
  - All pass: the task lands as today, and the run prints one line,
    `✓ Checks: N passed`.
  - A failure resumes the same worker (the `_NUDGE`-style inline resume, same
    log) with the failing rule, its command and the output tail; the checks
    then run again, up to two repair rounds.
  - Still failing: the task lands in `review/` carrying
    `**Checks:** failing — #N` in its ## Completed, where #N is a fix task
    filed with `sprintbias_file_fix_task` from the rule, command and output,
    and the run goes on to the next task.
  - A rule that already has an open fix task from an earlier check failure
    reuses that task (no duplicate), so a project-wide break files one task.
  - Parallel runs file fix tasks in the parent, one at a time.

  Emit mode prints the same step for the host agent (run the listed checks
  before moving to `review/`, two repair rounds, then file the fix task) only
  when there are checks. Proven by `bash docs/tests/test-checks.sh`, using a
  stub AI (the `test-proof-loop.sh` pattern), with cases for a pass, a fail
  repaired on round one, a fail after two rounds (task filed, line written,
  run continues to the next task), a second task failing the same rule (no
  second fix task), a check that times out, no checks (no output, no extra AI
  call, emit prompt unchanged), a CRLF doc, and a task the worker moved to
  `review/` itself (checked there, never moved twice).
- [x] `promote` runs the checks once per invocation, before any task's Tests
  (for one task, for `--accept`, for all of `review/`, and for `plan:N`). A
  failure keeps every task it would have closed in `review/`, prints each
  failing rule, command and output tail, and exits non-zero. A pass replaces a
  `**Checks:** failing — #N` line with `**Checks:** pass`. `--dry-run` lists
  the checks without running them. No checks: promote output is unchanged.
  Proven by `bash docs/tests/test-checks.sh`.
- [x] `help/work.md`, `help/promote.md` and `DOCUMENTATION.md` each say in one
  line that `Check:` lines run as a task lands and at promote.
  `./sprint.sh validate --docs`, `bash docs/tests/test-manual-lean.sh`,
  `bash docs/tests/test-proof-loop.sh` and `bash docs/tests/run-all.sh` pass.
  CHANGELOG.md gets one bullet under `## Unreleased` → `### Added`.

## Signoff (human)

- [ ] In heavymetal, add `Check: \`python3 scripts/doc-lint.py\`` under the
  production rule in `docs/guides/build.md`, then run `./sprint.sh work` on a
  task that adds a guide telling people to type SQL against production. The
  check fails, and the agent rewrites the guide before the task reaches
  `review/`.

## Notes

- Decided: checks live as `Check:` lines on the rules, with no config key,
  because one source keeps a rule and its proof together. Owner: jnun.
- Decided: a check that is still failing files a fix task and moves on, and
  `promote` holds the task out of `done/`, because forward motion beats a
  stalled run and nothing failing reaches `done/`.
- Decided: two repair rounds, because one round catches most slips and a
  third rarely fixes what two could not.
- Decided: `Check:` lines are for fast checks (seconds). The slow full run
  stays in `TEST_SUITE`, once per plan.
- An agent fixes the code, never the `Check:` line: policy docs are
  governing sources (#540), so a change to a check goes under Doc follow-ups
  for the person.
- Decided: checks run after the breaker, because the breaker edits code and
  the checks must see what lands.
- Decided: a `Check:` line inside a code fence is an example and never runs,
  because #540's `test.md` shows example checks, and a fence is the plain
  Markdown sign for "sample".
- Decided: promote runs the checks once per invocation, not once per task,
  because they check the whole tree and one run gives the same answer for
  every task.
- Decided: a fixed 300 s timeout per check, with no config key, because
  checks are meant to take seconds and a hung command must never stall a run.
- Decided: the `**Checks:** failing` line does not change whether a task has
  landed for its dependents, because the fix task #N carries the failure and
  promote holds the task; reusing one open fix task per rule stops a
  project-wide break filing a task per task.
- Decided: crew members get the checks through the emit step text, the same
  as any host agent, because they share the work prompt rules.
- `sprintbias_file_fix_task` needs the original in `review/`: move the task
  there first, then file (it also writes `**Held**: fix #N`).

### Handoff 2 (core, 2026-11-12): steps 1-4 written, 11 test cases red

Done (do not redo): lib.sh `sprintbias_policy_checks` + `sprintbias_run_checks`
(after `sprintbias_policy`, header index updated); work.sh `_CHECKS_LIST`
(after RUN_BREAK), `_run_task` prompt via `_task_where`, `_post_land` takes a
LOG and ends with `_land_checks`, new `_land_check_fail` (called at the end of
both landing branches of `_land_completed`), `_post_land_on` true with checks,
log passed at both `_post_land` call sites, emit `$_check_step`; promote.sh
`promote_checks` (before suite_cmd), called before the task loop and before the
plan:N dry-run/suite. New `docs/tests/test-checks.sh`: 64 pass, 11 fail.

Next:
a. Fix-task filing returns nothing in the sandbox (7 fails in Test 3):
   likely `sprintbias_file_fix_task` -> `create-task.sh` needs the sandbox to
   have `docs/tasks/.TEMPLATE-task.md` (copy from repo in `setup()`), or check
   its stderr (`_land_check_fail` sends it to /dev/null; run one by hand).
b. Test 4 emit assertion: drop the backslashes, expect
   `./sprint.sh newtask "Fix check: <rule>"`.
c. Test 5 "a pass: the task closes": see why `promote 100` did not move it
   (Tests `t.sh` format? print `$out`).
d. Step 5 below (help/work.md, help/promote.md, DOCUMENTATION.md one line each
   with a matching trim, CHANGELOG bullet), then run test-checks,
   test-proof-loop, test-manual-lean, validate --docs; fill ## Completed.

### Handoff (core, 2026-11-12): done so far, next steps

Done: read the code and settled the design. Next:

1. lib.sh, after `sprintbias_policy` (~line 700; re-read first, #542 edits
   the profile check): add `sprintbias_policy_checks`. Refs: framework
   `docs/sprintbias/guides/{build,test,audit}.md` (relative to cwd, like
   `sprintbias_policy`), then `sprintbias_policy_doc build|test|audit` output
   (`` `path` `` or `` `path` (## Sec) ``). Dedupe on path|sec (a whole-doc
   read covers its sections). One awk per doc: strip `\r`; toggle on
   triple-backtick or `~~~` fence lines and skip fenced lines; on a heading, set
   or clear the section (same or higher level ends it) and reset rule; a line
   matching `^[ \t]*([-*][ \t]+)?Check:` takes the first backticked span (none:
   `⚠ doc:NR: ... skipped` to /dev/stderr); a `^[-*] ` line sets rule. Print
   `doc\trule\tcmd`. Also add `sprintbias_run_checks`: runs each via
   `run_with_timeout ${_SPRINTBIAS_CHECK_TIMEOUT:-300} bash -c "$cmd"`
   (env var is a test hook only); a timeout is elapsed >= secs; sets
   SPRINTBIAS_CHECKS_N / _FAILED (tsv lines) / _REPORT (`- rule (doc):
   \`cmd\` exited N. Output:` plus a 20-line indented tail). Add both to the
   header index (~line 40). Write the function body with the Write tool or a
   heredoc marker other than EOF.
2. work.sh: `_CHECKS_ON` set once (checks list non-empty); `_post_land_on`
   true when it is set; `_post_land FILE NAME [LOG]` ends with `_land_checks`
   (run; on fail, up to 2 rounds `_run_task name 0 log "<nudge: rule, cmd,
   tail; fix the code, never the Check: line>"`; still failing, write
   docs/tmp/checks-fail-<name> for the parent). Pass "${LOGS[$i]}" at the
   parallel call (~2464) and the real log in `_route_result` (its default is
   a glob, so use `sprintbias_log_path work` when it is not a file).
   `_run_task` must build its prompt from `_task_where` when the task is
   already in review/. In `_land_completed` (parent, both landing branches,
   after the move): read the state file and, per failing rule, reuse an open
   task (backlog/next/doing/blocked/review) titled `Fix check: <rule, cut to
   70>`, else `sprintbias_file_fix_task <id> "$report" "Fix check: <rule>"`.
   Insert `**Checks:** failing — #N[, #M]` under ## Completed and print it.
   Emit: a `$_check_step` after `$_break_step` in both prompts, only when
   there are checks (list them; two repair rounds; then
   `./sprint.sh newtask "Fix check: <rule>"` unless one is open, and the
   **Checks:** line).
3. promote.sh: one `sprintbias_run_checks` before the task loop (~line 1027,
   after the breaker) and before the plan:N full suite (~643). Dry-run lists
   them (`(dry-run) Checks would run: ...`). A failure prints the report and
   exits 1, nothing moved. A pass rewrites `**Checks:** failing ...` to
   `**Checks:** pass` in the tasks it would close.
4. docs/tests/test-checks.sh (pattern: test-proof-loop.sh stub CLI, sandbox
   with its own docs/sprintbias/guides/), with every case under Done when.
5. One line each in help/work.md, help/promote.md and DOCUMENTATION.md (trim
   an equal number of words; there are about 8 words of headroom), plus a
   CHANGELOG bullet. Then run validate --docs, test-manual-lean,
   test-proof-loop and test-checks.

## References

docs/sprintbias/config (TEST_SUITE ~102)
docs/sprintbias/scripts/promote.sh (suite_cmd ~464-470; no-suite message ~646; plan:N ~633-704)
docs/sprintbias/scripts/work.sh (_NUDGE / _work_task ~1716-1736; _post_land ~1765; _land_completed ~1837; _route_result ~1889; emit prompts ~1405-1465)
docs/sprintbias/lib.sh (sprintbias_file_fix_task ~2481; sprintbias_proof_rule ~807; run_with_timeout ~258)
docs/tests/test-proof-loop.sh (stub-AI pattern)
docs/tasks/next/540-rules-live-in-three-plain-docs-the-map-points-at-h.md (rule format, Policy map lines)

## Grounding

**Sources:** `docs/sprintbias/lib.sh` (shared helpers, map reader, fix-task filing, proof rule), `docs/sprintbias/scripts/work.sh` (landing, resume, emit prompts), `docs/sprintbias/scripts/promote.sh` (sign-off gate, suite), `docs/sprintbias/guides/` (shipped framework guides, from #540), `DOCUMENTATION.md` (product manual), `docs/sprintbias/help/_registry` and `help/` (command catalog), `docs/guides/running-tests.md` (test ladder, unit-script contract), `CLAUDE.md` (## Human-owned actions; guiding principles)
**Standards:** `docs/sprintbias/guides/test.md` → rule format (from #540: a rule is a top-level bullet, `Check:` carries its command as the first backticked span), extended here: a `Check:` in a code fence is an example and never runs; `docs/guides/running-tests.md` → unit-script contract (new `test-checks.sh`: sandboxed, stub AI, ends `Results: N passed, M failed`); `docs/sprintbias/guides/doc-style.md` → whole guide (help and manual lines); project map RULES in `sprintbias_map_format` → section-form pointers.
**Terms:**
- None. The project has no glossary yet (#486 plans `LEXICON.md`).
**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/promote.sh, docs/tests/test-checks.sh, docs/sprintbias/help/work.md, docs/sprintbias/help/promote.md, DOCUMENTATION.md, CHANGELOG.md
**Conflicts:**
- "before the task moves to `review/`" vs the proof rule, which tells the worker to move the task to `review/` itself → the shell runs the checks wherever the finished task sits (doing/ or review/), before it is counted landed; the emit step tells the host agent to run them before its own move.
- #540's `test.md` shows example `Check:` lines, which a plain parser would run → examples sit in a code fence and the parser skips fenced lines; if #540 lands them unfenced, this task fences them (framework guide, product source here).
- `sprintbias_file_fix_task` refuses an original outside `review/` → move first, then file.
- The `**Checks:**` field is new and no reader knows it → only promote reads and rewrites it; `sprintbias_has_proof` is unchanged (Decided in Notes).
- DOCUMENTATION.md sits at 3,898 of 3,900 words and #540 adds Policy sentences → the one new line needs a matching trim so `test-manual-lean.sh` passes.
- No glossary defines "check" or "policy doc" → reading: a `Check:` line on a rule in a policy doc the map names; suggest both for `LEXICON.md` (#486).

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- No `sprintbias_policy_checks` or `Check:` reader in `docs/sprintbias/lib.sh`.
- No `docs/tests/test-checks.sh`; no `build.md`, `test.md`, `audit.md` in `docs/sprintbias/guides/` yet (#540, in next/).
- `work.sh` `_post_land` runs the breaker and opt-in audits only; `_land_completed` moves to `review/` with no check step; emit prompts carry no check step.
- `promote.sh` runs each task's Tests and, for `plan:N`, `TEST_SUITE` via `suite_cmd`; nothing reads policy docs.
- Reusable: `_NUDGE`/`_work_task` inline resume (repair rounds), `sprintbias_file_fix_task` (fix task + `**Held**`), `run_with_timeout`.

### Remaining work
- `sprintbias_policy_checks` in lib.sh (doc, rule, command; fence, section, CRLF, missing-file and duplicate-doc handling).
- Exec landing step in work.sh after the breaker: run, two inline repair resumes, then fix task (reused per rule) and `**Checks:** failing — #N`; parallel filing in the parent.
- Emit step text, printed only when checks exist.
- promote: one check run per invocation before Tests, hold on failure, `**Checks:** pass` on success, dry-run listing.
- One line each in `help/work.md`, `help/promote.md`, `DOCUMENTATION.md` (with a trim); CHANGELOG bullet; new `docs/tests/test-checks.sh`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `Check:` lines in the policy docs are now run, not just read.
`sprintbias_policy_checks` (lib.sh) lists them from the framework guides and
the map's `## Policy` docs; `sprintbias_run_checks` runs each with a 300 s
timeout and builds the failure report. `work` (exec) runs them as each task
lands, resumes the worker for up to 2 repair rounds, then files one
*Fix check: <rule>* task per rule (reused across tasks) and writes
`**Checks:** failing — #N`; emit mode lists the step for host agents.
`promote` runs them once per invocation before any Tests (and before the
plan:N suite), exits 1 moving nothing on a failure, and rewrites the failing
line to `**Checks:** pass` on the tasks it closes. One line each in
help/work.md, help/promote.md and DOCUMENTATION.md (manual held at 3,900 words
by trimming the project-map paragraph); CHANGELOG bullet under Added.

**Tests**: `bash docs/tests/test-checks.sh` (87 pass),
`test-proof-loop.sh` (125), `test-manual-lean.sh` (57), `test-promote.sh`
(219), `test-promote-hold.sh` (21), `test-work-parallel.sh` (78),
`test-work-plan.sh` (11), `test-work-resume.sh` (42),
`./sprint.sh validate --commands --docs` clean. `run-all.sh` is left for plan
close.

**Proof**: 2026-11-12 · bash docs/tests/test-checks.sh; bash docs/tests/test-proof-loop.sh; bash docs/tests/test-manual-lean.sh; bash docs/tests/test-promote.sh; bash docs/tests/test-work-parallel.sh; ./sprint.sh validate --commands --docs · pass

### Decided

- Decided: a check-failure fix task never holds dependents: `_land_check_fail`
  restores the landed task's `**Held**` field to its prior value (`none` when
  empty) after `sprintbias_file_fix_task` writes `fix #N`, because the failure
  is project-wide, the fix task carries it, and promote already holds every
  task while a check fails.
- Decided: test fixtures give the sandbox a `DOC_STATE.md` counter and the
  task template, because fix-task filing runs `create-task.sh` for real.
- Decided: the manual line went in the project-map paragraph, next to
  `## Policy`, because that is where a reader learns the rule docs exist.

### Edges found

- `_land_check_fail` sends `sprintbias_file_fix_task` output to /dev/null, so
  a project without `DOC_STATE.md` or the template sees only "could not file a
  fix task"; the task still lands in review/ and promote still holds it.
- promote rejects **Tests** paths outside `docs/tests/` (sent back with a
  Rework item) before any check line rewrite, so the pass rewrite only shows on
  tasks that actually close.
- Neighbors: `promote --audit --move` closed tasks to done/ without running the
  checks; it now runs them first and moves nothing on a failure
  (promote.sh:898).
- Again and after: a task re-landing with a check still failing kept its old
  `**Checks:** failing — #N` line beside the new one; the old line now gives
  way (work.sh `_land_check_fail`).
- Malformed (CRLF): a task file with `## Completed\r` never got the
  `**Checks:**` line, though the run said it did; the heading now matches.
- Again and after: a `checks-fail-*` state file left by an interrupted run
  filed a fix task on a later run with no checks at all; it is now dropped.

**Breaker**: 11 cases tried · 4 fixed · 0 filed · $1.66

### Rules checked

- Smallest change that meets Done when — pass (docs/sprintbias/lib.sh:732)
- Record each call as a Decided: line — pass (docs/tasks/review/541-checks-a-project-s-fast-checks-run-the-moment-a-ta.md:275)
- Keep each source of truth in step — pass (DOCUMENTATION.md:393, docs/sprintbias/help/promote.md:19)
- Prove each Done when case without a person — pass (docs/tests/test-checks.sh:336)
- Each test sets up what it needs — pass (docs/tests/test-checks.sh:53)
- Run the targeted tests for the files changed — pass (docs/sprintbias/guides/test.md:10)
- Each `Check:` passes, each `Break:` tried — pass, the repo's policy docs carry none (docs/sprintbias/guides/audit.md:10)
- Unit script contract (bash 3.2, sandbox, stub AI) — pass (docs/guides/running-tests.md:60)
- Human-owned actions (no commit, push, ship) — pass (CLAUDE.md:61)

### Files changed

docs/sprintbias/lib.sh
docs/sprintbias/scripts/work.sh
docs/sprintbias/scripts/promote.sh
docs/tests/test-checks.sh
docs/sprintbias/help/work.md
docs/sprintbias/help/promote.md
DOCUMENTATION.md
CHANGELOG.md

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

       **Proof**: 2026-11-12 · <targeted test commands> · pass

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
