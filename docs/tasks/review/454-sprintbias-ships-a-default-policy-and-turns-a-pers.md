# Task 454: plan think shapes by the five steps, and a settled correction becomes a policy line

**Feature**: none
**Created**: 2026-10-12
**Docs**: none
**Plan**: 41
**From plan**: none
**Depends on**: 452 540
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: docs
**Tests**: docs/tests/test-five-steps.sh docs/tests/test-plan-think-report.sh docs/tests/test-manual-lean.sh
**Refined**: 0
**Reworked**: 0

## Problem

Agents should shape work the way SprintBias builds: by the five steps that
`docs/sprintbias/guides/build.md` states (#540), applying the project's
settled rules instead of deciding them again. `plan think` judges plans by
three lenses (best practice, elegance, antifragility; plan-think.sh ~162) with
no question or delete step, and tells the agent "the goal is perfection"
(~234), so its passes add and never cut. A rule the person settles in a chat
is lost unless someone writes it down. Owner: jnun.

## Done when (automated)

- [ ] `plan think`'s prompt judges by the five steps through its
  `sprintbias_policy build` line (#540), with no copy of their text:
  - the "three lenses" block (~162-165) is deleted, and the two personas stay;
  - "through both personas and the three lenses" (~187) and "satisfy the three
    lenses" (~199) name the five steps instead;
  - What changed lines (~222) end `(step: <which step>)` instead of
    `(lens: …)`;
  - item 4, "Cut / deferred", becomes "Deleted", with one line per member,
    part, step or requirement removed and why, printed after What changed in
    the final message;
  - the "Operating principle" line (~234) is deleted;
  - a conflict with another open plan's Goal is held as one discuss-file line.

  Proven by `bash docs/tests/test-five-steps.sh` (new), which checks for no
  "three lenses", no "perfection", a "Deleted" item, and the Build policy line
  exactly once, and by `bash docs/tests/test-plan-think-report.sh`, which
  still passes with `(step: …)` fixtures.
- [ ] `docs/sprintbias/ai/conversation.md` gains one rule. When the person
  says a correction holds for good, offer it as one positive rule line and,
  on a yes, append it to the project's policy doc for its phase (Build, Test
  or Audit, from the map's `## Policy`).
  - With no such line, create `docs/guides/<phase>.md` holding the rule and
    add the map line.
  - A rule already in the doc is not added again.

  Proven by `bash docs/tests/test-five-steps.sh` (the prompt text names the
  new-file case and the no-duplicate case).
- [ ] `DOCUMENTATION.md` says in one sentence that a settled correction
  becomes a line in the policy doc, trimmed elsewhere so that
  `bash docs/tests/test-manual-lean.sh` passes. `./sprint.sh validate --docs`
  and `bash docs/tests/run-all.sh` pass. CHANGELOG.md gets one bullet under
  `## Unreleased` → `### Changed`.

## Signoff (human)

- [ ] In heavymetal, settle a rule in `./sprint.sh chat` ("Return always
  names a place") and accept the offer to save it: it lands in the Build doc.
  Then run `./sprint.sh plan think` on a plan that touches it: no Decided line
  re-decides it, and the final message has a Deleted list.

## Notes

- Decided: SprintBias builds by the five steps in every project and in every
  doc it writes. Owner: jnun.
- Decided: the five steps live in `build.md` and reach prompts by pointer,
  because rules are docs, never prompt text. Owner: jnun.
- Decided: only a person's call carries `Owner: <name>`, because agent calls
  are the default and seven tests and several prompts pin the plain
  `- Decided: X, because Y` form.
- Decided: deletions are named in plan think's analysis and final message,
  not written into plan or task files, because those files state the work
  ahead and git holds what changed.
- #452 (plan 34) also edits plan-think.sh's prompt and end report. Build on
  its landed text and keep its Consequence wording.
- Decided: the lens wording leaves every surface that describes plan think,
  not only the prompt lines named above: the script header comment (~11-13),
  the Pass 2 annotation "which lens drove any change" (~206, becomes "which
  step"), the `plan` row in `help/_registry` and `help/plan.md` line 8,
  because a surface left saying "three lenses" contradicts the prompt and
  `validate --commands` cross-checks those surfaces.
- Decided: the "Deleted list in the final message" holds in both run modes:
  emit mode's **Final message** line (~259) names it, and exec mode prints it
  from the review file's Deleted item, because the person reads the same end
  report either way.
- Decided: `(step: …)` takes the five step names from `build.md` in plain
  words (question, delete, simplify, speed up, automate), because the report
  parser keys only on the path and the trailing note, so any short name
  passes `test-plan-think-report.sh`.
- Decided: a rule is a duplicate when the doc already holds a bullet with
  the same words after trimming case and punctuation; the agent shows the
  existing line instead of adding one, because a near-duplicate judgment is
  the agent's to make in the conversation, and the prompt names the case.

## References

docs/sprintbias/scripts/plan-think.sh (prompt ~155-260)
docs/sprintbias/ai/conversation.md
docs/sprintbias/guides/build.md (#540)
docs/tests/test-plan-think-report.sh
docs/tests/test-finish-rule.sh (pattern for prompt-text tests)

## Grounding

**Sources:** `docs/project.md` (project map; `## Policy` arrives with #540),
`DOCUMENTATION.md` (product manual), `docs/sprintbias/help/_registry`
(command catalog), `docs/guides/command-matrix.md` (surface cross-check),
`docs/guides/running-tests.md` (test ladder and unit-script contract),
`CLAUDE.md` (guiding principles, five-step culture),
`docs/sprintbias/guides/doc-style.md` (doc voice).
**Standards:**
- Prompt-text tests → `docs/tests/test-finish-rule.sh` (grep the built prompt
  for required and forbidden phrases); `test-five-steps.sh` follows it.
- Rules reach prompts by pointer → `docs/sprintbias/guides/build.md` and
  `sprintbias_policy` (#540); the prompt names the doc, never copies its text.
- Conversation rules → `docs/sprintbias/ai/conversation.md` (one question at a
  time, numbered options with a suggested pick); the save offer is a yes/no
  with yes suggested.
- Positive rule lines → `CLAUDE.md` guiding principle 4 (instruct
  positively) and the #540 rule format in `test.md` (top-level plain bullet).
**Terms:**
- None. The project has no glossary yet (#486 plans `LEXICON.md`).
**Conflicts:**
- Task names `docs/sprintbias/guides/build.md` and `sprintbias_policy build`;
  neither exists yet (guides holds crew, doc-style, sprint_command, use_chat;
  no `sprintbias_policy` in lib.sh) → built by #540, already in Depends on.
- Task reads the phase doc from the map's `## Policy`; this repo's
  `docs/project.md` still has `**Invariants:**` and no `## Policy` → #540
  adds the section and reads a legacy Invariants line as Build; this task
  uses #540's reader and its tests run on fixture maps.
- Task vs current code: plan-think.sh's lens wording also sits in the header
  comment, Pass 2 annotation, `help/_registry` and `help/plan.md` → all move
  to the five steps (Decided above).
- "Deleted" final-message rule vs exec mode, which has no final-message
  instruction today → both modes print it (Decided above).
- `test-plan-think-report.sh` fixtures use `(lens: …)` → change them to
  `(step: …)`; the parser does not read the note's label, so behavior is
  unchanged.
**Touching:** docs/sprintbias/scripts/plan-think.sh,
docs/sprintbias/help/_registry, docs/sprintbias/help/plan.md,
docs/sprintbias/ai/conversation.md, DOCUMENTATION.md, CHANGELOG.md,
docs/tests/test-five-steps.sh, docs/tests/test-plan-think-report.sh

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `docs/sprintbias/scripts/plan-think.sh` still has the "three lenses" block
  (162-165), "three lenses" at 187 and 199, "which lens" at 206, `(lens: …)`
  at 222, "Cut / deferred" at item 4, and "the goal is perfection" at 234.
- `docs/sprintbias/guides/build.md` and `sprintbias_policy` do not exist
  (#540, in next/).
- `docs/sprintbias/ai/conversation.md` has no save-a-correction rule;
  `DOCUMENTATION.md` has no policy-doc sentence.
- `docs/tests/test-five-steps.sh` does not exist. `test-plan-think-report.sh`
  (36 pass) and `test-manual-lean.sh` (57 pass) pass today.

### Remaining work
- Replace the lens wording in plan-think.sh's prompt and header with the five
  steps via the `sprintbias_policy build` line (once), with `(step: …)` notes,
  a "Deleted" item 4 printed after What changed in both run modes, no
  "Operating principle" line, and a held conflict with another open plan's
  Goal as one discuss-file line.
- Update the `plan` row in `help/_registry` and `help/plan.md` to match;
  `./sprint.sh validate --commands` passes.
- Switch the `test-plan-think-report.sh` fixtures to `(step: …)`.
- Add the save-a-settled-correction rule to `ai/conversation.md`: offer one
  positive line; on yes, append to the map's phase doc; with no such line,
  create `docs/guides/<phase>.md` and add the map line; skip a rule the doc
  already holds.
- Add one sentence to `DOCUMENTATION.md`, keeping `test-manual-lean.sh` green.
- Write `docs/tests/test-five-steps.sh` (no "three lenses", no "perfection",
  a "Deleted" item, the Build policy line exactly once, the new-file and
  no-duplicate cases in conversation.md).
- One CHANGELOG bullet under `## Unreleased` → `### Changed`; run
  `./sprint.sh validate --docs` and `bash docs/tests/run-all.sh`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `plan think` now shapes plans by the five steps through its one `sprintbias_policy build` pointer and ends with a Deleted list in both run modes, and the conversation guide turns a correction the person settles for good into a line in the project's policy doc.

Tests run: `bash docs/tests/test-five-steps.sh` (43 pass), `bash docs/tests/test-plan-think-report.sh` (36 pass), `bash docs/tests/test-manual-lean.sh` (57 pass), `./sprint.sh validate --commands`, `./sprint.sh validate --docs`, `bash docs/tests/run-all.sh` (60/60 scripts).

### Decided
- Decided: the prompt names the steps only as "the five steps, in order, from the build doc below" and the Pass 1 critique says "anywhere a step was skipped", because the steps' text lives in `build.md` and a paraphrase in the prompt would be a second copy.
- Decided: exec mode prints the review file's item 4 under a `▸ Deleted` banner after the Changes report (`none` when the item is empty or missing), because the person reads the same end report in either mode.
- Decided: the save offer creates `docs/guides/<phase>.md` and adds its map line when the map names no doc for that phase, matching the path the Policy lines already use.
- Decided: the manual sentence sits in The project map, right after "Only a person changes a rule:" ("a correction settled in chat becomes a line there"). #541 shortened the same paragraph while this task was running, so I kept its `Check:` text and cut "It holds pointers only." and "(word for word)" to stay under the 3,900-word cap (now 3,899).

### Edges found
- Format: a Deleted item written inline on the item line (`4. **Deleted** — x`) or as bullets beneath it both print; the next numbered item ends it.
- Empty: no Deleted item in the review prints `none`.
- Neighbors: `test-plan-think-report.sh` fixtures moved to `(step: …)`; the change report parser is unchanged and passes.
- Format (breaker, fixed): exec mode printed `none` for a Deleted item written as a `## 4. Deleted` heading, `4. **Deleted:**`, a bare `**Deleted**` label, plain `4. Deleted`, or a numbered list of deletions; `print_deleted` now reads each form and ends only at the next heading, bold label, bold-led or named item, or the completion marker.
- Again and after (breaker, fixed): exec mode kept an earlier run's `docs/tmp/plan-think-<id>.md`, so an agent that stopped early passed the completion check and printed the old run's Deleted list; the run now clears the file before the pass and reports partial.
- Round trips (breaker, fixed): the save-a-correction rule named only a plain `## Policy` line; it now covers each map form `sprintbias_policy_doc` reads (section form, an old map's **Invariants:** line as Build, a named doc that is missing) and the no-map case (`./sprint.sh profile`).

### Files changed
docs/sprintbias/scripts/plan-think.sh
docs/sprintbias/help/_registry
docs/sprintbias/help/plan.md
docs/sprintbias/ai/conversation.md
DOCUMENTATION.md
CHANGELOG.md
docs/tests/test-five-steps.sh
docs/tests/test-plan-think-report.sh

### Rules checked
- Question, then delete (build.md five steps) — pass (docs/sprintbias/scripts/plan-think.sh:162; the lens block and Operating principle are gone, item 4 is Deleted at :222)
- Rules reach prompts by pointer, one home — pass (docs/sprintbias/scripts/plan-think.sh:163, `sprintbias_policy build` once; docs/tests/test-five-steps.sh checks the steps' text is absent)
- Smallest change that meets Done when — pass (docs/sprintbias/scripts/plan-think.sh:380, one helper; parser for What changed untouched)
- Keep each source of truth in step — pass (docs/sprintbias/help/plan.md, help/_registry; `./sprint.sh validate --commands --docs` green)
- Record each call as a Decided: line — pass (task ## Completed ### Decided)
- Leave changes you did not make — pass (Consequence and plan-member hunks in plan-think.sh belong to #452/#541 and were left as found)
- Prove each Done when with a test that runs without a person — fail, fixed (docs/tests/test-five-steps.sh:125; the exec Deleted test covered one review form only, now seven plus a stale-file run)
- Tests set up their own data — pass (docs/tests/test-five-steps.sh:28, mktemp project and stub CLI)
- Edge cases: again and after — fail, fixed (docs/sprintbias/scripts/plan-think.sh:282)
- Done when met and Proof passed (audit.md) — pass (Proof below)

**Breaker**: 13 cases tried · 3 fixed · 0 filed · $1.19

**Proof**: 2026-11-12 · bash docs/tests/test-five-steps.sh (60 pass, also under /bin/bash 3.2); bash docs/tests/test-plan-think-report.sh (36); bash docs/tests/test-consequences.sh (55); bash docs/tests/test-grok-provider.sh (75); bash docs/tests/test-manual-lean.sh (58); ./sprint.sh validate --commands --docs · pass

<!-- sb:hint  After work only — audit trail of what was touched. Helps committers,
     later audits, and "what broke?" recovery. List the product files you
     edited to complete the task — one repo-relative path per line. Leave this
     task file out: its folder location and git history already track it. Copy
     the two headings below to column 0
     (UNINDENTED — they are indented here only so a fresh, unworked task is not
     mistaken for a finished one), then list the paths under "Files changed":

       ## Completed

       **Summary**: <one plain sentence: what changed, for someone reading
       the project's history>

       ### Files changed
       docs/sprintbias/scripts/example.sh
       docs/sprintbias/help/example.md

     When the work rests on something only a person can confirm (a device,
     a live account), add under ## Completed; it joins the plan's human test:

       ### Assumptions
       - The scanner sends one line per barcode

     When the work made a source of truth wrong and updating it is out of
     scope (or it is a governing source), add under ## Completed:

       ### Doc follow-ups
       - `docs/GLOSSARY.md` — add "plan"; the code now uses it

     Keep the wording exact — `## Completed` and `### Files changed` — the tasks
     runner and lib.sh key off them verbatim. Do not fill this before work. -->

<!-- sb:hint
AI: Full task-writing guidance is in docs/sprintbias/ai/task-creation.md
Keep it plain text — no emoji, color, or ASCII art. See docs/sprintbias/guides/doc-style.md
-->
