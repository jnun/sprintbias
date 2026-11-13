# Task 532: Each agent loads only the guidance for its own provider

**Feature**: none
**Created**: 2026-11-11
**Docs**: docs/sprintbias/ai/provider-capabilities.md
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: 533
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-grok-provider.sh
**Refined**: 0
**Reworked**: 0

## Problem

Agents load guidance that is not true for them. A Grok Build agent reads
Claude-only steps (`ListAgents`, `SendMessage`, subagents), and a Claude agent
pays context for Grok-only notes. Crew already trims `ai/crew-setup.md` to the
active provider's section; nothing else does. In a mixed swarm each agent
needs the guidance for its own CLI, not the project's single `PROVIDER`.

## Done when (automated)

- [ ] One helper in `docs/sprintbias/lib.sh` trims any guidance file to its
      shared part plus the section for a given provider (`## Claude Code`,
      `## Grok Build`, `## Other CLIs`), and crew's own trimming in `crew.sh`
      uses it. `bash docs/tests/test-grok-provider.sh` asserts the cut for each
      provider on a fixture file.
- [ ] Every prompt SprintBias builds from `docs/sprintbias/ai/` passes through
      that helper for the CLI that will run it. A Grok-run prompt holds no
      Claude-only tool name and a Claude-run prompt holds no Grok-only note.
      `bash docs/tests/test-grok-provider.sh` asserts both with
      `SPRINTBIAS_MODE=emit`.
- [ ] Guidance with provider-specific lines in shared text moves those lines
      under provider headings, so the shared rules are written once.
      `bash docs/tests/test-grok-provider.sh` asserts no `SendMessage` or
      `ListAgents` outside a `## Claude Code` section in `ai/`.
- [ ] `./sprint.sh validate --commands`, `./sprint.sh validate --docs` and
      `bash docs/tests/run-all.sh` pass.

## Signoff (human)

- [ ] Read one emitted crew prompt for Grok and one for Claude and confirm
      each reads as written for that tool.

## Notes

- Decided: the provider comes from the CLI that will run the prompt (the
  member's own, once #533 lands), falling back to `sprintbias_ai_tier`.
- Decided: the pointer files users own (`CLAUDE.md`, `AGENTS.md`) stay the
  short pointer from `setup.sh`; switching happens in SprintBias's own
  guidance, which costs no user file edits.
- Update `docs/sprintbias/ai/provider-capabilities.md` with the rule. Internal
  change for users; add a `### Changed` bullet to `CHANGELOG.md` only if
  emitted prompts change visibly.

## References

docs/sprintbias/scripts/crew.sh
docs/sprintbias/lib.sh
docs/sprintbias/ai/crew-setup.md
docs/sprintbias/ai/provider-capabilities.md
docs/tests/test-grok-provider.sh

## Questions

**Status: READY**

- Filed in plan 27 authoring (2026-11-11) for a later cross-provider swarm plan.
