# Task 761: Room page shows the view and free blocks for a date

**Feature**: /docs/features/room-page.md
**Created**: 2026-12-02
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: 762
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-booking-room.sh
**Refined**: 0
**Reworked**: 0

## Problem

People who want to book the room have no page to see it or know when it's free. This gives them one web page with the room, a photo of its cool view, and the free and taken blocks (9–12, 1–4, 6–9) for the date they pick.

## Done when (automated)

- [ ] `python3 booking/server.py` starts a server and `GET /` returns the room page with its photo and a date picker (`bash docs/tests/test-booking-room.sh`)
- [ ] `GET /api/blocks?date=YYYY-MM-DD` returns the three blocks, each marked free or taken from `booking/data/bookings.json` (`bash docs/tests/test-booking-room.sh`)
- [ ] A past date or a malformed date returns a plain error and no blocks (`bash docs/tests/test-booking-room.sh`)

## Signoff (human)

- [ ] The page looks inviting on your phone and computer, and the view photo shows well

## Notes

- Decided: The page is plain HTML, CSS and JavaScript served by a small Python 3 standard-library server (`booking/server.py`), with bookings kept in `booking/data/bookings.json`, because it needs no packages, runs on any computer with python3, and moves to a website as-is.
- Decided: The app lives in `booking/` at the project root, apart from the framework in `docs/sprintbias/`, because this project's map describes the framework and the booking page is separate code.
- Decided: The page ships with one placeholder view photo in `booking/static/` until you add yours, because the page needs a picture to judge the layout.

## References

docs/ideas/booking-page.md

**Touching:** booking/server.py, booking/static/index.html, booking/static/, docs/tests/test-booking-room.sh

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
