# Task 730: The fallback CLI profile drops the chat system prompt

**Feature**: none
**Created**: 2026-11-29
**Docs**: none
**Plan**: 60
**From plan**: 48
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-default-profile.sh
**Refined**: 0
**Reworked**: 0
**Size**: small

## Problem

When `SPRINTBIAS_CLI` names a CLI with no profile, `docs/sprintbias/cli/default.sh` drops `--append-system-prompt` without a word. Every interactive session (`chat <id>`, `chat plan`, `newidea`, `newfeature`, `start`) then hands that CLI only its one-line opening turn ("Read the task file at …"), so the agent runs with none of the modes, rules or files to write. Found while building #712.

## Done when (automated)

- [x] With an unprofiled CLI, `docs/sprintbias/cli/default.sh` sends the system prompt ahead of the `-p` turn: one `-p` value holding the system prompt, a blank line, then the turn; `bash docs/tests/test-default-profile.sh` (new) proves it with a stub CLI that logs each argument on its own line
- [x] The new test covers the cases: no `--append-system-prompt` (the `-p` value is unchanged), an empty system prompt (unchanged), a system prompt with no `-p` (the system prompt becomes the `-p` value), a multi-line system prompt with quotes and `$` (passed verbatim), and the flag never reaches the CLI as a literal argument; all in `bash docs/tests/test-default-profile.sh`
- [x] Stub CLIs in the suite that read only the opening turn still pass: `bash docs/tests/test-chat.sh`
- [x] `docs/guides/provider-reality.md` KK-08 says the default profile folds the system prompt into the turn, and `CHANGELOG.md` carries one `### Fixed` bullet under `## Unreleased`; `bash docs/tests/test-commands.sh` still passes

## Signoff (human)

## Notes

- Decided: filed rather than fixed in #712, because many suite stubs read the argument list the fallback profile passes today, and the change needs its own test pass.
- Decided: fold the system prompt into the `-p` turn (system prompt, blank line, turn), because a generic CLI has no portable system-prompt flag, the turn is the one channel every CLI reads, and `sprintbias_emit_prompt` in `docs/sprintbias/lib.sh` already prints the same order; the dropped-capability warning path is not needed.
- Decided: the dropped-capability warning stays as it is for model, tools, budget, turn caps and JSON output; the system prompt leaves that list because it now arrives.
- Decided: the opening turn stays its own paragraph at the end, so stubs that find "Read the task file at" at the start of a line (`docs/tests/test-chat.sh` edit-stub) still match.

## References

- `docs/sprintbias/cli/default.sh` (the `--append-system-prompt` case)
- `docs/sprintbias/scripts/chat.sh` (`sprintbias_run_interactive --append-system-prompt`)

## Grounding

**Touching:** docs/sprintbias/cli/default.sh, docs/tests/test-default-profile.sh, docs/guides/provider-reality.md, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, docs/tests/test-chat.sh
**Sources:** `docs/guides/provider-reality.md` (provider behavior; KK-08 describes the default profile), `docs/guides/running-tests.md` (unit-script contract for the new test), `CONTRIBUTING.md` (change steps, CHANGELOG bullet)
**Standards:** None — no design calls.
**Terms:**
- None.
**Conflicts:**
- `docs/guides/provider-reality.md` KK-08 says the default profile passes `-p` and extra args only → the work updates KK-08 to say the system prompt rides in the turn (descriptive source, updated in the same task).
- The task's first draft offered a warning as an alternative → the work folds the prompt in; no warning path (Decided in Notes).

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `docs/sprintbias/cli/default.sh` `sprintbias_provider_exec` consumes `--append-system-prompt` with `--permissions|--name` and discards the value; nothing warns.
- `sprintbias_emit_prompt` (`docs/sprintbias/lib.sh`) and `docs/sprintbias/cli/grok.sh` (`--rules`) both carry the system prompt; only the default profile loses it.
- Callers that pass it: `chat.sh`, `chat-plan.sh`, `chat-folder.sh`, `create-idea.sh`, `create-feature.sh`, `start.sh`, `profile.sh`, `help-ask.sh`, `crew.sh`.
- `docs/tests/test-default-profile.sh` does not exist yet.

### Remaining work
- In `default.sh`, capture `--append-system-prompt` and build the `-p` value as system prompt, blank line, turn (system prompt alone when there is no turn); update the header comment.
- Add `docs/tests/test-default-profile.sh` with a logging stub CLI covering the cases in Done when.
- Run `bash docs/tests/test-chat.sh` and fix any stub that breaks.
- Update KK-08 in `docs/guides/provider-reality.md` and add the `### Fixed` CHANGELOG bullet.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: The fallback CLI profile now folds `--append-system-prompt` into the `-p` turn (system prompt, blank line, turn), so a CLI with no profile gets the session's full instructions.

Tests run: `bash docs/tests/test-default-profile.sh` (16 passed), `bash docs/tests/test-chat.sh` (320 passed), `bash docs/tests/test-commands.sh` (pass), `bash docs/tests/test-turn-limit.sh`, `bash docs/tests/test-run-interpret.sh`, `bash docs/tests/test-changelog.sh` (all pass, under /bin/bash).

New test guards: `test-default-profile.sh` guards that the default profile delivers the system prompt ahead of the turn as one `-p` value, leaves the turn untouched when there is none or it is empty, makes it the turn when there is no `-p`, passes quotes, `$` and newlines verbatim, keeps extra args, and never leaks `--append-system-prompt` to the CLI.

### Decided
- Decided: the system prompt is captured whether it comes before or after `-p`, because callers pass flags in either order; the test covers both.
- Decided: an empty `--append-system-prompt` value leaves the turn exactly as given (no leading blank line), because an empty prompt carries nothing.

### Edges found
- flag order: `--append-system-prompt` after `-p` — handled, folded in the same order.
- quoting: multi-line system prompt with quotes, backticks and `$HOME` — passed verbatim as one argument.

### Files changed
- docs/sprintbias/cli/default.sh
- docs/tests/test-default-profile.sh
- docs/guides/provider-reality.md
- CHANGELOG.md

**Proof**: 2026-12-10 · bash docs/tests/test-default-profile.sh · pass
