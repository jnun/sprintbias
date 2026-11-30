# Plan 36: Start from an idea: a newcomer goes from what they want to a first small win

**Created**: 2026-10-22
**Status:** STARTED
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

## Why

<!-- Optional short rationale — why group this work now. Leave empty if the
     Goal already says it. -->

The pipeline after definition (plan start, work, land) already runs on its
own; the only missing piece for a non-technical owner is the way in. Today
that way in means choosing between `newidea` and `newfeature`, translating
coach and engineer jargon, and leaving with homework. One front door that
drafts first and ends at a visible win opens SprintBias to the people with the
most ideas and the least time.

## Member tasks

<!-- One "- #ID — short title" line per task; [x] means the task is in done/.
     IDs are references — resolve each against docs/tasks/*/ for location. -->

- #477 — start: one front door from what you want to a first small win
- #620 — import-doc.py turns Word, ODT, HTML, RTF and text files into project .md files, keeping the originals
- #697 — Person step: import a real Word doc (with a multi-paragraph table cell an
- #626 — Fix #620: `.docx` content survives once
- #625 — Fix #620: Done when: `.html` keeps headings and paragraphs; an unreadable file c
- #624 — Fix #620: Done when: `.html` keeps lists
- #481 — Idea and feature outlines speak owner language
- #698 — Person step: read a fresh idea template and feature template as a non-eng
- #478 — start brings in Word, Google Docs, PDF, notes and code as project files
- #479 — start turns scattered notes into one owner-level outline
- #661 — Fix #479: Decided ("resuming with `--into` keeps the folder even when nothing ca
- #480 — start ends with features and one smallest-win plan, ready to build
- #482 — A person in any AI chat who says I have an idea gets the start flow
- #622 — Human test for plan 36
- #696 — Fix: the suite's one failure, test-chat.sh Test 13 "gone: no temp

## Signoff (human)

<!-- Optional. What only a person can check across the whole plan: real
     hardware, the full flow end to end. plan start gathers these and every
     member's Signoff (human) into one human test, run once the plan lands.
     Agents never wait on it. Leave empty when tests prove everything. -->

One walkthrough as a newcomer, in a fresh install in an empty folder:

- [ ] Bring in one Word doc, one Google Docs export and a notes file with
  `./sprint.sh start notes.txt brief.docx gdoc-export.docx`.
- [ ] Every question can be answered with one letter.
- [ ] Say yes to "Build it now?" and get something you can open or click.

## Decided

- Decided: the plan's Signoff holds only the end-to-end steps no member
  checks, because plan start gathers every member's Signoff (human) into the
  same human test, so a repeated line would be checked twice.
- Decided: fixed the `chat <folder>` sweep's cleanup so every signal trap runs
  it in full before exiting (`sweep_cleanup` in chat-folder.sh), because a
  closed window sends end of input and HUP together, and a HUP that lands as
  the EXIT trap starts ran `exit 129` inside it and skipped removing the
  `sprintbias-sweep.*` folder (test-chat.sh Test 13 "gone" under suite load).
- Decided: fixed the sweep cleanup to remove its temp folder before the
  prefetch process walk and again after it, and Tests 13–13c to wait for the
  temp folder as well as the processes, because under full-suite load the walk
  ran for seconds with the folder still present and the test checked mid-walk.


<!--
AI: Full plan guidance is in DOCUMENTATION.md → Plans. A plan is a relational
index, not a container: Status is DRAFT | READY | STARTED, and members stay in
their own lifecycle folders. Keep it plain text — no emoji, color, or ASCII art.
See docs/sprintbias/guides/doc-style.md
-->

## Polish

Polished 2026-11-28, one fixing run per area.

- lane 1: 2 fixed · 1 filed
- docs: 3 fixed · 1 filed
- docs: 3 fixed · 1 filed
- suite: red
