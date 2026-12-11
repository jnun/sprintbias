# Task 870: Bring project docs in step with finished work

**Feature**: none
**Created**: 2026-12-11
**Plan**: 65
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: ./sprint.sh profile check
**Size**: small
**Refined**: 0
**Reworked**: 0

## Problem

Work in review changed what project documents describe. Task 853 made
`./sprint.sh config set` write team keys to the committed
docs/sprintbias.conf, yet this repo still keeps TEST_SUITE only in the
gitignored docs/sprintbias.local.conf, and docs/project.md says so. A fresh
clone's polish therefore runs no suite, and the map also reads stale
(`./sprint.sh profile check` exits 1), so every work and plan start warns.

## Done when (automated)

- [x] TEST_SUITE lives in the team file: `./sprint.sh config show` lists
      TEST_SUITE `bash docs/tests/run-all.sh` with source sprintbias.conf, and
      `grep -c '^TEST_SUITE=' docs/sprintbias.local.conf` prints 0.
- [x] The map's **Test:** line in docs/project.md names TEST_SUITE in
      docs/sprintbias.conf with no "currently in our local conf" aside:
      `grep -c 'sprintbias.local.conf' docs/project.md` prints 1 (the
      **Local:** line only).
- [x] Every item under ## Follow-ups is ticked, or struck with a one-line
      reason; the map states current facts and `./sprint.sh profile check`
      exits 0.

## Signoff (human)

## Notes

- Decided: set it with `./sprint.sh config set TEST_SUITE "bash docs/tests/run-all.sh"`
  and delete the TEST_SUITE line from docs/sprintbias.local.conf, because the
  local value shadows the team one and 853's `set` names that shadow.
- Decided: edit the **Test:** line of docs/project.md by hand, then restamp the
  map with `sprintbias_map_stamp` from docs/sprintbias/lib.sh (sourced from the
  project root), because `./sprint.sh profile` is an interactive AI session
  and the stamp is the shell's own step after a written map.
- Decided: before restamping, read the map-listed sources that changed since
  the last stamp (`git diff --stat` on them) and correct any one-line map fact
  they made false, because the stamp asserts the map is current.
- Decided: `profile check` is clean at the moment this task lands; later work
  that touches a tracked source re-flags it, which is the intended loop.
- Task 853 (review) already built `config set` for team keys; this task only
  uses it, so it waits on nothing.

## References

docs/tasks/review/853-config-set-takes-test-suite-and-profile-writes-it.md
docs/sprintbias/help/profile.md
docs/sprintbias/help/config.md
docs/sprintbias/lib.sh

## Grounding

**Touching:** docs/project.md, docs/sprintbias.conf, docs/sprintbias.local.conf
**Uses:** docs/sprintbias/scripts/config.sh, docs/sprintbias/lib.sh, docs/sprintbias/scripts/profile.sh

**Sources:** `docs/project.md` (the project map: commands and the TEST_SUITE pointer), `docs/sprintbias.conf` (team settings, committed), `docs/sprintbias.local.conf` (personal settings, gitignored)
**Standards:** None — no design calls.
**Terms:**
- None.
**Conflicts:**
- docs/project.md says TEST_SUITE is "currently in our `docs/sprintbias.local.conf`" while 853 routes team keys to docs/sprintbias.conf → move the value to the team file and drop the aside.

<!-- sb:doc-followups -->
## Follow-ups

- [x] `docs/project.md` — says our TEST_SUITE lives in docs/sprintbias.local.conf; refresh it with `./sprint.sh profile` once the team file holds it. (from #853)

## Questions

**Status: READY**

### Already complete
- `config set` routes TEST_SUITE to docs/sprintbias.conf and validates it (config.sh `TEAM_KEYS`, from #853, in review).
- `sprintbias_map_stamp` and `sprintbias_map_fingerprint` in lib.sh write and check the **Checked:** stamp.
- Not yet done: docs/sprintbias.conf has no TEST_SUITE line; docs/sprintbias.local.conf holds `TEST_SUITE=bash docs/tests/run-all.sh`; docs/project.md line **Test:** carries the local-conf aside; `./sprint.sh profile check` exits 1 (tracked files changed since 2026-12-11).

### Remaining work
- Run `./sprint.sh config set TEST_SUITE "bash docs/tests/run-all.sh"`; remove the TEST_SUITE line from docs/sprintbias.local.conf.
- Drop "(currently in our `docs/sprintbias.local.conf`)" from the map's **Test:** line.
- Review map-listed sources that drifted, fix any stale map fact, restamp with `sprintbias_map_stamp`, confirm `./sprint.sh profile check` exits 0.
- Tick the ## Follow-ups item.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: TEST_SUITE now lives in the committed docs/sprintbias.conf, the project map says so, and the map is restamped current.

Tests run: `./sprint.sh config show` (TEST_SUITE from sprintbias.conf), `grep -c '^TEST_SUITE=' docs/sprintbias.local.conf` → 0, `grep -c 'sprintbias.local.conf' docs/project.md` → 1, `./sprint.sh profile check` → exit 0.

### Decided
- Decided: fixed docs/guides/running-tests.md now says polish's TEST_SUITE lives in docs/sprintbias.conf, and the map is restamped because that map-listed test guide still named docs/sprintbias.local.conf after the move (its test still fails: ./sprint.sh profile check), because map-listed sources changed after the previous stamp; ./sprint.sh profile check now exits 0
- Decided: set TEST_SUITE with `./sprint.sh config set` and drop the local line, because the local value shadowed the team one.
- Decided: reword the map's **New code goes:** line to "a topic `*-lib.sh` in `docs/sprintbias/scripts/`", because `profile check` read the glob path `docs/sprintbias/scripts/*-lib.sh` as missing; the check itself is filed as #877.
- Decided: the map-listed sources that changed (DOCUMENTATION.md, _registry, command-matrix, provider-reality, lib.sh) left every one-line map fact true, so only the two lines above changed before the restamp.
- Decided: docs/guides/running-tests.md names TEST_SUITE in `docs/sprintbias.conf`, and the map is restamped after the last tracked-source edit (facts re-read, all still true), because the stamp must postdate every map-listed change for `./sprint.sh profile check` to exit 0.

### Edges found
- Map paths: a glob in a backticked map path reads as a missing path in `sprintbias_profile_check` (#877).

### Files changed
- docs/project.md
- docs/sprintbias.conf
- docs/sprintbias.local.conf (gitignored)
- docs/guides/running-tests.md

**Proof**: 2026-12-11 · ./sprint.sh profile check · pass

**Breaker**: 7 cases tried · polish

**Polished**: 2026-12-11 · 4 fixed · 0 filed
