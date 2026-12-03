# Task 622: Human test for plan 36: Start from an idea: a newcomer goes from what they want to a first small win

**Owner**: human
**Created**: 2026-11-18
**Plan**: none
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 36 on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when `./sprint.sh plan check 36` reads
review (earlier is fine; what you find feeds the agents sooner).
When you finish this test, close the plan: `./sprint.sh ship plan:36`.

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Work top to bottom and check each line that works; for
each one that does not, add one `- fail:` line under Results below.

**1. start: one front door from what you want to a first small win.**

- [ ] #477: Run `./sprint.sh start` in an empty folder, say one sentence about an idea, and see a full draft before the second question.
- [ ] #477 assumed: A real Claude Code or Grok Build session follows `ai/start.md` and drafts before it asks (the Signoff check).

**2. import-doc.py turns Word, ODT, HTML, RTF and text files into project .md files, keeping the originals.**

- [ ] #620: Bring in a real Word doc (with a multi-paragraph table cell) and a real Google Docs export, and read the `.md` versions: nothing important is missing.
- [ ] #620 assumed: Headings in documents that only fake them with big bold text (textutil/TextEdit output) come in as plain paragraphs; real Word and Google Docs exports use heading styles, which the signoff check confirms.

**3. Idea and feature outlines speak owner language.**

- [ ] #481: Read a fresh idea template and feature template as a non-engineer: no heading needs translating.

**4. start brings in Word, Google Docs, PDF, notes and code as project files.**

- [ ] #478: Run `./sprint.sh start` with a real Word doc and a Google Docs export, then drop a PDF in mid-session: the AI names what came in and uses all three in its first draft.
- [ ] #478 assumed: A real Google Docs export (`.docx` from File, Download) converts like the minimal `.docx` the test builds; the human signoff checks a real one.

**5. start turns scattered notes into one owner-level outline.**

- [ ] #479: Give it a messy notes file and two docs that disagree. The outline reads like your idea, every conflict shows up, and the questions are ones you can answer.

**6. start ends with features and one smallest-win plan, ready to build.**

- [ ] #480: After a session, the first plan is small enough that you'd expect to see something the same day, and the summary makes sense without knowing SprintBias.
- [ ] #480 assumed: A three-task first plan produces something visible the same day (Signoff (human)).

**7. A person in any AI chat who says I have an idea gets the start flow.**

- [ ] #482: In the Claude desktop app, open an installed project, type "I have an idea for a booking page", and watch it follow the start flow without being told the command.
- [ ] #482 assumed: A Claude desktop-app chat opened in an installed project reads `CLAUDE.md`, follows its pointer to the manual, and reaches the trigger (the Signoff (human) check proves it).

**8. The whole plan.**

- [ ] Bring in one Word doc, one Google Docs export and a notes file with `./sprint.sh start notes.txt brief.docx gdoc-export.docx`.
- [ ] Every question can be answered with one letter.
- [ ] Say yes to "Build it now?" and get something you can open or click.

**New since the last pass.**

- [ ] #626: Import a real Word file that has a text box (made in Word or Pages) and confirm its text shows once in the .md.
- [ ] #626 assumed: Real Word and Pages files store text boxes the way the fixture does (`w:txbxContent` under `mc:Choice` and `mc:Fallback`); the Signoff checks one.
- [ ] #661: Resume one of your ideas naming a file path that does not exist: the AI says in one line that nothing came in and asks you to drop the files in again, instead of describing files from the idea's folder as new.

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh ship plan:36 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
