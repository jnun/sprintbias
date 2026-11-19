# Task 461: crew setup decides and builds instead of asking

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
**Reworked**: 1

## Problem

crew setup asked up to three questions (which lanes run in parallel, who deploys, where each lane runs), proposed a crew and built it only on a yes. Those are agent decisions the project already answers, and asking them spends the person's time.

## Done when (automated)

- [x] crew setup settles each call from what the project shows and records it as a `- Decided:` line in the lead's file; it asks nothing. Proven by `bash docs/tests/test-crew.sh`
- [x] Its opening message is the go-ahead, and it closes with the crew table, its calls (each with the newtask line to change it) and the start commands. Proven by `bash docs/tests/test-crew.sh`
- [x] help/crew.md, help/_registry, the crew guide and DOCUMENTATION.md say it builds the crew. Proven by `./sprint.sh validate --commands`
- [x] `./sprint.sh crew` with no members points at `crew setup` as building the crew (no "proposes"), and crew.sh's usage header and `cmd_setup` comment say the same. Proven by an `assert_not_contains` for "proposes a crew" on the empty-list output in `bash docs/tests/test-crew.sh`

## Signoff (human)

- On a project with no crew, run `./sprint.sh crew`, then `./sprint.sh crew setup`: the hint and the session both read as "this builds your crew", the session asks nothing, and it ends with the crew table, its calls and the start commands.

## Notes

- Decided: defaults are parallel lanes for disjoint files, one deploy owner (ops, or the person when no deploy tooling exists), and each lane on this machine unless it needs another (iOS on a Mac), because those match the recommended crews.

## References

docs/sprintbias/ai/crew-setup.md
docs/sprintbias/scripts/crew.sh
docs/sprintbias/help/crew.md
docs/sprintbias/help/_registry
docs/sprintbias/guides/crew.md
DOCUMENTATION.md
docs/tests/test-crew.sh

## Grounding

**Sources:** `docs/sprintbias/help/_registry` (command catalog; the crew row already says "setup: AI builds the crew from the project"), `docs/sprintbias/ai/crew-setup.md` (setup procedure), `docs/sprintbias/guides/crew.md` (crew shapes), `DOCUMENTATION.md` (user manual), `docs/sprintbias/guides/doc-style.md` (language and style)
**Standards:** `docs/sprintbias/guides/doc-style.md` → plain, positive wording; a command's Next line and comments use the registry's description of the command ("builds the crew")
**Terms:**
- None. (No glossary yet; task 486 will add LEXICON.md.)
**Touching:** docs/sprintbias/scripts/crew.sh, docs/tests/test-crew.sh, CHANGELOG.md
**Conflicts:**
- crew.sh lines 6, 130 and 729 say setup "proposes a crew" / "asks a few questions" vs the registry, help, guide and manual, which say it builds the crew → the work updates crew.sh to match the registry, the source of truth.

## Completed

**Summary**: crew setup now builds the crew without questions, records its calls and closes with the table and start commands.

Fixed in place during the heavymetal plan 69 crew run (2026-10-12), then filed so the record matches the code.

**Rework round 1**: the empty-crew Next line, crew.sh's usage header and the `cmd_setup` comment now say setup builds the crew from the project; test-crew.sh asserts the empty list says "builds the crew" and not "proposes a crew".

Tests run: `bash docs/tests/test-crew.sh` (324 passed, 0 failed), `./sprint.sh validate --commands` (all 30 commands surfaced).

### Decided
- Decided: the hint reads "an AI session builds the crew from the project", because it is the registry's own description of setup.

### Edges found
- stale wording: no other "proposes a crew" / "asks a few questions" remains under docs/sprintbias or DOCUMENTATION.md (grep).
- stale wording: crew.sh's `usage()` (printed by `crew setup extra` and other misuse) still read "guided build of a crew (AI)"; now "AI builds the crew from the project".
- stale wording: the shipped crew template's hint said "crew setup proposes one"; now "builds one from the project". Every member file `crew add` writes carried it.
- ordering: ai/crew-setup.md step 2 recorded each `- Decided:` line in the orcha's file before step 3 creates it with `crew add`; on a project with no crew, an agent that writes docs/crew/orcha.md by hand first makes `crew add orcha --orcha` exit 1 ("already exists") and the orcha's filled-in Job, May touch and Reports never arrive. Step 2 now holds the calls and step 3 writes them under a closing ## Decided section once `crew add` creates the file.

**Breaker**: 9 cases tried · 3 fixed · 0 filed · $0.71

**Proof**: 2026-10-28 · bash docs/tests/test-crew.sh (329 passed, 0 failed); ./sprint.sh validate --commands · pass

### Files changed
docs/sprintbias/ai/crew-setup.md
docs/crew/.TEMPLATE-crew.md
CHANGELOG.md
docs/sprintbias/scripts/crew.sh
docs/sprintbias/help/crew.md
docs/sprintbias/help/_registry
docs/sprintbias/guides/crew.md
DOCUMENTATION.md
docs/tests/test-crew.sh

## Rework (round 1)

**Why:** The protocol, the launch message, the help, the registry, the guide and the manual now all say crew setup builds the crew, but the `crew` command's own empty-state output still tells a newcomer "an AI session proposes a crew and fills the files". That is the first place a new user is pointed at `crew setup`, so it sets the exact ask-and-approve expectation this task removed. The script's usage header and the `cmd_setup` comment ("asks a few questions, proposes the smallest crew") carry the same stale wording. The fix is a few lines plus one assertion, so it fits one short pass.

**Improve:**
- [x] **Empty-crew Next line says setup builds** — `./sprint.sh crew` with no members points at `crew setup` as building the crew (no "proposes"), and the script's usage header and `cmd_setup` comment describe it the same way; proven by an `assert_not_contains ... "proposes a crew"` on the empty-list output in `bash docs/tests/test-crew.sh`.
      Hint: docs/sprintbias/scripts/crew.sh lines 6, 130, 729; test-crew.sh "Empty list ends with a Next line".

## Questions

**Status: READY**

### Already complete
- `ai/crew-setup.md`, `help/crew.md`, `help/_registry` (line 35: "setup: AI builds the crew from the project"), `guides/crew.md` and `DOCUMENTATION.md` (lines 352, 466) say setup builds the crew.
- `bash docs/tests/test-crew.sh` passes (322 passed, 0 failed); test 1 checks the empty list ends with "Next: ./sprint.sh crew setup".

### Remaining work
- `docs/sprintbias/scripts/crew.sh:130`: the empty-crew Next line still says "an AI session proposes a crew and fills the files". Make it say setup builds the crew.
- `crew.sh:6` (usage header) and `crew.sh:729-730` (`cmd_setup` comment, "asks a few questions, proposes the smallest crew"): reword the same way.
- `docs/tests/test-crew.sh` test 1: add `assert_not_contains` for "proposes a crew" on the empty-list output.

### Questions for the developer
None — task is fully defined.
