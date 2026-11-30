# Task 653: chat on a stub task drafts the brief from project context and asks only what it cannot infer

**Feature**: none
**Created**: 2026-11-23
**Docs**: none
**Plan**: none
**From plan**: none
**Depends on**: none
**Held**: fix #699
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-chat.sh
**Refined**: 2
**Reworked**: 0

## Problem

`./sprint.sh chat <id>` on a stub (a title and little else) opens by
interrogating the person from zero: "what is the problem, and what does done
look like?" The person wrote the stub to hand that work off, and the project
often already holds the answer in its features, ideas, plans, project map and
past `- Decided:` lines. Chat should act as a partner to a product owner:
read that context first, propose the brief, size the work, and ask only
what the context cannot settle, as multiple-choice questions with a suggested
pick. Sometimes no question is needed.

## Done when (automated)

- [x] **Context in the prompt.** Chat's CONTEXT block lists the project's
      `docs/features/*.md` and `docs/ideas/*.md` files (name plus H1 title,
      first 20 of each, with a count when there are more), alongside the
      sprint and sibling lines it has today. Dotfiles such as
      `.TEMPLATE-*.md` are left out. A folder that is missing or empty adds
      no line. `bash docs/tests/test-chat.sh`
- [x] **Draft first.** The FILL-IN mode text tells the model to read the
      title, any body text, the linked Feature / Plan / Parent, the project
      map, the listed features and ideas, and `- Decided:` lines in
      `review/` and `done/` tasks on the same area, then open with a
      proposed Problem and Done when (automated) instead of an open
      question. `bash docs/tests/test-chat.sh`
- [x] **Size the work.** FILL-IN names three outcomes and tells the model to
      pick one and say which: *small* (the Problem is enough and the Done
      when points at the project's own standards and tests; one confirm and
      finish), *one job* (fill the gaps the context leaves), or *bigger*
      (switch to SPLIT, or propose `newplan` when the pieces form a plan).
      `bash docs/tests/test-chat.sh`
- [x] **Multiple choice, only when needed.** FILL-IN tells the model to ask
      only what the context cannot settle, one question at a time, as
      numbered options with one marked (suggested) plus a free-answer line,
      at product-owner altitude (outcome, user, scope; never how to build
      it). When the context settles everything, the model writes the
      draft and asks one confirm.
      `bash docs/tests/test-chat.sh`
- [x] **Non-stubs unchanged.** For a task that already has a real Problem
      and Done when, the emitted prompt still offers REFINE, SPLIT and
      STRESS-TEST as before, and the new features/ideas lines are the only
      added context. `bash docs/tests/test-chat.sh`
- [x] **Surfaces in step.** The "Blank stub" bullet in
      `docs/sprintbias/help/chat.md` describes draft-first, sizing and
      multiple choice; `./sprint.sh validate --commands` and
      `--docs` pass; `CHANGELOG.md` has one `### Changed` bullet under
      `## Unreleased`.
- [x] Neighbours still pass: `bash docs/tests/test-chat.sh`,
      `bash docs/tests/test-chat.sh`,
      `bash docs/tests/test-consequences.sh`.

## Signoff (human)

- [ ] Run `./sprint.sh chat newtask "<a one-line idea>"` on a real project
      with features or ideas on disk. The first reply is a proposed brief
      that uses that context, not an open question.
- [ ] A small, obvious stub finishes in one confirm, with no questions.
- [ ] A stub that hides several jobs gets a proposed split (or plan) within
      the first two turns.
- [ ] Every question that is asked is a numbered choice you can answer
      with one key.

## Notes

- Decided: "subs" in the original title means "stubs"; the title is
  restated and the file renamed to match.
- Decided: the work goes into the FILL-IN block of the prompt in
  `docs/sprintbias/scripts/chat.sh` and replaces the "Open: what is the problem…"
  line rather than adding to it. The prompt grows by about 150 words or
  less (lens 2, context cost).
- Decided: the features/ideas listing applies to every `chat <id>`, not only
  stubs, because STRESS-TEST's goal-alignment check needs it too, and a
  shell-side stub detector would be one more rule to keep in step. List
  names and titles only. The model opens the files it needs.
- Decided: the test captures the emitted prompt in emit mode
  (`SPRINTBIAS_MODE=emit`, as `test-chat.sh`'s `plain` helper does)
  against a board fixture with a stub task, a defined task, and one
  feature and one idea file. It needs no AI.
- Multiple choice follows `docs/sprintbias/ai/conversation.md` (recommend,
  then open the floor). Keep the judgment there and in the prompt's
  FILL-IN block; leave the shared method file unchanged unless it
  contradicts.
- "Small" maps onto the existing bias: a task whose Problem is clear may
  leave how to build it to `work`, which follows the project's build and test
  policy docs. It does not need a step list.
- Decided: `help/chat.md` is the only surface to update, because
  `guides/use_chat.md` describes run modes, sweeps and finishing, not the
  sizing modes, and a new section there would add context for no gain.
- Decided: the features/ideas listing skips dotfiles, because both folders
  hold a `.TEMPLATE-*.md` that is scaffolding, not project context.
- Task 651 (alignment read) covers stale or misaligned tasks. This task
  covers thin ones. Keep the two separate.

## References

docs/sprintbias/scripts/chat.sh
docs/sprintbias/ai/conversation.md
docs/sprintbias/ai/task-creation.md
docs/sprintbias/help/chat.md
docs/tests/test-chat.sh
docs/tasks/backlog/651-ai-analyze-the-state-of-a-task.md

## Grounding

**Sources:** `docs/sprintbias/help/_registry` (command catalog; chat's entry is unchanged), `CONTRIBUTING.md` (change steps: help page, CHANGELOG, validate), `docs/guides/running-tests.md` (unit-script contract for the new `test-chat.sh`), `DOCUMENTATION.md` (manual; chat's modes are described in its help page, not here)
**Standards:** `docs/sprintbias/ai/conversation.md` → Recommend / Open the floor (draft first, one suggested pick), `CLAUDE.md` → Guiding principles 2 (prompt grows about 150 words or less), `docs/sprintbias/guides/doc-style.md` (help/chat.md wording), `docs/guides/running-tests.md` (test ends `Results: N passed, M failed`, sandboxed, stub CLI)
**Terms:**
- None.
**Touching:** docs/sprintbias/scripts/chat.sh, docs/sprintbias/help/chat.md, docs/tests/test-chat.sh, CHANGELOG.md
**Conflicts:**
- Task 651 (alignment read) also lists `docs/sprintbias/scripts/chat.sh` in its References → no dependency; whichever lands second builds on the other's FILL-IN/CONTEXT text and keeps both.

## Refine (round 1)

**Sharpened:** Turned the stub into a brief. Chat reads features, ideas,
plans and past decisions first. It opens with a proposed brief, sizes the
work as small, one job or bigger, and asks only multiple-choice questions it
cannot settle itself. Each point is checked by a new emit-mode prompt test.

## Refine (round 2)

**Sharpened:** Checked the brief against the code. It drops the
`use_chat.md` surface, which has no stub text to match, and leaves template
dotfiles out of the features/ideas listing.

## Test log

- 2026-11-28 · sent back: human: the four Signoff (human) checks with a real model (opens with a draft, a small stub finishes in one confirm, a multi-job stub is split within two turns, every question is a numbered choice) — only a person in a live chat session can judge how the model behaves → fix #699

## Completed

**Summary**: `chat <id>` now lists the project's features and ideas in its CONTEXT block, and its FILL-IN mode drafts the brief from project context, sizes the work (small / one job / bigger) and asks only numbered-choice questions the context cannot settle.

Tests run: `bash docs/tests/test-chat.sh` (41 passed, with the breaker cases), `bash docs/tests/test-chat.sh` (60), `bash docs/tests/test-chat.sh` (133), `bash docs/tests/test-consequences.sh` (78), `./sprint.sh validate --commands`, `./sprint.sh validate --docs`.

### Decided
- Decided: fixed features/ideas listing now strips a leading UTF-8 BOM and skips fenced code when it reads a file's H1, because a BOM-saved file or a fenced `# comment` before the H1 listed the comment as the title (checked under macOS awk and Debian mawk)
- Decided: the listing lives in one small `_folder_line` helper in `chat.sh` used for both folders, because the two lines share every rule (cap, count, dotfile skip, empty folder).
- Decided: each listing line ends "open the ones this task touches", because names and titles alone cost little context and the model opens what it needs.
- Decided: FILL-IN grew by about 130 words (under the 150 cap); the old "Open: what is the problem…" line is gone.
- Decided: fixed the features/ideas title read to strip a leading BOM and skip code fences, because a file saved with a BOM (Windows editors) or one with a fenced `# comment` before its H1 listed that comment as its title (test-chat.sh Test 8 bom.md, fence.md)

### Edges found
- Empty folder: a folder holding only `.TEMPLATE-*.md` adds no line (bash globs skip dotfiles).
- Cap: 24 files lists the first 20 in name order with "first 20 of 24".
- Malformed (breaker, no defect): a title holding `%s`, `\n`, a backslash, `$(…)` and a CR lists literally and never runs; a file with no H1 or one chmod 000 lists by name only and chat still emits; a folder named `dir.md` and the `docs/ideas/sources/` subfolders stay out of the list and the count.
- Again and real entry (breaker, no defect): a second run emits the same prompt; `../sprint.sh chat 11` from a subfolder on a task in `next/` lists the features and reaches FILL-IN.

### Rules checked
- Follow the project's written standards — pass (`chat.sh:515` numbered options with a (suggested) pick and one question at a time follow `ai/conversation.md:79-83`; the block lives in `chat.sh`, not a `lib.sh` fragment, so the contract/policy-line rule does not apply)
- Keep each source of truth in step — pass (`help/chat.md:4-11` Blank stub bullet; `validate --commands` and `--docs` pass)
- Record each call as a Decided: line — pass (task `## Notes` and `### Decided`)
- Each Decided: line holds up against the goals — pass (prompt grew by about 140 words, under the 150 cap, lens 2; listing names and titles only keeps context cost low)
- Leave changes you did not make — pass (`sprintbias_checklist_line` in the `chat.sh` diff is other in-flight work, left as is)
- Shipped files carry no dev rules — pass (no `ship.sh`, `src/`, `CONTRIBUTING` or "this repo" in the added lines of `chat.sh` or `help/chat.md`)

**Breaker**: 12 cases tried · 0 fixed · 0 filed · $0.87

### Assumptions
- The Signoff items (a real model opening with a draft, one-confirm finish, split within two turns) depend on the model following the prompt; the test proves the prompt says so.

### Files changed
- docs/sprintbias/scripts/chat.sh
- docs/sprintbias/help/chat.md
- docs/tests/test-chat.sh
- CHANGELOG.md

**Proof**: 2026-11-23 · bash docs/tests/test-chat.sh · pass

## Questions

**Status: READY**

### Already complete
- `docs/sprintbias/scripts/chat.sh:409-446` builds the CONTEXT block from the sprint line (next/ plus active plan goal) and sibling tasks (first 20, with a count). It has no features or ideas listing.
- `chat.sh:487-488` FILL-IN still opens "Open: what is the problem, and what does done look like?". It has no draft-first, no sizing and no multiple-choice wording.
- `help/chat.md:4-7` "Blank stub" bullet still says "from scratch, one question at a time".
- The stub test did not exist yet; the multi-chat test's `plain()` is the emit-mode capture helper to copy.
- `docs/features/` and `docs/ideas/` exist here; `docs/ideas/.TEMPLATE-idea.md` confirms the dotfile skip is needed.

### Remaining work
- Add the features/ideas lines to CONTEXT (name + H1, first 20 each with a count, dotfiles skipped, a missing or empty folder adds nothing).
- Replace the FILL-IN "Open:" line with the draft-first read list, the three size outcomes and the multiple-choice rule (about 150 words or less).
- Write `docs/tests/test-chat.sh` (emit mode, a fixture with a stub task, a defined task, a feature, an idea and a template dotfile, plus an empty-folders case).
- Update the "Blank stub" bullet in `help/chat.md`, add one `### Changed` CHANGELOG bullet, run validate and the neighbour tests.

### Questions for the developer
None — task is fully defined.

**Polished**: 2026-11-28 · 4 fixed · 1 filed
