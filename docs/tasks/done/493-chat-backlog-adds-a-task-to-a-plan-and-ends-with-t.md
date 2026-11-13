# Task 493: chat backlog adds a task to a plan and ends with the plans ready for the orcha

**Feature**: none
**Created**: 2026-10-27
**Docs**: none
**Plan**: 37
**From plan**: none
**Depends on**: 492
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-chat-folder.sh
**Refined**: 1
**Reworked**: 0

## Problem

Once a person has walked the backlog with `chat backlog` and the tasks are
clearly defined, nothing in the sweep groups them for a crew. Its keys are
`[w] [d] [k] [s] [q]` (`docs/sprintbias/scripts/chat-folder.sh:277`) and its
end summary is four counts (lines 351-356). To group tasks the person leaves
the sweep, runs `newplan`, and types ids by hand, and nothing says which plans
are now ready to hand to an orcha. There is no shell helper that adds one
task to an existing plan; `create-plan.sh` only writes members into a new plan.

## Done when (automated)

- [x] A new helper `sprintbias_plan_add_member PLAN_FILE ID` in
      `docs/sprintbias/lib.sh` appends `- #ID — <task title>` as the last line
      of the plan's `## Member tasks` list (the format in
      `docs/plans/.TEMPLATE-plan.md`), then refreshes the task's **Plan**
      field with `sprintbias_reconcile_task_plan`. It refuses, changing
      nothing, when the task is already listed in any plan, and says which.
      `bash docs/tests/test-chat-folder.sh` asserts the line, the **Plan**
      field, the refusal, and that `sprintbias_plan_index_drift` prints
      nothing afterward.
- [x] The card offers `[p] add to plan`. It lists the open plans (a plan with
      no members, or at least one member outside done/) by id, title and
      **Status**, plus `n` for a new plan. Choosing a plan calls
      `sprintbias_plan_add_member`; choosing `n` asks for a name and runs
      `./sprint.sh newplan "<name>" <id>`. An empty answer or an empty name
      cancels with nothing written, and a failed `newplan` prints its error
      and the sweep moves on. With no open plans the list offers only `n`,
      and `n` refuses a task already in a plan the same way the helper does.
      `bash docs/tests/test-chat-folder.sh` covers both paths, the cancel,
      the empty plan list and a non-number answer.
- [x] After `[p]` the task stays where it is, and after `[d]` returns the card
      offers `[p]` again before moving on.
      `bash docs/tests/test-chat-folder.sh` covers `[d]` then `[p]` with a
      stub chat.
- [x] The sweep never edits a plan's **Status:** line and never runs
      `plan start`; a new plan's status is whatever `newplan` sets.
      `bash docs/tests/test-chat-folder.sh` asserts an existing plan's
      **Status:** line is byte-identical after `[p]`.
- [x] The end summary lists each plan the sweep touched with its member count
      and its next command: a STARTED plan reads `./sprint.sh plan start <N>`
      (a re-run gates the new member); any other plan reads
      `./sprint.sh plan think <N>`, then `./sprint.sh crew up plan:<N>` when a
      crew member file in `docs/crew/` is the orcha, else
      `./sprint.sh plan start <N>`. The orcha test is crew.sh's `is_orcha`,
      moved into `lib.sh` so both scripts read one rule; a plan touched twice
      is listed once. `bash docs/tests/test-chat-folder.sh` asserts all three
      forms and the single listing, and `bash docs/tests/test-crew.sh` still
      passes.
- [x] The emit-mode prompt offers `[p]` with the same rules and names the
      exact shell line that calls `sprintbias_plan_add_member`, so the agent
      never hand-edits a member list. `bash docs/tests/test-chat-folder.sh`
      greps the emit prompt for it.
- [x] `help/chat.md`, the `chat` section of `DOCUMENTATION.md`, and
      `docs/guides/command-matrix.md` describe `[p]` and the end summary;
      `./sprint.sh validate --commands` and `./sprint.sh validate --docs`
      pass.
- [x] `CHANGELOG.md` has an `### Added` bullet under `## Unreleased`.
- [x] `bash docs/tests/run-all.sh` passes.

## Signoff (human)

- [ ] In `./sprint.sh chat backlog`, the `[p]` plan list is quick to read and
      choosing a plan takes one key and no typing beyond a new plan's name.

## Notes

- Decided: `[p]` lives in the existing `chat` sweep, not a new command,
  because the sweep already walks one task at a time with action keys and
  the project prefers fewer, sharper commands.
- Decided: the sweep files tasks into plans but never starts them; `plan
  think` and `plan start` (or the orcha) stay the commit points, so one key
  press never starts work.
- Reuse the plan helpers in `docs/sprintbias/lib.sh` (`sprintbias_plan_member_ids`,
  `sprintbias_plan_file_id`) and the member-line format `- #ID — short title`
  from `docs/plans/.TEMPLATE-plan.md`. Plan-index drift is checked by
  `sprintbias_plan_index_drift`; keep it clean.
- `[p]` may follow `[d]` on the same task: after a define session returns,
  offer `[p]` before moving on.
- Decided: one shell helper writes plan membership for both modes, because
  a hand-edited member list in emit mode is how index drift starts.
- Decided: a task already in any plan is refused, not added a second time,
  because the **Plan** field records one primary plan (lowest id) and a
  second membership would never show on the task; moving a task between plans
  stays a plan-file edit.
- Decided: STARTED plans stay in the `[p]` list, and their summary line is
  `plan start <N>`, because a STARTED re-run is safe and gates remaining
  backlog members (`docs/sprintbias/scripts/plan-start.sh:217`).
- Decided: the orcha check moves from `crew.sh` into `lib.sh`, because two
  copies of "who is the orcha" would disagree the first time one changes.
- Decided: the lib.sh function is `sprintbias_is_orcha FILE`, and crew.sh
  keeps `is_orcha` as a one-line call to it, because `test-crew.sh:701` stubs
  `is_orcha` by name and crew.sh calls it in four places.
- Decided: a member id that no longer resolves to a task counts as not done,
  so its plan stays in the open list, because hiding a plan over a stale line
  is worse than showing it.
- Decided: `docs/tests/test-chat-folder.sh` is created by task 492 (its Tests
  field); this task adds its cases to that file, hence **Depends on**: 492.

## References

docs/sprintbias/scripts/chat-folder.sh
docs/sprintbias/scripts/create-plan.sh
docs/sprintbias/lib.sh
docs/plans/.TEMPLATE-plan.md
docs/sprintbias/help/chat.md
docs/sprintbias/help/crew.md

## Grounding

**Sources:** `docs/sprintbias/scripts/chat-folder.sh` (the sweep: emit prompt 133-170, card and key row 247-277, key loop to 348, summary 351-356), `docs/sprintbias/lib.sh` (plan helpers: `sprintbias_plan_member_ids` 2703, `sprintbias_plan_file_id` 2778, `sprintbias_primary_plan_of`, `sprintbias_set_task_plan`, `sprintbias_reconcile_task_plan` 2843, `sprintbias_plan_index_drift` 2859, `sprintbias_find_plan`; the one writer of **Plan** is reconcile), `docs/sprintbias/scripts/crew.sh` (`is_orcha` 45-52, callers 117, 213, 566, 570), `docs/sprintbias/scripts/create-plan.sh` and `sprint.sh` `cmd_newplan` 316 (new-plan path), `docs/sprintbias/scripts/plan-start.sh` (STARTED latch 95-106, re-run rule 215-221), `docs/plans/.TEMPLATE-plan.md` (member line `- #ID — short title`, `**Status:** DRAFT`), `docs/crew/*.md` (`**Orcha**: yes` marks the orcha), `docs/sprintbias/help/_registry`, `docs/sprintbias/help/chat.md`, `DOCUMENTATION.md` chat section, `docs/guides/command-matrix.md` (### chat), `docs/tests/run-all.sh`, `CLAUDE.md` (guiding principles)
**Standards:** `docs/sprintbias/guides/doc-style.md` → Voice and Plain, Not Decorated, plus `## Terminal Cards` (written by task 492): `[p] add to plan` joins the action row in the same `[key] Label` form; the plan list is one line per plan, `N  title  STATUS`, then `n  new plan`. No rule covers the end-of-run summary, so the work adds one short rule to `## Terminal Cards`: a summary ends with the next command for each thing it touched, written in full (`./sprint.sh plan think 37`). Closest example: `./sprint.sh status`, which ends with the next command. `CONTRIBUTING.md` → Making a change step 3 (keep the command surfaces in step).
**Terms:**
- None. The project has no glossary or lexicon yet (`docs/LEXICON.md` is task 486). Words used as the code uses them: plan, member, orcha, STARTED.
**Conflicts:**
- `docs/tests/test-chat-folder.sh` does not exist yet → task 492 creates it; this task extends it (**Depends on**: 492 already set).
- `test-crew.sh:701` stubs `is_orcha` by name while the task moves the rule to lib.sh → lib.sh gets `sprintbias_is_orcha`, crew.sh keeps a one-line `is_orcha` wrapper (Decided in Notes).
- The task card row is also rewritten by 492 (card fields, suggested key) → build `[p]` on 492's row after it lands; both tasks touch chat-folder.sh, so they run in order.
- "plan" and "orcha" are not in a glossary → readings above; suggest both for LEXICON.md when task 486 lands (Doc follow-up).

**Touching:** docs/sprintbias/scripts/chat-folder.sh, docs/sprintbias/lib.sh, docs/sprintbias/scripts/crew.sh, docs/tests/test-chat-folder.sh, docs/sprintbias/help/chat.md, DOCUMENTATION.md, docs/guides/command-matrix.md, docs/sprintbias/guides/doc-style.md, CHANGELOG.md

## Refine (round 1)

**Sharpened:** Written from the backlog-workhorse conversation (task 374 chat):
the card the person reads per task, and the calls already settled.

## Plan Think

**Verdict: KEEP.** The sweep has no plan key
(`docs/sprintbias/scripts/chat-folder.sh:277`) and its summary is four counts
(351-356). No helper adds a task to an existing plan: `create-plan.sh` writes
members only into a new file (lines 263-287), and `lib.sh` has readers
(`sprintbias_plan_member_ids`, line 2703) but no writer.

The architect's concern was data integrity: plan membership written two ways
(shell in exec mode, an agent's hand edits in emit mode) and a task landing
in two plans while its **Plan** field shows one. The experience officer
wanted one key, a short list, and a summary that names the next command. Both
are served by one `sprintbias_plan_add_member` helper that refuses a second
membership and that both modes call. Elegant design drove the helper and
moving `is_orcha` into `lib.sh`; antifragility drove the cancel and
failed-`newplan` paths and the drift check in the test. Best practice settled
the STARTED case: a `plan start` re-run already gates remaining backlog
members (`plan-start.sh:217`), so the summary points there instead of adding
a new step.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `chat-folder.sh:277` key row is `[w] [d] [k] [s] [q]`; no `[p]`; summary (351-356) is four counts; the emit prompt (133-170) offers no plan step.
- `lib.sh` has plan readers (`sprintbias_plan_member_ids`, `sprintbias_primary_plan_of`) and the **Plan** writer `sprintbias_reconcile_task_plan`, but no helper that adds a member to an existing plan file.
- `is_orcha` lives only in `crew.sh:47`; no `sprintbias_is_orcha` in lib.sh.
- `docs/tests/test-chat-folder.sh` does not exist yet (task 492 creates it).
- `help/chat.md`, `DOCUMENTATION.md` and `command-matrix.md` do not mention `[p]`.

### Remaining work
- `sprintbias_plan_add_member PLAN_FILE ID` in lib.sh: append the member line, reconcile **Plan**, refuse a task already in any plan, keep drift clean.
- `sprintbias_is_orcha` in lib.sh; crew.sh's `is_orcha` calls it.
- `[p]` on the card: open-plan list (id, title, Status), `n` for `newplan`, cancel and failure paths, `[p]` offered again after `[d]`.
- End summary: touched plans with member count and next command (three forms).
- Emit prompt: `[p]` with the exact `sprintbias_plan_add_member` shell line.
- Cases in `docs/tests/test-chat-folder.sh`; help, manual, command matrix, doc-style summary rule; CHANGELOG `### Added`; `validate --commands`, `validate --docs`, `run-all.sh` pass.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: `chat <folder>` gained an `[p] Add to plan` key that files a task into an open or new plan through one lib.sh helper, and its end summary names each touched plan's next command.

Tests run: `bash docs/tests/test-chat-folder.sh` (125 passed, 0 failed), `bash docs/tests/test-crew.sh` (322 passed), `./sprint.sh validate --commands`, `./sprint.sh validate --docs`, `bash docs/tests/run-all.sh` (50/50 scripts).

### Decided
- Decided: `[p]` sits after `[d]` on the key row (`[w] [d] [p] [k] [s] [q]`), because defining and filing are the two "keep it" moves and kill/skip/quit stay at the end.
- Decided: after `[p]` the sweep moves on to the next card, because the task is handled; `[s]` is the only other key on the post-`[d]` prompt (`[p] Add to plan  [s] Move on`).
- Decided: a number not in the open list (a done plan's id, a typo) cancels like a non-number answer, because the list is the menu and only listed plans are offered.
- Decided: the new-plan path runs `./sprint.sh newplan "<name>" <id>` quietly and shows its output only on failure, because its long fast-lane "Next" block would bury the card; the sweep's summary gives the next command instead. The new plan's id is read back with `sprintbias_primary_plan_of`, not parsed from output.
- Decided: the summary lists touched plans in id order, with `STATUS, N tasks` beside the title, because that matches the `N  title  STATUS` list form.
- Decided: `sprintbias_plan_add_member` replaces the template placeholder `- #ID — short title` when it is the last line, and adds a `## Member tasks` section at the end of a plan that has none, because both are real hand-made plan shapes.
- Decided: `sprintbias_has_orcha` joins `sprintbias_is_orcha` in lib.sh (skips `.TEMPLATE-*`), because the emit prompt and the exec summary both ask "is there an orcha".
- Decided: the emit prompt carries the shell-computed open-plan list, because the agent then shows the same list the exec card does without re-deriving "open".

### Edges found
- pipefail: a `while … && echo` loop whose last test was false exited the sweep under `set -euo pipefail` after a plan pick; rewritten as `if` blocks in `open_plans` and the pick lookup.
- Round trip: a plan from `.TEMPLATE-plan.md` with its placeholder member line; an empty plan with only the comment; a plan member id with no task file (counts as open); a plan whose only member is in done/ (not listed).
- Again and after: the same plan touched twice is listed once; a task already in a plan is refused on both the number and `n` paths.
- Escaping: a task title with a backslash (`Fix C:\new path`) split its member line in two, because awk `-v` expands escapes; the line now reaches awk through `ENVIRON` (fixed, Test 12).
- Round trip: a CRLF plan got a bare-LF member line (and bare-LF section lines when `## Member tasks` was missing); the added lines now follow the file's line ending (fixed, Test 12).

### Assumptions
- The plan list stays short enough to read at a glance (open plans only); the Signoff checks that it feels quick.

**Breaker**: 14 cases tried · 2 fixed · 0 filed · $1.07

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/chat-folder.sh
- docs/sprintbias/scripts/crew.sh
- docs/tests/test-chat-folder.sh
- docs/sprintbias/help/chat.md
- docs/sprintbias/guides/doc-style.md
- DOCUMENTATION.md
- docs/guides/command-matrix.md
- CHANGELOG.md

### Doc follow-ups
- `docs/LEXICON.md` — add "plan", "member" and "orcha" when task 486 creates the lexicon.

**Proof**: 2026-10-27 · bash docs/tests/test-chat-folder.sh (132 passed, Test 12 added by the breaker) · bash docs/tests/test-crew.sh (322 passed) · pass

**Repolish**: 2026-10-28 · judge started test-chat-folder.sh in the background and ended its turn waiting, so it never reached a verdict · ./sprint.sh polish
