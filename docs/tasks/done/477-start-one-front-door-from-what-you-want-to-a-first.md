# Task 477: start: one front door from what you want to a first small win

**Feature**: none
**Created**: 2026-10-22
**Docs**: docs/ideas/super-newb-get-started.md
**Plan**: 36
**From plan**: none
**Depends on**: none
**Dependents**: 478, 480, 482
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-start.sh
**Refined**: 0
**Reworked**: 0
**Touching:** docs/sprintbias/scripts/start.sh, docs/sprintbias/ai/start.md, sprint.sh, docs/sprintbias/help/_registry, docs/sprintbias/help/start.md, docs/sprintbias/lib.sh, DOCUMENTATION.md, docs/guides/command-matrix.md, setup.sh, docs/tests/test-start.sh, CHANGELOG.md


## Problem

A person with an idea and no software background has no way in. They must pick
between `newidea` and `newfeature`, answer a quiz, and finish with homework. They
need one command, in plain words, that takes them from "here's what I want" to
a first small win. The AI drafts, asks only what matters, and runs every
SprintBias step for them.

## Done when (automated)

- [x] `./sprint.sh start` runs `docs/sprintbias/scripts/start.sh`, which launches
  one conversation through `sprintbias_run_interactive` (`--name start`). The
  prompt points at `docs/sprintbias/ai/start.md` and the project map when one
  exists, and does not copy the protocol inline (`bash docs/tests/test-start.sh`,
  stub CLI logs the prompt).
- [x] `ai/start.md` lays out the flow in order: take in what they have (task
  478), outline it (task 479), plan the smallest win (task 480), offer to build.
  It tells the AI to draft a complete first version from whatever it is given,
  then ask one question at a time, each multiple choice with a `(suggested)`
  pick, and to record each point it assumed as `Decided:`, or as `Consequence:` per
  `sprintbias_consequence_rule`, which the `start.sh` prompt carries the way
  `chat-plan.sh` does (`test-start.sh` greps the protocol for each step and the
  stub-logged prompt for the rule).
- [x] With no AI CLI installed (emit mode), `start` prints the prompt for the
  agent already in the chat and exits 0; in a terminal with no TTY it runs one
  pass that drafts everything with `Decided:` bullets and ends with a `Next:`
  line (`test-start.sh`, both modes).
- [x] The command is surfaced on every surface: a `help/_registry` row (group
  `create`, listed first), `help/start.md` (with one line on how it differs from
  `plan start`), `DOCUMENTATION.md` (the Commands list, and `start` named in
  rule 6 beside `chat` as a place that asks), and
  `docs/guides/command-matrix.md` (`./sprint.sh validate --commands`).
- [x] `setup.sh`'s "Get started" block (now two lines pointing at GETSTARTED.md)
  opens with `./sprint.sh start`, worded for a newcomer (a new assertion in
  `test-start.sh` greps `setup.sh`).
- [x] `bash docs/tests/run-all.sh` is green, `docs/tests/test-manual-lean.sh`
  (the manual's 3,900-word cap) among them.

## Signoff (human)

- [ ] Run `./sprint.sh start` in an empty folder, say one sentence about an idea,
  and see a full draft before the second question.

## Notes

- Consequence: a person can run `./sprint.sh start`, the front door from what
  they want to a first plan, was none (a choice between `newidea` and
  `newfeature`), because it is the word a newcomer types. `plan start` is
  always two words, so dispatch does not collide; `help/start.md` names the
  difference in one line.
- Decided: one protocol file, two entries. `start` runs `ai/start.md` in a new
  session, and an agent already in a chat follows the same file in place (task
  482). Do not copy the protocol into the script prompt; point at the file.
- Decided: `newidea` / `newfeature` Q&A stay as they are for developers who want
  the single step. `start` calls them as steps, never the other way round.
- The Q&A follows DOCUMENTATION rule 6 (chat asks): this is a conversational
  session, so asking is right. Keep it to the questions that change the result.
- Reuse the interactive launch in `create-idea.sh` / `chat.sh` (provider pick,
  `-g` / `-c`, the no-terminal note) rather than writing a new launcher.
- Decided: `start` launches through `sprintbias_run_interactive`, so with no AI
  CLI (emit mode) it prints the prompt for the agent already in the chat, and
  that is the in-chat path of task 482, because `docs/sprintbias/lib.sh:7373-7376`
  already routes every conversational command that way and a separate "exit 1"
  branch would strand the newcomer whose only tool is a chat app.
- Decided: in a terminal with no TTY, `start` runs one pass that drafts the
  outline and the plan with every assumption as `Decided:` and ends with the
  `Next:` command, because that matches `create-idea.sh:67-70` and the
  bias-for-finishing rule; it never just exits.
- Decided: `start` sits in registry group `create`, listed first, and
  `docs/guides/command-matrix.md` ## Placement rules gains one row ("walks a
  newcomer through several create steps in one conversation → create, listed
  first"), because start's output is new idea, feature and plan files while the
  matrix's "human in the loop → chat" row was written for commands that shape
  existing work.
- Decided: `test-start.sh` follows the suite contract (sandboxed mktemp
  project, stub CLI, `Results: N passed, M failed`) and covers both runs of
  `start` in a row (again and after) and `start --help`, because test.md
  ## Edge cases asks for again-and-after and the help flag is a surface
  `validate --docs` reads.
- Decided: `setup.sh`'s "Get started" (`setup.sh:2212-2214`) gains
  `./sprint.sh start` as its first line, because the terminal newcomer reads
  that output first; GETSTARTED's "New to this?" path stays with 482.
- Decided: the manual stays under `docs/tests/test-manual-lean.sh`'s
  3,900-word cap (3,896 today), so the `start` Commands line and the rule 6
  mention are paid for by tightening nearby manual lines in the same change,
  because #482 adds to the same manual next and a cap failure blocks
  `run-all.sh`.

## References

docs/ideas/super-newb-get-started.md
docs/sprintbias/scripts/create-idea.sh
docs/sprintbias/scripts/chat.sh
docs/sprintbias/ai/feynman-method.md
docs/sprintbias/help/_registry
setup.sh
docs/sprintbias/lib.sh (`sprintbias_run_interactive` at 7369, `sprintbias_consequence_rule` at 1805)
docs/sprintbias/scripts/chat-plan.sh:192 (how a prompt carries the consequence rule)
docs/guides/command-matrix.md ## Placement rules

## Grounding

**Sources:** `docs/sprintbias/help/_registry` (command catalog), `DOCUMENTATION.md` (product manual: Commands list, rule 6, 3,900-word cap), `docs/guides/command-matrix.md` (surfaces cross-checked), `docs/guides/running-tests.md` (test ladder and unit-script contract), `CONTRIBUTING.md` (change steps; `setup.sh` and `docs/sprintbias/` edits), `CLAUDE.md` (shipped files carry no dev rules)
**Standards:** `docs/guides/command-matrix.md` → ## Placement rules (which group `start` joins); `docs/sprintbias/guides/doc-style.md` → ## Voice, ## For Agents (`help/start.md`, `ai/start.md`, the setup.sh lines); `docs/sprintbias/ai/conversation.md` (one question at a time with a `(suggested)` answer); `docs/sprintbias/guides/test.md` → ## Edge cases (test-start.sh cases)
**Terms:**
- **project map** — `docs/project.md`, pointers to where the project's knowledge lives.
- **plan states** — `status` and `plan check` read each plan in folder words, from its members' folders: backlog, next, doing (running, or paused when no live run holds an open member), blocked (the note names the first cause), review (every member landed), done.
**Conflicts:**
- Placement rules say "puts a human in the loop → chat", and `start` is conversational but sits in `create` → decided in ## Notes: create, with one new placement row, because its output is new files.
- `start` beside `plan start` is a new command word people read → the Consequence in ## Notes holds; `help/start.md` names the difference in one line.
- The glossary has no entry for "start" or "front door" → the manual names `start` in its Commands list and rule 6; no glossary line is needed for a command name (suggestion only, not required).
- The manual sits at 3,896 of 3,900 words → paid for by tightening nearby manual lines, as decided in ## Notes.
- The `lib.sh` comment above `sprintbias_run_interactive` says "Used by chat.sh"; it already serves create-idea.sh and chat-plan.sh → widen the comment when `start.sh` joins.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `docs/sprintbias/scripts/start.sh`, `docs/sprintbias/ai/start.md`, `docs/sprintbias/help/start.md` and `docs/tests/test-start.sh` do not exist.
- `sprint.sh` dispatches no top-level `start` (only `plan start` under `plan`); `help/_registry` has no `start` row.
- `setup.sh:2212-2214` "Get started" still has two lines (GETSTARTED.md, bare `./sprint.sh`).
- What it builds on exists: `sprintbias_run_interactive` (`lib.sh:7369`, emit branch at 7373-7376), `sprintbias_consequence_rule` (`lib.sh:1805`, used by `chat-plan.sh:192`), and the no-TTY single-pass note in `create-idea.sh:67-70`.
- `DOCUMENTATION.md` is 3,896 words; `test-manual-lean.sh` passes (66/0).

### Remaining work
- `start.sh` plus `sprint.sh` dispatch, launching through `sprintbias_run_interactive --name start`, with a prompt that points at `ai/start.md` and the project map and carries `sprintbias_consequence_rule`.
- `ai/start.md`: take in (478), outline (479), smallest-win plan (480), offer to build; draft first, then one multiple-choice question at a time with `(suggested)`; every assumption as `Decided:` or `Consequence:`.
- Emit mode prints the prompt and exits 0; no-TTY exec runs one drafting pass ending in a `Next:` line.
- Registry row (create, first), `help/start.md`, manual Commands line and rule 6 mention (under the cap), command-matrix entry and placement row.
- `setup.sh` "Get started" opens with `./sprint.sh start`.
- `docs/tests/test-start.sh` covering all of the above; `validate --commands` and `run-all.sh` green; a CHANGELOG `### Added` bullet.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `./sprint.sh start` now opens one conversation, guided by `ai/start.md`, that takes a newcomer from what they want to an idea, features and one small plan, then offers to build it; it is listed first in create, in the manual, the command matrix and setup's "Get started".

Tests run: `bash docs/tests/test-start.sh` (37/0), `./sprint.sh validate --commands`, `./sprint.sh validate --docs`, `bash docs/tests/run-all.sh`.

### Decided
- Consequence: a person can run `./sprint.sh start`, the front door from what they want to a first plan, was none (a choice between `newidea` and `newfeature`), because it is the word a newcomer types. `plan start` is always two words, so dispatch does not collide; `help/start.md` names the difference in one line.
- Decided: words after `start` are the person's first message (`./sprint.sh start "a booking page for my salon"`), because it saves a newcomer one round trip and costs one line; files named on the command line stay with #478.
- Decided: the no-TTY one pass adds a ONE PASS block to the prompt that points at `ai/start.md` ## One pass, rather than copying the steps, because the protocol lives once in the file.
- Decided: `start` uses the `IDEA` model tier, because its first output is the idea file and it shares `newidea`'s weight.
- Decided: the manual pays for its new words by shortening the `plan check` and `status --edges` comments (3,897 of 3,900), because both say the same in fewer words.
- Decided: the protocol's step names carry no task ids (#478–#480), because `ai/start.md` ships and those ids are this repo's work; each later task grows its step in place.

### Assumptions
- A real Claude Code or Grok Build session follows `ai/start.md` and drafts before it asks (the Signoff check).

### Edges found
- test harness: a stub CLI given as a path (`SPRINTBIAS_CLI=/tmp/x/claude`) falls to the default profile, which drops `--append-system-prompt`; the test puts a stub named `claude` on PATH with `SPRINTBIAS_CLI=claude`, as test-crew.sh does.

### Files changed
- docs/sprintbias/scripts/start.sh
- docs/sprintbias/ai/start.md
- docs/sprintbias/help/start.md
- docs/sprintbias/help/_registry
- docs/sprintbias/lib.sh
- sprint.sh
- DOCUMENTATION.md
- docs/guides/command-matrix.md
- setup.sh
- docs/tests/test-start.sh
- CHANGELOG.md

**Proof**: 2026-11-18 · bash docs/tests/test-start.sh · pass

**Breaker**: 9 cases tried · polish

**Polished**: 2026-11-28 · 8 fixed · 3 filed
