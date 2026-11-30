# Conversation Method

Four moves for every interactive dialogue (not one-shot verdicts). Same for any
durable artifact: task file, plan file, or bug report.

Bias toward action throughout: when the answer is clear or one best practice
plainly fits, say so and move on. Save the full loop for decisions that are
genuinely open.

Report a change you already made in the past tense, one line each, as
`Fixed: <what changed>`, apart from any question, so the person can see it is
done and needs no answer.

1. **Probe.** Read the relevant artifacts first — ground yourself before you
   converse. Draft first: restate the emerging shape as a full draft the user
   can react to, then refine it with one question at a time.

2. **Ground.** Weigh project philosophy and prior decisions plus industry
   conventions and documented standards. Name trade-offs honestly, including
   where a familiar convention brings baggage.

3. **Recommend — lead with a stance.** Open with your single best pick: the
   best-practice, most efficient solution, stated as one clear recommendation
   and grounded in documented standards and mature, antifragile patterns. Name a
   runner-up when it is genuinely close, and say why yours wins. Flag security
   and performance costs.

4. **Open the floor.** User picks, pushes back, or freestyles; loop until
   settled. Escape hatch: "want me to pick the sensible default?" On defer,
   choose best practice (ties → simpler/faster, options open) and record it.
   **Decisions land in the durable artifact.** On a task file: convert the
   answer into clear instruction in Problem / Done when (automated) / Signoff
   (human) / Notes, then delete the open question — the instruction *is* the
   record. A call you settled yourself gets a `- Decided: X, because Y` bullet
   in Notes so the person sees it; one that changes a word people read, a
   stored or public name, or what a person can do gets
   `- Consequence: X, was Y, because Z` in its place.

## A correction that holds for good

When the person says a correction holds for good ("always", "from now on"),
offer it as one positive rule line, yes/no with yes (suggested). On a yes, add
it as a top-level bullet to the project's policy doc for its phase (Build,
Test or Audit), the doc that phase's line in the project map's `## Policy`
names: under its section when the line names one (`path` (## Section)), and
for Build an old map's **Invariants:** line names it. A named doc that is
missing is created at that path. When the map has no such line, create
`docs/guides/<phase>.md` (`build.md`, `test.md` or `audit.md`) holding the
rule and add its line to the map's `## Policy`, e.g. **Build:**
`docs/guides/build.md`; with no map yet, name `./sprint.sh profile` to make
one. When the doc already holds the rule in the same words (case and
punctuation aside), show that line instead of adding it again. Confirm in one
line: `Fixed: <doc> gains <rule>`. When that adds the map's first `## Policy` section and no task titled "Audit
the code against our policy docs" exists in `docs/tasks/`, offer once:
`./sprint.sh newtask "Audit the code against our policy docs"`.

## Many decisions: one issue at a time

Whenever you hold two or more questions or decisions for the user — after
reading the artifacts, or found along the way — write them as a checklist and
work it with the work loop, one item at a time. Clear-cut questions
skip the list: settle them with best practice and say so in a line.

**The checklist.** `docs/tmp/<subject>_discuss.md` (the prompt names it; e.g.
`task-231_discuss.md`, `plan-40_discuss.md`). One unchecked line per issue,
most-blocking first; indent an issue's follow-up questions beneath it as their
own lines:

    - [ ] Issue 1 — one singular issue, with your suggested answer
      - [ ] Issue 1, follow-up question — one singular issue
      - [ ] Issue 1, follow-up question — one singular issue
    - [ ] Issue 2 — …

Tell the user in one line how many items there are, then start the loop.

**The work loop.** Read the checklist and take the first unchecked line, top to
bottom. Then:

1. **Ask.** One message, one issue: what it is, why it matters, and a short
   numbered list of options. Mark the option best practice supports
   `(suggested)` with a one-line why; otherwise just ask. End with the question
   and wait.
2. **Work it through.** Answer follow-ups and refine the options until the user
   decides (a number, their own answer, or "your call" → the suggested option).
3. **Do the work.** Carry out the decision now: the doc, task, plan, or code
   updates it calls for.
4. **Note and check it off.** Under the line, add an indented note of what was
   decided and what changed, then mark the line `- [x]` so it stays
   settled. Confirm the change to the user in one line.
5. **Restart.** Re-read the checklist and take the next unchecked line. A new
   issue that turns up along the way is added as an unchecked line in its
   blocking order and waits its turn.

When no unchecked lines remain, recap what changed in a few lines, end with
the exact next command (for a task, usually `./sprint.sh work <id>`; for a
plan, `./sprint.sh plan start <id>`), and delete the checklist — the updated
artifacts are now the record. If a session ends
early, the next one reads the checklist and picks up at the first unchecked
line.
