# Task 762: Book a free block with name and contact

**Feature**: /docs/features/book-the-room.md
**Created**: 2026-12-02
**Plan**: none
**From plan**: none
**Depends on**: 761
**Dependents**: 763
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-booking-book.sh
**Refined**: 0
**Reworked**: 0

## Problem

A person who finds a free block still has to call or message to take it. This adds a short form on the room page that books a free block right away and shows a confirmation.

## Done when (automated)

- [ ] `POST /api/book` with a name, an email or phone, a date and a free block saves the booking to `booking/data/bookings.json` and returns a confirmation naming the date and block (`bash docs/tests/test-booking-book.sh`)
- [ ] A second booking for the same date and block is turned away with a plain message, and the file keeps one booking for it (`bash docs/tests/test-booking-book.sh`)
- [ ] A missing name or contact, a past date or an unknown block is refused with a message naming the problem (`bash docs/tests/test-booking-book.sh`)
- [ ] After a booking, `GET /api/blocks` for that date shows the block as taken (`bash docs/tests/test-booking-book.sh`)

## Signoff (human)

- [ ] Booking a block from the page feels quick, and the confirmation is clear

## Notes

- Decided: The page is plain HTML, CSS and JavaScript served by a small Python 3 standard-library server (`booking/server.py`), with bookings kept in `booking/data/bookings.json`, because it needs no packages, runs on any computer with python3, and moves to a website as-is.
- Decided: The app lives in `booking/` at the project root, apart from the framework in `docs/sprintbias/`, because this project's map describes the framework and the booking page is separate code.
- Decided: A booking is confirmed at once, with no approval or payment, because you chose instant booking.
- Decided: Saves go through one lock and a write-then-rename, because two people booking the same block at once must not both win.

## References

docs/ideas/booking-page.md

**Touching:** booking/server.py, booking/static/index.html, docs/tests/test-booking-book.sh

<!-- sb:hint  The readiness check adds ## Grounding here. Keep one line in it
     current with the files you expect to change, for example
     **Touching:** src/auth/login.ts, src/auth/session.ts -->

<!-- sb:hint  After work only: copy these headings to column 0 (indented so an
     unworked task reads unfinished), then run ./sprint.sh proof <id> "<test>".

       ## Completed

       **Summary**: <one plain sentence: what changed>

       ### Files changed
       <one repo-relative product path per line>

       ### Decided
       - Decided: X, because Y

       ### Assumptions
       ### Doc follow-ups
-->

<!-- sb:hint
AI: task-writing guidance is in docs/sprintbias/ai/task-creation.md
-->
