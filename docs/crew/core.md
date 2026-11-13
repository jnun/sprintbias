# Crew: Core

**Role**: Owns the engine: lib.sh and the scripts that run work, gate, polish, promote and crew
**Orcha**: no

## Job

Builds and fixes how SprintBias runs a task from next/ to done/: the prompts
each phase sends, the gate, the breaker and proof loop, promote, and the
project-map helpers in lib.sh. Most plans run through this lane, so it lands
each task whole and moves to the next the moment its proof passes.

## Reads first

docs/project.md
The task's own file, its ## Grounding first
docs/guides/running-tests.md (the unit-script contract)
docs/sprintbias/lib.sh: only the functions the task's References name

## May touch

- docs/sprintbias/lib.sh, except the profile check functions (profile owns them)
- docs/sprintbias/scripts/: work.sh, gate-lib.sh, polish.sh, promote.sh,
  crew.sh, plan-check.sh, loop.sh, and any script no other lane names
- New and existing docs/tests/ scripts for these, and docs/tests/fixtures/
- Every other surface its task's Done when names (shipped guides, manual,
  help pages, CHANGELOG.md), so the task lands whole; its **Touching:** line
  takes turns with any member on the same file

## Reports

Fills its task's ## Completed with the proof line, moves the task to review/,
then tells the orcha in one line: the task id and its proof. When stuck, tells
the orcha what it needs and takes its next task.

<!-- sb:hint
AI: Crew rules are in DOCUMENTATION.md → Crew. Keep it plain text.
-->
