# Task 622: Human test for plan 36: Start from an idea: a newcomer goes from what they want to a first small win

**Owner**: human
**Created**: 2026-11-18
**Plan**: 36
**Depends on**: none
**Tests**: none

## Problem

Agents built plan 36 on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when `./sprint.sh plan check 36` reads
review (earlier is fine; what you find feeds the agents sooner).

## Signoff (human)

Work top to bottom: each step sets up the next.

**Before you start.** Work top to bottom and check each line that works; for
each one that does not, add one `- fail:` line under Results below.

**1. start: one front door from what you want to a first small win.**

- [ ] #477: Run `./sprint.sh start` in an empty folder, say one sentence about an idea, and see a full draft before the second question.

**2. import-doc.py turns Word, ODT, HTML, RTF and text files into project .md files, keeping the originals.**

- [ ] #620: Bring in a real Word doc and a real Google Docs export, and read the `.md` versions: nothing important is missing.

**3. Idea and feature outlines speak owner language.**

- [ ] #481: Read a fresh idea template and feature template as a non-engineer: no heading needs translating.

**4. start brings in Word, Google Docs, PDF, notes and code as project files.**

- [ ] #478: Run `./sprint.sh start` with a real Word doc and a Google Docs export, then drop a PDF in mid-session: the AI names what came in and uses all three in its first draft.

**5. start turns scattered notes into one owner-level outline.**

- [ ] #479: Give it a messy notes file and two docs that disagree. The outline reads like your idea, every conflict shows up, and the questions are ones you can answer.

**6. start ends with features and one smallest-win plan, ready to build.**

- [ ] #480: After a session, the first plan is small enough that you'd expect to see something the same day, and the summary makes sense without knowing SprintBias.

**7. A person in any AI chat who says I have an idea gets the start flow.**

- [ ] #482: In the Claude desktop app, open an installed project, type "I have an idea for a booking page", and watch it follow the start flow without being told the command.

**8. The whole plan.**

- [ ] Bring in one Word doc, one Google Docs export and a notes file with `./sprint.sh start notes.txt brief.docx gdoc-export.docx`.
- [ ] Every question can be answered with one letter.
- [ ] Say yes to "Build it now?" and get something you can open or click.

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh promote plan:36 files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
