# Task 921: Plan start organizes the plan, and human sign-off comes last

**Feature**: none
**Created**: 2026-12-13
**Plan**: 71
**From plan**: none
**Depends on**: 911, 918
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-human-test.sh, bash docs/tests/test-plan-think-report.sh, bash docs/tests/test-policy.sh
**Refined**: 0
**Reworked**: 0

## Problem

`plan start` checks each member alone, so nothing looks at the plan as a whole
before work begins. Two members can build the same area twice, run in an order
that makes one rebuild the other's work, or leave the plan's Goal unmet while
each passes. `plan think` asks these questions, but it is optional, and
`plan start` is the one step every plan passes through.

Human sign-off also comes too early. `plan start` creates the human test
(`plan-start.sh`, `sprintbias_plan_ensure_human_test`) before anything is built,
and it moves items out of members that an agent could prove with emulation. A
person should sign off once, after every automated check and every task is
done, and only on what a machine cannot prove.

## Done when (automated)

- [x] Before the readiness gate, `./sprint.sh plan start N` runs one AI pass over every backlog/ and next/ member together, read beside `sprintbias_plan_shape` (shared paths and the critical path). The pass sets **Depends on** so each area is built once, foundation first, and merges two members when one would rebuild the other's work. It gives each member targeted checks and has each member's Done when name the part of the Goal it delivers. It records each change as a `- Decided:` line in the plan. `bash docs/tests/test-human-test.sh` drives it on a stub-AI fixture.
- [x] The pass turns each `## Signoff (human)` item that a machine can prove (a simulated flow, an emulated device, a rendered page) into a Done when line with its targeted test. It keeps only what a person must judge, and each kept item says why a machine cannot prove it. `bash docs/tests/test-human-test.sh`
- [x] After the pass, the shell checks its result: the **Depends on** graph among members has no cycle, and every member has a targeted check. A failed check gets one repair turn. If the check still fails, plan start stops, names the failed check and moves nothing. A re-run on unchanged members skips the pass with one line, `Organized: unchanged since <time>`, and so does `--commit-only`. `bash docs/tests/test-human-test.sh`
- [x] The pass and `plan think`'s architect pass read one instruction fragment in `lib.sh`, with a `sprintbias_policy` line, so the two never drift. `plan think` stays a separate, optional, deeper pass. `bash docs/tests/test-policy.sh` and `bash docs/tests/test-plan-think-report.sh`
- [x] `plan start` creates no human test and leaves each member's `## Signoff (human)` items in place. It prints `Human test after the plan's tests: N checks`, or `Human test: none needed`. `bash docs/tests/test-human-test.sh`
- [x] Once the plan's test task (#918) is green and every member has landed, the run creates the plan's one human test with `sprintbias_plan_ensure_human_test`. It collects every member's and the plan's `## Signoff (human)` items, is listed last in the plan, and sits in review/ for the person. Only `## Signoff (human)` items become checks. A worker's `### Assumptions` print with the run's Decided lines and never create a human test. An empty `- [ ]` is never a check. `ship plan:N` waits on the human test as today. `bash docs/tests/test-human-test.sh`
- [x] `help plan`, `help ship`, the manual and `docs/guides/command-matrix.md` say that plan start organizes the plan, and that a human test exists only when a check needs a person and comes after all automated work. `bash docs/tests/test-docs.sh` and `bash docs/tests/test-commands.sh`

## Signoff (human)

## Notes

- Decided: the organize pass runs at every plan start, because plan start is the one step every plan passes through. `plan think` stays optional and deeper (person's call, 2026-12-13).
- Decided: one session for the whole plan, on MODEL_GATE like the rest of plan start, because the point is the cross-member view. Members in doing/, review/ and done/ are read for context and never rewritten.
- Decided: human sign-off is one task, created after every automated check and every task is done (person's call, 2026-12-13). Items stay in their members until then, so nothing holds them in between.
- Decided: emulation first. A check a simulated flow, emulated device or rendered page can prove becomes automated, because every person-only check slows an unattended run.
- Decided: assumptions are agent calls, like Decided lines, so they never become human checks.
- Decided: plan check, `work plan N`, ship and the run's close refresh an existing human test, and only the landed check (the test task green, every member landed) creates one, because a human test made earlier puts the person ahead of the automated work.
- Decided: the shell check runs after the pass whatever its outcome. An AI session that errors or returns no result prints one warning line and plan start goes on, because a helper step never blocks the main flow; only a result that fails the shell check stops the start.
- Decided: a merge folds one backlog/ or next/ member into the other, drops the absorbed id from the plan's member list and removes its file (`git rm || rm`); the plan's Decided line names both ids, because git holds the history and the plan states forward reasons.
- Decided: the unchanged check reads a stamp in `docs/tmp/organize-plan-N.pass` holding a checksum of the members' files after the pass, the same place as the polish stamp, because it is run state and never a field people read.
- Decided: under emit mode the organize prompt prints before the readiness prompts, as the gate's do, because emit runs every AI step as a printed prompt.

## References

docs/sprintbias/scripts/plan-start.sh
docs/sprintbias/scripts/plan-think.sh (the architect pass: elegant, efficient, provable, antifragile)
docs/sprintbias/scripts/gate-lib.sh
docs/sprintbias/scripts/signoff-lib.sh (sprintbias_plan_ensure_human_test)
docs/sprintbias/lib.sh (sprintbias_plan_shape, sprintbias_plan_human_checks)
docs/sprintbias/guides/doc-style.md (## Instructions)
docs/sprintbias/help/plan.md

## Grounding

**Touching:** docs/sprintbias/scripts/plan-start.sh, docs/sprintbias/scripts/ship.sh, docs/sprintbias/scripts/crew.sh, docs/tests/test-plan-lifecycle.sh, docs/tests/test-plan-lifecycle-states.sh, docs/tests/test-next-action.sh, docs/tests/test-promote-plan-members.sh, docs/tests/test-crew.sh, docs/sprintbias/scripts/plan-think.sh, docs/sprintbias/lib.sh, docs/sprintbias/scripts/signoff-lib.sh, docs/sprintbias/scripts/plan-check.sh, docs/sprintbias/scripts/pipeline.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/help/plan.md, docs/sprintbias/help/ship.md, DOCUMENTATION.md, docs/guides/command-matrix.md, docs/plans/.TEMPLATE-plan.md, docs/tests/test-human-test.sh, docs/tests/test-plan-think-report.sh, docs/tests/test-policy.sh, CHANGELOG.md
**Uses:** docs/sprintbias/scripts/gate-lib.sh, docs/sprintbias/scripts/ship.sh, docs/sprintbias/cli/claude.sh, docs/sprintbias/cli/grok.sh
**Sources:** `DOCUMENTATION.md` (manual and glossary), `docs/sprintbias/help/_registry` (command catalog; `help plan`, `help ship`), `docs/guides/command-matrix.md` (command surfaces), `docs/guides/running-tests.md` (how we prove work), `CLAUDE.md` (## Human-owned actions)
**Standards:** `docs/sprintbias/guides/doc-style.md` → ## Instructions (the shared organize fragment and its `sprintbias_policy` line); `CONTRIBUTING.md` → Making a change, step 3 (a prompt fragment in `lib.sh` carries the output contract and a `sprintbias_policy` line; a changed command keeps help, manual and matrix in step)
**Terms:**
- **human test** — one `**Owner**: human` task per plan gathering the person-only checks into one walkthrough; `ship plan:N` closes it with the plan; after `--test-later`, `ship --accept <id>` closes the test.
**Conflicts:**
- `plan-check.sh` (its refresh loop), `pipeline.sh` Stage 5, `polish-lib.sh` and `ship.sh` call `sprintbias_plan_ensure_human_test`, which creates the human test on any started plan → creation moves behind the landed check; every other caller refreshes an existing test only (polish-lib.sh goes with #911).
- `sprintbias_plan_human_checks` copies each `### Assumptions` item as a `#ID assumed:` check, and `test-human-test.sh` (cases 2, 9 and the person-only case) asserts it → only `## Signoff (human)` items become checks; those cases are rewritten to the new rule, per the plan's Decided line.
- `help plan`, `docs/guides/command-matrix.md` (plan start row), the plan template's Signoff hint and the `plan-start.sh` header say plan start moves Signoff items into the human test → each is updated in this task to say the human test comes after all automated work.
- `plan-think.sh` keeps its architect questions inline in its prompt → they move into one `lib.sh` fragment that both passes read.
- The plan's Order line puts the human test at the end of the close #911 leaves → the creation site is wherever #911 leaves the close; this task waits on 911 and 918.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `plan-start.sh` checks each member alone through `gate-lib.sh`; it reads `sprintbias_plan_shape` only for oversized-member warnings, and runs no cross-member pass.
- `plan-start.sh` creates the human test at start (`sprintbias_plan_ensure_human_test`, near the summary) and prints `Human test: <path>`.
- `sprintbias_plan_human_checks` (`signoff-lib.sh`) turns `### Assumptions` items into `#ID assumed:` checks.
- `plan-think.sh` holds the architect questions (elegant, efficient, provable, antifragile) inline; `lib.sh` has no shared fragment for them.
- `plan-check.sh` creates the human test for any started plan through its refresh loop.

### Remaining work
- Add the organize pass to `plan start` before the readiness gate: one MODEL_GATE session over backlog/ and next/ members with `sprintbias_plan_shape`, writing Depends on, merges, targeted checks, Goal links and Signoff-to-Done-when moves, each recorded as a `- Decided:` line in the plan.
- Add the shell check after the pass (no Depends on cycle, a targeted check per member), one repair turn, then stop naming the failed check; skip with `Organized: unchanged since <time>` on an unchanged stamp and under `--commit-only`.
- Move the architect questions into one `lib.sh` fragment with a `sprintbias_policy` line, read by both the organize pass and `plan think`.
- Remove human test creation from `plan start`; print `Human test after the plan's tests: N checks` or `Human test: none needed`. Create it only at the landed check; other callers refresh only.
- Drop assumptions from `sprintbias_plan_human_checks`; skip empty `- [ ]` items.
- Update `help plan`, `help ship`, `DOCUMENTATION.md`, `docs/guides/command-matrix.md`, the plan template hint and a CHANGELOG bullet; extend `test-human-test.sh`, `test-plan-think-report.sh` and `test-policy.sh` (no new script).

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `plan start` now runs one organize pass over the whole plan before the readiness check, shell-checked with one repair turn, and the plan's human test is made only after every member lands and the test task is green, from Signoff (human) items alone.

### Decided
- Decided: the organize pass runs at every plan start, on MODEL_GATE, one session for the plan; doing/, review/ and done/ members are context only (restated from ## Notes).
- Decided: the landed check lives in `sprintbias_plan_ensure_human_test` itself (`sprintbias_plan_landed`: the plan reads review or done and its test task, when it has one, is fresh), because every caller (plan check, the run's close, ship) then refreshes freely and only a landed plan creates one, with no check copied per caller.
- Decided: `ship plan:N --test-later` passes `--now` to create the human test before the tests, because the person is explicitly setting it aside off the plan, so it puts nobody ahead of the automated work.
- Decided: `ship plan:N` makes the human test right after it runs the test task green and adds it to the sign-off batch, because ship is where the test task often turns green.
- Decided: the shell check reuses `sprintbias_plan_shape`'s Cycle line and `sprintbias_tests_entries` for "a targeted check", because both rules already exist once in lib.sh.
- Decided: the unchanged stamp hashes each organizable member's id and file after the readiness check (`docs/tmp/organize-plan-N.pass`, `<cksum> <time>`), because the gate edits members in the same start and a hash taken before it would make every re-run organize again; the time kept is the last organize.
- Decided: a session that errors or returns no ORGANIZED result prints one warning, the shell check still runs and prints any failure as a warning, and plan start goes on; only a returned result that fails the check stops the start (task Notes).
- Decided: `--commit-only` prints `Organized: skipped (--commit-only)` when no fresh stamp exists, and `Organized: unchanged since <time>` when one does.
- Decided: the architect questions moved into `sprintbias_architect_rule` (lib.sh), which prints `sprintbias_policy build` first; plan think's prompt replaced its own policy line with it, so the prompt carries one policy line and one copy of the questions.
- Decided: an assumption prints with the run's calls as `- Assumed: <text>` in work's `_task_calls`, because that is where a task's Decided lines are listed for the person.
- Decided: older human tests keep reading `#ID assumed:` tags for placement, because a person's existing human test may hold such lines.
- Consequence: the glossary's **human test** now reads "made only when a check needs a person, after every automated check and task is done", was a human test made at plan start, because sign-off belongs after all automated work.

### Files changed
docs/sprintbias/scripts/plan-start.sh
docs/sprintbias/scripts/plan-think.sh
docs/sprintbias/lib.sh
docs/sprintbias/scripts/signoff-lib.sh
docs/sprintbias/scripts/ship.sh
docs/sprintbias/scripts/plan-check.sh
docs/sprintbias/scripts/pipeline.sh
docs/sprintbias/scripts/work.sh
docs/sprintbias/scripts/crew.sh
docs/sprintbias/help/plan.md
docs/sprintbias/help/ship.md
DOCUMENTATION.md
docs/guides/command-matrix.md
docs/plans/.TEMPLATE-plan.md
CHANGELOG.md
docs/tests/test-human-test.sh
docs/tests/test-plan-think-report.sh
docs/tests/test-policy.sh
docs/tests/test-plan-lifecycle.sh
docs/tests/test-plan-lifecycle-states.sh
docs/tests/test-next-action.sh
docs/tests/test-promote-plan-members.sh
docs/tests/test-crew.sh

### Edges found
- Again and after: the readiness check edits members in the same start, so a stamp taken right after the organize pass never matched on a re-run; the stamp is written after the gate.
- Again and after: the plan's test task joins the member list after the stamp, so the checksum covers only organizable members (backlog/, next/, agent work, not the test task).
- Neighbors: `grep -q` behind `pipefail` can fail its producer on early exit; the targeted-check test reads `sprintbias_tests_entries` with a `case` instead.
- Empty: a `- [ ]` with nothing or only a hint comment after it is no check, and a landed plan of only such items gets no human test.
- Neighbors: a **Depends on** cycle only between doing/ members (context the pass must leave as is) stopped plan start, and `work plan N` with it, after a repair turn the pass could not use; `_org_check` now fails a cycle only when it holds a backlog/ or next/ member (fixed, `test-human-test.sh` 13).

### Rules checked
- Each Done when line names its targeted test — pass (docs/tasks/doing/921-plan-start-organizes-the-plan-and-human-sign-off-c.md:22)
- A new test runs in seconds and drives one command — pass (docs/tests/test-human-test.sh:537)
- Each check fails when the behavior breaks — pass (docs/tests/test-human-test.sh:599)
- Each test sets up what it needs, no network or live AI — pass (docs/tests/test-human-test.sh:40)
- Each test case names the failure it guards — pass (docs/tests/test-human-test.sh:607)
- A person-only check goes under ## Signoff (human) and into the human test — pass (docs/sprintbias/scripts/signoff-lib.sh:1151)
- Edge classes (again, empty, neighbors) tried on the changed code — fail, fixed (docs/sprintbias/scripts/plan-start.sh:204)
- Each Decided: line holds up against the project's goals — pass (docs/sprintbias/scripts/plan-start.sh:312)

### Assumptions
- The organize prompt's five steps steer a real model to edit **Depends on**, **Tests**, merges and Signoff items as the stub does; the stub proves the shell around it, not the model's judgment.

### Tests (what each guards)
- `test-human-test.sh` 12: a human test is made only once the plan has landed and its test task is green; an empty `- [ ]` is no check; assumptions print with the calls.
- `test-human-test.sh` 13: the organize pass runs before the readiness check, records Decided lines, the shell check gets one repair turn then stops with nothing moved, the unchanged stamp and `--commit-only` skip it, an erroring session only warns, emit prints it first, and plan start prints the human-check count and creates no human test.
- `test-plan-think-report.sh` and `test-policy.sh`: the architect questions live once in `sprintbias_architect_rule` with its `sprintbias_policy` line, read by plan think and plan start, and pass the clarity checks.

### Checks run
- bash docs/tests/test-human-test.sh — 205 passed
- bash docs/tests/test-plan-think-report.sh — 156 passed
- bash docs/tests/test-policy.sh — 353 passed
- bash docs/tests/test-docs.sh, bash docs/tests/test-commands.sh — pass
- Neighbors: test-plan-lifecycle, test-plan-lifecycle-states, test-next-action, test-promote-plan-members, test-crew, test-person-only, test-start, test-files-only, test-work-plan-close, test-plan-board, test-plan-board-index, test-manual-lean, test-chat-folder-end, test-fast, test-turn-limit, test-run-journal, test-work-cost-plan, test-command-matrix-smoke, test-edge-cases(-signoff), test-promote-break, test-promote-plan, test-proof, test-status-feedback, test-validate-tasks, test-work-cost, test-work-pipeline(-lock, -map) — all pass

### Doc follow-ups
- `docs/sprintbias/guides/test.md` — "A check only a person can make goes under ## Signoff (human) and moves into the plan's human test" could add "once the plan's tests pass", so the policy names when the human test is made.

**Breaker**: 9 cases tried · 1 fixed · 0 filed — cycle among doing/ members only (fixed); mixed backlog/doing cycle still stops; self-dependency; merge then re-run (unchanged stamp); human-owned member with no Tests; pytest/go/rspec Tests forms read as prose (same rule ship uses, left as is); `--commit-only`, emit and errored session covered by case 13. · $1.41
**Proof**: 2026-12-13 · bash docs/tests/test-human-test.sh; bash docs/tests/test-plan-think-report.sh; bash docs/tests/test-policy.sh · pass
