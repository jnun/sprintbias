# Plan 34: Consequences first: the calls that change the product lead every report

**Created**: 2026-10-12
**Status:** STARTED
**Crew**: none

## Goal

G1. A call that changes what people read, what is stored or published, or what
a person can do is written as a `- Consequence:` line where the call is made,
and every end report lists those lines first. (#452)

## Why

A product owner should see the few calls that change the product before the
many technical ones, and change one with one command. Requirement owner: jnun.

## Member tasks

<!-- One "- #ID — short title" line per task; [x] means the task is in done/.
     IDs are references — resolve each against docs/tasks/*/ for location. -->

- #452 — A product-facing call is a Consequence line, listed first in every end report
- #539 — Human test for plan 34

## Decided

- Decided: a person's call ends `Owner: <name>` and an agent's stays a plain
  `- Decided:` line, because step 1 ties each requirement to a named person
  and the plain form is pinned across the prompts and tests.
- Decided: each member's manual change is one sentence, offset by trims,
  because the manual is at its 3,900-word cap.

## Signoff (human)

<!-- Optional. What only a person can check across the whole plan: real
     hardware, the full flow end to end. plan start gathers these and every
     member's Signoff (human) into one human test, run once the plan lands.
     Agents never wait on it. Leave empty when tests prove everything. -->

- [ ] Run `./sprint.sh plan think` on an open plan: its final message lists
  any Consequence first.

<!--
AI: Full plan guidance is in DOCUMENTATION.md → Plans. A plan is a relational
index, not a container: Status is DRAFT | READY | STARTED, and members stay in
their own lifecycle folders. Keep it plain text — no emoji, color, or ASCII art.
See docs/sprintbias/guides/doc-style.md
-->

Touched by plan 41: #452 — routed to the docs member in plan 41's first wave, because #454 and #545 wait on it; it stays a plan 34 member.
Touched by plan 41: #553 — checker fix on #452 (refine.md and task-creation.md get the Consequence rule), built by plan 41's docs member after #454.
