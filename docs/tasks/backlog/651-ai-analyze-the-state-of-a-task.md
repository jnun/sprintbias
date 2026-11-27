# Task 651: ai analyze the state of a task

**Feature**: none
**Created**: 2026-11-23
**Docs**: none
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: none
**Refined**: 1
**Reworked**: 0

## Problem

A task written weeks ago can go stale before anyone works it: the code moved,
the problem was already solved, the project's goals shifted, or the brief asks
for more than the problem needs. Today nothing checks this short of a full
`chat` session, so stale, misaligned, or overbuilt tasks reach `work` and
produce code bloat. A person or agent needs a quick AI read of one task:
is it still relevant, does it serve the project's goals, is it workable, and
is its scope as small as the problem allows.

## Done when (automated)

A task is **aligned** when its problem is still open in the code, it serves the
project's current goals, it can be worked as written, and its scope is no
bigger than the problem needs. Each surface plays one role: the gate flags,
`plan think` fixes, `chat` walks the person through it.

- [ ] **gate flags.** The shared gate review (run by `gate`, `plan start` and
      `work` on every path into next/) checks alignment; a task that is not
      aligned never gets READY. It moves to blocked/, its closing
      `## Questions` section opens `**Status: BLOCKED**` and carries a note
      that it is no longer aligned and why (what drifted, which goal it
      misses, or what scope is beyond the problem), and the run prints, per
      task:
      `Task <id> is no longer aligned: <one-line reason>. Run ./sprint.sh chat <id> to align it with the project's current state.`
      Proven by a stub-CLI test under docs/tests/ (e.g.
      `bash docs/tests/test-gate-alignment.sh`).
- [ ] **gate flags in folder reports too.** `gate backlog`, `gate doing` and
      `gate blocked` give a task that is not aligned the verdict OUTDATED,
      whose reason line names which way (code moved, off the project's goals,
      or scope beyond the problem), and print the same `chat <id>` line under
      it. help/gate.md defines OUTDATED as "no longer aligned". Same test.
- [ ] **plan think fixes.** A member task that has drifted (paths, commands or
      assumptions the code no longer has; scope beyond what the goal needs)
      is rewritten to match the current code in that pass, with no question
      to the person. Proven by `bash docs/tests/test-plan-think-report.sh`
      (extended) checking the prompt carries the rule.
- [ ] **chat walks it through.** `chat <id>`'s opening audit leads with a
      misalignment when it finds one and walks the person through aligning the
      task with the current code and the project's direction. When the task is
      outdated with nothing left worth doing, deleting it is one of the offered
      options. Proven by a prompt check in `bash docs/tests/test-chat-multi.sh`
      (or a sibling test).
- [ ] `./sprint.sh validate --commands` and `./sprint.sh validate --docs` pass;
      help/gate.md, help/plan.md and help/chat.md describe the new behavior.

## Signoff (human)

- [ ] Run `./sprint.sh gate backlog` on this repo: each task it calls not
      aligned really is stale, off-goal or overbuilt, and the reason line says
      why in plain words.
- [ ] Run `./sprint.sh chat <id>` on one flagged task: the session opens on the
      misalignment and gets the task aligned or deleted in a few turns.

## Notes

- Decided: 651 checks one task (relevant, on-goal, workable, lean); 652 owns
  the whole-codebase cleanliness audit, because each stays one job and catching
  bloat in the brief is cheaper than removing it from the code.
- Decided: extend the existing surfaces; add no command and no `gate <id>`,
  because the gate already runs on every path into next/ and `gate <folder>`
  sweeps the rest.
- Consequence: in gate's folder report OUTDATED means "no longer aligned" (code
  moved, off the project's goals, or overbuilt), was "references files/patterns
  that no longer exist", because one word covers every drift and the reason
  line names which.
- Goals the check reads, closest first: the Goal of the task's plan (when it
  has one), its **Feature** file (when set), `docs/project.md`, and the newest
  `docs/history/` records for where the project is heading. A task with no plan
  and no feature is judged on the map and history alone. The same sources serve
  gate, plan think and chat so their judgments agree.
- Build on what exists: gate's folder report already has COMPLETE / OUTDATED /
  UNDEFINED / KEEP; plan think already grades members KEEP / TRIM / DONE
  ALREADY / NOT REAL / OFF GOAL; chat's opening audit already asks "aligned,
  drifted, or already done". Keep each rule in one place (the shared gate
  prompt in gate-lib.sh serves gate, plan start and work).

## References

docs/sprintbias/scripts/gate.sh
docs/sprintbias/scripts/gate-lib.sh
docs/sprintbias/scripts/plan-think.sh
docs/sprintbias/scripts/chat.sh
docs/sprintbias/help/gate.md
docs/sprintbias/help/plan.md
docs/sprintbias/help/chat.md
docs/tasks/backlog/652-ai-analyze-the-cleanliness-of-the-code.md

## Refine (round 1)

**Sharpened:** Filled the stub. 651 is the per-task alignment check (relevant,
on-goal, workable, lean). The gate flags a misaligned task and sends it to
blocked/ with a `chat <id>` line, plan think fixes drift itself, and chat walks
the person through it with deletion as an option. OUTDATED widens to "no longer
aligned". Whole-codebase cleanliness stays in 652.
