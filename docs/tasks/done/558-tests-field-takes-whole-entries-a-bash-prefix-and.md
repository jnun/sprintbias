# Task 558: Tests field takes whole entries, a bash prefix, and project test roots

**Feature**: none
**Created**: 2026-11-12
**Docs**: none
**Plan**: 42
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-validate-tasks.sh, docs/tests/test-promote.sh
**Refined**: 0
**Reworked**: 0

## Problem

<!-- sb:hint  Clear, simple language. Concisely define the problem at a high
     level — who is stuck, what is wrong, why it matters. 2–5 short sentences.
     User-story height — not a build plan. -->

validate and promote split a **Tests** field on every space, so `bash
docs/tests/x.sh` reads "bash" as a path and `scripts/pytest.sh tests/x.py` reads
the argument as a second script. A field of prose fails promote word by word. A
project whose real checks live in `scripts/` or `ios/scripts/` cannot name them
at all, because only `docs/tests/` is allowed.


## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [x] One shared reader turns a **Tests** value into checks: entries split on `,` and `;`; a `bash` prefix, backticks and `(notes)` drop; words after a script are its arguments; prose is reported once (`bash docs/tests/test-validate-tasks.sh`)
- [x] promote runs each check with its arguments quoted, never as shell; a prose-only field waits for `--accept`; a script outside every test root is refused by name (`bash docs/tests/test-promote.sh`)
- [x] Config `TEST_ROOTS` adds test roots beside `docs/tests/`, for validate and promote alike (`bash docs/tests/test-validate-tasks.sh`, `bash docs/tests/test-promote.sh`)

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

**Touching:** docs/sprintbias/lib.sh (sprintbias_tests_entries, sprintbias_test_roots, sprintbias_test_in_root, file_fix_task proof line), docs/sprintbias/scripts/validate-tasks.sh, docs/sprintbias/scripts/promote.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/config, DOCUMENTATION.md, docs/sprintbias/help/promote.md, docs/sprintbias/help/validate.md, docs/sprintbias/ai/task-creation.md

## Completed

**Summary**: A Tests field is read as whole entries with arguments, prose waits for your sign-off instead of failing, and config TEST_ROOTS admits test scripts outside docs/tests/.

### Files changed
docs/sprintbias/lib.sh
docs/sprintbias/scripts/validate-tasks.sh
docs/sprintbias/scripts/promote.sh
docs/sprintbias/scripts/work.sh
docs/sprintbias/config
DOCUMENTATION.md
docs/sprintbias/help/promote.md
docs/sprintbias/help/validate.md
docs/sprintbias/ai/task-creation.md
docs/tests/test-validate-tasks.sh
docs/tests/test-promote.sh
docs/guides/running-tests.md
CHANGELOG.md

**Proof**: 2026-11-16 · bash docs/tests/test-validate-tasks.sh; bash docs/tests/test-promote.sh · pass

**Breaker**: 22 cases tried · 4 fixed · 0 filed. Probed the shared reader with the forms the help and manual teach (bash prefix, backticks, `;`, `(notes)`, arguments, `./`, `none`/`N/A`) and then extremes; new tests are validate Test 17c and promote Test 5c. Quoted arguments (`-k 'foo bar'`) still pass as separate words; that matches the help, which promises words, never shell. · $1.37

### Decided
- Decided: a word under a test root always starts a check, and a first word shaped like a path elsewhere (a / and an extension, or absolute) is a check only to be refused by the root guard, because prose such as "iOS/Android" must not fail promote.
- Decided: a field that names no script is treated like `none` (waits for `promote --accept`), because running nothing and failing forever strands the task in review/.
- Decided: validate drops the `chmod +x` warning, because promote runs every `.sh` file with bash.
- Decided: the test-root list is read once per process, with no subshell per lookup.
- Decided (re-decided by the breaker): after a check, only another `.sh` under a root starts a second check, so older `a.sh b.sh` fields keep working; any other word, even a file under a root, is an argument. The old rule split `scripts/pytest.sh tests/test_api.py` in two once `tests/` was a root.

### Edges found
- Round trips: `scripts/pytest.sh tests/test_api.py` (the help's own example) ran as two checks once `TEST_ROOTS` listed `tests/`; the test file is now the script's argument (lib.sh sprintbias_tests_entries, fixed).
- Malformed: a closing period (`Run docs/tests/a.sh.`) made the path `docs/tests/a.sh.`, "file not found"; a trailing `.` or `:` now leaves a path (fixed).
- Malformed: `(see (#12))` left `)` as an argument, and `none (manual check)` was reported as the prose "none"; notes now drop nested and before the none check (fixed).
- Neighbors: promote kept one log per basename, so `scripts/test.sh` and `ios/scripts/test.sh` (or one script with two argument sets) overwrote each other and the Rework hint quoted the wrong run; the Rework command also dropped the arguments. Logs are now named by path and arguments, and Rework shows both (promote.sh test_log, send_back, fixed). The closing note still said "outside docs/tests/"; it now says "outside every test root".

### Rules checked
- Prove each Done when with a test that runs without a person — pass (docs/tests/test-validate-tasks.sh:331, docs/tests/test-promote.sh:198)
- Run the targeted tests for the files you changed — pass (test-validate-tasks.sh 54/0, test-promote.sh 233/0)
- Each test sets up what it needs — pass (docs/tests/test-promote.sh:36 mktemp board; roots via config.local)
- Edge cases: round trips (forms the docs teach) — fail, fixed (docs/sprintbias/lib.sh sprintbias_tests_entries; docs/sprintbias/help/promote.md:61)
- Edge cases: empty, one, many, malformed — fail, fixed (docs/tests/test-validate-tasks.sh Test 17c)
- Edge cases: neighbors that read the same data — fail, fixed (docs/sprintbias/scripts/promote.sh test_log/send_back) → evidence added to #600
- Edge cases: again and after — pass (promote run_test caches per path+args; re-run reads the same entries)
