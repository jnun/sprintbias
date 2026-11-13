# Idea: super newb get started

**Status:** READY
**Created:** 2026-10-22

---

## Phase 1: The Spark

An executive with nothing but an idea, or a project manager used to point and
click tools, should be able to say what they want and get a first real
deliverable. Today SprintBias expects a developer at a terminal who already
knows the difference between an idea, a feature, a task and a plan.

---

## Phase 2: The Problem

**Who has this problem:** People who own the outcome but not the toolchain:
executives, founders, non-technical project managers, agency clients. They
arrive with a scratchpad of notes, Google Docs, Word docs, a PDF brief, sample
code someone sent them, or just a sentence.

**How you know it's real:** Walking the current path as this person, they stall at
every step. They have to install a terminal tool and then pick between `newidea` and
`newfeature`. The idea session talks in coach jargon (Bet, Landscape,
pre-mortem, divergent). It asks them for answers they don't have. It ends with a
checklist of "gates not met" and homework (`newfeature`, `newtask`). Their
existing documents have no way in at all.

**What they do today:** Hand the idea to a developer or an agency and wait, or
paste fragments into a chat assistant and get a one-off answer that never
turns into a project.

**Cost of doing nothing:** SprintBias only works for people who already know how
to run a software project. The people with the most ideas and the least time
never get in, and nothing they bring becomes a plan that ships.

---

## Phase 3: The Landscape

**Prior art / existing solutions:** Chat assistants (good at talking, but nothing
gets filed). Point-and-click PM tools (boards with nothing behind them; someone
still has to write every ticket). Agency discovery workshops (thorough, slow,
expensive).

**What's been tried:** In SprintBias: `newidea` (eight-phase Q&A), `newfeature`
(spec Q&A), `chat` (task and plan definition), `profile` (project map). Each one
is solid for a developer. None of them takes in files, none of them drafts
first, and none of them links one step to the next.

**What's different here:** The AI already runs the whole pipeline: define, plan,
build, test, land. A newcomer needs one front door into that pipeline, in their
own words, with their own files, ending at something they can see.

---

## Phase 4: The Brainstorm

1. **The obvious approach:** A guided `./sprint.sh start` session: bring your
   files, talk it through, get an outline and a first plan.
2. **The lazy approach:** A section in GETSTARTED.md that says "open Claude and
   tell it your idea" and leaves the rest to the agent.
3. **The ambitious approach:** A web or desktop UI over the folders, with
   drag-and-drop files and a board.
4. **The weird one:** No command at all. The installed instruction files teach any
   AI chat to notice "I have an idea" and run the flow in place.

---

## Phase 5: The Bet

**The bet:**

> We believe one plain-language front door, which takes in a person's own files and
> notes, drafts the outline for them, and ends with one smallest-win plan, will
> get a non-technical owner from "here's what I want" to a real deliverable
> fast, because the AI already does every step after definition and the only
> missing piece is the way in.

**Core insight (why this approach over the others):** Approaches 1 and 4 together.
One protocol file (`ai/start.md`) is the flow. `./sprint.sh start` runs it in a
new session, and an agent already in a chat (the Claude desktop app is the
nearest thing to point and click) runs the same file in place. No UI to build,
and the chat window is the interface they already know.

---

## Phase 6: The Stress Test

**Pre-mortem (it failed — why?):**

- The person still had to touch a terminal to install, and stopped there.
- The session asked twenty questions before showing anything, and they left.
- The outline was fine, but the first plan was too big, so nothing visible
  shipped for days.
- A Word or Google doc came in garbled and the outline was built on noise.
- An empty project had no stack, and the agent stopped to ask about frameworks.

**Assumptions you're making:**

- They can open Claude Code (desktop or terminal) in a folder.
- Most of their files are .docx, Google Docs exports, PDF, plain text, images of
  notes, or code.
- A first win can almost always be small: a clickable page, a working form, a
  script that does the one thing.

**Dependencies (what this requires first):**

- Existing pipeline: `newfeature`, `newtask`, `newplan`, `plan start`, `work`.
- A converter for .docx / .odt / .html that runs with no AI (standard-library
  Python). Claude reads PDF and images itself.

**Your response (how does the bet survive these?):**

- Draft first: one sentence in, a whole outline back, then only the questions
  that change the answer, each multiple choice with a suggested pick.
- The first plan holds only the smallest thing they can see or use. Everything
  else goes to later plans.
- Every converted file keeps its original next to it, and the outline cites
  which source each point came from, so noise is easy to spot.
- In an empty project the AI picks a simple stack, records
  `Decided: X, because Y` in plain words, and keeps going.
- Install friction is a known limit for v1. GETSTARTED gets a "new to this?" path,
  and a one-click install is a later idea.

---

## Phase 7: The Scope

**v1 (the smallest test of the bet):** `./sprint.sh start [files…]` and the same
flow from any AI chat. It brings in files, organizes them into one outline in owner
language, creates features for the big pieces and one smallest-win plan with
READY tasks, and offers to build it now.

**Later (not v1):** One-click install; a web or desktop board; Google Drive
pulled in directly through a connector; a learn demo for `start`; several
plans laid out as a roadmap with dates.

---

## Phase 8: The Handoff

**Features:**

- [ ] Feature: one front door, `./sprint.sh start`, sharing a protocol with any
  AI chat (tasks 477, 482). Tests the bet by being the only way in a newcomer needs.
- [ ] Feature: bring your files (task 478). Tests the bet by taking the person's
  real material, not a blank form.
- [ ] Feature: the owner-level outline (tasks 479, 481). Tests the bet by mapping
  the whole concept in their words.
- [ ] Feature: the smallest win (task 480). Tests the bet by ending at
  something they can see, fast.

Plan: see `docs/plans/` "Start from an idea" (tasks 477–482).
