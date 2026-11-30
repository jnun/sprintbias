# Plan 48: Audit: smaller, positive, one source per rule

**Created**: 2026-11-29
**Status:** STARTED
**Crew**: none

## Goal

Make SprintBias smaller, positive and clear: each rule stated once, in plain words, as the path to take. A six-auditor review on 2026-11-29 found ~50k words and ~6k lines of shipped weight: 29 stale or orphan demos, three judges that repeat the main path, help pages and prompts that restate the same rule three to five times, ~75 prohibitions with a positive form, and two prompt contradictions. Contradictions and user-facing bugs go first (#704, #705); the retirements follow (#706-#709, #717, #718), then the maintainer checks move out (#710) and blocked/ retires (#715); the renames come next (#716 states, #721 promote → ship, #722 orcha → lead), so the help, prompt, manual and engine rewrites (#711-#714, #719, #720) write the final words once, on the smaller surface.

## Why

Every shipped file costs context on every agent run in every project that installs SprintBias. Cutting it makes each run cheaper and each instruction harder to misread.

## Member tasks

<!-- One "- #ID — short title" line per task; [x] means the task is in done/.
     IDs are references — resolve each against docs/tasks/*/ for location. -->

- #704 — One rule per call in the work and idea prompts: missing access, sources of truth, draft first
- #705 — Fix the helper crash and the wrong text users see (plan why, suite at sign-off, crew up, model roles)
- #706 — Keep one demo: example.py shows start; delete the other 29 demos and the --demo plumbing
- #707 — Retire the shell command; keep the AI status line
- #708 — Retire the duplicate judges: the gate command, polish --code and promote --audit
- #709 — Fewer commands: drop status --edges, the chat menu and the chat-sprint overlap
- #710 — Move the maintainer-only checks out of the shipped files (validate --commands/--docs, prettydoc.py, plan-why)
- #711 — Help pages and registry: one line per command, work/plan/promote/chat near 1,100 words each
- #712 — Shorter prompts: chat <id>, the gate brief, task-creation.md and one home per rule
- #713 — Manual, config and templates: one glossary, one line per config key, shorter task hints
- #714 — Engine: lib.sh comments down to contracts, lower line caps, one queue runner
- #715 — Retire blocked/: fix within policy, file new problems to backlog, hold the plan for a decision
- #716 — One vocabulary: the five states and the owner's actions read the same everywhere
- #717 — Retire the agents command: its handoff hooks move to handoff.py and bare crew lists who is running
- #718 — One config command for provider, models and fast mode; model and fast retire
- #719 — Engine helpers: parse --model once; one Tests reader, dependency order and exec fallback
- #720 — Positive prompts: rewrite the prohibitions with a positive form in ai/, guides/ and script prompts
- #721 — Rename promote to ship: same jobs, promote prints the new form for one release
- #722 — Crew and release words: orcha becomes lead, gate and spine leave user-facing text, ship.sh becomes release.sh
- #727 — test-manual-lean: trim the manual under its word cap; its help-fast checks follow the retired fast page
- #731 — Fix plan 48: full suite fails after polish

## Signoff (human)

- [ ] Run `./sprint.sh help`, `./sprint.sh start` and `./sprint.sh learn` in a fresh install and confirm the command list reads clearly in one screen.

<!--
AI: Plan guidance is in DOCUMENTATION.md → The pipeline and ./sprint.sh help plan.
A plan lists task IDs; members stay in their own lifecycle folders. Status is
DRAFT | READY | STARTED. Keep it plain text — no emoji, color, or ASCII art.
See docs/sprintbias/guides/doc-style.md
-->

## Polish

Polished 2026-11-29, one fixing run per area.

- lane 1: did not finish
- suite: green
