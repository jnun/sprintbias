# Task 471: A known bug is fixed now, as deep as a solid result needs, and teaches the project

**Feature**: none
**Created**: 2026-10-12
**Docs**: none
**Plan**: 35
**From plan**: none
**Depends on**: #462
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-edge-cases.sh
**Refined**: 0
**Reworked**: 1

## Problem

Workers and the breaker fixed defects in the code they changed but filed defects in any other code path as new backlog tasks, so a known bug could wait in backlog while its task landed. Fix chains had no stated depth, and only defects a person rejected reached the project map's ## Known edges; everything the agents found and fixed was forgotten.

## Done when (automated)

- [x] The test loop tells every worker that a known bug gets fixed now, in the code it changes or any code that reaches, as deep as a solid result needs, including a defect a fix uncovers; only a step a crew lane's single owner runs goes to that owner, and that fix runs now. Proven by `bash docs/tests/test-edge-cases.sh`
- [x] The breaker fixes defects in neighboring code too and files only what it cannot fix after auditing it. Proven by `bash docs/tests/test-edge-cases.sh`
- [x] Workers and the breaker list each real defect under ### Edges found; sign-off (promote) copies each case into the project map's ## Known edges once, one task at a time. Proven by `bash docs/tests/test-edge-cases.sh` (lift twice, one line each)
- [x] At plan close the crew lead routes each suite failure to its builder in that turn and re-runs the suite as many rounds as green takes. Proven by `bash docs/tests/test-crew.sh`
- [x] help/work.md and DOCUMENTATION.md describe fixing known bugs and Edges found: help/work.md's Breaker or Finish-first paragraph says a known bug is fixed now, in any code the change reaches and as deep as a solid result needs, and that each case is listed under `### Edges found` and joins the project map's `## Known edges` at promote. A new assertion on help/work.md in `bash docs/tests/test-edge-cases.sh` pins it, and `./sprint.sh validate --docs` passes.

## Signoff (human)

- [ ] On a real plan, a defect the breaker finds in neighboring code is fixed in the same task, and the case shows up in the project map's ## Known edges after promote.

## Notes

- Decided: no depth cap on fix chains, because the person wants as deep as a solid outcome needs; the ## Known edges prune at ~15 lines (profile check) keeps the map short.
- Decided: edges are lifted at sign-off rather than by each agent, because parallel agents would otherwise edit the map at once.
- Decided: the gate still files a gap it finds in another code path, because the gate shapes work rather than building it.
- Decided: the rework folds into Done when item 5 (unchecked until help/work.md is fixed), because the code, DOCUMENTATION.md and other tests already pass and only the help page lags.
- Decided: keep the help/work.md addition to one or two sentences mirroring DOCUMENTATION.md:219-221, because help pages cost context on every load.

## References

docs/sprintbias/lib.sh
docs/sprintbias/scripts/promote.sh
docs/sprintbias/scripts/crew.sh
docs/sprintbias/help/work.md
DOCUMENTATION.md
docs/tests/test-edge-cases.sh

## Grounding

**Sources:** `CLAUDE.md` (dev vs shipped files, four lenses), `docs/sprintbias/help/_registry` (command catalog), `DOCUMENTATION.md` (product manual; Test loop and Edge cases at 219-221, Known edges at 482), `docs/sprintbias/lib.sh` (worker proof rule ~815, breaker rule ~855, `sprintbias_lift_edges` ~2219), `docs/sprintbias/scripts/promote.sh` (lift at sign-off), `docs/sprintbias/scripts/crew.sh` (plan-close rounds ~364)
**Standards:** `docs/sprintbias/guides/doc-style.md` → Voice, For Agents (help page wording); `CONTRIBUTING.md` → Making a change, step 3 (help page, manual and registry kept in step)
**Terms:**
- None. The project has no glossary or lexicon yet (task 486 plans LEXICON.md).
**Conflicts:**
- Done when item 5 was checked, but help/work.md's Breaker paragraph still describes the old scope (fixes what it can, files the rest) → item 5 is unchecked; the work brings help/work.md in step with DOCUMENTATION.md and lib.sh.
- "Known edges" and "Edges found" are not in a glossary → read as the lib.sh/DOCUMENTATION.md meanings; suggest adding both to LEXICON.md (task 486).
- help/work.md ships → before finishing, grep it for `ship.sh`, `src/`, `CONTRIBUTING` and "this repo".
**Touching:** docs/sprintbias/help/work.md, docs/tests/test-edge-cases.sh, this task file

## Completed

**Summary**: Agents now fix every known bug they find, as deep as needed, and each fixed case joins the project's Known edges at sign-off so later agents test it.

Fixed in place during the heavymetal plan 69 crew run (2026-10-12), then filed so the record matches the code.

Rework round 1 (2026-10-28): help/work.md's Breaker paragraph now says a known bug is fixed now in any code the change reaches, files only what cannot be fixed after auditing, and lists each case under `### Edges found`, joined to `## Known edges` at promote. Three assertions in test-edge-cases.sh pin it (176 passed, 0 failed); `./sprint.sh validate --docs` and `--commands` pass; the page greps clean for dev-only terms.

**Proof**: 2026-10-28 · bash docs/tests/test-edge-cases.sh; bash docs/tests/test-profile.sh; bash docs/tests/test-promote.sh; ./sprint.sh validate --docs · pass

### Decided
- Decided: the sentence goes in the Breaker paragraph rather than Finish-first, because Finish-first already points to DOCUMENTATION.md's Test loop and the Breaker text was the stale part.
- Decided: the test flattens help/work.md to one line before matching, because the wrapped markdown would otherwise split the pinned phrase.
- Decided: no new CHANGELOG bullet, because the existing Unreleased entry for this task already describes the behavior the help page now matches.

### Edges found
- dedupe: lifting a case was skipped when its first 80 chars appeared anywhere in the map (another section, or a longer known case), so "empty: a blank row" never landed beside "empty: a blank row handler…"
- again: a case with double spaces, tabs or a CRLF line ending was added again on every promote, because the map stored the squeezed text but the check searched the raw text
- forms: a `* ` bullet under ### Edges found was never lifted, and CRLF task files put carriage returns into the map
- neighbor: promote --reject reports pasted with tabs or CRLF landed with them in ## Known edges (shared normalizer `sprintbias_edge_text` now feeds both paths)

**Breaker**: 12 cases tried · 4 fixed · 0 filed · $0.55

### Files changed
docs/sprintbias/lib.sh
docs/sprintbias/scripts/promote.sh
docs/sprintbias/scripts/crew.sh
docs/sprintbias/help/work.md
DOCUMENTATION.md
docs/tests/test-edge-cases.sh

## Rework (round 1)

**Why:** The fifth Done-when item is checked, but `help/work.md`
never mentions fixing known bugs in neighboring code or `### Edges found`. Its
**Breaker** paragraph still describes the old scope: it fixes what it can and
files the rest, with no mention of neighbors, no fix depth, and no lift into
`## Known edges` at promote. `help work` is the page an agent loads for this
command, so it currently teaches the behavior this task replaced. The code,
DOCUMENTATION.md and tests are in place, so one short doc pass closes the gap.

**Improve:**
- [x] **help/work.md teaches known-bug fixing and Edges found**: the Finish-first
      or Breaker paragraph says a known bug is fixed now, in any code the change
      reaches and as deep as a solid result needs, and that each case is listed
      under `### Edges found` and joins the project map's `## Known edges` at
      promote. A new assertion in the edge-cases test pins this, and
      `bash docs/tests/test-edge-cases.sh` plus `./sprint.sh validate --docs` pass.
      Hint: docs/sprintbias/help/work.md "**Breaker** (on by default)"; mirror DOCUMENTATION.md:219-221 wording; keep it to one or two sentences (context cost).

## Questions

**Status: READY**

### Already complete
- Worker proof rule: lib.sh:815-817 ("Fix all bugs: each known bug, in any code it reaches, as deep as a solid result needs ... ### Edges found"); asserted at test-edge-cases.sh:115-117.
- Breaker rule: lib.sh:858-865 fixes neighboring code, files only what it cannot fix after auditing, lists ### Edges found; asserted at test-edge-cases.sh:246-247.
- Lift at sign-off: `sprintbias_lift_edges` (lib.sh:2219-2236) called from promote; test-edge-cases.sh:249-258 lifts twice and checks one line per case, Files changed not lifted.
- Crew plan close: crew.sh:364 routes each failure to its builder in that turn and re-runs "as many rounds as green takes".
- DOCUMENTATION.md:219-221 describes known-bug fixing and Edges found.
- `bash docs/tests/test-edge-cases.sh`: 166 passed, 0 failed (2026-10-28).

### Remaining work
- help/work.md: one or two sentences in the Breaker (or Finish-first) paragraph: known bugs fixed now, in any code the change reaches, as deep as a solid result needs; each case listed under `### Edges found` and joined to the project map's `## Known edges` at promote.
- Add an assertion on help/work.md to docs/tests/test-edge-cases.sh; run it and `./sprint.sh validate --docs`.
- Check the Rework (round 1) item and Done when item 5 off when done.

### Questions for the developer
None — task is fully defined.
