# Task 744: The manual names the file system as the source of truth

**Feature**: none
**Created**: 2026-12-01
**Plan**: 49
**From plan**: none
**Depends on**: none
**Dependents**: 750
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-docs.sh, docs/tests/test-manual-lean.sh, docs/tests/test-learning-demos.sh
**Refined**: 0
**Reworked**: 0

## Problem

The manual's rule says "Its folder is its status" without naming the rule behind it, and the learn demo says "git always knows where work stands". Each treats git as the record of the work. The file system is the source of truth; git is the person's record, kept by hand or automated. The framework keeps git informed of its own moves and deletes (`git mv SRC DEST || mv SRC DEST`, `git rm PATH || rm PATH`) and does nothing else in git: it never stages a new file, commits, stashes, restores from git, or decides state from git, so it never makes a mess of the person's work or trusts a narrator that can be behind the files.

## Done when (automated)

- [x] `DOCUMENTATION.md` "How it works" item 2 opens **The file system is the source of truth.**, says a task's folder is its status and moving the file changes it, and says who does what with git: the person uses git as they like, by hand or automated; agents work from the files and leave git alone, apart from passing their own moves and deletes on (`git mv || mv`, `git rm || rm`); an agent does other git work when the person asks; agent rule 1 keeps `git mv SRC DEST || mv SRC DEST`. `docs/tests/test-manual-lean.sh` gains a check for the item 2 heading and still passes its 2,500-word and never-line budgets (`bash docs/tests/test-manual-lean.sh`, `bash docs/tests/test-docs.sh`)
- [x] The learn demo (`docs/sprintbias/learning/example.py` docstring ~6 and outro ~158) says the folder is the status; `docs/tests/test-learning-demos.sh` gains a check that the demo no longer says git knows the status or where work stands (`bash docs/tests/test-learning-demos.sh`)
- [x] `CONTRIBUTING.md` (Tracking our own work) and `docs/project.md` (**Patterns:** line) each state the rule in one line: the files are the source of truth, the framework moves and deletes through git when present (`git mv || mv`, `git rm || rm`) and leaves staging and commits to the person (`bash docs/tests/test-docs.sh`)

## Signoff (human)

- Read "How it works" in `DOCUMENTATION.md`: a new user sees that git is theirs, agents work from the files, and an agent does more in git only when asked.

## Notes

- Consequence: the manual's item 2 reads "The file system is the source of truth", was "Its folder is its status", because that is the rule the whole product rests on and folder-as-status is one case of it.
- Decided: moves stay `git mv SRC DEST || mv SRC DEST` and deletes `git rm PATH || rm PATH`, because git follows the person's files through renames and removals; new files stay untracked for the person to add.
- Decided: users stay free to automate commits; the rule binds only what the framework does.
- Decided: item 2 states the split in three parts (the person uses git; agents stick to the files; an agent works in git when the person asks), because that is the whole rule and each part is a positive instruction.
- Decided: `GETSTARTED.md` keeps git as required, because people clone the project with git and commit and track their work in it; the rule limits only what the framework does in git.
- Decided: item 2 states the git part positively (what SprintBias does, what stays the person's) instead of a "never stages, commits, or reads state" list, because CLAUDE.md lens 4 asks for positive instruction and `test-manual-lean.sh` caps never-lines at 2.
- Decided: the manual is at 2,492 of its 2,500-word budget, so the longer item 2 is paid for by trimming words elsewhere in the manual, keeping the budget instead of raising it, because pruning is a feature (CLAUDE.md lens 2).
- Decided: the demo keeps its `git status --short` and `git diff` beats (~141, ~145), because they show the person's own review with git, which the rule leaves theirs.
- Decided: this task states the rule only; the code that still stages, stashes or reads git history is 745-749's work, and the docs need not wait for it, so **Depends on** stays none.

## References

- DOCUMENTATION.md (## How it works, ## Rules for AI agents rule 1), CONTRIBUTING.md (## Tracking our own work)
- docs/project.md (**Patterns:** line)
- docs/sprintbias/learning/example.py
- docs/tests/test-manual-lean.sh, docs/tests/test-learning-demos.sh, docs/tests/test-docs.sh
- install.sh (tarball install, no git needed)

## Grounding

**Touching:** DOCUMENTATION.md, CONTRIBUTING.md, docs/project.md, docs/sprintbias/learning/example.py, docs/tests/test-manual-lean.sh, docs/tests/test-learning-demos.sh, CHANGELOG.md

**Sources:** `DOCUMENTATION.md` (Manual: product manual for users' projects), `CONTRIBUTING.md` (Contributing: repo map and change steps), `docs/project.md` (project map, Patterns line), `docs/guides/running-tests.md` (Tests: test ladder)
**Standards:** `docs/sprintbias/guides/doc-style.md` → plain, positive doc prose; `CLAUDE.md` → Guiding principles (lens 2 context cost, lens 4 instruct positively); `CONTRIBUTING.md` → Making a change step 4 (one CHANGELOG bullet under ## Unreleased, ### Changed)
**Terms:**
- **source of truth** — None. (the manual's glossary has no entry; the item 2 heading defines it in place)
**Conflicts:**
- The task's original item 2 wording ("never stages a new file, commits, or reads state from git") against CLAUDE.md lens 4 and the manual's never-line cap → state it positively (Decided above).
- The longer item 2 against the manual's 2,500-word budget (2,492 now) → trim elsewhere to stay within it (Decided above).
- `docs/sprintbias/guides/build.md` ## Docs in step files a project-map change as a Doc follow-up, but this task names the `docs/project.md` Patterns line in its scope → edit that one descriptive line in place, because the plan owner put it in scope and it only restates the rule this task writes.
- Polish still requires git today (`docs/sprintbias/scripts/polish-lib.sh:39`) → 746 removes that; the manual states the target rule now.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `DOCUMENTATION.md:21` still reads "**Its folder is its status.** Move the file to change status."; rule 1 (`:54`) already keeps `git mv SRC DEST || mv SRC DEST`.
- `docs/sprintbias/learning/example.py:6-7` ("so git already knows the status") and `:158` ("so git always knows where work stands") remain.
- `CONTRIBUTING.md` and `docs/project.md:8` (Patterns) name `git mv || mv` but not the source-of-truth rule.
- None of the three named tests checks this wording yet.

### Remaining work
- Rewrite item 2 in `DOCUMENTATION.md` positively and trim the manual back to 2,500 words or fewer.
- Reword the demo docstring and outro line in `example.py`.
- Add the one-line rule to `CONTRIBUTING.md` and the `docs/project.md` Patterns line.
- Add the wording checks to `test-manual-lean.sh` and `test-learning-demos.sh`; add a CHANGELOG `### Changed` bullet.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The manual's How it works item 2 now reads "The file system is the source of truth" and states the git split (git is the person's; agents work from the files, pass on only their own moves and deletes, and do more in git when asked); the learn demo, CONTRIBUTING.md and the project map say the same, and two tests guard the wording.

Tests run: `bash docs/tests/test-manual-lean.sh` (116 pass), `bash docs/tests/test-learning-demos.sh` (26 pass), `bash docs/tests/test-docs.sh` (no drift), `bash docs/tests/test-run-journal.sh` (76 pass, it checks the manual's journal line), `bash docs/tests/test-commands.sh` (pass).

### Decided
- Decided: fixed manual opening now reads "The files are the state" (was "The filesystem is the state"), and test-manual-lean.sh checks the manual has one spelling plus each part of item 2's git split (Git is yours, git mv, because polish found it
- Decided: fixed the manual's opening now reads "The files are the state" (was "The filesystem is the state"), same word count, and test-manual-lean.sh checks the manual never spells it "filesystem" and that item 2, joined across its wrap, keeps "Git is yours", `git mv || mv`, `git rm || rm` and "when you ask", because the opening's "filesystem" sat beside item 2's "file system" and a regression dropping the delete or ask parts of the rule passed every check
- Decided: fixed rewrapped the new over-long lines in CONTRIBUTING.md (Tracking our own work) and DOCUMENTATION.md (the config set / BUDGET_WORK line) with no change in wording, because they broke the docs' wrap width; the manual stays at 2,500 words
- Decided: fixed test-learning-demos.sh now joins the demo's lines and fails on any "git … knows" wording (case-insensitive), in place of two fixed-string greps, because the original docstring wrapped "so git / already knows the status" across two lines, so the old per-line check matched 0 times on the very text it guards and a reworded regression ("Git knows the status") also passed
- Consequence: the manual's item 2 reads "The file system is the source of truth", was "Its folder is its status", because that is the rule the whole product rests on and folder-as-status is one case of it.
- Decided: item 2 names the split in one positive sentence (git is yours; agents work from the files, pass on only their own moves and deletes, and do more in git when you ask), because lens 4 asks for positive instruction; the manual keeps 0 never-lines.
- Decided: the manual stays at exactly 2,500 words by trimming repeats: the top pointer line (help/status named once), the SPRINTDOCUMENTATION note, the journal line (keeps "listed beside `sprintbias_journal`", which test-run-journal.sh checks), the config-file sentence, the crew guide pointer folded into its `help crew` parenthesis, the readiness-check aside in `Depends on`, and the budget-cap resume sentence in The pipeline (the Folders table already says `next/` holds work paused at its budget cap).
- Decided: the demo outro reads "the folder is the status, so ls shows where work stands", because it matches the manual's opening ("an agent reads `ls` and knows everything").
- Decided: test-manual-lean.sh also checks that rule 1 keeps `git mv SRC DEST || mv SRC DEST`, because the Done when names it as kept.

### Edges found
- Wrapping: a manual line wrap can split a phrase another test greps for (test-run-journal.sh's "listed beside `sprintbias_journal`"); rewrapped to keep it on one line.

### Files changed
- DOCUMENTATION.md
- CONTRIBUTING.md
- docs/project.md
- docs/sprintbias/learning/example.py
- docs/tests/test-manual-lean.sh
- docs/tests/test-learning-demos.sh
- CHANGELOG.md

**Proof**: 2026-12-02 · bash docs/tests/test-manual-lean.sh && bash docs/tests/test-learning-demos.sh && bash docs/tests/test-docs.sh · pass

**Breaker**: 12 cases tried · polish


**Polished**: 2026-12-02 · 10 fixed · 0 filed
