# Task 477: start: one front door from what you want to a first small win

**Feature**: none
**Created**: 2026-10-22
**Docs**: docs/ideas/super-newb-get-started.md
**Plan**: 36
**From plan**: none
**Depends on**: none
**Dependents**: 478, 482
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-start.sh
**Refined**: 0
**Reworked**: 0


## Problem

A person with an idea and no software background has no way in. They must pick
between `newidea` and `newfeature`, answer a quiz, and finish with homework. They
need one command, in plain words, that takes them from "here's what I want" to
a first small win. The AI drafts, asks only what matters, and runs every
SprintBias step for them.

## Done when (automated)

- [ ] `./sprint.sh start` runs `docs/sprintbias/scripts/start.sh`, which launches
  one conversation through `sprintbias_run_interactive` (`--name start`). The
  prompt points at `docs/sprintbias/ai/start.md` and the project map when one
  exists, and does not copy the protocol inline (`bash docs/tests/test-start.sh`,
  stub CLI logs the prompt).
- [ ] `ai/start.md` lays out the flow in order: take in what they have (task
  478), outline it (task 479), plan the smallest win (task 480), offer to build.
  It tells the AI to draft a complete first version from whatever it is given,
  then ask one question at a time, each multiple choice with a `(suggested)`
  pick, and to record each point it assumed as `Decided:` (`test-start.sh`
  greps the protocol for each step).
- [ ] With no AI CLI installed (emit mode), `start` prints the prompt for the
  agent already in the chat and exits 0; in a terminal with no TTY it runs one
  pass that drafts everything with `Decided:` bullets and ends with a `Next:`
  line (`test-start.sh`, both modes).
- [ ] The command is surfaced on every surface: a `help/_registry` row (group
  `create`, listed first), `help/start.md` (with one line on how it differs from
  `plan start`), `DOCUMENTATION.md` (the Commands list, and `start` named in
  rule 6 beside `chat` as a place that asks), and
  `docs/guides/command-matrix.md` (`./sprint.sh validate --commands`).
- [ ] `setup.sh`'s "Get started" lists `./sprint.sh start` first, worded for a
  newcomer (a new assertion in `test-start.sh` greps `setup.sh`).
- [ ] `bash docs/tests/run-all.sh` is green.

## Signoff (human)

- [ ] Run `./sprint.sh start` in an empty folder, say one sentence about an idea,
  and see a full draft before the second question.

## Notes

- Decided: the command is `start`, because it is the word a newcomer types.
  `plan start` is always two words, so dispatch does not collide. Name the
  difference in `help/start.md` in one line.
- Decided: one protocol file, two entries. `start` runs `ai/start.md` in a new
  session, and an agent already in a chat follows the same file in place (task
  482). Do not copy the protocol into the script prompt; point at the file.
- Decided: `newidea` / `newfeature` Q&A stay as they are for developers who want
  the single step. `start` calls them as steps, never the other way round.
- The Q&A follows DOCUMENTATION rule 6 (chat asks): this is a conversational
  session, so asking is right. Keep it to the questions that change the result.
- Reuse the interactive launch in `create-idea.sh` / `chat.sh` (provider pick,
  `-g` / `-c`, the no-terminal note) rather than writing a new launcher.

## References

docs/ideas/super-newb-get-started.md
docs/sprintbias/scripts/create-idea.sh
docs/sprintbias/scripts/chat.sh
docs/sprintbias/ai/feynman-method.md
docs/sprintbias/help/_registry
setup.sh

## Plan Think

- Verdict: KEEP. Nothing exists yet: no `start` row in
  `docs/sprintbias/help/_registry`, no `ai/start.md`, no `scripts/start.sh`, and
  `setup.sh:2041-2045` lists `profile`, `newtask`, `newidea` and `newfeature`
  under "Get started".
- Platform Architect: the original "no AI CLI, exit 1" branch contradicted
  `sprintbias_run_interactive` (`docs/sprintbias/lib.sh:4062`), which hands emit
  mode to the surrounding agent and degrades a missing TTY to one pass, the
  same contract `create-idea.sh:55-58` documents. A second launcher contract
  would drift.
- Experience Officer: the newcomer most likely has only a chat app. Exiting 1
  there would lock out the exact person this plan is for.
- Tension and resolution: a crisp failure message versus a path that always
  moves forward. Resolved by reusing the shared runner, so emit is the in-chat
  path (482 builds on it) and no-TTY still finishes a draft.
- Lens: best practice (reuse the shared runner) and antifragility (every mode
  ends with progress). Also added `start` to DOCUMENTATION rule 6, since it is a
  conversation that asks.

