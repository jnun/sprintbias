# Task 520: Breaker finishes on a normal task: raise its default turn cap and timeout (25 turns and 900s stopped all five plan 38 breakers)

**Feature**: none
**Created**: 2026-11-10
**Docs**: none
**Plan**: none
**From plan**: 38
**Depends on**: 522
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: core
**Tests**: bash docs/tests/test-edge-cases.sh; bash docs/tests/test-work-parallel.sh
**Refined**: 0
**Reworked**: 0

## Problem

<!-- sb:hint  Clear, simple language. Concisely define the problem at a high
     level — who is stuck, what is wrong, why it matters. 2–5 short sentences.
     User-story height — not a build plan. -->

The built-in breaker (`polish --break`, also run by `promote` at sign-off) stops before it finishes on a normal task. On plan 38 it finished only on #509 (34 cases); on #505, #506, #507, #508 and #510 it stopped at the 25-turn cap or the 900s timeout, so most landed work reached sign-off unchecked. A rerun under the same caps stops again. People and crews need a breaker that finishes by default, can still be capped per project, and never blocks or crashes the main flow when it cannot finish.

## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [x] The shipped defaults let a normal breaker finish: BREAK_MAX_TURNS and BREAK_TIMEOUT default above every finished or capped breaker run in docs/tmp (26 turns, 875s), in config, lib.sh and help/work.md alike (`bash docs/tests/test-edge-cases.sh`, Test 9)
- [x] Both stay overridable: config.local and the SPRINTBIAS_BREAK_* environment win over the default, and BREAK_TIMEOUT=0 still means no limit (`bash docs/tests/test-edge-cases.sh`, Test 9)
- [x] A malformed or empty cap (abc, -5, blank) falls back to the default instead of reaching the CLI or the watchdog (`bash docs/tests/test-edge-cases.sh`, Test 9)
- [x] The sign-off breaker obeys the same one timeout: BREAK_TIMEOUT=0 does not kill it at once, and a timed-out breaker still stamps the task and never blocks promote (`bash docs/tests/test-edge-cases.sh`, `bash docs/tests/test-work-parallel.sh`)

## Signoff (human)

<!-- sb:hint  What only a person can judge: user stories to try, screens to
     look at, real hardware to try. Never holds the work: in a plan these
     gather into one human test, run at the end. Leave empty when a machine
     proves everything. -->

- [ ]

## Notes

<!-- sb:hint  Optional helpful hints that assist the developer: constraints, edge
     cases, gotchas. Guidance from answered questions also lives here when it
     shapes how (and is not already a success criterion). Leave empty if none. -->

## Grounding

**Touching:** docs/sprintbias/config, docs/sprintbias/lib.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/help/work.md, docs/guides/field-trial.md, docs/tests/test-edge-cases.sh, CHANGELOG.md
**Standards:** docs/sprintbias/guides/doc-style.md; config caps follow the existing BUDGET_/AUDIT_ pattern (config default, config.local and env override)

## References

docs/plans/38-plan-check-and-status-one-story-fast-robust.md
docs/sprintbias/lib.sh
docs/sprintbias/config

<!-- sb:hint  Direct paths to docs or files known to be related. One path per
     line. Leave empty if none. -->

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

       **Proof**: 2026-11-10 · <targeted test commands> · pass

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

## Completed

**Summary**: The breaker's default caps rose from 25 turns / 900s to 50 turns / 2400s so it finishes on a normal task, malformed caps fall back to the default, and the sign-off breaker now uses only its own watchdog, so BREAK_TIMEOUT=0 no longer kills it at once.

Tests run: `bash docs/tests/test-edge-cases.sh` (231/231), `bash docs/tests/test-work-parallel.sh` (78/78), `bash docs/tests/test-crew.sh` (367/367), `./sprint.sh validate --commands --docs` (all surfaced). `bash docs/tests/run-all.sh`: 53 of 53 scripts passed (finished after landing).

### Files changed
docs/sprintbias/config
docs/sprintbias/lib.sh
docs/sprintbias/scripts/work.sh
docs/sprintbias/help/work.md
docs/guides/field-trial.md
docs/tests/test-edge-cases.sh
CHANGELOG.md

### Decided
- Decided: defaults BREAK_MAX_TURNS=50 and BREAK_TIMEOUT=2400, because the 49 breaker logs in docs/tmp show the turn cap binding (every error_max_turns run stopped at 26 turns, finished runs used 9-26) and the slowest pace (~49s/turn, #419) puts 50 turns near 2400s; the timeout is the backstop, not the usual stop
- Decided: no cost cap is added with the higher turn cap, because the project rule is no budget cap by default (BUDGET_BREAK stays opt-in); finished runs cost $0.16-$1.16
- Decided: a malformed cap (abc, -5, 0x10, blank, 0 turns, over 9 digits) falls back to the default, and a trailing comment, quotes, spaces or CRLF are stripped, because that matches how config reads BUDGET_* values and keeps garbage away from --max-turns and the watchdog's sleep
- Decided: the sign-off breaker drops its outer run_with_timeout, because sprintbias_break_run already owns the timeout (kills the CLI tree, stamps the task); the outer one killed at once when BREAK_TIMEOUT=0 and, at equal timeouts, raced the inner watchdog and left the CLI grandchild running
- Decided: the field-trial guide's "push the breaker harder" example moves to 80 turns / 3600s, because its 40 / 1200 would now lower the caps; only those two lines changed (the file has another agent's unstaged edit)

### Edges found
- malformed input: BREAK_MAX_TURNS=abc reached the CLI as `--max-turns abc`; now falls back to 50 (fixed, test-edge-cases Test 9)
- config forms: `BREAK_TIMEOUT=1200 # note`, quoted and CRLF values read as the default; now read as written (fixed)
- timeout 0 at sign-off: run_with_timeout 0 killed every sign-off breaker immediately (fixed, test "sign-off, timeout 0")
- hung breaker at sign-off: stopped at BREAK_TIMEOUT, stamped "not run (timed out after Ns)" with the re-run command, promote goes on (test "sign-off, hung breaker")
- neighbors: work's background breaker timeout (test-work-parallel case 7) and config.local / env override still pass

**Breaker**: not run (this task changes the breaker itself; lead reruns breakers on #505-#510 next)

**Proof**: 2026-11-10 · bash docs/tests/test-edge-cases.sh; bash docs/tests/test-work-parallel.sh; bash docs/tests/test-crew.sh; ./sprint.sh validate --commands --docs · pass
