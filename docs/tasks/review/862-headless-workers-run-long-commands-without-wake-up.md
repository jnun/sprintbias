# Task 862: Headless workers run long commands without wake-ups or sleeps

**Feature**: none
**Created**: 2026-12-10
**Plan**: 64
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-grok-provider.sh, bash docs/tests/test-policy.sh, bash docs/tests/test-cli-hooks.sh
**Refined**: 0
**Reworked**: 0

## Problem

A headless polish worker started a 15-minute test run, then called ScheduleWakeup (meaningless in `claude -p`), then `sleep 240` (blocked by the CLI), before falling back to a poll loop, spending turns from its 50-turn cap on waiting. The Claude profile passes the tool list as `--allowedTools`, which only pre-approves tools; with `--dangerously-skip-permissions` every tool stays callable, and no prompt says how to wait on a long command.

## Done when (automated)

- [x] A headless run on the Claude profile (`sprintbias_provider_exec` in `cli/claude.sh`) adds `--disallowedTools` naming ScheduleWakeup, CronCreate, CronDelete, CronList, Monitor and RemoteTrigger, with or without a caller's `--tools` and with `--skip-permissions`; the caller's list still maps to `--allowedTools`. `bash docs/tests/test-grok-provider.sh` asserts both on the stub-captured Claude command line, beside its "claude maps tools → allowedTools" check.
- [x] The Grok profile's command line is unchanged (no `--disallowedTools`, same `--tools` mapping), and the interactive Claude session (`sprintbias_provider_interactive`) is unchanged: `bash docs/tests/test-grok-provider.sh`.
- [x] The project's hooks still hold: `bash docs/tests/test-cli-hooks.sh` passes.
- [x] test.md ## Test loop carries one bullet on waiting: run a long command in the foreground with a long enough timeout, or start it in the background and check its output in a short loop, all inside the session. `bash docs/tests/test-policy.sh` checks the bullet with `has` and keeps test.md at most 60 lines; the proof rule (181 words) and work prompt caps stay green.
- [x] provider-reality.md gains one KK row: Claude `--allowedTools` pre-approves and never restricts, `--tools` restricts to the built-in set named, `--disallowedTools` removes tools even under `--dangerously-skip-permissions`; which one the profile uses and why. `bash docs/tests/test-docs.sh`.

## Signoff (human)

## Notes

- Field report #17 (plan 10 polish, lane 1).
- #847's TEST_TIMEOUT bounds the command itself; this task bounds the waiting around it.
- Decided: a fixed `--disallowedTools` denylist in the Claude exec builder, not a `--tools` restriction, because callers' lists (`Read,Edit,Write,Bash,Grep,Glob[,Agent]`) leave out tools sessions use (TodoWrite, Task, MCP tools), so a hard allowlist risks breaking working sessions; the denylist removes exactly the session-scheduling tools and nothing else.
- Decided: headless exec only, because those tools only fail in `claude -p`; a person's interactive session keeps them.
- Decided: the waiting rule lives once in test.md ## Test loop, provider-neutral, and reaches work and the breaker through the `sprintbias_policy test` line both prompts already carry, because the proof rule sits at 180 of its 181-word cap and CONTRIBUTING.md puts prompt judgment in the phase guide.
- Decided: a denylist name a CLI version does not have is harmless (deny rules match by name), so the list carries the full set without a version check.

## References

## References

docs/sprintbias/cli/claude.sh (--tools → --allowedTools)
docs/sprintbias/lib.sh (work and polish prompts)
docs/guides/provider-reality.md
docs/sprintbias/guides/test.md (## Test loop)
docs/tests/test-grok-provider.sh (Claude argv stub check)

## Grounding

**Touching:** docs/sprintbias/cli/claude.sh, docs/sprintbias/guides/test.md, docs/tests/test-grok-provider.sh, docs/tests/test-policy.sh, docs/guides/provider-reality.md, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, docs/tests/test-cli-hooks.sh, docs/tests/test-docs.sh
**Sources:** `docs/guides/provider-reality.md` (Claude/Grok behavior and proven unknowns), `docs/guides/running-tests.md` (test ladder), `CONTRIBUTING.md` (prompt fragments carry the contract; judgment lives in the phase guide)
**Standards:** `CONTRIBUTING.md` → ## Making a change (step 3: provider behavior → provider-reality.md; prompt judgment → phase guide); `docs/sprintbias/guides/test.md` → ## Test loop
**Terms:**
- None.
**Conflicts:**
- The brief asked for a line in the work and polish prompts; the proof rule is at 180 of its 181-word cap and CONTRIBUTING.md keeps judgment in the phase guide → the line goes in test.md ## Test loop, which both prompts already point at.
- The brief named `test-cli-hooks.sh` to check the built command line; it is a static hooks scan with no argv capture → the argv assertions go in `test-grok-provider.sh`'s Claude stub check, and `test-cli-hooks.sh` stays a regression guard.

## Questions

**Status: READY**

### Already complete
- `cli/claude.sh` `sprintbias_provider_exec` maps `--tools` to `--allowedTools` (pre-approve only) and adds `--dangerously-skip-permissions` for `--skip-permissions`; no `--disallowedTools` anywhere in the framework.
- `test-grok-provider.sh` already captures the Claude argv through a stub CLI and asserts `--allowedTools`; it is the place for the new assertions.
- test.md ## Test loop (44 lines total, cap 60) says nothing about waiting on a long command; no prompt fragment does either.
- provider-reality.md KK-11 and KK-18c note `--allowedTools` maps but not the restrict/deny difference.

### Remaining work
- Add the fixed `--disallowedTools` list to the Claude exec builder; leave the interactive builder and the Grok profile alone.
- Assert it (and the unchanged Grok/interactive lines) in `test-grok-provider.sh`.
- One waiting bullet in test.md ## Test loop, checked by `test-policy.sh`.
- One provider-reality.md KK row; one CHANGELOG `### Fixed` bullet.

### Questions for the developer
None — task is fully defined.

## Test log

- `bash docs/tests/test-policy.sh`: 3 failures outside this task — "chat <id> prompt at most 1,100 words besides the method (1116)", "help/work.md at most 1100 words (1117)", "help/*.md + _registry at most 11000 words (11134)". They come from uncommitted edits by other work in `help/work.md` and `lib.sh`; chat.sh and the help pages do not read test.md. Every check this task added or named (waiting bullet, test.md ≤ 60 lines, proof-rule and work-prompt caps) passes.

## Completed

**Summary**: The Claude headless exec profile now always removes the session-scheduling tools with `--disallowedTools`, test.md says how to wait on a long command, and provider-reality.md records the allow/restrict/deny difference as KK-37.

Tests run: `bash docs/tests/test-grok-provider.sh` (97/0), `bash docs/tests/test-cli-hooks.sh` (71/0), `bash docs/tests/test-docs.sh` (no drift), `bash docs/tests/test-commands.sh` (all surfaced), `bash docs/tests/test-policy.sh` (283/3, the 3 outside this task, see ## Test log).

New tests guard: the Claude exec line carries the denylist with a caller's `--tools` (mapped to `--allowedTools` with the exact list) and without one under `--skip-permissions`; the Grok line and the interactive Claude line carry no `--disallowedTools`; test.md keeps the waiting bullet.

### Decided
- Decided: the denylist is one comma-separated `--disallowedTools` argument appended right after `--allowedTools`, because it is a fixed value and sits beside the flag it complements.
- Decided: the new provider-reality row takes the free id KK-37 in the Providers table, because KK-36 is the last Claude/Grok behavior row.
- Decided: the waiting bullet sits before "Re-run until green" in ## Test loop, because waiting on the run comes before judging it.

### Edges found
- Neighbors: a caller without `--tools` still gets the denylist and no empty `--allowedTools`.

### Files changed
- docs/sprintbias/cli/claude.sh
- docs/sprintbias/guides/test.md
- docs/tests/test-grok-provider.sh
- docs/tests/test-policy.sh
- docs/guides/provider-reality.md
- CHANGELOG.md

**Proof**: 2026-12-11 · bash docs/tests/test-grok-provider.sh && bash docs/tests/test-cli-hooks.sh · pass

**Breaker**: 22 cases tried · polish

**Polished**: 2026-12-11 · 3 fixed · 0 filed
