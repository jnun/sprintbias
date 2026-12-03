# Task 763: Password-protected bookings list

**Feature**: /docs/features/your-bookings-list.md
**Created**: 2026-12-02
**Plan**: none
**From plan**: none
**Depends on**: 762
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-booking-list.sh
**Refined**: 0
**Reworked**: 0

## Problem

You need to see who has the room and when, and no one else should see people's names and contacts. This adds a private bookings list behind a password.

## Done when (automated)

- [ ] `GET /bookings` without the password asks for it and shows no booking details (`bash docs/tests/test-booking-list.sh`)
- [ ] With the password set in `BOOKING_PASSWORD`, `GET /bookings` lists every booking's date, block, name and contact, soonest first (`bash docs/tests/test-booking-list.sh`)
- [ ] With `BOOKING_PASSWORD` unset, the server refuses to show the list and says how to set it (`bash docs/tests/test-booking-list.sh`)

## Signoff (human)

- [ ] Your bookings list is easy to read and shows what you need to know

## Notes

- Decided: The page is plain HTML, CSS and JavaScript served by a small Python 3 standard-library server (`booking/server.py`), with bookings kept in `booking/data/bookings.json`, because it needs no packages, runs on any computer with python3, and moves to a website as-is.
- Decided: The app lives in `booking/` at the project root, apart from the framework in `docs/sprintbias/`, because this project's map describes the framework and the booking page is separate code.
- Decided: The password comes from the `BOOKING_PASSWORD` setting when the server starts, because it keeps the password out of the code.

## References

docs/ideas/booking-page.md

**Touching:** booking/server.py, booking/static/bookings.html, docs/tests/test-booking-list.sh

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
