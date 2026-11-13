# Task 489: A plan's human test reads as one walkthrough a person works top to bottom

**Feature**: none
**Created**: 2026-10-25
**Docs**: none
**Plan**: none
**From plan**: 35
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-human-test.sh
**Refined**: 1
**Reworked**: 0

## Problem

A plan's human test lists every person-only check in task-id order, so the
person jumps between setups (one project, then another, a crew run, then a
chat) instead of working the list once from top to bottom. A refresh then
appends each new check at the end, which breaks any order a person or agent
gave it. The human test should be one functional walkthrough: set up once,
then check off each thing that works in the order you meet it.

## Done when (automated)

- [x] A new human test's `## Signoff (human)` opens with one line, `Work top to
  bottom: each step sets up the next.`, then a fixed **Before you start.**
  paragraph (work top to bottom, check each line that works, add one
  `- fail:` line under `## Results` for each that does not), then the member
  checks grouped into numbered bold step lines (`**1. …**`), one step per
  member task that has checks, titled with that task's title, in plan wave
  order (dependencies first), each check keeping its `#ID:` tag. The plan's
  own Signoff (human) items stay `- [ ]` checks under a final
  `**N. The whole plan.**` step (omitted when the plan has none). Proven by
  `bash docs/tests/test-human-test.sh`
- [ ] A refresh (`plan start`, `promote plan:N`) never reorders, rewords or
  drops existing lines: a new check goes right after the last line with the
  same `#ID` tag, else under a final `**New since the last pass.**` step.
  Re-running with nothing new writes nothing. Proven by
  `bash docs/tests/test-human-test.sh`
- [ ] A human test written by an earlier version (flat `- [ ]` list, no step
  lines) refreshes without being rewritten: a new tagged check lands after its
  tag's last line, others under **New since the last pass.**; a human test
  arranged by hand (like #488) keeps its order. Proven by
  `bash docs/tests/test-human-test.sh`
- [ ] Step lines and the opening paragraph are never read as checks (no
  duplicate, no fix task from them), and `## Results` `- fail:` filing still
  works unchanged. Proven by `bash docs/tests/test-human-test.sh`
- [ ] The orcha's plan-close rule and `ai/task-creation.md` say: arrange the
  human test as a walkthrough (rewrite **Before you start.** with the real
  setup, steps in the order a person meets them), keep each check's text and tag, and write each Signoff (human) line as
  one action and what you see. Proven by `bash docs/tests/test-crew.sh`
  (prompt text check)
- [ ] DOCUMENTATION.md → **Words used here** (human test) says it reads as one
  walkthrough; `./sprint.sh validate --commands` and `bash docs/tests/run-all.sh`
  pass.

## Signoff (human)

- [ ] Open a fresh plan's human test and work it top to bottom without
  scrolling back for a setup step.

## Notes

- Decided: the shell builds the default order (waves) and keeps any order it
  finds; an agent improves the order at plan close, because ordering by flow
  needs judgment but must never cost a refresh or a duplicate.
- Decided: checks keep their exact text, because the refresh matches by text
  (`_sprintbias_items`, `grep -qxF`); a reworded check would be re-added. Reword
  a check at its source task's Signoff (human) too.
- Decided: step lines are bold plain lines separated by blank lines, not
  `###` headings, because `_sprintbias_items` stops at any heading.
- Decided: the plan's own Signoff (human) items stay checks in a last
  `The whole plan.` step, not prose, because the plan template defines them as
  end-to-end checks and the refresh reads back only bullets; at plan close the
  agent rewrites the Before-you-start paragraph with the real setup, as #488
  does.
- Decided: the shell's default step is one per member task, titled with the
  task title, because it reads plainly and maps one-to-one to the `#ID` tags
  the refresh places by; the agent regroups steps by flow at plan close.
- Decided: the default order covers every agent member, landed ones too,
  because the human test can first appear at `promote plan:N` (from
  assumptions), when `sprintbias_plan_waves` lists open members only.
- Decided: `#456:` and `#456 assumed:` share the `#456` tag for placement, so
  a new assumption lands beside its task's checks; an untagged new check (a
  plan-level item) counts as its own group and lands after the last untagged
  check.
- Decided: `docs/tests/test-human-test.sh` is a new file (run-all.sh picks up
  any `test-*.sh`); move the existing human-test cases there only where it
  keeps them in one place, because one focused file is cheaper to load.
- Decided: an old flat human test is refreshed in place, never converted to
  steps, because the refresh rule is "never reorder or reword"; the agent
  arranges it at plan close.
- Origin: plan 35's human test #488, arranged by hand into this shape on
  2026-10-25; use it as the example.

## References

docs/sprintbias/lib.sh (sprintbias_plan_human_checks, sprintbias_plan_ensure_human_test, _sprintbias_items, _sprintbias_insert_after)
docs/sprintbias/scripts/plan-start.sh
docs/sprintbias/scripts/promote.sh
docs/sprintbias/scripts/crew.sh (orcha plan-close rules)
docs/sprintbias/ai/task-creation.md
docs/tasks/review/488-human-test-for-plan-35-crew-runs-as-a-swarm-findin.md

## Grounding

**Sources:** `DOCUMENTATION.md` → Words used here (glossary: human test, landed), `docs/sprintbias/lib.sh` (human-test build and refresh: `sprintbias_plan_human_checks`, `sprintbias_plan_ensure_human_test`, `_sprintbias_items`, `_sprintbias_insert_after`, `sprintbias_human_test_failures`), `docs/sprintbias/scripts/crew.sh` (orcha plan-close rule), `docs/sprintbias/ai/task-creation.md` (how Signoff (human) lines are written), `docs/sprintbias/guides/doc-style.md` (voice of shipped text), `docs/tasks/review/488-human-test-for-plan-35-crew-runs-as-a-swarm-findin.md` (worked example)
**Standards:**
- Shape of a plan's human test: `docs/sprintbias/ai/task-creation.md` → the "A person-only check never holds the work" paragraph. No rule for its layout exists yet; write it there in this task: opening line, Before you start paragraph, numbered bold steps in the order a person meets them, each check one action and what you see, its `#ID` tag kept.
- Wording of the fixed lines: `docs/sprintbias/guides/doc-style.md` → Voice, Plain, Not Decorated.
**Terms:**
- **human test** — one `**Owner**: human` task per plan holding every person-only check.
- **landed** — in `review/` with a `**Proof**:` line (its targeted tests passed); its dependents may start.
**Conflicts:**
- Task says default order is "plan wave order"; `sprintbias_plan_waves` lists open members only and prints prose, not ids → order every agent member by in-plan dependencies (landed ones too), ties by the plan's member list order, as already Decided in Notes.
- `_sprintbias_insert_after` places every new check after the section's last bullet; the task needs per-`#ID` placement and a **New since the last pass.** step → build tag-aware placement; keep `_sprintbias_insert_after` for the plan's member list.
- `_sprintbias_items` joins a non-bullet line to the bullet above it when no blank line separates them → write step lines and the opening paragraph with a blank line on each side, and test that they are never read as checks.
- Glossary entry for human test says only "holding every person-only check" → update it to say it reads as one walkthrough (a Done when line already covers it).
- "step" and "walkthrough" are not glossary terms → read them in their plain sense; no glossary entry needed beyond the human test line.
- Plan 35's #488 is listed under References but is a review/ task owned by the person → read it as the example only; leave it unedited.

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/crew.sh, docs/sprintbias/ai/task-creation.md, DOCUMENTATION.md, docs/tests/test-human-test.sh, docs/tests/test-crew.sh, CHANGELOG.md

## Refine (round 1)

**Sharpened:** The plan's own Signoff (human) items stay checks in a final "The whole plan." step under a fixed Before-you-start paragraph the agent rewrites at plan close, and the shell's default steps are one per member task titled by its task title. Also settled: landed members count in the default order, how `#ID assumed:` and untagged checks are placed, and that test-human-test.sh is a new file.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `docs/tests/test-human-test.sh` does not exist.
- `sprintbias_plan_human_checks` (lib.sh ~3176) prints a flat list: the plan's own items first, then members in member-id order; no opening line, Before you start paragraph or step lines.
- `sprintbias_plan_ensure_human_test` (lib.sh ~3229) appends new checks after the section's last bullet (`_sprintbias_insert_after`), with no per-tag placement and no New since the last pass step. It already dedupes by exact text and writes nothing on an empty re-run.
- `_sprintbias_items` already skips non-bullet lines that follow a blank line, so blank-separated step lines are not read as checks today; this needs a test.
- crew.sh's plan-close rule (line ~369) and task-creation.md (~246) say nothing about walkthrough order; DOCUMENTATION.md line 35 defines the human test without it.

### Remaining work
- New human test: opening line, fixed Before you start paragraph, one `**N. <task title>.**` step per member that has checks, in dependency order (landed members too), and a final `**N. The whole plan.**` step for the plan's own items.
- Refresh: place a new check after the last line with the same `#ID` tag (`#ID assumed:` shares it; untagged after the last untagged check), else under **New since the last pass.**; never reorder or reword; no write when nothing is new; old flat human tests are refreshed in place.
- Tests in `docs/tests/test-human-test.sh`: create, refresh twice, old flat file, hand-arranged file, step lines and paragraph never read as checks, `- fail:` filing unchanged.
- Orcha plan-close rule and `ai/task-creation.md`: arrange as a walkthrough, keep check text and tags, one action and what you see per line; check the prompt text in `test-crew.sh`.
- DOCUMENTATION.md glossary line; CHANGELOG bullet; `./sprint.sh validate --commands` and `bash docs/tests/run-all.sh` pass.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: A new plan human test is now laid out as one walkthrough (opening line, Before you start paragraph, one numbered step per member task in dependency order, the plan's own checks last), and a refresh adds new checks beside their task's checks or under a final New since the last pass step without moving any line.

Tests run: `bash docs/tests/test-human-test.sh` (70 pass after the breaker pass), `bash docs/tests/test-crew.sh` (322 pass), `./sprint.sh validate --commands` (pass), `bash docs/tests/run-all.sh` (48 of 48 scripts green).

### Decided
- Decided: the Before you start paragraph reads "Work top to bottom and check each line that works; for each one that does not, add one `- fail:` line under Results below.", because it is #488's wording, already worked by a person.
- Decided: a step title gets a closing period unless it already ends in `.`, `!` or `?`, because a task title usually has none and a doubled period reads as a typo.
- Decided: a refresh with no `## Signoff (human)` heading at all appends one with a New since the last pass step, because a hand-deleted section must not lose new checks.
- Decided: the existing human-test cases in test-promote.sh, test-plan-lifecycle.sh and test-person-only.sh stay where they are, because they test promote, plan start and person work around the human test; test-human-test.sh holds its layout and refresh.
- Decided: `promote plan:N` prints the whole Signoff body as before, step lines included, because the person then sees the same walkthrough in the terminal.

### Assumptions
- A person working a fresh plan's human test top to bottom never scrolls back for a setup step once the orcha has rewritten Before you start (the Signoff check above).

### Edges found
- refresh: a wrapped check (continuation line) — a new check lands after the continuation, not between the two lines; tested.
- refresh: a ticked `- [x]` check still anchors its tag and is not re-added; tested.
- refresh: a check reworded in the human test only — the source text is re-added right after it (expected by the text-match rule; the docs now say reword at the source task); tested.
- order: a dependency cycle keeps the plan's member list order instead of looping; tested.
- refresh: an editor that trims trailing whitespace on save made a check whose source line ends in a space read as new, so every refresh re-added it; `_sprintbias_items` now drops trailing whitespace; tested.
- refresh: a human test saved with CRLF line ends re-added every check on each refresh; the same trim drops the `\r`; tested.
- refresh: a step line written right under a check, with no blank line (an agent arranging at plan close), was glued onto that check, so it read as new and was re-added, and a new check landed under the wrong step; a bold line at the margin now always ends the check above it, in both the reader and the placer; tested.

**Breaker**: 9 cases tried · 3 fixed · 0 filed · $0.92

### Files changed
docs/sprintbias/lib.sh
docs/sprintbias/scripts/crew.sh
docs/sprintbias/ai/task-creation.md
DOCUMENTATION.md
docs/tests/test-human-test.sh
docs/tests/test-crew.sh
CHANGELOG.md

**Proof**: 2026-10-25 · bash docs/tests/test-human-test.sh · bash docs/tests/test-promote.sh · bash docs/tests/test-plan-lifecycle.sh · bash docs/tests/test-person-only.sh · bash docs/tests/test-crew.sh · ./sprint.sh validate --commands · pass
