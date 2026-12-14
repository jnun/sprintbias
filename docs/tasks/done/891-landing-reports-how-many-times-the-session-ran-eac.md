# Task 891: Landing reports how many times the session ran each test command

**Feature**: none
**Created**: 2026-12-11
**Plan**: 67
**From plan**: none
**Depends on**: 888, 890
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-work-landing-test-runs.sh
**Refined**: 0
**Reworked**: 0

## Problem

Nobody can see how often a worker ran the tests until someone reads the session logs by hand, as we did on 2026-12-11 to find 4–13 full `ios_test.sh` runs per task. Landing already reads the session log for other steps. It should report how many times the session ran each **Tests** script and the full suite, split into targeted runs and whole-codebase runs, so a person watching a run sees the cost as each task lands. Targeted runs are expected and cheap; a whole-codebase run inside a task is the cost to flag.

## Done when (automated)

- [x] Landing prints one **Test runs** line per task, in the `_step_line` form, with two counts read from the Bash tool calls in the worker's session log: targeted runs (a test script under the test root or a **Tests** entry run with a filter, or a single test file, and `./sprint.sh proof`) and whole-codebase runs (TEST_SUITE, the map's **Test:** command, `run-all.sh`, or a script the map's **Test one:** line marks run-everything, run with no filter), for example `  · Test runs: counted — 7 targeted · 1 whole-codebase (ios_test.sh ×1)`; a session that ran none prints `none`. `bash docs/tests/test-work-landing-test-runs.sh` lands a stub session whose log holds both kinds and sees both counts, and a session with no test calls and sees `none`.
- [x] A plan member (`sprintbias_in_open_plan`) whose session ran any whole-codebase run gets the line as a finding (`⚠ Test runs: findings — …`), never a hold: the task still lands in review/. Targeted runs are never a finding, however many, and a task in no plan prints the plain line. `bash docs/tests/test-work-landing-test-runs.sh` checks a plan member with one whole run (⚠, lands), one with 20 targeted runs (no ⚠), and a task in no plan with a whole run (no ⚠).
- [x] Landing writes one `test_runs` journal event (`sprintbias_journal`) per task with `task`, `targeted`, `whole`, and one field per script (its path as the key, its run count as the value), so a later status or report can read it. `bash docs/tests/test-work-landing-test-runs.sh` reads the event from the run journal.
- [x] A log the counter cannot read (no Claude `tool_use` or Grok Messages-stream tool events, a missing log, or no python3) prints `· Test runs: skipped — not counted`, never an error, and the task still lands. `bash docs/tests/test-work-landing-test-runs.sh` checks a log of plain text lines and a missing log.
- [x] Commands that only name a test script (`cat`, `grep`, `sed` over it) count nothing; a command that runs two test scripts with `&&` counts each. `bash docs/tests/test-work-landing-test-runs.sh`

## Signoff (human)

## Notes

- Decided: a report and a finding, never a hold, because the work may be right; the line exists so a person sees cost while the run goes on.
- Decided: targeted runs carry no threshold, because fast checks per piece are what keep later tasks from inheriting a broken one; the finding is any whole-codebase run inside a plan task.
- Decided: count from the session log's tool calls (Claude stream-json `tool_use` blocks named `Bash`; Grok's Messages stream, whose shell tool is `bash`, per provider-reality.md KK-19b and KU-31), because the log already holds the exact commands.
- Decided: the counter is a small python3 reader called from a `work-lib.sh` helper, and python3 missing reads `not counted`, because JSON with escaped commands is fragile to parse in bash and optional tools warn and fall back.
- Decided: the line prints first in `_post_land`, before Proof, so an early unproven end still shows the cost.
- Decided: the line uses the `_step_line` form (`· Test runs: counted — …`), because every landing step prints that way and a person scans one shape.
- Decided: the tests go in a new `docs/tests/test-work-landing-test-runs.sh` on `lib-work-landing.sh`, because `test-work-landing.sh` is scoped to run cleanup (#629) and a separate script runs in parallel with it.
- Consequence: landing shows a new **Test runs** line and the run journal gains a `test_runs` event, was none, because a person watching a run needs the test cost per task.
- Field case: the counts in #888's Notes came from this manual read.

## References

docs/sprintbias/scripts/work-lib.sh (landing steps, _files_step, _new_step)
docs/sprintbias/scripts/work.sh (_post_land)
docs/sprintbias/lib.sh (sprintbias_journal, sprintbias_tests_entries)
docs/tests/test-work-landing.sh, docs/tests/lib-work-landing.sh
docs/guides/provider-reality.md (log formats)

## Grounding

**Touching:** docs/sprintbias/scripts/work-lib.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/help/work.md, docs/tests/test-work-landing-test-runs.sh, docs/tests/lib-work-landing.sh, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, docs/project.md
**Sources:** `docs/guides/provider-reality.md` (Claude and Grok log formats), `docs/guides/running-tests.md` (unit-script contract for the new test), `docs/sprintbias/help/work.md` (landing steps, updated in this task), `CONTRIBUTING.md` (CHANGELOG step)
**Standards:** `docs/sprintbias/scripts/work.sh` → `_step_line` (the landing line form); `docs/sprintbias/lib.sh` → `sprintbias_journal` (journal event shape); `docs/guides/running-tests.md` → unit-script contract (the new test script)
**Terms:**
- None.
**Conflicts:**
- The original example `Test runs: 7 targeted · 1 whole-codebase (ios_test.sh)` differs from the `_step_line` form every landing step prints → the line follows `_step_line`.
- The task named `test-work-landing.sh`, whose header scopes it to run cleanup → the cases go in a new `test-work-landing-test-runs.sh`.
- Done when reads the map's **Test one:** line, which #890 adds → **Depends on** gains 890; until then a map with no **Test one:** line marks no script run-everything.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `grep "Test runs|test_runs"` over `docs/sprintbias` and `docs/tests`: no hits.
- `_post_land` (work.sh) runs Proof, Files, New files, Checks, Breaker; none reads the session log's tool calls.
- `sprintbias_journal` (lib.sh) takes key/value pairs, so per-script fields need no change there.
- The `lib-work-landing.sh` stub CLI writes no `tool_use` events yet.

### Remaining work
- A `work-lib.sh` helper that reads the worker log's Bash tool calls and sorts test runs into targeted and whole-codebase per script.
- Call it first in `_post_land`; print the line (⚠ for a plan member with a whole run); journal `test_runs`.
- A stub mode in `lib-work-landing.sh` that writes `tool_use` events from a list of commands.
- `docs/tests/test-work-landing-test-runs.sh` with the cases above; a **Test runs** mention in `help/work.md` landing steps; a CHANGELOG bullet.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Landing now prints a **Test runs** line first for each task, counting the worker session's targeted and whole-codebase test runs from its log, flags a whole-codebase run in a plan member as a finding, and journals a `test_runs` event.

Tests run: `bash docs/tests/test-work-landing-test-runs.sh` (16 passed; 11 fail with the step call removed from `_post_land`), `bash docs/tests/test-commands.sh`, `bash docs/tests/test-docs.sh`, `bash docs/tests/test-manual-lean.sh`, `bash docs/tests/test-live-progress.sh`, and the neighbor `test-work-landing*.sh` scripts (all green; see ## Test log for one load-only failure).

New test `docs/tests/test-work-landing-test-runs.sh` guards: a person watching a run cannot see how often a task ran the tests; a whole-codebase run inside a plan task goes unflagged; cheap targeted runs get flagged as cost; a log the counter cannot read errors out or holds the task; a later report has no record of the cost.

### Decided
- Decided: fixed added `test_runs` (task, targeted, whole, and each script's path with its run count) to the event list beside sprintbias_journal, because landing writes the event and the list is the one schema the manual points readers at
- Decided: the reader is a python3 program inline in `work-lib.sh` (`_TEST_RUNS_PY`, the same heredoc form as lib.sh's stream filter), because one file holds the step and its parser.
- Decided: tool calls are found by walking each JSON event for `tool_use` blocks named `Bash`/`bash` (and the narrator's other shell names), once per block id, because both Claude stream-json and Grok's Messages stream carry that shape (KK-19b, KU-31) and a resumed or repeated event must count once.
- Decided: a command splits at `&&`, `||`, `;`, `|`, `&` and newlines, with heredoc bodies skipped, redirects dropped, `bash -c '…'` read inside, and leading `env`/`timeout N`/`VAR=x` stripped, because those are the forms workers write; only a run (`bash X`, `./X`, `python3 X.py`, `pytest`, `./sprint.sh proof`) counts, so `cat`/`grep`/`sed` over a script count nothing.
- Decided: whole-codebase is `sprintbias_is_suite` against TEST_SUITE (via `sprintbias_suite_cmd`) and the map's **Test:** command, any `run-all.sh` run (it takes no filter), the map's **Test one:** script run with no arguments, and, when **Test one:** reads none, each backticked script on a ## Known edges line saying it takes no filter (any run), because those are the commands that run everything; no second suite matcher.
- Decided: targeted is a script under the test root, a **Tests** entry, a file named like a test (`test-*`, `*_test.*`, `*.spec.*`), any pytest file run, or `./sprint.sh proof`; other scripts count nothing, because only test runs are the cost.
- Decided: a log with no tool calls at all reads `skipped — not counted` and journals nothing; a log with tool calls but no test runs reads `counted — none` and journals zeros, because the first is a log the counter cannot read and the second is a real count.
- Decided: a batch member's line counts the whole shared session log, because the log cannot tell which member a command served.
- Decided: the line runs before Proof, so it counts the worker session; repair rounds after it are not in the count, because the Notes place the line first so an early unproven end still shows the cost.
- Consequence: landing shows a new **Test runs** line and the run journal gains a `test_runs` event (`task`, `targeted`, `whole`, one field per script path), was none, because a person watching a run needs the test cost per task.

### Edges found
- shell forms: `a && b` counts each; `cat x.sh; grep … x.sh` counts nothing; a heredoc body that names a script counts nothing; `2>&1 | tail` leaves the run's arguments empty, so the suite still matches.
- malformed: a plain-text log and a missing log read skipped and the task lands.
- repeats: a tool_use block seen twice (same id) counts once.

### Files changed
- docs/sprintbias/scripts/work-lib.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/help/work.md
- docs/tests/test-work-landing-test-runs.sh
- docs/tests/lib-work-landing.sh
- CHANGELOG.md

**Proof**: 2026-12-12 · bash docs/tests/test-work-landing-test-runs.sh · pass

## Test log

- `bash docs/tests/test-work-landing.sh` and `test-work-landing-parallel.sh`, started as `&` background jobs from the agent shell: the Ctrl-C cases fail (`missing: ▸ Interrupted`, `work took 123s to end`). Background jobs of an agent shell ignore SIGINT, so the test's interrupt never arrived. Run in the foreground, both pass (68/68 and 27/27); the new step runs only after a session ends, at landing.

**Breaker**: 22 cases tried · polish

**Polished**: 2026-12-13 · 8 fixed · 0 filed
