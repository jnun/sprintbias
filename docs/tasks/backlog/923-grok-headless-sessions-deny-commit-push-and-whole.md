# Task 923: Grok headless sessions deny commit, push and whole-codebase test commands with --deny

**Feature**: none
**Created**: 2026-12-13
**Plan**: none
**From plan**: 67
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-grok-provider.sh
**Refined**: 0
**Reworked**: 0

## Problem

On Claude Code, every headless pass denies `git commit` and `git push`, and every worker session denies the whole-codebase test commands (#904). On Grok Build the profile drops the neutral `--deny-commands` flag and passes no deny rule, so a Grok worker can still commit, push and run the full suite; only the landing's Test runs count (#891) reports it afterward. Grok 1.0.98's `--deny <RULE>` was proven to block `Bash(<cmd>:*)` and `Bash(git -C * commit *)` patterns under `--always-approve` (provider-reality.md KK-37), so Grok can get the same guard.

## Done when (automated)

- [ ] `cli/grok.sh` `sprintbias_provider_exec` adds one `--deny "Bash(<cmd>:*)"` per `--deny-commands` line, and on every `-p` run the git commit and push rules the Claude profile carries (`git commit:*`, `git push:*`, the `git -C *` and `git -c *` forms). Interactive Grok sessions carry none. `bash docs/tests/test-grok-provider.sh` asserts them on a stub-captured Grok work, gate and polish line, and their absence on an interactive line.
- [ ] provider-reality.md KK-37 moves Grok from "the landing count is the guard" to the deny rules it now passes. `bash docs/tests/test-docs.sh`

## Signoff (human)

## Notes

- Decided: same patterns as the Claude profile, because one guard on both providers keeps a run the same on either.
- The proof run: `grok -p --always-approve --no-memory --deny "Bash(bash docs/tests/run-all.sh:*)" --deny "Bash(git commit:*)" --deny "Bash(git -C * commit *)"` denied all three and ran a single test script (#904).

## References

src/docs/sprintbias/cli/grok.sh (sprintbias_provider_exec)
src/docs/sprintbias/cli/claude.sh (the --disallowedTools list)
docs/guides/provider-reality.md (KK-37)
docs/tests/test-grok-provider.sh (Test 19)
