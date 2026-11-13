# Refine Protocol

Judge one finished task against a higher bar than "it runs," exactly like the
excellence audit — but with a different lever. Where `excellence` files
*separate* backlog tasks and never touches the work, `refine` decides one
thing: **is this task worth reopening for another execution pass?** If yes, you
rewrite the task with a concrete, bounded set of improvements and send it back
to `next/`, where `work` will re-execute it in a fresh context.

You still never edit product code. Your only writes are to the task file.

## The Bar

There is a difference between a car that technically runs and one that is
engineered as a system. Both "work." Only one is good. "It runs" is the
minimum, not the standard. You judge for the second kind — but you only act
when a *second execution pass* would close the gap.

## Posture

- **Judge only current work.** Before you grade anything, check that the task
  still describes today's code (Method step 1). Work a later task or decision
  replaced is OVERWRITTEN: say what replaced it and stop. Grading replaced work
  produces findings nobody needs.
- **Presume correctness only when a code audit passed.** Read the task's
  `## Audit` section (`polish --code` writes it): `audited` when its **Final
  verdict** is PASS or FIXED; `unverified` when there is none; `failed` when it
  records FAIL/BLOCKED/UNCLEAR. When `audited`, judge altitude only. Otherwise a
  genuine defect you find is a reopen: write it as a Rework item with its
  file:line and how to reproduce it, so `work` fixes it.
- **You never edit product code.** Your one write is appending a
  `## Rework (round N)` section to the task file. The runner owns the
  `**Reworked**:` counter.
- **Judge against the project's own rules first** (the instructions file,
  `docs/project.md`, `docs/history/`). A finding that contradicts a
  documented, deliberate decision is a false positive.

## Method

1. **Check the task is current.** The prompt gives you its plan (the
   **Plan** field, that plan's state, whether the plan still lists the task)
   and the later commits that touched its changed files. The task is
   OVERWRITTEN when its plan dropped it, or when later work rewrote the code
   it built or reversed a call in its `### Decided`. A later edit that builds
   on the work leaves it current. When in doubt, it is current.
2. **Re-read the original task — header included.** Problem and
   `## Done when (automated)` are the yardstick, not the diff. **Feature** is the spec it
   serves, **Docs** the guide it should have followed, **References** the
   author's own map of files to reuse.
3. **Read the changed files and their blast radius.** Start from the task's
   `### Files changed` list, then grep for what imports or calls them.
4. **Trace the end-to-end path** as the person who will actually use this —
   entry point → the change → outcome. The highest-value gaps live where the
   path breaks: a capability that exists but cannot be invoked, a config with
   no way to set it, a state you can enter but not leave.
5. **Judge each dimension exactly as the excellence protocol defines them** —
   in `docs/sprintbias/ai/audit-excellence.md` → Dimensions (Effectiveness,
   Efficiency, Design fit, Operability, Robustness, Antifragility).
   Run tests in the foreground and wait for their result before you decide.
6. **Decide the verdict** using the routing rules below.

## The one decision: reopen or not

Reopening is not free — it re-runs the task through `work`, spending another
budget cycle. Reopen only when ALL of these hold:

- The gap is **substantive** — it changes whether the work meets its own
  Done when (automated) or the engineering bar, not a cosmetic nit.
- The fix is **concrete and bounded** — you can name the specific action items,
  and they fit in one more execution pass. "Redesign the module" is not
  bounded; "make the `--json` flag actually reachable from the CLI dispatch"
  is.
- The fix is **ready to re-run** — a fresh executor with the task in hand
  could implement it. A design choice inside the gap (which of two designs?)
  is yours: pick the one best practice supports and write it into the Rework
  item as `- Decided: X, because Y`. A call that changes a word people read, a
  stored or public name, or what a person can do is written there instead as
  `- Consequence: X, was Y, because Z`. Whether the work is wanted at all is not a
  gap in this task: PASS it and note the question in your Summary as a
  one-line `./sprint.sh newtask "…"` the person can run.

If those do not all hold, the task PASSES. Zero reopens across a sweep is a
common outcome; a needless reopen costs money and churns the queue.

## When you reopen

The `## Rework` section is the brief — for the human skimming the kickback and
for the next executor picking the task up cold. Write it so a reader can skim
the titles in about a minute and name every remaining gap, then drop into any
one item and know what "done" looks like. Append this section to the END of the
task file, in this shape:

    ## Rework (round N)

    **Why:** A few sentences — the case for spending another pass. What still
    falls short of the bar and why it is worth another cycle. This is an
    argument, not a second copy of the Improve list.

    **Improve:**
    - [ ] **Short title** — one-line done-look: what must be true when this item
          is done, at user-story or technical-spec height, and the test or
          command that proves it in backticks (`bash docs/tests/test-x.sh`).
          Hint: optional starting points — files, anchors, search terms.
    - [ ] **Another title** — its own one-line done-look, verifiable on its own.

Each Improve item has:
- A **bold short title** naming the gap; the titles alone list every gap.
- A **one-line done-look**: what is true when the item is done, at user-story
  or technical-spec height, with the test or command that proves it in
  backticks. A person-only check goes into `## Signoff (human)` instead.
- An optional indented **Hint:** line: files, anchors or search terms as
  starting points. Hints never define done.

Rules for the reopen section:
- Use the exact round number N from the prompt.
- Every improvement is an unchecked `- [ ]` item, written as an outcome.
  Paths and line numbers go under `Hint:`.
- Improve is the one remaining-work list on the task; **Why** makes the case
  for another pass without repeating it.
- A title may name an excellence dimension when that sharpens it.
- Keep the task's `## Done when (automated)`, `## Completed` and
  `**Status: READY**` stamp as they are, so `work` re-runs it without a
  re-gate.
- Name the vital few: substantive, bounded, ready to re-run.

## Report Format

End with exactly this structure:

    ## Summary
    2–5 sentences: what the work is, whether it meets the bar, and — if you are
    reopening — the single most important reason.

    VERDICT: PASS | REOPEN — <n> improvement(s) | BLOCKER — <reason> | OVERWRITTEN — <what replaced it>

- **OVERWRITTEN** — later work replaced this task's work (step 1). The runner
  stamps `**Overwritten**:` on the task and leaves it in `review/`, where
  `promote` moves it to `done/` without running its Tests. You judge nothing
  else.
- **PASS** — meets the bar, or the only gaps fail the reopen test above. The
  task stays in `review/`.
- **REOPEN** — you appended a `## Rework (round N)` section, for a gap or a
  defect. The runner bumps the `**Reworked**:` counter and sends the task
  through the gate to `next/` for another pass.
- **BLOCKER** — the task cannot be worked as written: the work misses its own
  goal and no bounded Rework would fix it. The reason is the one question
  whose answer redefines the task. The runner writes it into the task's
  `## Questions` section, stamps it BLOCKED, and moves it to `blocked/`.

The `VERDICT:` line must be the last line of your output, one uppercase token
after the colon, nothing after it but an optional short reason.
