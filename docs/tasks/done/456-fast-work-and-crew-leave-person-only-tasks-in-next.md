# Task 456: Fast work and crew leave person-only tasks in next/ alone

**Feature**: none
**Created**: 2026-10-12
**Docs**: none
**Plan**: 35
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-person-only.sh
**Refined**: 0
**Reworked**: 0

## Problem

Before starting a fast crew on heavymetal plan 69, the person had to move five
tasks out of next/ by hand: App Store Connect listings (1478, 1479), approving
public copy (1620), turning on DPoP in production (1648) and a plan 48 device
sign-off (1735). Each one only a person can do, and none carries **Owner**:
human, so fast `work` or an idle crew member would pick them up. `work` never
reads **Owner**. A fast swarm needs next/ to hold only work an agent can do.

## Done when (automated)

- [x] `work`, `work plan N`, `work --parallel` and fast `work` skip a next/
  task whose **Owner** is `human` (any case, extra spaces), never move it to
  doing/, and list it once at the end of the run as yours with the command to
  close it. A run whose next/ holds only person-only tasks says so and works
  nothing. `--dry-run` shows the same skip. Proven by
  `bash docs/tests/test-person-only.sh`
- [x] `loop` (and `loop --refill`) counts only next/ tasks an agent can
  work: a person-only task never keeps next/ "non-empty" against refill, is
  never picked as the current task, and a next/ holding only person-only tasks
  ends the loop with their close commands on the `Next:` line, not `gate`.
  Proven by `bash docs/tests/test-person-only.sh`
- [x] Crew member and orcha prompts (`crew.sh`) take only next/ tasks that are
  not **Owner**: human and name the rule. Proven by
  `bash docs/tests/test-person-only.sh` (prompt text check)
- [x] The gate prompt grades a task whose whole job needs the person's access
  or judgment (store listings, production switches, approvals, device
  sign-off) as person work: it sets **Owner**: human, stamps READY and says
  why in one line. The shell then keeps it out of next/ (plan start and
  promote-to-sprint leave it in backlog/ and print the reason). Proven by
  `bash docs/tests/test-person-only.sh` (prompt text check plus a stubbed
  gate run)
- [x] `./sprint.sh status` counts person-only tasks (Owner: human, open, not
  a plan's human test) on their own line with each close command, leaves them
  out of the Next count, and does not point `Next:` at `work` when next/ holds
  only person-only tasks. Proven by `bash docs/tests/test-person-only.sh`
- [x] `./sprint.sh promote --accept <id>` closes a person-only task to done/
  from backlog/, next/ or review/; the plan's human test still answers with
  its `promote plan:N` line. Proven by `bash docs/tests/test-person-only.sh`
- [x] A plan's human test is still found and handled as before when the plan
  also holds a person-only member: `sprintbias_plan_human_test`, plan check
  standing, promote and status pick the task with `## Results`, not the
  person-only member. Proven by `bash docs/tests/test-person-only.sh` and
  `bash docs/tests/run-all.sh`
- [x] Help for `work` and `crew`, and the `Owner` field in `DOCUMENTATION.md`,
  name the rule; `./sprint.sh validate --commands` and
  `./sprint.sh validate --docs` pass.

## Signoff (human)

- [ ] On heavymetal, put 1478 and 1735 back in next/ with **Owner**: human,
  run `./sprint.sh --fast work --dry-run`: neither is picked.

## Notes

- Decided: **Owner**: human is the one marker, because human tests already use
  it and one field beats a list of keywords.
- Decided: the tasks stay visible (status, end-of-run list), because hiding
  person work is how it gets forgotten.
- Decided: a plan's human test is the Owner: human task that has a
  `## Results` section (what `sprintbias_ensure_human_test` writes); any other
  Owner: human task is person-only work, because widening Owner: human would
  otherwise make `sprintbias_plan_human_test` pick the first person-only
  member as the plan's human test.
- Decided: person-only tasks stay in whatever open folder they sit in
  (backlog/, or next/ when a person put them there); agents skip them and the
  person closes them with `promote --accept <id>`, because that is the
  existing person's sign-off command and a new folder or command adds cost.
- Decided: the gate stamps a person-only task READY (it is fully defined) and
  the shell, not the model, keeps it out of next/, because blocked/ means "not
  fully defined" and folder moves belong to the shell.
- Decided: filter at the one queue builder (`_queue_files` in work.sh) and
  report from there, so serial, parallel, plan and emit modes all agree.
- Decided: `work <id>` on a person-only task refuses with the close command,
  because naming the id does not make it agent work.
- Decided: `loop` follows the same rule. loop.sh counts and picks from next/
  itself (`count_tasks`, `NEXT_COUNT`, `CURRENT_TASK`), so it counts only
  tasks an agent can work: person-only tasks don't block `--refill`, and a
  next/ holding only person-only tasks ends the loop with their close commands
  and `Next:` pointing at them, not at `gate`. Prove it in
  `docs/tests/test-person-only.sh`, because a fast swarm drains through loop as
  often as through work.
- Decided: the end-of-run "yours" list joins work.sh's **Needs your
  attention** checklist (`_report_human_review` / `_report_failures`), and the
  run's `Next:` line names the close command when nothing else landed, because
  a run ends with one result line and one next command.
- Decided: "person-only task" goes into DOCUMENTATION.md → **Words used here**
  next to **human test** (an `**Owner**: human` task with no `## Results`),
  and the `Owner` field text widens to match, because that list is the lexicon.
- Decided: the crew rule is one line in crew.sh's member rule (line ~226,
  "take the lowest-id READY task…") and one in the orcha's routing rules,
  because those prompts were just cut by a quarter.
- Decided: shipped text names no heavymetal task ids (1478, 1735…); they stay
  in this task as its origin only.
- Origin: heavymetal plan 69 crew run, 2026-10-12.

## References

docs/sprintbias/scripts/work.sh (`_queue_files`, end-of-run reports)
docs/sprintbias/scripts/crew.sh (member and orcha rules, around lines 223, 248-358)
docs/sprintbias/scripts/gate-lib.sh (gate prompt and verdict routing)
docs/sprintbias/scripts/plan-start.sh (skips Owner: human members)
docs/sprintbias/scripts/promote.sh (`--accept`, human-task skip at ~180)
docs/sprintbias/lib.sh (`sprintbias_is_human_task`, `sprintbias_plan_human_test`, `sprintbias_member_standing`)
sprint.sh (`cmd_status`)
docs/sprintbias/help/work.md, docs/sprintbias/help/crew.md, DOCUMENTATION.md (Owner field)

## Grounding

**Sources:** `DOCUMENTATION.md` (task fields, "Words used here", folder meanings), `docs/sprintbias/help/_registry` (command catalog), `docs/sprintbias/ai/task-creation.md` (person-only checks, human test), `docs/sprintbias/lib.sh` (human-task helpers), no project map (docs/sprintbias/project.md absent)
**Standards:** `docs/sprintbias/guides/doc-style.md` → help and manual wording; `docs/guides/command-matrix.md` → command surfaces kept in step; `CONTRIBUTING.md` → Making a change, step 3 (help, registry, manual, matrix together); end-of-run output follows the existing `_report_human_review` checklist in work.sh (one line per task, close command last).
**Terms:**
- **sprint** — the tasks in `next/`, ready to build now.
- **the gate** — the AI check a task passes to enter `next/`; it grounds the task, decides open calls, and stamps it READY, BLOCKED or COMPLETE.
- **human test** — one `**Owner**: human` task per plan holding every person-only check.
- **orcha** — the orchestrator, the crew member that holds a plan and routes its tasks (`**Orcha**: yes` in its file).
**Conflicts:**
- DOCUMENTATION.md says `Owner: human` marks only a plan's human test in review/; this task uses it for standalone person-only work too → widen the Owner field text; tell the two apart by `## Results` (Decided in Notes). Doc follow-up: add "person-only task" to "Words used here".
- task-creation.md says a standalone task whose whole job is a person testing on hardware belongs in the human test → keep that for device checks inside a plan; store listings, production switches and approvals are person work, not checks, so they become Owner: human tasks.
- Original Done when had `work` list the task "with the command to close it" but no command closes a non-review task today (`promote --accept` reads review/ and skips Owner: human) → extend `promote --accept` (added Done when line).
- The gate prompt's BLOCKED rule covers "access or credentials only the person holds" → person-only *work* is READY + Owner: human; BLOCKED stays for work an agent could do once the person grants access.
- `work` had no `--dry-run`, which Done when and Signoff use → add `work --dry-run` (lists the queue and the person-only tasks, moves nothing, no gate or AI); registry, help, matrix updated.
- The gate's shell invariant demotes a READY task whose Done when names no test → person work is exempt (the person closes it with `promote --accept`; nothing for a test to prove).
**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/{work,loop,crew,gate-lib,gate,plan-start,promote,promote-to-sprint,polish}.sh, sprint.sh, docs/sprintbias/help/{work,crew,loop,promote,_registry}, DOCUMENTATION.md, docs/guides/command-matrix.md, docs/tests/test-person-only.sh, docs/tests/test-status-feedback.sh, CHANGELOG.md

## Questions

**Status: READY**

### Already complete
- `sprintbias_is_human_task` (docs/sprintbias/lib.sh:2978) reads **Owner**: human, case- and space-insensitive; reuse it.
- plan start already skips Owner: human members (plan-start.sh:283), so they never enter next/ through it.
- Breaker, plan human checks, polish and member standing already skip Owner: human tasks.
- Not done: work.sh `_queue_files` (work.sh:473) takes every next/ file; crew.sh member/orcha rules say "lowest-id READY task in docs/tasks/next/" with no Owner rule; the gate prompt (gate-lib.sh ~150-217) has no person-only grading; `cmd_status` (sprint.sh:340) counts all of next/; `promote --accept` cannot close a non-review or Owner: human task; help work/crew have no rule; docs/tests/test-person-only.sh does not exist.

### Remaining work
- Filter Owner: human out of the work queue (all modes) and print the end-of-run "yours" list with close commands; refuse `work <id>` on one.
- Add the rule to crew member and orcha prompt text.
- Add person-only grading to the gate prompt; keep Owner: human READY tasks out of next/ in the shell routing.
- Status: own line for person-only tasks, excluded from the Next count and the `work` hint.
- `promote --accept <id>` closes a person-only task from any open folder.
- Tell the human test apart by `## Results` in `sprintbias_plan_human_test` and its callers.
- Help work/crew, DOCUMENTATION Owner field, command matrix if a flag changes, CHANGELOG bullet.
- Write docs/tests/test-person-only.sh covering: Owner human/Human/ human , none, one, many, next/ holding only person-only tasks, dry-run, plan with both a human test and a person-only member, a re-run.

### Questions for the developer
None — task is fully defined.

## Test log

- `bash docs/tests/run-all.sh` → test-loop.sh (most cases) and test-command-matrix-smoke.sh (`loop [-g]` banner): loop died right after its banner. Cause: `CURRENT_TASK=$(agent_next_names | head -1)` — `head` closing the pipe gave SIGPIPE under `pipefail`. Fixed with `sed -n 1p`.
- `bash docs/tests/run-all.sh` → test-status-feedback.sh "human test is yours to run": its fixture marked a review/ task `**Owner**: human` with no `## Results`, which is now a person-only task. Test corrected: the fixture adds `## Results`, as every real human test has (`sprintbias_plan_ensure_human_test` writes it).
- `bash docs/tests/test-person-only.sh` → first run: 3 lib checks always passed/failed because the helper swallowed exit codes, and one wrong expected count (Next names `promote` once review/ has landings). Test corrected.

## Completed

**Summary**: Tasks marked `**Owner**: human` that are not a plan's human test are now person-only work: work (all modes), loop and crew skip them and list them as yours, the gate marks person work and keeps it out of next/, status counts them on their own line, and `promote --accept <id>` closes one from any open folder.

Tests run: `bash docs/tests/test-person-only.sh` (85 pass), `bash docs/tests/run-all.sh` (47/47 scripts), `./sprint.sh validate --commands`, `./sprint.sh validate --docs`.

### Decided
- Decided: `work` gains `--dry-run` (queue + person list, no gate, no moves, no doc-follow-up filing, no plan start), because the task's Done when and Signoff call for it and no dry run existed.
- Decided: `work <id>` refuses a person-only task even with `--force`, and refuses a plan's human test with its `promote plan:N` line, because naming the id does not make it agent work.
- Decided: the gate reports a READY person task seen by a promote into next/ as a new verdict, PERSON: it stays in place, moves blocked/ → backlog/ (it is fully defined), and every caller prints the close command; plain `gate` on next/ leaves it in next/ and says it is yours.
- Decided: `promote --accept <id>` on a person-only task closes it from any open folder with no breaker, no Tests and no hold check, because the person did the work outside the code; `promote <id>` without `--accept` names that command and moves nothing.
- Decided: a person-only plan member keeps standing `human` (never agent work, never holds LANDED, keeps the plan from SIGNED OFF until closed), because that is how the human test already counts.
- Decided: a next/ task that depends on a person-only task stays held, and the hold names `promote --accept <id>`.
- Decided: in `status`, person-only work comes after open plan work in the `Next:` pick, because agent work runs on its own while the person does theirs; the Yours list always shows.

### Assumptions
- A person-only task never carries a `## Results` heading; that heading marks a plan's human test.

### Edges found
- pipe: `head -1` on a function pipeline kills a `pipefail` script with SIGPIPE when there is more than one line (loop.sh).
- dependents: a task depending on a person-only task in next/ was held with no hint (now names the close command).
- gate: the untestable-Done-when invariant would have stamped person work BLOCKED.
- queue: a plan's human test moved into next/ by hand was worked by `work` and `loop`, though the manual says both skip it (now skipped and listed with `promote plan:N`).
- marker: `**Owner**: `human`` (backticks) and `**Owner**: human (store account)` read as agent work (now any Owner whose first word is human).
- status: a person task in blocked/ pointed `Next:` at `chat <id>`, and one an earlier version left in doing/ showed as a run to resume with `work <id> --force` (now only under Yours).

**Breaker**: 16 cases tried · 4 fixed · 0 filed · $1.19

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/loop.sh
- docs/sprintbias/scripts/crew.sh
- docs/sprintbias/scripts/gate-lib.sh
- docs/sprintbias/scripts/gate.sh
- docs/sprintbias/scripts/plan-start.sh
- docs/sprintbias/scripts/promote.sh
- docs/sprintbias/scripts/promote-to-sprint.sh
- docs/sprintbias/scripts/polish.sh
- sprint.sh
- docs/sprintbias/help/work.md
- docs/sprintbias/help/crew.md
- docs/sprintbias/help/loop.md
- docs/sprintbias/help/promote.md
- docs/sprintbias/help/_registry
- DOCUMENTATION.md
- docs/guides/command-matrix.md
- docs/tests/test-person-only.sh
- docs/tests/test-status-feedback.sh
- CHANGELOG.md

### Doc follow-ups
- `docs/sprintbias/ai/task-creation.md` — its human-test section says a standalone task whose whole job is a person's belongs in the human test; add that person work (store listings, production switches, approvals) becomes an `**Owner**: human` task instead, closed with `promote --accept <id>`.

**Proof**: 2026-10-25 · bash docs/tests/test-person-only.sh · bash docs/tests/run-all.sh · ./sprint.sh validate --commands · ./sprint.sh validate --docs · pass
