# Task 533: A crew mixes Claude Code and Grok Build members that coordinate through files

**Feature**: none
**Created**: 2026-11-11
**Docs**: docs/sprintbias/guides/crew.md
**Plan**: none
**From plan**: none
**Depends on**: 531, 532
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-crew.sh
**Refined**: 0
**Reworked**: 0

## Problem

A person running large swarms wants Claude Code and Grok Build agents in one
crew, each doing what it is best at. Today a crew runs on the one CLI in
`docs/sprintbias/config`. Claude members can message each other, Grok members
cannot, and a Claude orcha cannot start a Grok member as a subagent. Crew
already has a file channel (the plan's `## Crew` board and task files) for
Grok; a mixed crew should use it as the one channel every member can read.

## Done when (automated)

- [ ] A member file can name its CLI (`**CLI**: grok` or `claude`; absent
      means the project's `CLI`). `./sprint.sh crew <member>` starts that
      member on its own CLI with its own model tier. `bash docs/tests/test-crew.sh`
      asserts the emitted command for a Claude member and a Grok member in one
      crew.
- [ ] In a mixed crew, every landing, handoff and question across providers
      goes through the plan's `## Crew` board and task files; messages are
      used only between members that can both send them.
      `bash docs/tests/test-crew.sh` asserts the emitted rules for a Grok
      member, a Claude member and the orcha.
- [ ] The orcha starts an other-provider member in its own tmux window (or
      prints the command when tmux is missing) rather than as a subagent.
      `bash docs/tests/test-crew-up.sh` asserts it with a fixture mixed crew.
- [ ] Plan check reads each member live on its own provider (#531).
      `bash docs/tests/test-crew.sh` and `bash docs/tests/run-all.sh` pass.

## Signoff (human)

- [ ] Run a small plan with one Claude and one Grok member and confirm both
      land work and the orcha sees each landing on the `## Crew` board.

## Notes

- Decided: files are the shared channel because every CLI can read and write
  them and a restarted member recovers its state from disk.
- Decided: one board line per landing or handoff, in the format crew already
  uses for Grok, so nothing new to learn.
- Each member's prompt is trimmed for its own CLI by #532.
- Update `docs/sprintbias/guides/crew.md` (Messages between members),
  `docs/crew/.TEMPLATE-crew.md`, `help/crew.md`, `DOCUMENTATION.md` if it
  lists member fields, `docs/guides/command-matrix.md` and
  `docs/guides/provider-reality.md`. Add an `### Added` bullet to
  `CHANGELOG.md`.

## References

docs/sprintbias/scripts/crew.sh
docs/sprintbias/guides/crew.md
docs/sprintbias/ai/crew-setup.md
docs/crew/.TEMPLATE-crew.md
docs/tests/test-crew.sh
docs/tests/test-crew-up.sh

## Questions

**Status: READY**

- Filed in plan 27 authoring (2026-11-11) for a later cross-provider swarm plan.
