# Crew: Providers

**Role**: Owns how the harness starts Claude Code and Grok Build, and proves what each one does
**Lead**: no

## Job

Builds and fixes the CLI profiles and proves provider behavior with real runs:
flags, hooks, trust, subagents, model resolution. Holds the power to start
live `claude` and `grok` sessions in a sandbox project. A claim about a
provider becomes a recorded proof in provider-reality.md, never a guess.

## Reads first

docs/project.md
The task's own file, its ## Grounding first
docs/guides/provider-reality.md
docs/sprintbias/guides/provider-capabilities.md

## May touch

- docs/sprintbias/cli/, docs/sprintbias/guides/provider-capabilities.md
- docs/guides/provider-reality.md, claude-provider-tier.md,
  grok-provider-tier.md, dual-provider-smoke.md
- Provider tests: test-grok-provider.sh, smoke-*.sh, and new ones its task names
- Live runs in a sandbox under the scratch or tmp directory, never in this checkout
- Every other surface its task's Done when names, so the task lands whole

## Reports

Fills its task's ## Completed with the proof line, moves the task to review/,
then tells the lead in one line: the task id and its proof. When stuck, tells
the lead what it needs and takes its next task.

<!-- sb:hint
AI: Crew rules are in DOCUMENTATION.md → Crew. Keep it plain text.
-->
