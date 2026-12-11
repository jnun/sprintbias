# Task 832: A maintainer routine keeps the standards current

**Feature**: none
**Created**: 2026-12-10
**Plan**: 59
**From plan**: none
**Depends on**: 831
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-standards.sh
**Refined**: 0
**Reworked**: 0
**Size**: small

## Problem

Best practice moves: RFCs, NIST, OWASP, and framework docs change, and new incidents teach new rules. The standards are only worth copying while they are current, so the maintainer needs a short, repeatable routine to refresh them and a plain signal for when one is due.

## Done when (automated)

- [x] `docs/guides/standards-refresh.md` gives the routine: re-fetch each source, turn `cited` into `checked` where fetched, rewrite a rule its source changed, add rules from news with a published source, bump `Updated:` and the source dates, then run `bash docs/tests/test-standards.sh`. It links to `_index.md` for precedence instead of restating it; `grep -q 'test-standards.sh' docs/guides/standards-refresh.md && grep -q '_index.md' docs/guides/standards-refresh.md`.
- [x] `docs/guides/running-tests.md` names the refresh as due before a release when any standard's `Updated:` date is more than 90 days old, links `standards-refresh.md`, and gives the one command that prints the oldest date; `grep -q 'standards-refresh.md' docs/guides/running-tests.md`, and that command run from the repo root prints a `YYYY-MM-DD` date.
- [x] The library still passes after the guide lands; `bash docs/tests/test-standards.sh`.

## Signoff (human)

None — the checks above prove every outcome.

## Notes

- Maintainer-only: it lives in docs/guides/ and never ships.
- A refresh can run as parallel agents, one per layer, each fetching its sources.
- Decided: precedence (published practice leads, field decisions yield) stays only in `_index.md` and the routine links to it, because one rule in one place cannot drift; the criterion that a test match the two is gone.
- Decided: the refresh is due by age (any Updated date over 90 days), not on every release, because releases ship often and a full source re-fetch per release costs more than it earns.
- Decided: the proof is a grep on each guide plus `test-standards.sh`, not `test-docs.sh`, because `test-docs.sh` checks command flags against help pages and never reads `docs/guides/`.
- Decided: the oldest-date command reads the `Updated:` lines only, for example `grep -rh '^Updated:' docs/sprintbias/standards | sort | head -1`, because every standard carries that line by `_index.md` ## Shape and `test-standards.sh` (#831) enforces it.
- Decided: the due check goes in the ## Full Pass Checklist beside the release step and the routine itself stays in `standards-refresh.md`, because running-tests.md names the step and links the detail.
- Decided: the guide is written in doc-style.md form (`##` headings, tables, short prose), because it lives in `docs/guides/`.

## References

docs/sprintbias/standards/_index.md
docs/guides/running-tests.md
docs/sprintbias/guides/doc-style.md
CONTRIBUTING.md

## Grounding

**Touching:** docs/guides/standards-refresh.md, docs/guides/running-tests.md
**Uses:** docs/sprintbias/standards/_index.md, docs/tests/test-standards.sh
**Sources:** `docs/guides/running-tests.md` (test ladder and pre-release steps), `docs/sprintbias/standards/_index.md` (library shape, precedence, Updated dates), `docs/sprintbias/guides/doc-style.md` (guide form)
**Standards:** `docs/sprintbias/guides/doc-style.md` → ## Shape, the guide's form; `docs/sprintbias/standards/_index.md` → ## Shape, the Updated and Sources forms the routine maintains.
**Terms:**
- None.
**Conflicts:**
- `_index.md` says each SprintBias update refreshes the library, while this task makes the source re-fetch due by age → the routine runs on the 90-day signal, and each update still carries whatever the last refresh landed; `_index.md` stays as written.
- `docs/tests/test-standards.sh` does not exist yet; #831 builds it → **Depends on**: 831 holds this task until it lands.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `docs/guides/standards-refresh.md` does not exist.
- `docs/guides/running-tests.md` has no standards step (## Full Pass Checklist, ## Fresh Install read).
- Every standard carries `Updated: 2026-12-10` and dated `checked`/`cited` source lines, so the routine and the oldest-date command have the data they need.

### Remaining work
- Write `docs/guides/standards-refresh.md` with the routine steps and a link to `_index.md` for precedence.
- Add the 90-day due check, its link, and the oldest-date command to `docs/guides/running-tests.md`.
- Run `bash docs/tests/test-standards.sh` (from #831) and the two greps.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: A maintainer guide, `docs/guides/standards-refresh.md`, gives the standards refresh routine, and the running-tests Full Pass Checklist names it as due before a release once any standard is over 90 days old.

Tests run: `bash docs/tests/test-standards.sh` (20 passed), `bash docs/tests/test-no-stale-refs.sh` (37 passed), the two Done-when greps, and the oldest-date command (prints `2026-12-10`).

### Decided
- Decided: the oldest-date command ends in `cut -d' ' -f2` so it prints the bare `YYYY-MM-DD` date, because the maintainer compares a date, not a line.
- Decided: a source that could not be fetched keeps `cited` with its old date, because `checked` must mean someone read it that day.
- Decided: the routine adds a Retire step (a rule its source withdrew is deleted) and a CHANGELOG step, because a refresh that only adds rules lets withdrawn practice linger, and layer changes are user-facing.
- Decided: the due check is checklist step 8 with the command and link right under the checklist, because running-tests.md names the step and standards-refresh.md holds the routine.
- Decided: no CHANGELOG entry for this task, because both files are maintainer-only guides that never ship.

### Files changed
- docs/guides/standards-refresh.md
- docs/guides/running-tests.md

**Proof**: 2026-12-10 · bash docs/tests/test-standards.sh · pass

**Breaker**: 16 cases tried · polish

**Polished**: 2026-12-10 · 11 fixed · 0 filed
