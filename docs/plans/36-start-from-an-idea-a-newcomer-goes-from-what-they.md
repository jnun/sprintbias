# Plan 36: Start from an idea: a newcomer goes from what they want to a first small win

**Created**: 2026-10-22
**Status:** DRAFT
**Crew**: none

## Goal

<!-- What this group of tasks achieves together, and why now. 2–5 sentences —
     the theme that makes these tasks one plan. Aim for well-defined,
     non-conflicting work, ordered so dependencies run first. -->

Someone who has never run a software project (an executive with an idea, a
project manager used to point and click) says what they want, hands over what
they have (Word and Google docs, PDF, notes, sample code), and gets back an
owner-level outline of the whole concept and one small plan that builds a first
thing they can see. One protocol, `ai/start.md`, runs from `./sprint.sh start`
in a terminal or from any AI chat already open in the project. Every step that
can fail (no terminal, no `python3`, an unreadable file) degrades to one plain
line and keeps going. Concept: `docs/ideas/super-newb-get-started.md`.

## Notes

- Order: 477 first (creates `ai/start.md`, the command and its surfaces); 481
  before 479, because the outline is written from 481's owner-language
  template; 478 before 479, because the outline reads what intake wrote; 480
  after 479; 482 last, after the protocol is whole.
- Parallelism (recorded only): 481 ∥ 478, disjoint files. 477, 479, 480 and 482
  all write `ai/start.md`, and 477, 481 and 482 all touch `DOCUMENTATION.md`, so
  those run in sequence.

## Why

<!-- Optional short rationale — why group this work now. Leave empty if the
     Goal already says it. -->

The pipeline after definition (plan start, work, land) already runs on its
own; the only missing piece for a non-technical owner is the way in. Today
that way in means choosing between `newidea` and `newfeature`, translating
coach and engineer jargon, and leaving with homework. One front door that
drafts first and ends at a visible win opens SprintBias to the people with the
most ideas and the least time.

## Decided

- Decided: `start` launches through `sprintbias_run_interactive`, so with no AI
  CLI (emit mode) it prints the prompt for the agent already in the chat, and
  that IS the in-chat path of task 482, because `docs/sprintbias/lib.sh:4062`
  already routes every conversational command that way and a separate "exit 1"
  branch would break the newcomer whose only tool is a chat app.
- Decided: in a terminal with no TTY, `start` runs one pass that drafts the
  outline and the plan with every assumption as `Decided:` and ends with the
  `Next:` command, because that matches `create-idea.sh:65` and the
  bias-for-finishing rule; it never just exits.
- Decided: the terminal "Build it now? [Y/n]" prompt lives in `start.sh` after
  the AI session ends, found by diffing `docs/plans/` before and after, because
  a shell prompt is deterministic and stub-testable and it avoids nesting
  `work` sessions inside the conversation. In a chat, the agent asks the same
  question and runs `plan start` and `work plan` itself on yes; neither is a
  person-owned action under DOCUMENTATION rule 5.
- Decided: each start session's sources go in one folder,
  `docs/ideas/sources/<YYYY-MM-DD-HHMM>/`, and the idea file names it on a
  `**Sources:**` line, because the idea's name is not known at intake time and
  a dated folder never collides.
- Decided: the first plan is capped at three tasks, because a hard number is
  checkable and three is enough for one visible page or form.
- Decided: `start` joins `chat`, `chat plan` and the sprint walk in
  DOCUMENTATION rule 6 as a place that asks, because it is a conversation with
  the person; it lands in 477.
- Decided: the old human-test task 483 was folded into Signoff (human) and
  deleted, because plan start builds the plan's one human test from these
  lines; a separate task would duplicate it.

## Member tasks

<!-- One "- #ID — short title" line per task; [x] means the task is in done/.
     IDs are references — resolve each against docs/tasks/*/ for location. -->

- #477 — start: one front door from what you want to a first small win
- #481 — Idea and feature outlines speak owner language
- #478 — start brings in Word, Google Docs, PDF, notes and code as project files
- #479 — start turns scattered notes into one owner-level outline
- #480 — start ends with features and one smallest-win plan, ready to build
- #482 — A person in any AI chat who says I have an idea gets the start flow

## Signoff (human)

<!-- Optional. What only a person can check across the whole plan: real
     hardware, the full flow end to end. plan start gathers these and every
     member's Signoff (human) into one human test, run once the plan lands.
     Agents never wait on it. Leave empty when tests prove everything. -->

One walkthrough as a newcomer, in a fresh install in an empty folder:

- [ ] Bring in one Word doc, one Google Docs export and a notes file with
  `./sprint.sh start notes.txt brief.docx gdoc-export.docx`.
- [ ] The first draft outline shows up before the second question.
- [ ] Every question can be answered with one letter.
- [ ] The outline reads like your idea, and conflicts between the docs are named.
- [ ] The first plan is small, and the summary makes sense without knowing
  SprintBias.
- [ ] Say yes to "Build it now?" and get something you can open or click.
- [ ] Repeat from the Claude desktop app with no command typed (task 482).

## Plan Think

Full analysis: `docs/tmp/plan-think-36.md`. Top findings:

1. Task 477 asked `start` to exit 1 with no AI CLI, but `sprintbias_run_interactive`
   already hands the prompt to the agent in the chat in that case. That emit
   path is exactly 482's in-chat flow, so 477 now uses it and 482 builds on it.
2. "Build it now?" moved out of the AI and into `start.sh` after the session,
   which makes the last step deterministic and stub-testable and keeps `work`
   from nesting inside a conversation.
3. Task 481 missed three shipped surfaces that still say Phase, Bet and
   Requirements: the `create-feature.sh` prompt, the `create-idea.sh` Next line,
   and the `learning/newidea.py` demo. They are now in its Done when.

<!--
AI: Full plan guidance is in DOCUMENTATION.md → Plans. A plan is a relational
index, not a container: Status is DRAFT | READY | STARTED, and members stay in
their own lifecycle folders. Keep it plain text — no emoji, color, or ASCII art.
See docs/sprintbias/guides/doc-style.md
-->
