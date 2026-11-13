# Task 509: status <id> explains one task

**Feature**: none
**Created**: 2026-11-10
**Docs**: none
**Plan**: 38
**From plan**: none
**Depends on**: 507, 508
**Dependents**: 517
**Parent**: none
**Fixes**: none
**Crew**: core
**Tests**: docs/tests/test-status-feedback.sh docs/tests/test-edge-cases.sh docs/tests/test-plan-lifecycle.sh
**Refined**: 0
**Reworked**: 0

## Problem

To learn why one task sits where it does, a person runs `plan check` on its plan and hunts for its row; a task in no plan has no such view at all. Today `./sprint.sh status 413` and `status foo` silently print the whole project status. `./sprint.sh status <id>` should answer for one task: its folder and what that means, its plan, what it depends on and what waits on it, its proof, why it is not moving, and the one next command.

## Done when (automated)

- [x] `./sprint.sh status N` prints the task's folder with its meaning, its plan (`Plan: 12`, or `Plan: 12 (also in 15)` when two plans list it, or none), Depends on with each id's folder, Dependents computed from other tasks' **Depends on** lines (one grep, not the stored **Dependents** field), its **Proof** line or else its **Tests**, its cause records from task 507's function (the same text plan check prints), and ends with `Next: ./sprint.sh …`. Cases in a new section of `bash docs/tests/test-status-feedback.sh`: backlog undefined, next waiting on a dependency, doing stalled, review landed (`promote N`), review unproven, held, done (nothing to do), human-owned (`promote --accept N`), and a task in no plan.
- [x] A planless task never prints `work plan ` with no id: its backlog-defined line gives `work N`. Assertion in `bash docs/tests/test-status-feedback.sh`.
- [x] An unknown id prints `No task N.` and exits 1; when N is also a plan id it adds `Plan N: ./sprint.sh plan check N`. When both a task N and a plan N exist, it prints the task, then `Plan N: ./sprint.sh plan check N`. Assertions in `bash docs/tests/test-status-feedback.sh`.
- [x] `007` and `#413` normalize to 7 and 413; a non-numeric id, `-5`, or `status 12 extra` prints usage and exits 1; `status --edges [plan:N]` is untouched. Assertions in `bash docs/tests/test-status-feedback.sh` and `bash docs/tests/test-edge-cases.sh`.
- [x] `member_why` and its helpers move to `docs/sprintbias/lib.sh` (prefixed `sprintbias_`) taking the plan id and stall minutes as arguments instead of reading the caller's PLAN_ID and STALL_MIN; plan-check.sh calls the moved code. `docs/tests/fixtures/plan-board/clean.golden` stays byte-identical: `bash docs/tests/test-plan-lifecycle.sh`.
- [x] All four surfaces carry the new form: `help/_registry` (a `status | look | <id>` row), `help/status.md`, `DOCUMENTATION.md`, `docs/guides/command-matrix.md`. `./sprint.sh validate --commands` and `./sprint.sh validate --docs` pass.

## Signoff (human)

- [ ] `./sprint.sh status <id>` on a few real tasks (one stuck, one landed, one in no plan) tells you what you would have dug for.

## Notes

- Decided: plan ids and task ids overlap from #1 in a fresh project, so a bare number always means a task and status names the plan of the same number as a pointer, never a switch.
- Decided: Dependents come from the **Depends on** edges, because the stored field can lag.
- Decided (person, 2026-11-10): the why-line is the plan word's cause in folder words (P3); status <id> shows the same cause records plan check prints, never its own.
- `member_why` returns nothing for landed, signed-off and human tasks; status gives those their own line.
- Move only what both callers share (lib.sh is already ~4800 lines and every agent pays to load it); keep the BSD/GNU `stat` probe in file_age_min.
- Reuse `sprintbias_primary_plan_of` and `sprintbias_dependents_of` where they fit, and task 508's index for lookups.
- Decided: **Depends on** adds 507, because 507 builds the `plan|id|cause|evidence` cause emitter this task prints and `clean.golden`, which this task keeps byte-identical (508 already depends on 507; naming it keeps the edge explicit).
- Decided: Dependents use only the forward **Depends on** edges; `sprintbias_dependents_of` also unions the stored **Dependents** field, so call its forward half (or a flag on it), never the union, because the stored field can lag.
- Decided: when 507 has already moved the cause code into lib.sh, this task moves only what is still left in plan-check.sh (member standing helpers, `file_age_min`); the outcome is one shared lib function both callers use, with the plan id and stall minutes as arguments.
- Decided: for a task in no plan, the cause function gets an empty plan id and every plan-scoped command (`work plan N`, `chat plan N`) falls back to the task form (`work N`, `chat N`), because a planless task has no plan to name.
- Decided: `Plan: 12 (also in 15)` takes the primary plan from `sprintbias_primary_plan_of` (lowest id) and lists the others ascending, because that is the reverse-index rule already locked in lib.sh.
- **Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/plan-check.sh, docs/sprintbias/scripts/status-task.sh, sprint.sh, docs/sprintbias/help/_registry, docs/sprintbias/help/status.md, DOCUMENTATION.md, docs/guides/command-matrix.md, docs/tests/test-status-feedback.sh, docs/tests/test-edge-cases.sh, docs/tests/test-plan-lifecycle.sh, CHANGELOG.md

## References

docs/sprintbias/scripts/plan-check.sh (member_why and helpers)
docs/sprintbias/lib.sh (sprintbias_primary_plan_of, sprintbias_dependents_of, sprintbias_plan_args "No task N" wording)

## Grounding

**Sources:** `docs/sprintbias/help/_registry` (command catalog, source of truth for the four surfaces), `docs/sprintbias/lib.sh` (shared helpers: plan lookup, dependents, stage, standing), `docs/sprintbias/scripts/plan-check.sh` (plan check output and causes), `sprint.sh` (`cmd_status` dispatch), `DOCUMENTATION.md` (product manual), `docs/guides/command-matrix.md` (command behavior table), `docs/history/` (why plan check reads as it does).
**Standards:** `docs/guides/command-matrix.md` → status row and the noun-command note (`status` stays a noun; a bare number means a task); `docs/sprintbias/help/_registry` → one row per form (`status | look | <id> | …`); `DOCUMENTATION.md` → every command ends with one result line then `Next: ./sprint.sh …`; `docs/sprintbias/guides/doc-style.md` → plain text, no emoji or color in help text; `CONTRIBUTING.md` → Making a change, step 3 (keep the surfaces in step). Task-id parsing follows the existing `sprintbias_plan_args` wording (`No task N.` on stderr, exit 1).
**Terms:**
- None. The project has no glossary or lexicon yet (task 486 will write LEXICON.md); folder words are those the status help prints: backlog (waiting to be planned), next (ready to work: the sprint), doing (being worked now), blocked (cannot start yet), review (built, waiting for sign-off), done (signed off).
**Conflicts:**
- Task (Dependents from Depends on only) vs `sprintbias_dependents_of` (unions the stored **Dependents** field) → use the forward edges only; see Decided in Notes.
- Task (move `member_why` to lib.sh) vs task 507 (one lib function emits the cause records) → 507 lands first; this task reuses its function and moves only what is still left in plan-check.sh.
- `member_why` reads the caller's `PLAN_ID` and emits `work plan $PLAN_ID` vs a planless task → plan id becomes an argument; empty falls back to `work N` / `chat N`.
- `help/status.md` and the command-matrix status row describe per-plan member rows and the old plan states (STARTED / LANDED) vs task 507's folder words → this task writes the `<id>` form in 507's words; 507 owns rewriting the bare-status text.
- Glossary missing → read the folder words as the status help defines them; LEXICON.md is task 486's job.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `sprint.sh:327` `cmd_status` handles only `--edges`; any other argument (`413`, `foo`) falls through to the full project status.
- `member_why`, `file_age_min`, `latest_log`, `first_rework`, `dep_list` still live in `docs/sprintbias/scripts/plan-check.sh:119-232` and read the global `PLAN_ID` and `STALL_MIN`.
- `sprintbias_primary_plan_of` (lib.sh ~2826) and `sprintbias_member_standing` exist; `sprintbias_dependents_of` (lib.sh ~2579) unions the stored field, so it does not fit as is.
- `help/_registry:40-41` has only the bare and `--edges` status rows; `help/status.md`, `DOCUMENTATION.md` and `command-matrix.md:213` have no `<id>` form.
- `docs/tests/fixtures/plan-board/clean.golden` does not exist yet (task 507 builds it).

### Remaining work
- `status N` one-task view: folder and meaning, plan (with `also in`), Depends on with folders, forward-edge Dependents, Proof or Tests, cause records from 507's function, `Next: ./sprint.sh …`.
- The per-case lines: backlog undefined, next waiting, doing stalled, review landed (`promote N`), review unproven, held, done, human-owned (`promote --accept N`), planless (`work N`).
- Id parsing: `007` and `#413` normalize; non-numeric, `-5`, extra args print usage and exit 1; unknown id prints `No task N.` (plus the plan pointer when plan N exists); task and plan both N print the task then the plan pointer; `--edges` unchanged.
- Shared cause code in lib.sh with plan id and stall minutes as arguments; `clean.golden` byte-identical.
- The four surfaces, the new assertions in test-status-feedback.sh and test-edge-cases.sh, a CHANGELOG bullet.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: `./sprint.sh status <id>` now explains one task (folder and meaning, plan, depends on and dependents, proof or Tests, the cause plan check prints or the why line, and one Next), from cause and why code that moved out of plan-check.sh into lib.sh so both views share it.

Tests run: `bash docs/tests/test-status-feedback.sh` (90 pass), `bash docs/tests/test-edge-cases.sh` (213 pass), `bash docs/tests/test-plan-lifecycle.sh` (347 pass, clean.golden byte-identical under both time zones), neighbors `test-dep-graph.sh` (29), `test-sprint.sh` (32), `test-crew.sh` (367), `test-command-matrix-smoke.sh` (161), `test-chat-folder.sh` (132), `./sprint.sh validate --commands`, `./sprint.sh validate --docs`.

### Decided
- Decided: the one-task view lives in a new `docs/sprintbias/scripts/status-task.sh` that `cmd_status` dispatches to for any argument other than `--edges`, because sprint.sh stays a launcher and the script ships with the framework like edges.sh.
- Decided: 507 already moved the age and rework helpers; this task split `sprintbias_plan_causes` into a per-task `sprintbias_task_causes PLAN_ID ID [STALL_MIN]` (plan_causes now calls it per member), and moved `member_why`, `cause_cmd`, `has_success_criteria` and `dep_list` as `sprintbias_member_why ID STAGE FILE STANDING [PLAN_ID]`, `sprintbias_cause_cmd CAUSE ID [PLAN_ID]`, `sprintbias_has_success_criteria`, `sprintbias_dep_list`, because both callers share exactly these. `def_state`, `count_field` and the report stay in plan-check.sh (one caller).
- Decided: stall minutes are an argument of `sprintbias_task_causes` (defaulting to `SPRINTBIAS_STALL_MIN`), not of member_why, because after 507 only the cause code reads the stall limit.
- Decided: member_why answers through `SPRINTBIAS_WHY_TEXT` / `SPRINTBIAS_WHY_CMD` globals, called directly, as 507's summary does, because `$(...)` would drop the pair.
- Decided: Dependents come from `sprintbias_dependents_of --forward`: one `grep -l` picks the files whose Depends on line could name the id (the id, zero-padded or not, or any range), then the existing parser confirms each; `--forward` skips the stored **Dependents** field. The prefilter also speeds the two existing callers (split, rewire), same results.
- Decided: a task waiting on another ends `Next: ./sprint.sh status <dep>`, because that dependency's own view names the step that moves it, and plan check's why line deliberately carries no command there.
- Decided: a doing/ task with no cause (live, or fresh and unstamped) ends `Next: ./sprint.sh agents`, with the result line naming `work N --force` for when no session has it, because a subagent the registry never lists may still hold it and `--force` would race it.
- Decided: a landed task with Tests ends `promote N`; with no Tests it ends `promote --accept N`, as bare status already words it, because promote has no Tests to run there.
- Decided: a signed-off task ends `Next: ./sprint.sh status`, because every command ends with a Next and done/ work has nothing left of its own.
- Decided: `No task N.` and the plan pointer go to stderr with exit 1, matching `sprintbias_plan_args`; for a task sharing its id with a plan, the pointer prints after the result line and before Next, so Next stays the last line.
- Decided: ids accept 1–18 digits after an optional `#`, because the task index rejects longer ids and bash arithmetic overflows past that.
- Decided: `sprintbias_dep_list` names an id with no task file `(missing/)` instead of `(/)`; no golden case reaches it.

### Edges found
- format: `sprintbias_plan_files` prints paths only (no id column), so the "also in" list derives each id with `sprintbias_plan_file_id`; caught by the `Plan: 12 (also in 15)` assertion and fixed.
- range: a dependent naming the id through a range (`**Depends on**: 13-15`) is found; asserted.
- stale field: a stored **Dependents** id the edges do not back (#99) never prints; asserted.
- malformed: `foo`, `-5`, `12 extra`, empty and `#`/`007` forms; asserted in both test files.
- crash: a task file with no `# ` title line made `status N` exit 1 silently (grep under pipefail); now the header falls back to the file name. Asserted.
- wrong data: the Proof row printed the first `**Proof**:` line anywhere, so a fenced example or a Notes line won over the real one; it now prints the line `sprintbias_has_proof` counts (under ## Completed, outside fences). Asserted.
- round trip: a dependent written `**Depends on**: #007` was missed (string compare in `sprintbias_dependents_of`); ids now compare as numbers. Asserted.
- crash (neighbor): a zero-padded range `08-09` broke `sprintbias_iter_id_list` (bash reads 08 as octal); range ends now read base 10. Asserted.
- wrong text: a fresh, unstamped doing/ task with a **Crew** read `Task N is paused (crew; …`: the result line cut the why at its first colon, inside `(crew: core)`; it now keeps the whole why when that colon sits in a parenthesis. Asserted.
- dead end (neighbor): a review/ task **Held** on a fix with no task file (`fix #77`, a hand edit) ended `Next: ./sprint.sh work 77`, in status and plan check alike; `sprintbias_member_why` now gives `chat N` when the fix is not on disk. Asserted.

### Assumptions
- The person reads `Next: ./sprint.sh agents` as the safe step for a doing/ task a session may still hold (Signoff checks this on a real stuck task).

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/plan-check.sh
- docs/sprintbias/scripts/status-task.sh
- sprint.sh
- docs/sprintbias/help/_registry
- docs/sprintbias/help/status.md
- DOCUMENTATION.md
- docs/guides/command-matrix.md
- docs/tests/test-status-feedback.sh
- docs/tests/test-edge-cases.sh
- CHANGELOG.md

**Breaker**: 34 cases tried · 4 fixed · 0 filed · $0.98
**Breaker**: 14 cases tried · 2 fixed · 0 filed (second pass)

**Proof**: 2026-11-10 · bash docs/tests/test-status-feedback.sh · bash docs/tests/test-edge-cases.sh · bash docs/tests/test-plan-lifecycle.sh · pass
