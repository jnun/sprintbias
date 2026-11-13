# Task 562: Exec work runs the breaker again: test-edge-cases.sh (18 fails: 'exec: worker then breaker (2 prompts)' got 1, 'breaker prompt sent' missing, 'unfixed failure: lands unproven') and test-work-parallel.sh (9 fails) went red after #541 (_post_land/_land_checks in work.sh) and #545 (sprintbias_break_run phase lines, _sprintbias_held_ids) landed; find which change stopped the breaker prompt in exec mode, fix it, keep test-checks.sh and test-rules-checked.sh green

**Feature**: none
**Created**: 2026-11-12
**Docs**: none
**Plan**: 41
**From plan**: 41
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: core
**Tests**: none
**Refined**: 0
**Reworked**: 0

## Problem

In exec mode, work no longer sends the breaker prompt after a task lands, so
landed tasks skip the breaker and test-edge-cases.sh and test-work-parallel.sh
fail.


## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [x] exec work sends the worker then the breaker prompt: `bash docs/tests/test-edge-cases.sh`
- [x] parallel work runs the breaker per landed task: `bash docs/tests/test-work-parallel.sh`
- [x] neighbors stay green: `bash docs/tests/test-checks.sh`, `bash docs/tests/test-rules-checked.sh`

## Signoff (human)

<!-- sb:hint  What only a person can judge: user stories to try, screens to
     look at, real hardware to try. Never holds the work: in a plan these
     gather into one human test, run at the end. Leave empty when a machine
     proves everything. -->

## Notes

<!-- sb:hint  Optional helpful hints that assist the developer: constraints, edge
     cases, gotchas. Guidance from answered questions also lives here when it
     shapes how (and is not already a success criterion). Leave empty if none. -->

## References

docs/sprintbias/lib.sh (sprintbias_break_run)
docs/sprintbias/scripts/work.sh (_run_breaker)

## Grounding

**Touching:** docs/sprintbias/lib.sh (sprintbias_break_run)
**Standards:** docs/guides/running-tests.md (bash 3.2 portability; unit-script contract)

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

## Completed

**Summary**: The breaker runs again after a task lands: its prompt no longer holds a case statement inside a command substitution, which macOS bash 3.2 cannot parse.

Cause: #545 added the policy line to the breaker prompt as `$(case "${3:-}" in ""|test|audit) ;; ... esac)`. bash 3.2 reads the pattern's `)` as the end of the substitution, so the prompt build failed ("syntax error near unexpected token newline", then "$3: unbound variable" under set -u) and the breaker never ran; #541's _post_land/_land_checks were not involved.

Tests run: bash docs/tests/test-edge-cases.sh (231/0), bash docs/tests/test-work-parallel.sh (78/0), bash docs/tests/test-checks.sh (75/0), bash docs/tests/test-rules-checked.sh (40/0).

### Edges found
- bash 3.2 parse: a case pattern inside $(...) breaks the substitution; grep of docs/sprintbias, sprint.sh and setup.sh finds no other instance.
- malformed: an unknown KIND (`sprintbias_break_run FILE LOG bogus`) made `policy="$(sprintbias_policy bogus)"` return 1, which killed a `set -e` caller before the breaker ran; it now adds no policy line and runs (lib.sh sprintbias_break_run).
- round trips: `bash -n` passes the broken form (heredoc substitutions parse only at run time), so the regression is pinned by building the real prompt under /bin/bash 3.2 for each KIND, plus a static scan for a case inside $(...) in docs/sprintbias and sprint.sh (test-edge-cases.sh, "#562" section).

### Decided
- Decided: build the policy text in a local before the prompt instead of rewriting the case, because it keeps the prompt shape identical and reads plainer.

### Files changed
docs/sprintbias/lib.sh
docs/tests/test-edge-cases.sh

### Rules checked
- Prove each Done when with a test that runs without a person — pass (docs/tests/test-edge-cases.sh "#562" section; test-work-parallel.sh 78/0)
- Each test sets up what it needs (sandbox, stubs, no network) — pass (docs/tests/test-edge-cases.sh: mktemp project, stub sprintbias_run)
- Fix each known bug in any code the change reaches — fail, fixed (docs/sprintbias/lib.sh sprintbias_break_run: unknown KIND aborted a set -e caller)
- Edge cases: empty, one, many, malformed — fail, fixed (KIND "", test, audit, build, bogus each tested; bogus was the defect)
- Edge cases: round trips (real platform bash 3.2) — pass (test runs /bin/bash 3.2.57; bash -n proven blind to this form)
- Edge cases: neighbors that read the same data — pass (test-work-parallel.sh 78/0, test-checks.sh 87/0, test-rules-checked.sh 117/0; lib.sh:1388 audit caller covered by kind 'audit')
- Shell is bash 3.2 safe (running-tests.md unit contract) — pass (static scan finds no case inside $(...) in shipped scripts)

Rules failed twice (earlier fails had no Check: line): filed #574 (fix each known bug) and #576 (empty, one, many, malformed) to write their checks.

**Breaker**: 9 cases tried · 1 fixed · 0 filed · $1.00

**Proof**: 2026-11-12 · /bin/bash docs/tests/test-edge-cases.sh (274/0); bash docs/tests/test-work-parallel.sh (78/0); bash docs/tests/test-checks.sh (87/0); bash docs/tests/test-rules-checked.sh (117/0) · pass
