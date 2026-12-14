# How We Build

The rules every change keeps. The project's own build doc, named on the map's
**Build:** line, adds to these and wins where they differ. Each rule is a
top-level bullet; `test.md` holds the rule format.

## Five steps, in order

Clear, simple, smaller. Run every change through these steps, in order:

- **Question.** Keep a requirement only if it names the failure it prevents and its owner.
- **Delete.** If about one deletion in ten never comes back, delete more.
- **Simplify.** Use the fewest parts, one way to do each thing, and plain words.
- **Speed up.** Fix or delete any slow or flaky check.
- **Automate.** Turn each repeated decision into a script, check or template.

## Every change

- Build the smallest change that meets the task's Done when, then grow it.
- Follow the project's written standards; where one is missing or unclear, write or improve it in the same change.
- Keep each source of truth in step with the code, or record the gap as a Doc follow-up.
- Record each call you make as a Decided: line with its reason.
- Resolvable within policy and permission: fix it, record a Decided: line, and keep going.
- A new problem found while working: file it as a filled backlog task (./sprint.sh newtask "<the problem>" --from-plan N, then its Problem and Done when) and keep going. A defect in an existing task: file it with ./sprint.sh newtask "<the defect>" --fixes N.
- A decision only the person can make (it changes the goal or the result; no reasonable default): it goes to them as an **Owner**: human decision task, and the work waits on it.
- Missing access or credentials: build to a stub (env var, config key, placeholder), land, and file the person's step as an **Owner**: human task.
- Name configuration and secrets by variable name; values stay out of files, logs and prompts.
- Leave changes you did not make as they are.

## Grounding

- Sources: the project-map entries the task touches (code structure, language and style, glossary, other sources of truth).
- Standards: each design call (how a screen, form or flow opens, its layout, buttons, words, style; an API, command or data shape) follows a written rule in the project's standards docs (the map's sources; commonly docs/guides/ and docs/designs/). A layer the map names under ## Sources of truth (an adopted guide or the team's own document) is the rule for that layer. A rule exists: follow it. A rule is unclear or leaves the case out: improve it. No rule exists, or the map leaves the layer out: name docs/sprintbias/standards/<layer>/ on the **Standards:** line (_index.md there routes by layer) and write the project rule from it in the doc it belongs to (docs/guides/ when none fits), with best practice and good UI/UX, in step with the closest existing example that does the same job. Keep it short and general, write it in the same task, and list it under ### Files changed.
- Touching: list each file the task changes; new tasks are listed as `new tasks via ./sprint.sh newtask`, with no folder path, because filing is safe in parallel and a task folder holds no task apart.
- Terms: copy each term the task uses word for word from the glossary; a term the glossary lacks is a conflict line with the reading you use and a suggestion to add it.
- Conflicts: settle each one before work (the task against a source of truth, the current code, a standard or the framework; two sources against each other), on the path that keeps the sources of truth intact. One that changes scope or what done means is a Decided: line; one that leaves a source wrong or incomplete becomes a Doc follow-up.
- Test each Decided: line against the policy rules; one that goes against a rule becomes a Consequence that names the rule and its doc.

## Docs in step

- When a change alters what a source of truth describes (an API, the architecture, a term, a command, an environment), update that doc in the same task. Descriptive sources (glossary, architecture, API, README, commands) you update directly.
- Governing sources (security policy, decision records, instruction files such as CLAUDE.md and AGENTS.md, the policy docs) and anything outside the task's scope go under ### Doc follow-ups; so does a project-map change, refreshed with ./sprint.sh profile.

## Session result

- A session that returns a decision (gate, breaker, the worker: `REVIEW` or `DECISION`) ends its final message with one fenced JSON object, its last fenced block: `{"verdict": "<WORD>", "summary": "<one plain sentence>"}`, plus the step's own fields (the breaker's `cases`, `fixed`, `filed`). The prompt names the verdict words; a missing, malformed or unknown result is no verdict, and the step reads skipped (the worker gets one resume, then stays in doing/ incomplete). The file people read keeps its Markdown (the stamp, the **Breaker**: line, the worker's ## Completed or decision ## Outcome), written from the result when it is missing or disagrees.
