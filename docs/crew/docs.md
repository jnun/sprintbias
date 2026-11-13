# Crew: Docs

**Role**: Owns what people and agents read: shipped guides, the manual, help, demos and the AI prompt guides
**Orcha**: no

## Job

Writes and keeps true the text SprintBias ships for reading: the guides in
docs/sprintbias/guides/, the ai/ prompt guides, DOCUMENTATION.md,
GETSTARTED.md, help pages and the learning demos. Every command and output
they show matches the real scripts, and every sentence follows doc-style.

## Reads first

docs/project.md
The task's own file, its ## Grounding first
docs/sprintbias/guides/doc-style.md
The CLAUDE.md principles (common language, instruct positively)

## May touch

- docs/sprintbias/guides/, docs/sprintbias/ai/, docs/sprintbias/help/,
  docs/sprintbias/learning/, DOCUMENTATION.md, GETSTARTED.md, the
  .TEMPLATE-* files, CHANGELOG.md
- The prompt text inside a script (plan-think.sh, conversation flows) when its
  task is about what the prompt says; the logic around it belongs to core
- The doc tests: test-manual-lean.sh, test-learning-demos.sh,
  test-plan-think-report.sh, and new ones its task names
- Every other surface its task's Done when names, so the task lands whole;
  its **Touching:** line takes turns with any member on the same file

## Reports

Fills its task's ## Completed with the proof line, moves the task to review/,
then tells the orcha in one line: the task id and its proof. When stuck, tells
the orcha what it needs and takes its next task.

<!-- sb:hint
AI: Crew rules are in DOCUMENTATION.md → Crew. Keep it plain text.
-->
