# Task 808: Spawned workers get one consistent no-nesting instruction

**Feature**: none
**Created**: 2026-12-07
**Plan**: none
**From plan**: 55
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-polish-routing.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

A spawned worker can receive two instructions that disagree. A chain subagent (`_CONTINUE_INSTR` in chat.sh, `sprintbias_next_dep_resolution` in lib.sh) is told to do its work itself, then runs `./sprint.sh chat <id>`, whose emitted prompt ends with FINISH step 4: "Launch a NEW subagent … Launch each reported id the same way". In fast mode, `sprintbias_fast_rules` ("Start a subagent to build a missing piece") goes into every work-emit worker beside the no-spawn line. Under Grok (nesting depth one), a worker that follows the spawn line fails. The guard in test-polish-routing.sh checks whole files, so a second spawn site in a file that already carries one no-nesting call passes unseen, and it misses `sprintbias_subagent_parallel_dispatch` and spawns written as plain prose (chat-plan.sh fast block, chat-bugs.sh).

## Done when (automated)

- [ ] A prompt emitted inside a spawned worker carries no instruction to launch a subagent: the chain's FINISH step and the fast rules read "report the id back" / "build it yourself" there: `bash docs/tests/test-polish-routing.sh`
- [ ] The guard checks each spawn site (every call to `sprintbias_subagent_own_fresh`, `sprintbias_subagent_spawn_phrase`, `sprintbias_subagent_parallel_dispatch`, and prose spawn phrases) for the no-nesting rule in the same prompt: `bash docs/tests/test-polish-routing.sh`

## Signoff (human)

## Notes

- Decided: a worker knows it is a worker from one marker the spawning prompt sets (an env var or a line the emitted prompt reads), because the same `chat` prompt serves the top-level session, which should still launch the chain.

## References

docs/sprintbias/scripts/chat.sh
docs/sprintbias/lib.sh
docs/sprintbias/scripts/work-emit.sh
docs/guides/provider-reality.md

## Grounding

**Touching:** docs/sprintbias/scripts/chat.sh, docs/sprintbias/lib.sh, docs/sprintbias/scripts/chat-plan.sh, docs/sprintbias/scripts/chat-bugs.sh, docs/tests/test-polish-routing.sh

<!-- sb:hint  The readiness check adds ## Grounding here. Keep one line in it
     current with the files you expect to change, for example
     **Touching:** src/auth/login.ts, src/auth/session.ts -->

<!-- sb:hint  After work only: copy these headings to column 0 (indented so an
     unworked task reads unfinished), then run ./sprint.sh proof <id> "<test>".

       ## Completed

       **Summary**: <one plain sentence: what changed>

       ### Files changed
       <one repo-relative product path per line>

       ### Decided
       - Decided: X, because Y

       ### Assumptions
       ### Doc follow-ups
-->
