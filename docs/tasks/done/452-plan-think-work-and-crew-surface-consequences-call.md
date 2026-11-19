# Task 452: A product-facing call is a Consequence line, listed first in every end report

**Feature**: none
**Created**: 2026-10-12
**Docs**: none
**Plan**: 34
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: docs
**Tests**: docs/tests/test-consequences.sh docs/tests/test-manual-lean.sh
**Refined**: 0
**Reworked**: 0

## Problem

An agent records every call as one `- Decided:` line, so the few that change
the product are buried among technical ones. In heavymetal plan 69,
`plan think` introduced "Holder" as the word for the person who has a unit;
that call sat only in one task's Notes, while the plan's 16 Decided lines
opened with transaction flushes. A product owner must see the calls that
change words, stored names or what people can do before anything else, and
change one with one command. Owner: jnun.

## Done when (automated)

- [ ] New function `sprintbias_consequence_rule` in `docs/sprintbias/lib.sh`
  prints this rule: when a call adds, renames or changes the meaning of a word
  people read (glossary, UI copy), a stored or public name (table, column, API
  field or path, permission, sync or config key), or what a person can do (an
  action added, removed or replaced, a role's reach), write it as
  `- Consequence: <what changes for people>, was <what it replaces, or none>, because <why>`
  in place of its `- Decided:` line, in the same spot. When the `was` side is
  a term in the glossary the project map lists under Sources of truth, name
  that term. Proven by `bash docs/tests/test-consequences.sh` (new): the
  output contains the line shape and all three trigger classes.
- [ ] The rule reaches every prompt that records calls:
  `sprintbias_assume_rule` (lib.sh ~1151) prints it after its Decided bullet,
  and the chat prompts in `chat.sh`, `chat-plan.sh` and `chat-folder.sh`
  splice `$(sprintbias_consequence_rule)` alone, not `assume_rule`. Proven by
  `bash docs/tests/test-consequences.sh` (grep each script for the call).
- [ ] New function `sprintbias_consequence_list FILE…` prints each
  `- Consequence:` line (with its indented continuation lines) found in the
  given files, as `<repo path>: <line>`, then one line
  `Change one: ./sprint.sh newtask "<the change you want>"`; it prints nothing
  when no file has one. Proven by `bash docs/tests/test-consequences.sh`
  (fixtures: none, one, two files, a wrapped line).
- [ ] Each end report prints that list first:
  - `plan think` exec mode: `print_change_report` (plan-think.sh ~315) prints
    it for the plan file and its members before the file list.
  - `plan think` emit mode: the final-message instruction (plan-think.sh
    ~259) tells the agent to print every `- Consequence:` line it wrote, with
    its file, before the What changed lines, and nothing when there are none.
  - `work`: the "Your turn" block (work.sh ~1272) prints it for the tasks this
    run moved to review/ and their plan files.
  - crew: the plan-close instruction (crew.sh ~386) lists the plan's and
    members' Consequence lines before "the crew's calls".
  Proven by `bash docs/tests/test-consequences.sh` (stub run for work and plan
  think exec; prompt text for emit and crew).
- [ ] Readers of recorded calls keep a Consequence line, since it replaces a
  Decided line: `_task_calls` in work.sh (~1231, the "calls made for you"
  list for a task that did not finish) and `sprintbias_currency_block` in
  lib.sh (~4966, later tasks' decision record) both include
  `- Consequence:` lines; a plan's `## Decided` section carried to
  `docs/history/` by plan-done.sh keeps them as written. Proven by
  `bash docs/tests/test-consequences.sh` (a task with one Consequence and one
  Decided line shows both) and `bash docs/tests/run-all.sh`.
- [ ] `docs/sprintbias/help/plan.md` shows the Consequence line in one sentence;
  DOCUMENTATION.md adds one sentence beside its `Decided: X, because Y` rule,
  trimmed elsewhere so `bash docs/tests/test-manual-lean.sh` passes;
  `./sprint.sh validate --docs` and `bash docs/tests/run-all.sh` pass;
  CHANGELOG.md gets one bullet under `## Unreleased` → `### Added`.

## Signoff (human)

- [ ] On heavymetal, run `./sprint.sh plan think` on a copy of plan 69: the
  final message opens with Holder, Checkout's new meaning, `held_since` and
  Return replacing Release, readable without opening a task.

## Notes

- Decided: the word is "Consequence", because it reads as "what this call
  changes for you". Owner: jnun.
- Decided: the trigger is a fixed list, not the agent's sense of importance,
  because a fixed list is what a shell check can pin. Owner: jnun.
- Decided: a Consequence replaces its Decided line, because one record cannot
  drift and the list is built with grep.
- Decided: the chat prompts get the Consequence rule alone, because chat is
  where the person is asked, and assume_rule's decide-without-asking rule
  stays out of it (lib.sh ~1145).
- Example lines, from heavymetal plan 69:
  - Consequence: "Holder" is the word for the person who has a unit, was
    "operator" in the UI, because the UI names what a person holds
  - Consequence: new API field `held_since`, was none, because the app shows
    how long a unit has been out
- Decided: the readers that list calls (`_task_calls`, the currency block)
  read Consequence lines too, because a Consequence replaces its Decided line
  and would otherwise vanish from the "calls made for you" list.
- Decided: with no glossary in the project map, the rule's `was` side names
  the old word as it appears in the code or UI, because this repo's map lists
  no glossary yet (LEXICON.md is #486's work, not a prerequisite).
- **Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/plan-think.sh,
  docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/crew.sh,
  docs/sprintbias/scripts/chat.sh, docs/sprintbias/scripts/chat-plan.sh,
  docs/sprintbias/scripts/chat-folder.sh, docs/sprintbias/help/plan.md,
  DOCUMENTATION.md, docs/tests/test-consequences.sh (new), CHANGELOG.md

### Handoff (docs, 2026-11-12)

Done so far:
- lib.sh: `sprintbias_consequence_rule` and `sprintbias_consequence_list` added just above `sprintbias_assume_rule`; assume_rule prints the rule after its Decided bullet; `sprintbias_currency_block` reads `Decided|Consequence` lines (prints the label).
- work.sh: `_task_calls` greps `(Decided|Consequence):`; `_report_human_review` prints a "Consequences — what these calls change for people:" block right after the "Your turn" header (landed tasks + their plan files); `_EMIT_REPORT` describes the same block.
- plan-think.sh: `print_change_report` puts the Consequences block in the report before "Changes"; emit Final message asks for Consequence lines first. test-plan-think-report.sh line 147 updated; it passes 36/0.
- crew.sh plan-close text lists Consequence lines first; chat.sh (RULES), chat-plan.sh (RULES end), chat-folder.sh (emit sweep, "Recording calls:") splice `$(sprintbias_consequence_rule)` alone.
- DOCUMENTATION.md rule 6 has the Consequence sentence; trimmed "Trust the computed state.", the Test loop's last sentence and rule 8's changelog example. Manual is at 3914 of 3900 words: trim 14 more (not in rule 6's new sentence).

Next steps:
1. Trim DOCUMENTATION.md by 14+ words; `bash docs/tests/test-manual-lean.sh`.
2. test-finish-rule.sh: the assume_rule "short (<= 22 lines)" check now fails (rule grew by 8 lines): raise the bound to 30 with a comment naming #452.
3. help/plan.md: one sentence after the `- Decided: X, because Y` sentence (~line 22) showing `- Consequence: X, was Y, because Z`.
4. CHANGELOG.md `## Unreleased` → add `### Added` with one bullet.
5. Write docs/tests/test-consequences.sh (pattern: test-finish-rule.sh + test-plan-think-report.sh stub; work stub from test-proof-loop.sh setup): rule shape + three trigger classes; list fixtures none/one/two files/wrapped/fenced; grep chat.sh, chat-plan.sh, chat-folder.sh for `$(sprintbias_consequence_rule)` and absence of assume_rule; plan-think exec stub writes a Consequence to the plan and report shows it before "Changes"; work exec stub lands a task with one Consequence + one Decided, output shows Consequences block and both lines in calls; emit/crew prompt text greps; plan-done.sh keeps `plan_section "$plan" "Decided"` raw.
6. Run validate --docs, the targeted tests, then land with Proof.

Open calls (decided):
- Decided: the list joins wrapped continuation lines into one line and drops the leading "- ", because one line per call reads cleanly as `<path>: Consequence: ...`.
- Decided: fenced code is skipped by the list, because example lines in code blocks are not calls.
- Decided: chat-folder exec card prompt keeps its Decided-only RECOMMENDATION, because the shell parses that line as Decided; the emit sweep gets the rule.

## References

docs/sprintbias/lib.sh (sprintbias_assume_rule ~1151)
docs/sprintbias/scripts/plan-think.sh (print_change_report ~315; emit final message ~259)
docs/sprintbias/scripts/work.sh (Your turn ~1272)
docs/sprintbias/scripts/crew.sh (plan close ~386)
docs/tests/test-finish-rule.sh (pattern for prompt-text tests)
docs/sprintbias/scripts/work.sh (_task_calls ~1231)
docs/sprintbias/scripts/plan-done.sh (## Decided carried to history ~98)
docs/plans/34-consequences-and-policy-show-the-calls-that-matter.md (plan Goal and order)

## Grounding

**Sources:** `docs/project.md` (project map: layout, commands, sources of truth), `DOCUMENTATION.md` (product manual: the Decided rule, rule 3 ~73), `docs/sprintbias/help/_registry` (command catalog; no command added here), `CONTRIBUTING.md` (change steps, CHANGELOG bullet), `docs/guides/running-tests.md` (test ladder and unit-script contract), `CLAUDE.md` (guiding principles, human-owned actions)
**Standards:** `docs/sprintbias/guides/doc-style.md` → help and manual wording; `docs/guides/running-tests.md` → unit-script contract (sandboxed project, stub AI CLI, ends `Results: N passed, M failed`) for the new test; `docs/sprintbias/lib.sh` → `sprintbias_assume_rule` as the pattern for a shared rule string spliced into prompts; end-report rule: the call list prints with one `./sprint.sh newtask "<the change you want>"` line (plan-think.sh ~389, work.sh `_print_decisions`), and the Consequence list follows that shape.
**Terms:**
- None. The project has no glossary or lexicon yet (#486 will write LEXICON.md).
**Conflicts:**
- Task asks the `was` side to name a glossary term, but this repo's map lists no glossary → the rule stays conditional ("when the project map lists one"); here the old word is named as written in code or UI.
- "Consequence" is a new word with no glossary entry → read it as "a call that changes words, stored names or what a person can do"; #486 should add it to LEXICON.md (Doc follow-up at completion).
- A Consequence replaces its Decided line, but `_task_calls` (work.sh) and `sprintbias_currency_block` (lib.sh) read only `Decided:` → both read Consequence lines too (Done when added).
- Plan 34's order puts #452 before #454, and both edit `sprintbias_assume_rule` → #452 adds only its Consequence call after the Decided bullet; #454 builds on it. No Depends on needed.
- Line anchors (lib.sh ~1151, plan-think.sh ~259/~315, work.sh ~1272, crew.sh ~386) checked against today's code and still match.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `grep -rn Consequence` over lib.sh, scripts/, help/plan.md, DOCUMENTATION.md and docs/tests/: no hits.
- `docs/tests/test-consequences.sh` does not exist; `test-manual-lean.sh` exists and passes (57/0) today.
- `sprintbias_assume_rule` (lib.sh 1151) is spliced by work, gate-lib, plan think, crew and chat-bugs; chat.sh, chat-plan.sh and chat-folder.sh splice neither rule.
- Anchors still hold: plan-think.sh final message 259, `print_change_report` 315; work.sh "Your turn" 1272; crew.sh plan close 386.

### Remaining work
- `sprintbias_consequence_rule` and `sprintbias_consequence_list` in lib.sh; the rule printed by `sprintbias_assume_rule` after its Decided bullet and spliced alone into chat.sh, chat-plan.sh and chat-folder.sh.
- The Consequence list first in the end reports: plan think exec (`print_change_report`) and emit (final-message text), work's "Your turn" block, crew's plan close text.
- `_task_calls` (work.sh) and `sprintbias_currency_block` (lib.sh) read Consequence lines.
- New `docs/tests/test-consequences.sh` (none, one, two files, a wrapped line, a mixed task, prompt text per script).
- One sentence each in help/plan.md and DOCUMENTATION.md (trim to keep test-manual-lean green), CHANGELOG `### Added` bullet; `validate --docs` and `run-all.sh` pass.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: A call that changes a word people read, a stored or public name, or what a person can do is now recorded as a `- Consequence: X, was Y, because Z` line, and the plan think, work and crew plan-close reports list those lines first.

Tests run: `bash docs/tests/test-consequences.sh` (51/0), `bash docs/tests/test-manual-lean.sh` (57/0), `bash docs/tests/test-finish-rule.sh` (159/0), `bash docs/tests/test-plan-think-report.sh` (36/0), `bash docs/tests/test-crew.sh` (385/0), `bash docs/tests/test-plan-lifecycle.sh` (390/0), `./sprint.sh validate --docs` (no drift). `bash docs/tests/run-all.sh`: 57 of 58 scripts pass; the one failure is test-proof-loop.sh's proof_rule length check, from #540 (see Edges found).

### Decided

- Decided: the list joins wrapped continuation lines into one line and drops the leading "- ", because one line per call reads cleanly as `<path>: Consequence: ...`.
- Decided: fenced code is skipped by the list, because example lines in code blocks are not calls.
- Decided: chat-folder exec card prompt keeps its Decided-only RECOMMENDATION, because the shell parses that line as Decided; the emit sweep gets the rule.
- Decided: the manual trim (for #452 and #540's Policy sentences) cut the intro's restated agent-bias sentence, "Leave them be.", "That bar keeps next/ trustworthy.", the project map's "so agents jump straight to the right file" and the standards parenthesis, because each repeats a nearby line; the manual is 3,892 words.
- Decided: the assume_rule length bound in test-finish-rule.sh is 30 lines, because the Consequence rule adds 8 lines and spliced once it costs less than a second rule.

### Edges found

- Pipe: `rule | head -1` in test-finish-rule.sh SIGPIPEd once assume_rule printed in two writes (exit 141 under pipefail); it reads `sed -n 1p` now.
- Text: the crew plan-close sentence lost its closing parenthesis in the first edit; fixed, and test-crew.sh / test-finish-rule.sh assert the new wording.
- Neighbor: test-proof-loop.sh "Rule stays short (<= 19 lines)" fails at 20 because #540's `sprintbias_policy test` line went into `sprintbias_proof_rule`; it belongs to #540 (core), and was left as is.

### Files changed
docs/sprintbias/lib.sh
docs/sprintbias/scripts/plan-think.sh
docs/sprintbias/scripts/work.sh
docs/sprintbias/scripts/crew.sh
docs/sprintbias/scripts/chat.sh
docs/sprintbias/scripts/chat-plan.sh
docs/sprintbias/scripts/chat-folder.sh
docs/sprintbias/help/plan.md
DOCUMENTATION.md
CHANGELOG.md
docs/tests/test-consequences.sh
docs/tests/test-finish-rule.sh
docs/tests/test-plan-think-report.sh
docs/tests/test-crew.sh

### Doc follow-ups
- `LEXICON.md` (#486) — add "Consequence": a call that changes words, stored names or what a person can do.

**Proof**: 2026-11-12 · bash docs/tests/test-consequences.sh; bash docs/tests/test-manual-lean.sh; bash docs/tests/test-finish-rule.sh; bash docs/tests/test-plan-think-report.sh; bash docs/tests/test-crew.sh · pass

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
