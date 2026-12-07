# Task 799: Claude one-shot fallback sends the opening message with -p

**Feature**: none
**Created**: 2026-12-07
**Plan**: 55
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-turn-limit.sh
**Refined**: 0
**Reworked**: 0
**Size**: small

## Problem

Nine commands (`chat`, `chat plan`, the `chat` folder summary, `crew`, `help` questions, `newidea`, `newfeature`, `profile` and `start`, through `chat.sh`, `chat-plan.sh`, `chat-folder.sh`, `crew.sh`, `help-ask.sh`, `create-idea.sh`, `create-feature.sh`, `profile.sh` and `start.sh`) start a live session through `sprintbias_run_interactive`, which falls back to a one-shot `sprintbias_provider_exec` when there is no TTY. In `docs/sprintbias/cli/claude.sh`, the exec command builder is one `if/elif` chain: when `--append-system-prompt` is set it adds that flag and skips the `-p` branch, so the opening message is dropped entirely. Run from CI or a pipe, these commands start `claude` out of print mode with no message, alongside `--output-format stream-json`, and fail or hang.

## Done when (automated)

- [x] With `--append-system-prompt` and an opening message, the built `claude` command carries both `--append-system-prompt` and `-p <message>` (the fake CLI logs both): `bash docs/tests/test-turn-limit.sh`
- [x] A turn-limit continuation and a resume attempt still build as today (Tests 1 and 5): `bash docs/tests/test-turn-limit.sh`

## Signoff (human)

None — the fake CLI proves the built command.

## Notes

- Decided: add `--append-system-prompt` as its own line beside the session branches, so the `-p` branch runs whenever there is a prompt and no session, because the system prompt and the message are independent flags.
- Decided: the test lives in `test-turn-limit.sh`, because its fake `claude` already logs each built command and covers the continuation and resume shapes this change must keep; `test-cli-hooks.sh` reads hook-dropping flags only.
- Decided: the fake `claude` in `test-turn-limit.sh` also logs `--append-system-prompt`, so the new case asserts both flags on one call.
- Decided: log the fix as one `### Fixed` bullet under `## Unreleased` in `CHANGELOG.md`, because commands run from CI or a pipe now start.
- Decided: `cli/grok.sh` needs no change, because its exec builder adds `--rules` and `-p` on separate lines (`cli/grok.sh` exec builder).

## References

docs/sprintbias/cli/claude.sh
docs/sprintbias/lib.sh
docs/sprintbias/scripts/chat.sh
docs/sprintbias/scripts/help-ask.sh
docs/guides/claude-provider-tier.md

## Grounding

**Touching:** docs/sprintbias/cli/claude.sh, docs/tests/test-turn-limit.sh, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, docs/tests/lib-work-stub.sh
**Sources:** `docs/guides/provider-reality.md` (Claude/Grok behavior), `docs/guides/running-tests.md` (test ladder and unit-script contract), `CONTRIBUTING.md` (change steps, CHANGELOG bullet)
**Standards:** `docs/sprintbias/guides/build.md` → ## Every change, the fix and its test land together; `docs/guides/running-tests.md` → unit-script contract, the case extends the existing `test-turn-limit.sh`.
**Terms:**
- None.
**Conflicts:**
- None found.

## Questions

**Status: READY**

### Already complete
- None — no matching implementation found.
- Checked `sprintbias_provider_exec` in `docs/sprintbias/cli/claude.sh`: the command builder is one `if/elif` chain; the `--append-system-prompt` branch comes before the `-p` branch, so a fresh pass with a system prompt drops the opening message. The bug is real.
- `sprintbias_run_interactive` in `docs/sprintbias/lib.sh` falls back to `_sprintbias_session exec sprintbias_provider_exec "$@"` with no TTY, so it hits this path.
- The resume and continuation branches (Tests 1 and 5 in `test-turn-limit.sh`) already pass `-p`; they stay as they are.
- The fake `claude` in `test-turn-limit.sh` logs `-p` and `--resume` but not `--append-system-prompt`.

### Remaining work
- In `sprintbias_provider_exec` (`cli/claude.sh`), add `--append-system-prompt` on a fresh pass as its own step, and send `-p <prompt>` whenever there is a prompt and no session.
- Extend the fake CLI in `test-turn-limit.sh` to log `--append-system-prompt`, and add a case: system prompt plus opening message builds one call carrying both.
- Run `bash docs/tests/test-turn-limit.sh` and `bash docs/tests/test-commands.sh`.
- Add the `### Fixed` bullet to `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The Claude exec builder now sends `-p <message>` on a fresh pass even when it carries `--append-system-prompt`, so the nine live-session commands start from CI or a pipe.

Tests run: `bash docs/tests/test-turn-limit.sh` (42 passed), `bash docs/tests/test-commands.sh`, `bash docs/tests/test-grok-provider.sh`, `bash docs/tests/test-cli-hooks.sh`, `bash docs/tests/test-chat.sh` (all pass).

### Decided
- Decided: `--append-system-prompt` is added after the session branches only when there is no session, because a resume or continuation never carried it before and the resumed session already holds it.
- Decided: the fake CLI logs `| sys=<system prompt|->` at the end of each call line, so earlier assertions on `resume=… <prompt>` keep matching.
- Decided: Test 12 guards one fresh call carrying both flags, and a turn-limit continuation with a system prompt still resuming S1.

### Edges found
- Overlap: task 803 (same batch) also edited `cli/claude.sh` (the `--model opus` fill); the two edits sit in separate blocks of `sprintbias_provider_exec`.

### Files changed
- docs/sprintbias/cli/claude.sh
- docs/tests/test-turn-limit.sh
- CHANGELOG.md

**Proof**: 2026-12-07 · bash docs/tests/test-turn-limit.sh · pass

**Breaker**: 22 cases tried · polish

**Polished**: 2026-12-07 · 11 fixed · 0 filed
