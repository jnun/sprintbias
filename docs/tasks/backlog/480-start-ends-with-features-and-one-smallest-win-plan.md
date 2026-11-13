# Task 480: start ends with features and one smallest-win plan, ready to build

**Feature**: none
**Created**: 2026-10-22
**Docs**: docs/ideas/super-newb-get-started.md
**Plan**: 36
**From plan**: none
**Depends on**: 479
**Dependents**: 482
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-start.sh
**Refined**: 0
**Reworked**: 0


## Problem

An outline is not a deliverable. The newcomer needs the session to finish with
the concept split into features, plus one small plan whose tasks are ready to
build and produce something they can see or use, fast. They also need a plain
summary of what they will get and an offer to build it now.

## Done when (automated)

- [ ] `ai/start.md`'s plan step creates one feature per big piece of the outline
  with `./sprint.sh newfeature "<name>"`, fills it from the outline in the
  owner-language template (task 481), and links it back to the idea file
  (`bash docs/tests/test-start.sh` greps the protocol).
- [ ] It names the smallest win: the least work that gives the person something
  to see or use. It files those tasks with `./sprint.sh newtask "<desc>"
  <feature>`, writes each READY with a tested Done when, and groups them with
  `./sprint.sh newplan "<name>" <ids>`. Everything else becomes backlog tasks
  under the features, outside the plan (`test-start.sh`).
- [ ] The protocol caps the first plan at three tasks and tells the AI to cut
  until the win fits, recording what it cut as `Decided:` in the plan
  (`test-start.sh`).
- [ ] In a project with no code and no `docs/project.md`, the protocol
  has the AI pick a simple stack for the win and record it as `Decided: X,
  because Y` in plain words in the plan's `## Decided`. It never asks the person
  to choose a framework (`test-start.sh`).
- [ ] The session ends with a short plain summary: what you'll get, in what
  order, and what you'll be asked to check (the plan's Signoff).
- [ ] In a terminal, after the AI session exits, `start.sh` finds the plan the
  session created (new file in `docs/plans/` versus before) and asks
  `Build it now? [Y/n]`. Yes runs `./sprint.sh plan start <id>` then
  `./sprint.sh work plan <id>`; no, or no new plan, prints the one `Next:`
  command (`test-start.sh`, stub CLI writes a plan, the test answers y and n).
- [ ] In a chat (emit mode), `ai/start.md` has the agent ask the same question
  and, on yes, run `plan start <id>` and `work plan <id>` itself
  (`test-start.sh` greps the protocol).

## Signoff (human)

- [ ] After a session, the first plan is small enough that you'd expect to see
  something the same day, and the summary makes sense without knowing
  SprintBias.

## Notes

- Decided: "smallest win" means visible to the owner (a page, a working form, a
  script that does the one thing), not an internal step such as "set up the
  database".
- Starting work from a chat session follows the existing rule: `chat plan` in
  fast mode may run `plan start` and `work`. Match that contract and keep commit,
  push and `done/` with the person.
- The plan's Signoff (human) collects what only the owner can judge, per the
  human-test-per-plan rule.
- Decided: the person's yes to "Build it now?" is the opt-in to build, in steady
  and fast mode alike, which narrows the fast-mode-only note above for `start`,
  because a newcomer does not know fast mode exists and the ask is explicit in
  the conversation. Commit, push and `done/` stay with the person.

## References

docs/sprintbias/scripts/chat-plan.sh
docs/sprintbias/ai/feature-creation.md
docs/features/.TEMPLATE-feature.md
docs/plans/.TEMPLATE-plan.md

## Plan Think

- Verdict: KEEP. Nothing today ends a definition session at a buildable plan:
  `create-idea.sh:131-139` ends with a gates checklist, and `chat-plan.sh:184`
  stops at "run plan start". The pieces the protocol calls all exist:
  `newfeature`, `newtask "<desc>" <feature>` (`create-task.sh:44-96` links the
  feature), and `newplan "<name>" <ids>`.
- Platform Architect: having the AI run `work` from inside the conversation
  nests agent sessions, and `chat-plan.sh:192-201` keeps that for fast mode
  only. A shell prompt after the session ends is deterministic, testable with a
  stub, and never nests. "A small number of tasks" was not checkable, so the
  cap is now three.
- Experience Officer: "Build it now?" has to mean build. The shell prompt keeps
  that promise in steady mode too, and the chat path asks the same question.
- Tension and resolution: autonomy inside the AI versus a predictable last
  step. Resolved by moving the build hand-off to `start.sh`; the AI's job ends
  at a READY plan.
- Lens: antifragility (no nested sessions, a fallback `Next:` line when no plan
  appears) and strict policy (a fixed cap).

