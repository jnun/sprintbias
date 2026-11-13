# Task 531: Grok Build sessions show up in agents and plan check

**Feature**: none
**Created**: 2026-11-11
**Docs**: docs/guides/provider-reality.md
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: 533
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-agents.sh
**Refined**: 0
**Reworked**: 0

## Problem

A person running a swarm with Grok Build members cannot see them.
`./sprint.sh agents` reads Claude Code session records only, and plan check's
live reading (`sprintbias_crew_live` in `docs/sprintbias/lib.sh`) finds
Claude sessions only. A Grok member that is working reads `stalled` after
`SPRINTBIAS_STALL_MIN`, and its plan reads blocked (KU-19a, KU-19b).

## Done when (automated)

- [ ] `./sprint.sh agents` lists live Grok Build sessions next to Claude Code
      ones, each with its name, folder, provider and, when Grok records it,
      context used. `bash docs/tests/test-agents.sh` asserts it against a
      fixture `~/.grok` folder (`active_sessions.json` plus
      `sessions/<url-encoded-cwd>/<id>/summary.json` and `signals.json`).
- [ ] A Grok session whose pid is gone is left out, the same as a dead Claude
      session. `bash docs/tests/test-agents.sh` asserts it.
- [ ] Plan check reads a `doing/` claim held by a live Grok crew member as
      live, not `stalled`. `bash docs/tests/test-agents.sh` asserts it with a
      fixture member whose Grok session name matches.
- [ ] With no `~/.grok` folder, output is the same as today.
      `bash docs/tests/test-agents.sh` and `bash docs/tests/run-all.sh` pass.

## Signoff (human)

- [ ] With a live Grok Build session and a live Claude Code session open in
      one project, `./sprint.sh agents` shows both.

## Notes

- Facts from the 2026-11-11 Grok check (plan 27 authoring), from Grok's own
  docs and a live session folder: live index `~/.grok/active_sessions.json`
  (`session_id`, `pid`, `cwd`); per session
  `~/.grok/sessions/<url-encoded-cwd>/<id>/summary.json` (`generated_title`,
  `cwd`) and `signals.json` (`contextTokensUsed`, `contextWindowTokens`;
  whether it updates live is unproven). Honor `$GROK_HOME`.
- The Grok profile drops `--name`, so matching a session to a crew member
  needs another key. Decided: match by the member name in the first prompt or
  title when Grok gives one, else by cwd plus the member's `doing/` claim;
  record which works in `docs/guides/provider-reality.md` and close or narrow
  KU-19a and KU-19b.
- Update `help/agents.md` if its output or flags change. Add a `### Changed`
  bullet to `CHANGELOG.md`.

## References

docs/sprintbias/scripts/agents.py
docs/sprintbias/scripts/agents.sh
docs/sprintbias/lib.sh
docs/guides/provider-reality.md
docs/tests/test-agents.sh

## Questions

**Status: READY**

- Filed in plan 27 authoring (2026-11-11) for a later cross-provider swarm plan.
