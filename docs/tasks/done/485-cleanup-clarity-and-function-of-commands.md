# Task 485: cleanup clarity and function of commands

**Feature**: none
**Created**: 2026-10-25
**Docs**: DOCUMENTATION.md, docs/sprintbias/guides/crew.md, docs/guides/command-matrix.md
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: none
**Refined**: 0
**Reworked**: 0

## Problem

Two cold-read tests (a fresh agent learning SprintBias from the docs alone) show
the rules for solo work are now clear, but crew rules, command arguments and
command feedback still mislead. The crew lead's role contradicts the manual, a
bare number means a task in one place and a plan in another, subagents never
learn their context is filling, and command output (starting with `status`)
reads like an instruction to move files by hand. Agents and people should read
any command's output and know exactly what it means and what to do next.

## Done when (automated)

- [x] `./sprint.sh work 5` always works task 5; with no task 5 it exits 1 and
      prints `No task 5. Did you mean: ./sprint.sh work plan 5?` when plan 5
      exists. `work plan 5` / `work plan:5` work plan 5 only. The same rule holds
      for every command that takes a plan target (promote, polish, crew):
      a bare number is a task, `plan N` / `plan:N` is a plan. Proven by tests in
      `docs/tests/` and `./sprint.sh validate --commands`.
- [x] The orchestrator (lead) decides and records `- Decided:` like every agent,
      in every mode, and asks the person only goal questions. No doc, template or
      prompt tells it to raise decisions to the human (`grep -rn "Raises
      decisions\|Escalate" docs/sprintbias docs/crew DOCUMENTATION.md` is empty).
- [x] "lead" is renamed to **orchestrator**, short **orcha**, across crew docs,
      prompts, templates and output; `chat plan`'s fast-mode role uses a different
      word. Old `--lead` / `**Lead**: yes` keep working as aliases. Tests assert both.
- [x] A crew subagent gets the same context signal a terminal session gets, and
      hands off cleanly: lands what is done, writes what the next worker needs in
      the task file, and returns; the orcha starts a fresh subagent on the same
      task. A member out of context mid-task does the same. Tests prove the
      signal reaches a subagent hook event and the rules say what to do.
- [x] Lanes have one rule (see Notes, Decided): `guides/crew.md`, the manual,
      the crew template and the orcha prompt agree.
- [x] `work --parallel` is measurably faster or lighter (see Notes) with tests.
- [x] `promote` states one hold rule on one page and the code matches it.
- [x] `./sprint.sh status` output tells a person or an agent what each line
      means and the exact next command; nothing in it reads as "move a file by
      hand". Every other command's closing lines follow the same pattern
      (a plain result line, then `Next: ./sprint.sh …`), starting with status,
      then work, loop, promote, plan check, crew.
- [x] `docs/guides/running-tests.md` and `CONTRIBUTING.md` agree, use one setup
      command, and make `./ship.sh` a human step.
- [x] A backlog task exists for the LEXICON.md work (7.5 below).
- [x] `bash docs/tests/run-all.sh` green; `./sprint.sh validate --commands` and
      `--docs` clean; CHANGELOG `## Unreleased` has one plain bullet per
      user-facing change.

## Signoff (human)

- [ ] Read `./sprint.sh status`, `work`, `promote` output cold: each says what
      happened and what to run next.
- [ ] A third cold-read agent finds no contradiction about the orcha, lanes,
      work N, or ship.sh.

## Notes

### The work, by item (from the person, 2026-10-25)

1. The lead (orcha) decides and records like every other agent and asks the
   person only goal questions, in every mode. Today `guides/crew.md:115`
   ("Escalate — Raises decisions for the human one at a time") and
   `docs/crew/orcha.md` contradict the manual's rule 6 (decide and record).
2. `docs/guides/running-tests.md` tells agents to run `./ship.sh` (agent
   checklist ~:262-263, also ~:211, :280-281). Make it a human step:
   `ship.sh` belongs to the human (root CLAUDE.md).
3. `work 5` means task 5, period. `work plan 5` means plan 5. Today
   `help/work.md:6` says a bare number is a task id, but
   `command-matrix.md:140` and `help/work.md:161-162` say a bare N with no task N
   reads as plan N ("one plan-target reader: work, promote, polish, crew" —
   `sprintbias_plan_args` in lib.sh ~:2770). Remove the fallback everywhere.
4. Optimize `work --parallel`. Known costs: the poll loop sleeps 3 s; "waits"
   lines grow with the square of waiting tasks; inside an AI session `work`
   emits to subagents instead of running, so an orcha draining a wave must use
   `SPRINTBIAS_MODE=exec ./sprint.sh work --parallel plan:N </dev/null` and the
   guide omits that; a post-landing job holds its job slot. Measure first
   (`time` a stub run in docs/tests/test-work-parallel.sh's sandbox), fix what
   pays, record each call.
5. Give subagents a token signal. Today `agents.py --hook-note` skips subagent
   hook events (they carry `agent_id` / `agent_type`), and the watcher reads
   only the main session's transcript. Claude Code writes subagent transcripts
   separately (check `~/.claude/projects/<slug>/<sessionId>/subagents/` or the
   hook input's transcript path on the installed CLI; prove it with one cheap
   live `claude -p --model haiku` run and record it in
   docs/guides/provider-reality.md KK-46). A subagent past its own mark gets the
   note through the same hook; its rule: land or write state into the task file,
   return; the orcha restarts it fresh. Faster because no worker runs into
   compaction.
6. Lanes, pick a route and make it reliable. Decided below.
7. 7.1 Fix promote: `help/promote.md:41` says a dependent closes when "its
   prerequisites are already closed"; :74 says "any prerequisite not yet in
   review/ or done/ → hold"; :43-44 counts "in review, unproven". Read
   promote.sh, pick the rule that matches "landed releases dependents" (review/
   + proof), make code and page say it once.
   7.2 `status` serves a person or an agent. `sprint.sh:373` prints
   `Close with eyes → done/, or ./sprint.sh promote when **Tests** is set.`,
   which reads as a manual move. Each status line: what it means + the exact
   next command.
   7.3 Explain command feedback, starting with status: every command ends with
   a plain result and `Next: ./sprint.sh …`. Also `plan check` prints
   `Plan state: LANDED [**Status:** DRAFT]` with no explanation of the stored
   Status field vs the computed state; explain it in the output and manual.
   7.4 "lead" becomes orchestrator, orcha for short (the project lead). The
   repo's own crew already names its lead `orcha`. `chat plan` in fast mode
   "acts as the plan's lead" (DOCUMENTATION.md ~:233) — rename that so there is
   one meaning.
   7.5 Create a task: organize the product's language, streamline it, and define
   it in a LEXICON.md (none exists yet).
   7.6 Streamline and fix CONTRIBUTING.md and docs/guides/running-tests.md:
   correct and uniform. Known drift: two setup commands
   (`./setup.sh /tmp/test-sprint` in CONTRIBUTING vs `SPRINT_TARGET=… ./setup.sh`
   in running-tests.md ~:283); maintainers never reach
   docs/sprintbias/guides/doc-style.md; running-tests.md uses pipe tables and
   `---` dividers against doc-style (doc-style.md:7 now says which files it binds
   — follow it).

### Decided

- Decided: lanes — a task no member's May touch covers goes to the member
  whose lane is closest; the orcha widens that member's May touch and records a
  `- Decided:` line on the board. A new member is added only for a new kind of
  work or a new power (a codebase, production, the database), because a lane is
  a kind of work, agents route best to a few stable roles, and every extra
  member costs a session.
- Decided: a bare number is a task in every command; plans are always
  `plan N` or `plan:N`, because one meaning per word is the product's naming rule.
- Decided: `--lead` and `**Lead**: yes` stay as aliases of the orcha flag and
  field, because existing crew files must keep working.

### Other cold-read findings to fix in the same pass

- Undefined or late-defined terms: lane (manual uses it, only crew.md:25
  defines it), the sprint walk, frontier ordering (work.md:103), pass member,
  the map's **Invariants:** line (crew.md:53), `Blocks` (legacy alias in
  running-tests.md), "STEP 3 of 3" (work.md:1), `--drift`.
- "A blocked member hands the blocker to its owner" (crew.md:106, :253) uses
  "blocked" loosely next to the strict blocked/ meaning; say "stuck" or
  "waiting".
- loop: DOCUMENTATION.md ~:268 and help/loop.md:1 say "plan start refill, then
  drain"; refill only happens with `--refill`.
- docs/crew/orcha.md and the crew template list docs/sprintbias/project.md
  under Reads first; say "if it exists".
- The manual says only the gate puts tasks in next/, then adds `chat plan` as a
  second route (~:221-223); state both routes in one sentence.

### What earlier work in this session already settled (do not redo)

- Parallel `work`: background post-landing, Touching-only overlap check, parser
  (CRLF, braces, bullets, prose), `PARALLEL_SHARED_FILES`, breaker timeout
  (`BREAK_TIMEOUT`, 0 = no limit), dependents wait for worker + breaker.
- loop: crash requeue once, parallel batches, `--hours` caps batches at 2× jobs,
  cooldown 0, tasks that leave next/ count as run.
- crew: token-count handoff (`CREW_HANDOFF_TOKENS`, 0 = off; per-pid flags;
  atomic note; O_EXCL `.sent`), watchers die with crew.sh, orcha state lives in
  the plan's `## Crew` section with `**Handoff:** ready`.
- Docs: questions never block; agents may run `promote <id>`; `--accept`,
  `promote plan:N` approval, commit, push, release stay human; `### Decided`
  vs `### Assumptions`; full suite at plan close; manual "Words used here" list.
- Task #484 (backlog) covers letting **Tests** name a project's own command.
- Unproven: whether `claude --settings` hooks merge with a user's own hooks
  (provider-reality KK-46).

## Completed

**Summary**: A bare number now always means a task, the crew lead became the orcha that decides like every agent, subagents get a context handoff signal, lanes and the promote hold rule each have one rule, and every main command ends with a result line plus `Next: ./sprint.sh …`; parallel `work` got about 4× faster (stub, 1 s tasks: 6 independent at --jobs 2 19.3 s → 4.5 s; chain of 4 25.9 s → 6.1 s; 10 on one shared file at --jobs 4 33.0 s / 45 wait lines → 12.5 s / 9 lines).

### Files changed
sprint.sh
DOCUMENTATION.md
GETSTARTED.md
CONTRIBUTING.md
CLAUDE.md
docs/sprintbias/lib.sh
docs/sprintbias/config
docs/sprintbias/scripts/work.sh
docs/sprintbias/scripts/loop.sh
docs/sprintbias/scripts/promote.sh
docs/sprintbias/scripts/polish.sh
docs/sprintbias/scripts/plan-check.sh
docs/sprintbias/scripts/crew.sh
docs/sprintbias/scripts/agents.py
docs/sprintbias/scripts/chat-plan.sh
docs/sprintbias/help/work.md
docs/sprintbias/help/promote.md
docs/sprintbias/help/polish.md
docs/sprintbias/help/loop.md
docs/sprintbias/help/status.md
docs/sprintbias/help/plan.md
docs/sprintbias/help/crew.md
docs/sprintbias/help/chat.md
docs/sprintbias/help/_registry
docs/sprintbias/guides/crew.md
docs/sprintbias/guides/doc-style.md
docs/sprintbias/ai/crew-setup.md
docs/sprintbias/learning/promote.py
docs/sprintbias/learning/teamwork.py
docs/sprintbias/learning/crew.py
docs/sprintbias/learning/team-landing.py
docs/sprintbias/learning/team-signoff.py
docs/sprintbias/learning/README.md
docs/crew/.TEMPLATE-crew.md
docs/guides/command-matrix.md
docs/guides/running-tests.md
docs/guides/provider-reality.md
docs/tests/test-work-parallel.sh
docs/tests/test-edge-cases.sh
docs/tests/test-next-action.sh
docs/tests/test-loop.sh
docs/tests/test-promote-hold.sh
docs/tests/test-status-feedback.sh
docs/tests/test-finish-rule.sh
docs/tests/test-crew.sh
docs/tests/test-agents.sh
docs/tests/test-fast.sh
docs/tests/test-learning-demos.sh

### Decided
- Decided: a bare number is a task in every command; a plan is `plan N` / `plan:N`; a bare N with no task but a plan exits 1 with one "Did you mean" line, because one meaning per word is the naming rule.
- Decided: a post-landing job keeps its --jobs slot, because --jobs caps concurrent AI runs.
- Decided: each pool job signals a wake pipe on exit and the pool waits on it (3 s max) instead of a fixed 3 s sleep, because bash 3.2 has no `wait -n`.
- Decided: a task waiting on a shared file says so once per file, so output grows linearly.
- Decided: the closing pair is a result line, then `Next: ./sprint.sh <cmd>` (optional `   # why`), so the line stays one copyable command.
- Decided: setup checks use `./setup.sh /tmp/test-sprint` (path argument), shortest and prompt-free.
- Decided: running-tests.md drops its test catalog; each script's header says what it covers.
- Decided: subagents use the same CREW_HANDOFF_TOKENS mark, read from their own transcript (projects/<slug>/<sessionId>/subagents/agent-<id>.jsonl); the self-estimate stays the fallback.
- Decided: a member out of context mid-task writes state under ## Notes and keeps its Crew claim in doing/.
- Decided: `--orcha` / `**Orcha**: yes`, with `--lead`, `**Lead**: yes` and `sb:lead` as aliases.
- Decided: lanes — closest lane, widen May touch; a new member only for a new kind of work or power.

### Doc follow-ups
- Task #486 (backlog): organize the product's language in a LEXICON.md.
- `docs/guides/provider-reality.md` KK-46 still lists hook merge with the user's own `~/.claude/settings.json` as unproven.

**Proof**: 2026-10-25 · bash docs/tests/run-all.sh; ./sprint.sh validate --commands; ./sprint.sh validate --docs; bash docs/tests/test-status-feedback.sh; bash docs/tests/test-promote-hold.sh; bash docs/tests/test-work-parallel.sh; bash docs/tests/test-crew.sh; bash docs/tests/test-agents.sh · pass

## References

DOCUMENTATION.md
CONTRIBUTING.md
sprint.sh
docs/sprintbias/lib.sh
docs/sprintbias/scripts/work.sh
docs/sprintbias/scripts/promote.sh
docs/sprintbias/scripts/crew.sh
docs/sprintbias/scripts/agents.py
docs/sprintbias/scripts/plan-check.sh
docs/sprintbias/help/work.md
docs/sprintbias/help/promote.md
docs/sprintbias/help/status.md
docs/sprintbias/help/crew.md
docs/sprintbias/guides/crew.md
docs/crew/.TEMPLATE-crew.md
docs/crew/orcha.md
docs/guides/command-matrix.md
docs/guides/running-tests.md
docs/guides/provider-reality.md
