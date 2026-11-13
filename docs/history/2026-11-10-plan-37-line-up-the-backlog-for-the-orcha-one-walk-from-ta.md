# Plan 37: Line up the backlog for the orcha: one walk from task card to plan

**Finished**: 2026-11-10 · **Members**: 3

## Goal

A person walks the whole backlog in one `chat backlog` session and comes out
with tasks that are clearly defined and grouped into plans an orcha can run.
Each task's card says how old it is, how well it matches today's code, what it
solves, what it changes, and whether it can be worked as written, and it
suggests one key. `[d]` talks a task into shape, `[k]` clears one that is no
longer real, and `[p]` files it into a plan. The walk ends with the plans it
touched and the next command for each, so the step from a defined backlog to a
crew at work happens in the same session.

## Why

Today the sweep's card is a STATUS word and two sentences, so a person opens
every file to judge it, and grouping the survivors means leaving the sweep to
type ids into `newplan`. Crews (the orcha) now run plans on their own, which
makes a clean, grouped backlog the bottleneck. Both members change the same
script and the same test file, so they ship as one ordered pair.

## Decided

- Decided: keep both members in the order #492 then #493, because both edit
  `docs/sprintbias/scripts/chat-folder.sh` and #492 creates
  `docs/tests/test-chat-folder.sh`, which #493 extends; they run in sequence,
  never side by side.
- Decided: the card reads deterministic fields (Created date, age, plan
  membership) from the file in shell and asks the model only for judgments
  (alignment, RELEVANT/OUTDATED, Solves, Impact, WORKABLE/NEEDS UPDATE),
  because shell facts cannot be wrong and every model field needs a fallback.
- Decided: STATUS stays the routing field; the new person-facing lines sit on
  top of it, because `[w]` and the gate already depend on STATUS.
- Decided: prefetching the next card's verdict is part of #492's Done when,
  because waiting up to two minutes per card is the main friction in a
  30-task walk; the prefetch is one card ahead, silent, and discarded when the
  next file changed meanwhile, so a stale verdict never reaches the card.
- Decided: a task belongs to at most one plan through `[p]`; a task already in
  any plan is reported and left alone, because the **Plan** reverse index
  records one primary plan and a silent second membership would drift.
- Decided: the end-to-end walk is the plan's one human check (above), and each
  member keeps only the check specific to its own change, because the two
  member signoffs repeated the same walk.
- Decided: deleted the empty scaffold #491 "review backlog" instead of
  adding it, because this plan's Goal and Signoff already cover reviewing
  the backlog.

## What changed

- #492 — chat backlog card shows age, code alignment score, impact, and workable or needs update: The `chat <folder>` sweep now shows a card per task (Created and age, alignment N/10, RELEVANT/OUTDATED, Solves, Impact, WORKABLE or NEEDS UPDATE, one `(suggested)` key) and fetches the next card's verdict silently in the background while the person reads the current one. (docs/tasks/done/492-chat-backlog-card-shows-age-code-alignment-score-i.md)
- #493 — chat backlog adds a task to a plan and ends with the plans ready for the orcha: `chat <folder>` gained an `[p] Add to plan` key that files a task into an open or new plan through one lib.sh helper, and its end summary names each touched plan's next command. (docs/tasks/done/493-chat-backlog-adds-a-task-to-a-plan-and-ends-with-t.md)
- #494 — Human test for plan 37: Line up the backlog for the orcha: one walk from task card to plan (docs/tasks/done/494-human-test-for-plan-37-line-up-the-backlog-for-the.md)
