# Task 465: crew setup builds the project map first when a project has none

**Feature**: none
**Created**: 2026-10-12
**Docs**: none
**Plan**: 35
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-crew.sh
**Refined**: 0
**Reworked**: 0

## Problem

heavymetal has no project map (`docs/sprintbias/project.md`), so crew setup
worked from CLAUDE.md, agent files and plans, and could not point members at an
**Invariants:** line (#445). Every AI command orients from the map, so a crew
built without one starts each member colder than it needs to.

## Done when (automated)

- [x] With no `docs/sprintbias/project.md`, `crew setup` (emit mode) sends the
  map-building method before the crew method: the same scan, output format
  (including the **Invariants:** line and the `**Checked:**` stamp) and rules
  that `profile` uses, from one shared source, with the instruction to write
  the map first, decide what profile would ask, then build the crew from it.
  Proven by `bash docs/tests/test-crew.sh`
- [x] With a map present, `crew setup` sends no map-building block (the map is
  read, never rebuilt or overwritten). Proven by `bash docs/tests/test-crew.sh`
- [x] `profile` still sends the same method it sends today (scan, format,
  rules, its confirm-with-the-person step) after the shared source is pulled
  out. Proven by `bash docs/tests/test-crew.sh` and `bash docs/tests/run-all.sh`
- [x] The crew method tells members' Reads first to name the document on the
  map's **Invariants:** line when the map has one (the map just built
  included). Proven by `bash docs/tests/test-crew.sh`
- [x] Surfaces in step: `help/crew.md`, `guides/crew.md` and DOCUMENTATION.md
  say crew setup builds the map when missing. Proven by
  `./sprint.sh validate --commands`

## Signoff (human)

- [ ] On a project with no map, `./sprint.sh crew setup` leaves a project map
  that `./sprint.sh profile check` reads as current, and a crew whose Reads
  first names the invariants document.

## Notes

- Decided: crew setup builds the map itself instead of telling the person to
  run profile, because the map is a prerequisite it can produce and asking
  costs the person's time.
- Decided: the map method (scan instruction, output format, rules) moves out
  of profile.sh's inline strings into one shared source (an ai/ prompt file or
  a lib.sh function, implementer's pick) that profile and crew setup both send,
  because two copies of the map format drift apart.
- Decided: crew setup decides what profile would ask the person (which
  document is the authority, who may deploy: default human-owned) and records
  each call as a `- Decided:` line in the orcha's file, because crew setup
  decides instead of asking (crew-setup.md step 2).
- Decided: the map crew setup writes ends with the same `**Checked:**` line
  profile computes (date and short HEAD), so `profile check` passes at once.
- Decided: the build-map block is sent only when project.md is missing or
  empty (breaker: was "missing" only, which let an empty file from a stopped
  run pass as a map); an existing map is read as-is and drift stays `profile`'s job, because
  rewriting a person-owned file is out of crew setup's lane.
- Decided: change both places in DOCUMENTATION.md that say who writes the map:
  rule 3 ("`project.md` (written by `./sprint.sh profile`)") and rule 7 ("No
  `project.md` yet? Ask the person to run `./sprint.sh profile`"). Both now say
  `profile` or `crew setup` builds it. "Project map" and "Invariants line" go
  into **Words used here** if the change leans on them, because that list is
  the lexicon (there is no LEXICON.md).
- Decided: the build-the-map-first block becomes one numbered step 0 in
  `ai/crew-setup.md` and points at the shared map method instead of copying
  it, and step 2's `- Decided:` lines in the orcha's file carry the calls
  profile would ask, because the method file stays short and has one source.
- Decided: crew setup's hand-off (step 5) still ends on the start command,
  `./sprint.sh crew <orcha> plan:N`, followed by a `Next:` line, because
  commands end with one result line and the next command.
- Origin: heavymetal crew setup, 2026-10-12.

## References

docs/sprintbias/ai/crew-setup.md
docs/sprintbias/scripts/profile.sh
docs/sprintbias/scripts/crew.sh (cmd_setup)
docs/sprintbias/lib.sh (sprintbias_orient)
docs/sprintbias/guides/crew.md
docs/sprintbias/help/crew.md
docs/tests/test-crew.sh (Test 6d)

## Grounding

**Sources:** `docs/sprintbias/ai/crew-setup.md` (the crew setup method),
`docs/sprintbias/scripts/profile.sh` (the project map format and scan),
`docs/sprintbias/guides/crew.md` (crew shapes, invariants pointer),
`DOCUMENTATION.md` (orient-from-the-map rule), `CLAUDE.md` (guiding
principles, shipped vs dev files), `docs/sprintbias/help/_registry` (command
catalog)
**Standards:** `CONTRIBUTING.md` → Making a change, step 3 (keep the surfaces
in step: help, guide, manual); `docs/sprintbias/guides/doc-style.md` (wording
of the added prompt and docs); `docs/sprintbias/ai/crew-setup.md` → step 2
Decide (record calls instead of asking).
**Touching:** `docs/sprintbias/lib.sh`, `docs/sprintbias/scripts/profile.sh`, `docs/sprintbias/scripts/crew.sh`, `docs/sprintbias/ai/crew-setup.md`, `docs/sprintbias/help/crew.md`, `docs/sprintbias/guides/crew.md`, `DOCUMENTATION.md`, `docs/tests/test-crew.sh`, `docs/tests/test-profile.sh`, `docs/tests/test-edge-cases.sh`, `CHANGELOG.md`
**Terms:** DOCUMENTATION.md → **Words used here** is the lexicon (orcha, lane, emit, handoff); #486 reorganizes it in place, with no LEXICON.md.
**Conflicts:**
- DOCUMENTATION.md item 7 says "No project.md yet? Ask the person to run
  `./sprint.sh profile`" vs this task's call that crew setup builds it → crew
  setup is the exception: it builds the map itself; add that to item 7 (or the
  crew section) in the same change.
- profile's prompt limits writes to project.md and asks the person to confirm
  vs crew setup, which writes crew files and decides → the shared source
  carries only scan, format and rules; each caller keeps its own session
  rules (profile confirms, crew setup decides).
- "project map", "Invariants line" and "lane" are not in a glossary → read as
  used in DOCUMENTATION.md and guides/crew.md; add them to **Words used here** if the change leans on them.

## Questions

**Status: READY**

### Already complete
- `ai/crew-setup.md` step 1 already reads the map and points at "the map's
  **Invariants:** line"; step 3 already puts "the invariants document" in
  each member's Reads first and files a task when none exists. Test 6d in
  `docs/tests/test-crew.sh` asserts those strings.
- `crew.sh` member start prompt reads project.md "if it exists"; the crew
  template's Reads first lists it the same way.
- `sprintbias_orient` tells crew setup there is no map, but only points at
  `./sprint.sh profile`; nothing builds it.

### Remaining work
- One shared map method (scan, format, rules) used by both `profile.sh` and
  `crew.sh cmd_setup`; profile's emitted prompt unchanged in substance.
- `cmd_setup` adds a build-the-map-first block when project.md is missing
  (with profile's `**Checked:**` line), and none when it exists.
- crew-setup.md: build the map first when missing, then read Invariants from
  it for every member's Reads first.
- Tests in test-crew.sh for map missing, map present, and profile's prompt
  still carrying its format; docs updated (help/crew.md, guides/crew.md,
  DOCUMENTATION.md item 7); CHANGELOG bullet.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `crew setup` now builds the project map first when a project has none, using the same scan, format, rules and `**Checked:**` stamp as `profile` from one shared source in `lib.sh`, and points every member's Reads first at the map's **Invariants:** document.

Tests run: `bash docs/tests/test-crew.sh` (316 pass), `bash docs/tests/test-profile.sh` (63 pass), `bash docs/tests/test-edge-cases.sh` (166 pass), `bash docs/tests/test-command-matrix-smoke.sh` (160 pass), `bash docs/tests/test-grok-provider.sh` (75 pass), `./sprint.sh validate --commands`, `./sprint.sh validate --docs`, `bash docs/tests/run-all.sh`.

**Proof**: 2026-10-25 · bash docs/tests/test-crew.sh · bash docs/tests/test-profile.sh · bash docs/tests/run-all.sh (47/47) · ./sprint.sh validate --commands · pass

### Decided
- Decided: the shared map method is three lib.sh functions (`sprintbias_map_scan`, `sprintbias_map_format`, `sprintbias_map_checked_line`), not an ai/ file, because both scripts already source lib.sh and the format needs the computed stamp; profile's emitted prompt is byte-identical before and after (diffed in both create and update modes).
- Decided: profile keeps its own session rules (confirm with the person, write only project.md, the done message) and crew setup adds its own (decide what profile would ask, record `- Decided:` lines in the orcha's file, write the map before any crew file), because each caller owns its session.
- Decided: `sprintbias_orient` still says "created with ./sprint.sh profile" when no map exists, because it is the shared line every command reads; crew setup's build block follows it at once.
- Decided: the HEAD part of the stamp is tested with a stub `git rev-parse` on PATH, because the test sandbox has no commits.

### Edges found
- Neighbor tests: `test-profile.sh` and `test-edge-cases.sh` grepped `profile.sh` source for the map format; they now read `lib.sh` (where the format lives) too.
- Again and after: a second crew setup with a map present sends no block and leaves the map as written.
- Half-finished run (fixed by breaker): an empty or whitespace-only `project.md` (a session that stopped before writing, or a `touch`) counted as a map, so crew setup sent no build block and built the crew with no map. `cmd_setup` now treats a file with no content as none; a one-line hand-written map is still read, not rebuilt.

### Assumptions
- The person's signoff run uses a real AI session; emit mode proves the prompt, not the map an agent writes.

**Breaker**: 9 cases tried · 1 fixed · 0 filed (no map on Claude, Grok and other CLIs; stamp with a real HEAD; an agent-written map from the format passing `profile check`; map present twice; empty map; whitespace-only map; one-line hand-written map; `validate --commands`/`--docs`) · $0.93

### Files changed
- docs/sprintbias/lib.sh
- docs/sprintbias/scripts/profile.sh
- docs/sprintbias/scripts/crew.sh
- docs/sprintbias/ai/crew-setup.md
- docs/sprintbias/help/crew.md
- docs/sprintbias/guides/crew.md
- DOCUMENTATION.md
- docs/tests/test-crew.sh
- docs/tests/test-profile.sh
- docs/tests/test-edge-cases.sh
- CHANGELOG.md
