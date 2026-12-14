# Task 880: Bring `docs/project.md` in step with finished work

**Feature**: none
**Created**: 2026-12-11
**Plan**: 66
**Size**: small
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: ./sprint.sh profile check
**Refined**: 0
**Reworked**: 0

## Problem

Work in review changed what project documents describe. `docs/project.md`
## Known edges still says `test-work-landing.sh` "runs near its 100 s bound",
yet #878 split that script into `test-work-landing-*.sh`, each under the 60 s
run-all budget (34 s or less in the last full run). The map's **Checked:**
fingerprint is also stale, so `./sprint.sh profile check` exits 1 and warns
before every `work` and `plan start`. Agents who read the map get old facts.

## Done when (automated)

- [x] Every item under ## Follow-ups is resolved: the named document states
      the current facts, or the item is struck with a one-line reason;
      `grep -c "100 s bound" docs/project.md` prints 0.
- [x] Project-map items are settled: `./sprint.sh profile check` exits 0 with
      no output.

## Signoff (human)

None — the commands prove every outcome.

## Notes

- Decided: the Timing and load bullet keeps its test-live-progress / test-chat
  flake clause and replaces the landing clause with the current fact: run-all
  prints a `slow:` line for any script over its 60 s budget, and outside load
  (other sessions, a VM, Spotlight) stretches scripts about 2–3× their alone
  time (#878 roughly doubles wall time, #883 a 3× stretch), because that is the edge the old clause pointed at.
- Decided: before re-stamping, read each Sources of truth, Commands and
  Environments line against the files it names and fix any that drifted; then
  re-stamp with `sprintbias_map_stamp` (lib.sh; `./sprint.sh profile` does the
  same through AI), because the stamp asserts the map was checked.
- Decided: keep ## Known edges at 15 bullets or fewer, because profile check
  flags more than ~15 lines.
- Other tasks in review keep editing tracked files, so run profile check last,
  right after the stamp.

## References

docs/project.md
docs/sprintbias/help/profile.md
docs/sprintbias/lib.sh (`sprintbias_profile_check`, `sprintbias_map_stamp`)
docs/tasks/review/878-the-slow-suite-scripts-finish-in-under-a-minute-an.md
docs/tests/run-all.sh (RUN_ALL_BUDGET)

## Grounding

**Touching:** docs/project.md
**Uses:** docs/sprintbias/lib.sh, docs/tests/run-all.sh
**Sources:** `docs/project.md` (project map: ## Known edges and the **Checked:** stamp), `docs/guides/running-tests.md` (test ladder the timing edge describes)
**Standards:** `docs/sprintbias/guides/build.md` → ## Docs in step (descriptive sources are updated directly)
**Terms:**
- None.
**Conflicts:**
- The follow-up says "once #878 brings that script under 60 s"; #878 is in review/ and the split scripts measure 16–51 s → the item is actionable now, so this task carries no Depends on.
- #877 (glob paths in the map read as missing) → this map names no glob path, so profile check passes without it; no dependency.

<!-- sb:doc-followups -->
## Follow-ups

- [x] `docs/project.md` — ## Known edges says test-work-landing.sh "runs near its 100 s bound"; update it once #878 brings that script under 60 s. (from #860)

## Questions

**Status: READY**

### Already complete
- `docs/tests/test-work-landing.sh` is split into lib-work-landing.sh plus eight test-work-landing-*.sh scripts; docs/tmp/run-all-times shows each at 16–51 s, under run-all.sh's BUDGET_DEFAULT=60.
- `./sprint.sh profile check` reports no missing paths and no Known edges overflow (15 bullets).

### Remaining work
- Rewrite the Timing and load bullet in `docs/project.md` ## Known edges to drop "runs near its 100 s bound" and state the 60 s budget / load fact.
- Check the map's Sources of truth, Commands and Environments lines against their files, fix drift, then re-stamp **Checked:** so `./sprint.sh profile check` exits 0 silently.
- Tick the ## Follow-ups item.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The ## Known edges timing bullet in `docs/project.md` now states the 60 s `slow:` budget and the outside-load stretch in place of the old 100 s landing bound, and the map is re-stamped so `./sprint.sh profile check` exits 0.

Tests run: `./sprint.sh profile check` (exit 0, `✓ Project map is current`), `grep -c "100 s bound" docs/project.md` (0).

### Decided
- Decided: fixed docs/project.md **New code goes:** now says src/ is edited only for src/.github/ and the AI pointer text is the pointer_block function in setup.sh, because CONTRIBUTING.md says src/ holds no pointer copy and the old line sent agents to edit one
- Decided: fixed docs/project.md **Deploy:** now says ./release.sh runs on main and itself commits, tags, pushes and creates the GitHub Release, and the map is re-stamped, because release.sh in review publishes itself while the map still said commit and push follow by hand, and the stale stamp had profile check exiting 1
- Decided: fixed the **Deploy:** line to say `./release.sh` runs on main and itself commits, tags, pushes and creates the GitHub Release (main written plain, since profile check reads each backticked span as a path), then re-stamped, because release.sh in review now publishes and the map still said commit and push follow it by hand; `./sprint.sh profile check` exits 0.
- Decided: fixed the **New code goes:** line to say `src/` is edited only for `src/.github/` and the AI pointer text is the pointer_block function in `setup.sh` (written plain so profile check does not read it as a path), because CONTRIBUTING.md's repo map says `src/` holds no pointer copy and the old line sent agents to edit one; `./sprint.sh profile check` exits 0.
- Decided: the Sources of truth, Commands and Environments lines other than **Deploy:** stay as written, because each still matches its file: every listed path exists, TEST_SUITE in `docs/sprintbias.conf` is `bash docs/tests/run-all.sh`, run-all.sh takes `--emit`, tier 3 is `smoke-live-dual-provider.sh`, and `.github/workflows/` holds only the four sync workflows.
- Decided: "exits 0 with no output" reads as no problem lines, because `profile check` always prints its `✓ Project map is current` line and the informational `▸ Rules:` coverage line on success (profile.sh), and neither is a map problem.
- Decided: the Timing and load bullet says outside load stretches scripts "about 2–3×" their alone time, because the cited tasks measured that range (#878 load roughly doubling wall time, #883 a 3× stretch) and the map is a source of truth agents act on; the map is re-stamped after the edit so `./sprint.sh profile check` passes.
- Decided: the re-stamp ran through `sprintbias_map_stamp` directly in place of an AI `./sprint.sh profile` session, because the only drift was one bullet and the stamp function is what that session calls last.

### Edges found
- None.

### Files changed
- docs/project.md

**Proof**: 2026-12-11 · ./sprint.sh profile check · pass

**Breaker**: 9 cases tried · polish


**Polished**: 2026-12-11 · 3 fixed · 0 filed
