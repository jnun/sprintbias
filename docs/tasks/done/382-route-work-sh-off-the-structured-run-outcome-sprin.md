# Task 382: Route work off the structured run outcome, not rc + grep

**Feature**: none
**Created**: 2026-09-03
**Docs**: none
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-run-interpret.sh, docs/tests/test-proof-loop.sh, docs/tests/test-work-resume.sh
**Refined**: 2
**Reworked**: 0

## Problem

`work` decides where a finished task goes from the CLI exit code plus a grep for
`## Completed`. That cannot tell a crash from a turn cap, a spent budget, or a
clean run that forgot its write-up, so crashes get parked in `blocked/` as if a
person owed a decision (the 2026-09-03 incident). Under `loop` it is worse: a
crash `work` deliberately left in `doing/` is swept into `blocked/` after every
iteration. Every other runner already reads the structured outcome the CLI
profile produces; `work` and `loop` should too, and `blocked/` should mean only
"a person owes a decision".

## Done when (automated)

- [x] The run interpreters read multi-line stream-json logs: they classify from
      the last `"type":"result"` event. `bash docs/tests/test-run-interpret.sh`
      asserts the right `SPRINTBIAS_RUN_OUTCOME` for multi-line logs of a clean
      finish, `error_during_execution`, `error_max_turns`, a spent budget, and
      an empty log, for the claude profile and the `lib.sh` fallback.
- [x] `work` routes each finished task from `SPRINTBIAS_RUN_OUTCOME` plus the
      `## Completed` check: `finished` with `## Completed` → `review/` (the
      existing no-proof warning stays); `error` or `no_start` → stays in
      `doing/` stamped `failed`; spent budget → `blocked/` stamped `budget`
      ("hit the $N cap: raise BUDGET_WORK or split the task"), never resumed;
      `finished` without `## Completed` → one inline resume with a nudge to
      finish and write `## Completed` or say why not, then stays in `doing/`
      stamped `incomplete` if still missing, for the next `work` to resume, and
      the end-of-run recap names `./sprint.sh work <id>`; a
      worker that writes its own `## Outcome` with `**Result**: blocked` (the
      task needs a person's clarification) → `blocked/` with its Reason kept.
      Only the worker-blocked and spent-budget routes land in `blocked/`. `bash
      docs/tests/test-proof-loop.sh` asserts each route with a stub CLI.
- [x] Under `loop`, a task that ends `failed` or `incomplete` twice in one
      loop run stays in `doing/`, and the loop lists it with its log and
      resume command; a `failed` repeat also stops the loop. `bash
      docs/tests/test-dep-work.sh` asserts it.
- [x] Every `work` run first resumes tasks left in `doing/` (once each, in
      place, before scanning `next/`), and `loop` no longer moves `doing/`
      tasks to `blocked/` after an iteration. `bash
      docs/tests/test-work-resume.sh` (new) asserts both, and that a task in
      `doing/` (stamped `failed` or `incomplete`) resumed once and still
      unfinished ends stamped and not resumed again in that run.
- [x] `work` resumes a `doing/` task only when the run that left it is over:
      the run journal records the run's PID and ends with a `run_end` event,
      and a task whose run is still live (PID alive, no `run_end`) is left
      alone and named as in flight. `bash docs/tests/test-work-resume.sh`
      asserts a live-run task is skipped and a dead-run task is resumed.
- [x] Retries decide "do not retry" from the result's `subtype` when the CLI
      gives one, so a run whose text merely mentions "budget" or "turns" is
      still retried. `bash docs/tests/test-run-interpret.sh` asserts it.
- [x] Sequential and parallel runs route the same way, and the run journal's
      `routed` and `crashed` events carry the outcome value. `bash
      docs/tests/test-proof-loop.sh` asserts both modes.
- [x] `bash docs/tests/run-all.sh` passes, and `bash
      docs/tests/smoke-live-dual-provider.sh` passes for Claude and Grok.

## Signoff (human)

- Run `LIVE_SMOKE=1 bash docs/tests/smoke-live-dual-provider.sh` with Grok logged in (`grok login`); the Grok headless one-shot skipped here for auth.

## Notes

- Do the interpreter fix first. Today `_SPRINTBIAS_INTERPRET_PY`
  (`cli/claude.sh`) and `_SPRINTBIAS_FALLBACK_INTERPRET_PY` (`lib.sh`) call
  `json.loads` on the whole file and report `finished` when that fails, so
  routing `work` through them before the fix would send every crash to
  `review/`. `_SPRINTBIAS_RESULT_PARSE_PY` in `cli/claude.sh` already picks the
  last result line correctly; share that selection.
- Budget: confirm the real result shape of a spent `--max-budget-usd` run from
  a live log (likely `subtype: error_max_budget_usd`) and map it to its own
  outcome. `_SPRINTBIAS_NONRETRY_RE` matches `max-budget` with a hyphen, so the
  underscore subtype may slip through as retryable today.
- `work` passes no turn limit, so `max_turns` is rare on this path. Keep its
  outcome value; route it like `error`.
- Grok's interpreter has no `is_error` and maps `cancelled` to `max_turns`;
  keep the shared routing free of Claude-only fields.
- Keep the 2026-09-03 hotfix guards (honest exit code, location-aware moves,
  `|| true` around routing). This change swaps only the input to the routing
  decision.
- `loop.sh` has two `doing/` handlers: startup re-queues every `doing/` task to
  `next/`, and the per-iteration step sends a `failed`-stamped task back to
  `next/` once (`_CRASHED_ONCE`), stops the loop on its second crash, and
  sweeps everything else in `doing/` to `blocked/`. Remove the startup re-queue
  and the per-iteration moves and let `work`'s `doing/` resume replace them.
  Keep the crash stop: a task stamped `failed` twice in one loop run stays in
  `doing/` and stops the loop with its resume command and log.
- `work <id>` on a `doing/` task currently refuses without `--force` because
  the file cannot tell a live run from an abandoned one. With the liveness
  guard it can: resume a dead-run task without `--force`, and refuse a
  live-run one unless `--force` is given.
- A task held in `doing/` reads as unfinished to `sprintbias_unmet_deps`, so
  its dependents keep waiting. That is correct.
- #381 (a `work --resume` journal reader) is closed in favor of the `doing/`
  resume here. Remove the "later gives `work --resume`" comment above the run
  journal in `work.sh`, and the "Follow-up open: `work --resume`" sentence in
  `docs/guides/provider-reality.md`.
- Liveness guard: two `work` runs can overlap (two terminals, crew lanes), so
  auto-resume needs proof a `doing/` task was abandoned. Add `pid` to the
  `run` event and write `run_end` on exit (trap EXIT, best-effort like the
  rest of `_journal`). Find the task's last `task_started` across journals;
  that run is dead when it has `run_end` or its PID no longer exists
  (`kill -0`). No journal for the task (pre-journal leftovers) counts as dead.
- Update `docs/guides/provider-reality.md` (a dated note on the new routing
  and loop behavior), `help/work.md` and `help/loop.md` where they describe
  where failed tasks go, and add a `### Changed` bullet to `CHANGELOG.md`.
- Rule for every route: `blocked/` holds only tasks that need a person's
  decision before they can be worked (worker-blocked, spent budget); a run that started and stopped
  short (crash or incomplete) stays in `doing/` with its stamp. This
  supersedes #433, which is retired in favor of this task.
- Decided: a spent budget goes to `blocked/` stamped `budget`, because a
  person must raise `BUDGET_WORK` or split the task first and a resume would
  spend the same cap again.
- #383 owns the `--max` budget value; this task owns what happens when a run
  spends its budget.
- Decided: a budget subtype is matched by the prefix `error_max_budget` and maps to its own outcome value `budget`, because the exact live shape is unconfirmed and a prefix covers `error_max_budget_usd` and close variants without catching unrelated errors.
- Decided: `work <id>` resumes a dead-run `doing/` task without `--force` and refuses a live-run one unless `--force` is given, because the liveness guard now answers the question `--force` stood in for.

## References

docs/sprintbias/scripts/work.sh
docs/sprintbias/scripts/loop.sh
docs/sprintbias/cli/claude.sh
docs/sprintbias/cli/grok.sh
docs/sprintbias/lib.sh
docs/guides/provider-reality.md

## Grounding

**Sources:** `docs/sprintbias/cli/claude.sh` (claude profile: run interpreter, result parse, retry gate), `docs/sprintbias/cli/grok.sh` (grok profile interpreter), `docs/sprintbias/lib.sh` (fallback interpreter, shared run helpers), `docs/sprintbias/scripts/work.sh` (routing, run journal, `doing/` handling), `docs/sprintbias/scripts/loop.sh` (loop `doing/` handlers), `docs/guides/provider-reality.md` (dated provider/runner behavior log), `DOCUMENTATION.md` (lifecycle folder meanings), `docs/sprintbias/help/_registry` (command catalog; no new flag here).
**Standards:**
- Run outcome vocabulary → `cli/claude.sh` / `lib.sh` header comments on `SPRINTBIAS_RUN_OUTCOME` (`finished | max_turns | no_start | error`); a new budget value is added to every interpreter's header list in the same change.
- Folder meaning → `DOCUMENTATION.md` lifecycle (`blocked/` = cannot start, needs a person); this task's rule tightens it: `blocked/` holds only worker-blocked and spent-budget tasks.
- Provider behavior notes → `docs/guides/provider-reality.md` dated-entry format (date — finding, fix, disposition).
- Help pages → `docs/sprintbias/guides/doc-style.md`; `help/work.md`, `help/loop.md`.
- Changelog → `CONTRIBUTING.md` step 4 (one `### Changed` bullet under `## Unreleased`).
**Terms:**
- None. The project has no glossary yet (LEXICON.md is #486).
**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/cli/claude.sh, docs/sprintbias/cli/grok.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/loop.sh, docs/sprintbias/help/work.md, docs/sprintbias/help/loop.md, DOCUMENTATION.md, docs/guides/provider-reality.md, CHANGELOG.md, docs/tests/test-run-interpret.sh, docs/tests/test-proof-loop.sh, docs/tests/test-work-resume.sh, docs/tests/test-dep-work.sh, docs/tests/test-loop.sh, docs/tests/test-finish-rule.sh
**Conflicts:**
- `provider-reality.md` 2026-09-03 entry says a crash under `loop` is swept to `blocked/` and names a `work --resume` follow-up → this task changes both; add a new dated entry and remove the "Follow-up open: `work --resume`" sentence.
- `work.sh` journal comment promises `work --resume` (#381, closed) → remove the comment; `doing/` resume replaces it.
- `loop.sh` startup re-queues `doing/` → `next/` while per-iteration sweeps `doing/` → `blocked/` → both removed; `work`'s `doing/` resume is the single handler.
- `work <id>` on a `doing/` task requires `--force` today → Decided below: dead-run tasks resume without it; live-run tasks still need `--force`.
- Spent-budget result shape is unverified (`error_max_budget_usd` is assumed; `_SPRINTBIAS_NONRETRY_RE` only matches `max-budget`) → Decided: match the subtype by prefix `error_max_budget` and keep the text pattern as a fallback; record the live-log shape in `provider-reality.md` when the smoke run confirms it.
- No glossary term for `failed` / `incomplete` / `budget` stamps → read them as the `## Outcome` `**Result**` values `work.sh` already writes; suggest adding them to LEXICON.md (#486).

## Refine (round 2)

**Sharpened:** Aligned the brief with today's `loop.sh` (crash requeue and stop) and `work <id>`'s `--force` gate. Settled routing: only worker-blocked and spent-budget tasks go to `blocked/`; crash and incomplete runs stay stamped in `doing/` for the next `work`, with a twice-in-one-loop stop. Absorbs #433.

## Questions

**Status: READY**

### Already complete
- `cli/claude.sh` `_SPRINTBIAS_RESULT_PARSE_PY` already selects the last `"type":"result"` line of a stream-json log; reusable for the interpreters.
- `work.sh` `_route_result` is location-aware and crash-safe (2026-09-03 hotfix) and already routes a worker-written `**Result**: blocked` to `blocked/` with its Reason kept.
- `work.sh` run journal (`_journal`, `run-work-*.jsonl`) exists with `run`, `routed` and `crashed` events.

### Remaining work
- `_SPRINTBIAS_INTERPRET_PY` (`cli/claude.sh:517`) and `_SPRINTBIAS_FALLBACK_INTERPRET_PY` (`lib.sh:4523`) still `json.loads` the whole file and report `finished` on a multi-line log; make them classify from the last result event, add a budget outcome; extend `test-run-interpret.sh` (no multi-line or budget cases today).
- `_route_result` still branches on `rc` (`work.sh:1798`, `1809`); switch to `SPRINTBIAS_RUN_OUTCOME` with the routes in Done when, including one inline resume for `finished` without `## Completed` and the `incomplete` stamp staying in `doing/`.
- Retry gate: decide non-retry from `subtype` when present (`_SPRINTBIAS_NONRETRY_RE`, `cli/claude.sh:153`).
- `loop.sh:195` startup re-queue and `loop.sh:382-410` per-iteration sweep to `blocked/` still present; replace with the twice-in-one-run stop/list.
- No `pid` on the `run` event, no `run_end`, no `doing/` auto-resume or liveness check; `docs/tests/test-work-resume.sh` does not exist.
- Journal `routed` / `crashed` events need the outcome value; docs (`provider-reality.md`, `help/work.md`, `help/loop.md`, `CHANGELOG.md`) updates.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `work` and `loop` now route each finished task from the CLI's structured run outcome (last stream-json result event) instead of exit code plus a `## Completed` grep, so only worker-blocked and spent-budget tasks land in `blocked/`, stopped-short runs stay stamped in `doing/` and are resumed first by the next `work` (guarded by run-journal liveness), and `loop` holds a task that stops short twice.

Tests run: `bash docs/tests/test-run-interpret.sh` (38 pass), `bash docs/tests/test-proof-loop.sh` (111), `bash docs/tests/test-work-resume.sh` (42, new), `bash docs/tests/test-dep-work.sh` (88), `bash docs/tests/test-loop.sh` (68), `bash docs/tests/test-finish-rule.sh` (141), `test-grok-provider.sh` (75), `test-live-progress.sh` (14); `bash docs/tests/run-all.sh`: 51/52 scripts, the one failure (test-finish-rule.sh, old routing text) since fixed and re-run green; `./sprint.sh validate --commands` and `--docs` clean; `LIVE_SMOKE=1 bash docs/tests/smoke-live-dual-provider.sh`: 5 passed, 0 failed, 3 skipped (Grok one-shot skipped: Grok not logged in on this machine); a live Claude `work` run with `BUDGET_WORK=0.01` routed to `blocked/` stamped `budget` in one attempt with `"outcome":"budget"` in the journal.

### Decided
- Decided: one shared Python pick (`_SPRINTBIAS_RESULT_PICK_PY` in `lib.sh`) is prepended to every reader (claude, grok, fallback, claude's retry parse), because the "which object is the result" rule must not drift between them.
- Decided: a stream log with events but no result event reads `error` (the run died mid-stream); plain text still reads `finished`, because audit callers grep verdicts from text logs.
- Decided: live budget shape confirmed (`subtype: error_max_budget_usd`, `is_error: true`, `result: null`, `errors: [...]`, exit 1); matched by prefix `error_max_budget` → outcome `budget`, and the retry parse falls back to the `errors` list for text.
- Decided: a run that hits its budget after writing `## Completed` lands in `review/`, because the write-up is done and blocking it would ask a person to raise a cap for finished work.
- Decided: the inline nudge runs inside the worker job (`_work_task`), not in the router, so the parallel pool never blocks on it; both runs append to one log and the router reads the last result.
- Decided: under `work` the log also holds the provider banner, so a CLI that exits before streaming reads `error`, not `no_start`; both take the same crash route.
- Decided: liveness treats a live pid whose command is not a `work.sh` as dead, because a reused pid would otherwise hold a task forever.
- Decided: `work <id>` works only N and its chain (no general `doing/` resume); `work plan N` resumes only plan members.
- Decided: `loop` scores each pass from a journal path it hands `work` (`_SPRINTBIAS_LOOP_JOURNAL`) and passes held tasks in `_SPRINTBIAS_LOOP_HOLD`; `work.sh` unsets both at once so agent subprocesses never inherit them. Incomplete counts as failed in loop's totals.
- Decided: `loop --retry` skips budget-stamped tasks, because a retry spends the same cap.
- Decided: Grok's stream result event uses is_error/subtype when present (seen live on an error run); the buffered stopReason mapping is unchanged.

### Edges found
- Retry: a spent budget was retried (`max-budget` pattern missed `error_max_budget_usd`); fixed by subtype-first classification.
- loop: `agent_next_names` failed under `pipefail` with an empty `next/`, silently ending the loop after a resume pass; guarded.
- loop: a worker that moved its own file to `done/` must still score completed; handled in journal scoring.
- Liveness: `grep` omits filenames with a single journal; forced `-H`.

### Assumptions
- A logged-in Grok `streaming-messages-json` success ends in a result event with `subtype: success` or no `is_error`; only the error shape was observed live.

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/cli/claude.sh
- docs/sprintbias/cli/grok.sh
- docs/sprintbias/scripts/work.sh
- docs/sprintbias/scripts/loop.sh
- docs/sprintbias/help/work.md
- docs/sprintbias/help/loop.md
- DOCUMENTATION.md
- docs/guides/provider-reality.md
- CHANGELOG.md
- docs/tests/test-run-interpret.sh
- docs/tests/test-proof-loop.sh
- docs/tests/test-work-resume.sh
- docs/tests/test-dep-work.sh
- docs/tests/test-loop.sh
- docs/tests/test-finish-rule.sh

### Doc follow-ups
- `docs/sprintbias/guides/crew.md` — "Take over" requeues dead `doing/` tasks to `next/`; `work` now resumes them in place, so the orcha step can lean on that.
- LEXICON.md (#486) — add the `## Outcome` results `failed`, `incomplete`, `budget`, `blocked`.

**Proof**: 2026-10-27 · bash docs/tests/test-run-interpret.sh; bash docs/tests/test-proof-loop.sh; bash docs/tests/test-work-resume.sh; bash docs/tests/test-dep-work.sh; bash docs/tests/test-loop.sh · pass

## Audit

- **Steps run**: 2 (1 fixer + 1 verifier)
- **Final verdict**: PASS
- **Final mode**: verifier
- **Date**: 2026-10-28
- **Files audited**: 247
- **Context source**: task ## Completed section
