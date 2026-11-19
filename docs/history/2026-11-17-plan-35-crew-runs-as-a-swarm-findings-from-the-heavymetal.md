# Plan 35: Crew runs as a swarm: findings from the heavymetal plan 69 run

**Finished**: 2026-11-17 · **Members**: 21

## Goal

A structured crew works one plan as a swarm: one command starts the lead and
the members it needs, they route, build, check and hand off to each other by
name, and the person watches and steers instead of opening terminals. Members
come from what the heavymetal plan 69 crew run shows, filed as it happens.

## Decided

Every member task builds to the current manual and commands; read these before
planning the work.

- Decided: words come from DOCUMENTATION.md → **Words used here** (sprint, the
  gate, landed, signed off, breaker, human test, lane, emit, orcha, wave,
  handoff), and a task that adds a term (the `Active:` line, person-only task)
  adds it to that list in the same change, because that list is the lexicon
  (#486 reorganizes it; there is no LEXICON.md). "Swarm" stays out of shipped
  text: say crew.
- Decided: shipped text (help, manual, `ai/`, crew.sh prompts) names no task
  numbers, plan numbers or maintainer docs, because shipped files must hold for
  any project.
- Decided: every command and every new output path ends with one result line,
  then `Next: ./sprint.sh …`, because that is the manual's first rule for
  agents. New end-of-run items join the existing **Needs your attention**
  checklist in work.sh instead of starting a new section.
- Decided: crew starts subagent-first. `crew <orcha> plan:N` is the start; the
  orcha runs members as subagents, messages members with a live session, and
  drains generic stretches with `SPRINTBIAS_MODE=exec ./sprint.sh work
  --parallel plan:N </dev/null`. `crew up plan:N` adds live tmux windows only
  for the members on the `Active:` line, for watching or steering. Help and
  guides present it in that order, because live sessions cost the person's
  attention and context.
- Decided: crew.sh prompts stay short (the orcha prompt was just cut by a
  quarter): a new rule is one line in the existing numbered rules, never a
  paragraph, because every session pays for every line.
- Decided: handoff is at `CREW_HANDOFF_TOKENS` (100000) or about a quarter of
  the window, with state in files (the task's `## Notes`, the plan's `## Crew`
  board and `### Orcha notes`), never agent memory.
- Decided: a queue rule goes where every runner reads it. work.sh
  `_queue_files` feeds `work`, `work plan N`, `work --parallel` and the orcha's
  pool; `loop.sh` counts and picks from next/ on its own (`count_tasks`,
  `CURRENT_TASK`) and needs the same rule, because otherwise `loop --refill`
  never refills and a stuck pass points at `gate`.
- Decided: calls are `- Decided:` lines (manual rule 6); what only a person can
  confirm goes under `### Assumptions` and into the human test, #488.

## What changed

- #455 — crew up plan:N starts the orcha and its Active members in one command: `./sprint.sh crew up plan:N` starts a plan's crew in one command: the orcha in tmux session `plan-N`, a capped wait for its board's `Active:` line, then one window per member it names, leaving running windows alone; without tmux or inside an AI session it prints the commands. (docs/tasks/done/455-crew-up-plan-n-starts-the-lead-and-its-active-memb.md)
- #456 — Fast work and crew leave person-only tasks in next/ alone: Tasks marked `**Owner**: human` that are not a plan's human test are now person-only work: work (all modes), loop and crew skip them and list them as yours, the gate marks person work and keeps it out of next/, status counts them on their own line, and `promote --accept <id>` closes one from any open folder. (docs/tasks/done/456-fast-work-and-crew-leave-person-only-tasks-in-next.md)
- #457 — Chats report changes already made as Fixed: lines: Chats now report each change they already made as a past-tense `Fixed:` line, so the person sees it needs no answer. (docs/tasks/done/457-chats-report-changes-already-made-as-fixed-lines.md)
- #458 — Crew sessions start working when they open: Crew sessions now start working the moment they open instead of describing their first step and waiting. (docs/tasks/done/458-crew-sessions-start-working-when-they-open.md)
- #459 — Crew lead routes by May touch and single-owner steps: The crew lead routes each task to the member whose May touch covers it, and single-owner steps such as migrations to their owner. (docs/tasks/done/459-crew-lead-routes-by-may-touch-and-single-owner-ste.md)
- #460 — crew setup builds lanes from the project's own agents and standards: crew setup now builds lanes from the project's own agent definitions and standards docs, and adds a UI and UX pass when there is a design system. (docs/tasks/done/460-crew-setup-builds-lanes-from-the-project-s-own-age.md)
- #461 — crew setup decides and builds instead of asking: crew setup now builds the crew without questions, records its calls and closes with the table and start commands. (docs/tasks/done/461-crew-setup-decides-and-builds-instead-of-asking.md)
- #462 — No budget cap by default; a project sets one when it wants a ceiling: Agents run with no spending cap unless the project sets one (such as BUDGET_WORK=5.00); the manual now says so, and a test proves the empty default and that `work --max` sends no cap. (docs/tasks/done/462-no-budget-cap-by-default-a-project-sets-one-when-i.md)
- #463 — agents crashes with no flags on macOS bash: `./sprint.sh agents` with no flags runs again on macOS's bash 3.2. (docs/tasks/done/463-agents-crashes-with-no-flags-on-macos-bash.md)
- #464 — Crew keeps what lasts in project files, not agent memory: Crew sessions now keep everything that must last in project files rather than their own memory notes. (docs/tasks/done/464-crew-keeps-what-lasts-in-project-files-not-agent-m.md)
- #465 — crew setup builds the project map first when a project has none: `crew setup` now builds the project map first when a project has none, using the same scan, format, rules and `**Checked:**` stamp as `profile` from one shared source in `lib.sh`, and points every member's Reads first at the map's **Invariants:** document. (docs/tasks/done/465-crew-setup-builds-the-project-map-first-when-a-pro.md)
- #466 — The crew lead runs members as subagents from their profiles: The crew lead now runs each member as a subagent of the project's own agent type, so one command runs a whole plan; separate terminals are for watching a member. (docs/tasks/done/466-the-crew-lead-runs-members-as-subagents-from-their.md)
- #467 — The crew lead stays light and hands off before its context runs out: The crew lead keeps its context small, keeps docs/tmp/plan-<id>-progress.md current, and hands off to a fresh session before its context runs out. (docs/tasks/done/467-the-crew-lead-stays-light-and-hands-off-before-its.md)
- #468 — work and crew run on Linux bash 5: work and crew run on Linux bash 5 again; an unset argument that only macOS's bash forgave stopped every work prompt. (docs/tasks/done/468-work-and-crew-run-on-linux-bash-5.md)
- #469 — Crew members prove a task with targeted tests; the full suite runs once at plan close: Crew members now prove each task with targeted tests and leave the full suite to one run at plan close, which shortens the critical path. (docs/tasks/done/469-crew-members-prove-a-task-with-targeted-tests-the.md)
- #470 — Crew runs tests on a shared Simulator, database or port one at a time: Crew members and the lead now run tests on a shared Simulator, dev database or port one at a time, so parallel work stops killing each other's test runs. (docs/tasks/done/470-crew-runs-tests-on-a-shared-simulator-database-or.md)
- #471 — A known bug is fixed now, as deep as a solid result needs, and teaches the project: Agents now fix every known bug they find, as deep as needed, and each fixed case joins the project's Known edges at sign-off so later agents test it. (docs/tasks/done/471-a-known-bug-is-fixed-now-as-deep-as-a-solid-result.md)
- #472 — Every worker follows one six-step loop: build, test, adjust, resolve, fix, submit: Every worker now follows one six-step loop in order: build what was defined, test what was built, adjust what fails, resolve known conflicts, fix all bugs, submit for review. (docs/tasks/done/472-every-worker-follows-one-six-step-loop-build-test.md)
- #473 — The crew lead hands off early, at a quarter of its context used, with a brain dump, and a new lead takes over: The crew lead now hands off once about a quarter of its context is used: it writes its notes into the plan's progress file, tells the crew a new lead is coming, and crew ends that session and starts a fresh lead in the same terminal, which takes over from that file. (docs/tasks/done/473-the-crew-lead-hands-off-at-half-its-context-with-a.md)
- #474 — Tasks a crew files during a plan carry --from-plan: Tasks a crew files while working a plan now carry --from-plan, so plan done lists them as follow-ups. (docs/tasks/done/474-tasks-a-crew-files-during-a-plan-carry-from-plan.md)
- #488 — Human test for plan 35: Crew runs as a swarm: findings from the heavymetal plan 69 run (docs/tasks/done/488-human-test-for-plan-35-crew-runs-as-a-swarm-findin.md)

## Follow-ups

- #489 — A plan's human test reads as one walkthrough a person works top to bottom (docs/tasks/done/489-a-plan-s-human-test-reads-as-one-walkthrough-a-per.md)
