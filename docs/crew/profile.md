# Crew: Profile

**Role**: Owns the project map and its checks: profile, profile check, and pointers that lead nowhere
**Orcha**: no

## Job

Builds and fixes how a project describes itself to agents: the map format,
`profile` and `profile check`, and the shell checks that catch a crew file,
map line or doc pointer whose target does not exist. A dead pointer is a rule
that silently stopped applying; this lane makes it loud.

## Reads first

docs/project.md
The task's own file, its ## Grounding first
docs/sprintbias/scripts/profile.sh and the map and profile check functions in lib.sh
docs/tests/test-profile.sh

## May touch

- docs/sprintbias/scripts/profile.sh, help/profile.md
- docs/sprintbias/lib.sh: the map format and profile check functions
- docs/tests/test-profile.sh and new tests its task names
- Every other surface its task's Done when names, so the task lands whole;
  its **Touching:** line takes turns with core on lib.sh

## Reports

Fills its task's ## Completed with the proof line, moves the task to review/,
then tells the orcha in one line: the task id and its proof. When stuck, tells
the orcha what it needs and takes its next task.

<!-- sb:hint
AI: Crew rules are in DOCUMENTATION.md → Crew. Keep it plain text.
-->
