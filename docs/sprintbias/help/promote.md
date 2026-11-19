Close `review/` tasks to `done/` — two gates, your choice of proof.

`work` finishes a task and moves it `doing/ → review/`. `promote` is the one way
on to `done/`. An agent may run `promote <id>` or bare `promote`, which closes
only what its Tests prove. `--accept`, `--audit --move` and the `plan:N` approval
are your sign-off. It closes tasks two ways:

- **Default (test-gated, pure shell)** — a task whose **Tests** field names suite
  scripts that all run green closes itself; everything else waits for a human.
  Automation never *guesses* a task is done; it demands a passing suite.
- **The breaker first** — under `BREAK=plan` (the default) a plan's breaker
  runs once, in the break pass at `promote plan:N` (see **Plan sign-off**), so
  `promote <id>` skips it for a task in a plan. For a task in no plan, or under
  `BREAK=on`, promote runs the breaker once on
  each landed task without a `**Breaker**:` line (the human test is skipped),
  2 at a time (4 in fast mode; `--steady` one at a time, `--jobs N` sets it). A
  task whose proof the breaker removed goes back to `next/` with a Rework item
  pointing at its `## Test log`. A breaker crash, timeout or missing line never blocks: the task is
  stamped checked-not-run and signs off as it was. `--dry-run` lists what would
  be checked; inside an AI session promote prints the `polish --break` command
  to run first. Off: `BREAK=off` in config, or `--no-break`.
- **Checks next** — after the breaker, promote runs the policy docs' `Check:`
  commands once, before any Tests (`--audit --move` runs them too); a failure
  exits 1 and moves nothing. A pass rewrites **Checks:** failing to pass.
- **`--audit` (AI acceptance judge, opt-in)** — for work without an automated
  suite, an AI reads each task's **Done when (automated)** and judges whether the work
  that landed meets them. It reports by default and moves nothing; add `--move`
  to close the DONE ones. See **Acceptance audit** below.
- **`--accept <id>`** — your sign-off for one task with no **Tests**: it
  closes to `done/`. Named Tests still run and must pass, and the hold rule
  still applies. This is the close line work's end-of-run
  checklist prints. A person-only task (**Owner**: human, not a plan's human
  test) closes on it from `backlog/`, `next/` or `review/`: you did the work,
  so no breaker or Tests run.
- **`--reject <id> "what is wrong"`** — send a `review/` task back as a
  linked fix task, or report a `done/` task found broken later. See
  **Reject** below.
- **`plan:N`** — close a whole plan in one batch: the full suite once, then
  one approval that also retires the plan. See **Plan sign-off** below. Add `--test-later` to close the
  plan now and run its human test later.

Before closing anything, promote files the ### Doc follow-ups recorded in
review/ and done/ into the one open backlog task that tracks them (see
`./sprint.sh help work`); --dry-run files nothing.

**The hold rule.** A `review/` task closes only when every **Depends on**
prerequisite has landed (in `review/` with a `**Proof**:` line, or in `done/`)
and every fix its **Held** line names is in `done/`. A `fail → #N` line under
the task's `### Rules checked` (a rule the audit could not fix) holds it the
same way, as a fix. Otherwise it is *held*: it
stays in `review/`, each open item is named with its stage, and a later
`promote` releases it once that changes. "Landed" is the same test `work` uses
to start a dependent, so a dependent never reaches `done/` ahead of the work it
needs, and a chain closes over successive runs. **Tests** is the second gate:
the task's suite scripts must pass too.

## The contract

Each task in `docs/tasks/review/` may name the suite scripts that prove it:

    **Tests**: docs/tests/test-plan-lifecycle.sh

- One script, or several (comma- or semicolon-separated) — **all** must pass.
  Words after a script are its arguments (`scripts/pytest.sh tests/test_api.py`);
  a leading `bash`, backticks and `(notes)` are ignored.
- Scripts must live under `docs/tests/` or a folder named in config
  `TEST_ROOTS` (`TEST_ROOTS=scripts/ ios/scripts/`). A script elsewhere is
  treated as a mis-authored field and the task stays put — promote never runs
  an arbitrary script.
- Product test *loops* (`./sprint.sh newtest` markdown) are not **Tests**.
- `none` (the template default), no field, or prose that names no script →
  not automatable. The task stays in `review/` for your sign-off:
  `./sprint.sh promote --accept <id>` closes it.

**Docs** vs **Tests**: **Docs** is what you read while building; **Tests** is
what promote runs to close.

## What it does

For each task in `review/` (or just `[id]`):

1. A task polish stamped `**Overwritten**:` (later work replaced it) → `done/`
   without running its tests.
2. Read **Tests**. `none`/missing → skip (report it, leave in `review/`).
3. Apply the hold rule (above). A held task keeps its place in `review/`; its
   tests do not run.
4. Run each named test (once per run, even if two tasks share it), the way
   the project runs it: `.sh` with bash; other files with config `TEST_RUN`
   (`{}` = path, `{file}` = name, e.g. `TEST_RUN=scripts/pytest.sh {file}`),
   else `.py` with `python3 -m pytest -q`, an executable directly.
5. Every test green **and** nothing held → `git mv review/… done/`
   (`|| mv`). Any test failing, missing, or out-of-tree → back to `next/`
   with a `## Rework (round N)` item per failure (the test command and the
   lines that show the failure), so `work` fixes it and lands it again.

After promoting, it names any plan whose every member now sits in `done/` so you
can retire it (`promote plan:N` retires its own plan on `y`):

    ./sprint.sh plan done <id>

## Reject (`--reject`)

    ./sprint.sh promote --reject 412 "Saving crashes with TypeError
    - export drops the last row
    - human: the empty state reads cramped"

Files a fix task through `newtask` (so its id is drawn under the lock) and
moves nothing:

- The fix task carries `**Fixes**: #412` and copies the original's **Crew**,
  **Plan** and **Tests**; it is listed on that plan under the original.
- Each reported item (a `- ` bullet, else a paragraph, so a multi-line error
  excerpt stays one item) becomes a **Done when (automated)** line: a test to
  add. An item marked `human:` or about look, feel or wording goes under
  **Signoff (human)**. The full report goes in the fix task's `## Test log`.
- The original stays in `review/` with `**Held**: fix #<new>`. It releases its
  dependents once the fix lands, and promote closes it once the fix is in
  `done/`.
- Every dependent that has landed (`review/` with proof) or is signed off
  (`done/`) gets a re-check line in its `## Test log`. `done/` dependents are
  flagged in the output and stay where they are.
- When a project map exists (docs/project.md), the report becomes
  one line under its `## Known edges` (the section is created when missing),
  so later work in that area tests the case. Phrase it as class and case:
  "re-import: the same file twice duplicates contacts". No map, no line.
- **Found broken after sign-off** (the task is in `done/`): the same fix task
  and Known edges line; the original stays in `done/`, nothing is held, and
  its `## Test log` links the fix. The `status --edges` scorecard counts it as an escape.

Output:

    ✓ Filed fix task #415 → docs/tasks/backlog/415-fix-412-….md
      **Fixes**: #412 · **Crew**: alice · **Plan**: 28
      #412 stays in review/ with **Held**: fix #415
      ↺ #413 (landed) builds on #412 — re-check line added to its ## Test log
      ⚑ #409 is signed off (done/) and builds on #412 — re-check line added, not moved

## Plan sign-off (`plan:N`)

    ./sprint.sh promote plan:28

Signs off a whole plan at once, the last of a plan's four stages (build,
audit, finish the plan, break pass; `help work`): the full suite runs once, the
break pass runs, and you approve the plan's human test with one answer. This is
the owner's one sign-off.
`plan:N --dry-run` previews it: your results, what the breaker would check,
the batch, and whether the suite would run. Nothing runs or moves.

0. **Your results first.** When the plan's human test (the `**Owner**: human`
   task `plan start` made) has `- fail: <what you saw>` lines under
   `## Results`, each becomes a fix task (`--reject` style, held on the human
   test, listed in the plan) and the line turns into `- filed #N: …`. Nothing
   moves; exit 1. This runs at any plan state, so an early test run feeds the
   agents at once.

1. The plan must read **review** (every member in `review/` with a proof line,
   no open fix task; see `./sprint.sh plan check`). Otherwise promote names each
   open, unproven or missing member, each held original once as
   `held: fix #N`, and each open fix task, then stops.
2. It lists the landed members in dependency order and runs your project's
   full suite once: the `TEST_SUITE` command in `docs/sprintbias/config`
   (e.g. `TEST_SUITE=npm test`), with stdin closed; the output goes to
   `docs/tmp/promote-plan-N-suite.log`. With `TEST_SUITE` empty it says no
   suite ran and goes on to the checklist.

   **Reuse.** A green run writes a pass stamp,
   `docs/tmp/promote-plan-N-suite.pass`, keyed to a fingerprint of the working
   tree (every tracked and untracked, non-ignored file, minus `docs/tmp/`) and
   the `TEST_SUITE` command. The next `plan:N` on the same tree skips the suite
   and says so in one line with the run's time, so the orcha's run at plan
   close makes yours free. Any change re-runs it; `--fresh` always does; a failed run
   clears the stamp. Without git there is no fingerprint, and the suite runs
   every time. The stamp is a cache: delete it freely.
3. **Suite fails** → a fix task per member whose `### Files changed`,
   **Touching:** or **Tests** paths appear in the failing lines, filed like
   `--reject` with the failing output. When none match, the failure may predate
   the plan: one fix task on the plan, `Fix plan N: full suite failed at
   sign-off`, with **Fixes**: none, **Crew**: none (the orcha routes it), no
   member held, and **Tests** naming the failing scripts. Re-running lists it
   as open and files no second one. Nothing moves; exit 1.

   **Break pass** (`BREAK=plan`, the default). On a green suite, one breaker
   per area of the plan's change runs over every proven member, in `review/`
   or already in `done/`, up to `--jobs` at once, each with its own
   `SPRINTBIAS_SLOT` (unset under `--steady`). Each fixes what it can and
   reports the rest. A reported defect becomes a fix task in the plan (on the
   member it names, else on the plan), or a flaky-test bug when its test
   passes on rerun. The plan file's `## Break pass` section gets one
   `**Breaker**: <area> · N cases · N fixed · N filed` line per area, and is
   rewritten on each run. A breaker that crashes or times out reads
   `not run (crashed or timed out)`, and sign-off goes on. A fix filed: nothing
   moves; exit 1.
4. **Suite passes** → the human test, refreshed first: the plan's and every
   member's `## Signoff (human)` items, tagged `#ID:`, and each member's
   `### Assumptions`, tagged `#ID assumed:` (`### Decided` calls are not checks;
   the end-of-run report lists them). A plan without a human test gets one
   here. Before the prompt it lists every `- Consequence:` line in the plan
   and its members, then asks **Is plan N ready to close?** with the steps
   still yours (the same list `plan check N` prints): run the human test, do
   each open person-only member, read the calls. Answer `y` and every member,
   each open person-only member and the human test move to `done/`, and the
   plan retires into `docs/history/` (the `plan done` record). Any other
   answer, or no answer (stdin closed), moves nothing and says how to report a
   failure. A plan that already reads done asks once to retire it.

Output (suite green):

    Plan 90 reads review. 4 task(s) to sign off, in dependency order:
      #742  store
      #741  api
      #743  ui
      #744  Human test for plan 90: Batch

    Running the full suite once:  npm test
    ✓ Full suite passed. Output: docs/tmp/promote-plan-90-suite.log

    Human test #744 — run these, then approve once:
      docs/tasks/review/744-human-test-for-plan-90-batch.md

      - [ ] Walk the whole flow once
      - [ ] #741: Call the API from a browser
      - [ ] #742 assumed: The scanner sends one line per barcode
    …
      Is plan 90 ready to close? Before you answer y:
      1. Run the human test #744 (3 open check(s)), top to bottom:
           docs/tasks/review/744-human-test-for-plan-90-batch.md
         Write each failure as '- fail: <what you saw>' under its ## Results.
      2. Answer y below: every member moves to done/ and the plan retires into docs/history/.
      Can't test yet? ./sprint.sh promote plan:90 --test-later closes it now and keeps the test.

      Close plan 90: move 4 task(s) to done/ and retire the plan? [y/N]

`promote <id>` still signs off one task at a time. The human test is the one
exception: `promote` and `--audit` pass over it, and it closes with `plan:N`,
unless you set it aside.

**Run the human test later** (`plan:N --test-later`): for checks that need the
product live with real users. It takes the human test off the plan's member
list, sets `**Plan**: none`, `**From plan**: N` and a dated `**Deferred**:`
line, and parks it in `review/`; then the plan signs off as usual without it,
and the plan's history record names the test under `## Human test (run later)`.
Later refreshes (`plan start`, `work plan N`, `promote plan:N`) add the plan's
new checks to that test and never make a second one. When you have run it,
`promote --accept <id>` closes it: each `- fail:` line under `## Results`
becomes a fix task first and the test stays open until a re-run passes
(`--dry-run` counts them, or names the fixes still open). With no failures,
and its fixes in `done/`, it moves to `done/`.

## Acceptance audit (`--audit`)

Three questions sit at the end of the lifecycle; keep them straight:

- **promote** (default) asks *"do the **Tests** pass?"* — correctness proof.
- **polish** asks *"is there a bounded gap worth another pass?"* — excellence.
- **promote --audit** asks *"is **Done when (automated)** met?"* — acceptance.

`--audit` judges each `review/` task independently in a fresh context against its
own Done when (automated) and `## Completed` section (protocol
`docs/sprintbias/ai/accept.md`), never editing anything, and prints a
`DONE` / `NOT-DONE` verdict with a reason per task. It is opt-in because it
crosses the default's "never guess" line on purpose — you are trusting an AI
sign-off in place of a suite.

It **moves nothing by default** — that's report-only, so you can read the
verdicts first. Add **`--move`** to actually close the DONE tasks
`review/ → done/`. The hold rule applies: a DONE task that is held stays in
`review/`. When you are unsure, the judge is told to return NOT-DONE — closing
to `done/` is a one-way door.

`--audit` honors a leading `-c`/`-g` provider flag and `--model` like the other
AI passes, and `SPRINTBIAS_MODEL_ACCEPT` / config `MODEL_ACCEPT` pin its model.

## Usage

    ./sprint.sh promote              # gate every review/ task with **Tests**
    ./sprint.sh promote 293          # only task #293
    ./sprint.sh promote plan 28      # same as plan:28 (a bare 28 is always task 28)
    ./sprint.sh promote plan 28 --dry-run  # preview the plan sign-off, move nothing
    ./sprint.sh promote --no-break   # sign off without the breaker pass
    ./sprint.sh promote --steady     # run the breakers one at a time (--jobs N: N at a time)
    ./sprint.sh promote --dry-run    # run the tests, report verdicts, move nothing
    ./sprint.sh promote --audit      # AI acceptance judge: report DONE/NOT-DONE, move nothing
    ./sprint.sh promote --audit --move    # …and close the DONE ones to done/
    ./sprint.sh promote --audit --move 293  # audit and close just task #293
    ./sprint.sh promote --accept 293 # your sign-off: close #293 (no Tests)
    ./sprint.sh promote --reject 293 "what is wrong"  # linked fix task; #293 held
    ./sprint.sh promote plan:28      # close plan 28: full suite once, one approval, plan retired
    ./sprint.sh promote plan:28 --fresh  # …re-running the suite even when a green run is reusable
    ./sprint.sh promote plan:28 --test-later  # close plan 28 now; run its human test later

Exit 0 when nothing failed its test; 1 when a named test failed (those tasks
went back to `next/`). Tasks skipped for having no **Tests**, and held tasks, do
not fail the run. Each run ends with one result line, then the one command to
run next:

    ▸ 1 promoted, 0 sent back to work, 1 held, 0 skipped (no **Tests**)
    Next: ./sprint.sh status   # see what the held tasks wait for; promote again once it lands

`plan:N` exits 1 when the full suite fails, 0 otherwise.

## Related commands

    work    — execute READY tasks from next/ → review/ (produces promote's input)
    polish  — quality sweep of review/; reopen a task worth another pass
    plan done — retire a plan once every member reached done/ (promote points here)
    gate    — workability gate on next/ (a different gate, before work, not after)

