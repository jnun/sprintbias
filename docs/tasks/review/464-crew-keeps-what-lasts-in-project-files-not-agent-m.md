# Task 464: Crew keeps what lasts in project files, not agent memory

**Feature**: none
**Created**: 2026-10-12
**Docs**: none
**Plan**: 35
**From plan**: none
**Depends on**: #461
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-crew.sh
**Refined**: 0
**Reworked**: 1

## Problem

On heavymetal, crew setup closed with "I also updated the crew roster in my memory notes." An agent's memory is private to that session's CLI and machine; other members and other providers never read it, so a roster or call kept there drifts from docs/crew/.

## Done when (automated)

- [x] The crew method says everything the crew needs lives in project files and members read the files, not memory notes. Proven by `bash docs/tests/test-crew.sh`
- [x] Every crew session's rules say anything that must last goes in a task or plan file, never only in a message or the agent's own memory notes, and the suite asserts it: a member's emit-mode rules (`crew dill 7`) and the orcha's (`crew orcha plan:3`) each contain "never only in a message or your memory notes". Proven by `bash docs/tests/test-crew.sh`

## Signoff (human)

- None — the wording is fully checked by the suite.

## Notes

- Decided: stated as where the record lives (project files), not as a ban on memory, because the files being the source of truth is the rule.
- Decided: assert the rule on both a member session and an orcha session, because rule 1 is shared by both and either path could drop it in a later edit; the existing assertions sit in Test 5 (member) and Test 6 (orcha).

## References

docs/sprintbias/ai/crew-setup.md
docs/sprintbias/scripts/crew.sh
docs/tests/test-crew.sh

## Grounding

**Sources:** `docs/sprintbias/scripts/crew.sh` (crew session rules, "Crew rules:" item 1), `docs/sprintbias/ai/crew-setup.md` (crew setup method), `docs/tests/test-crew.sh` (crew suite, emit-mode captures), `docs/sprintbias/guides/doc-style.md` (wording style).
**Standards:** None — no design calls; the change is one test assertion per session kind.
**Terms:**
- None. (The project has no glossary or lexicon yet; task 486 plans one.)
**Touching:** docs/tests/test-crew.sh
**Conflicts:**
- Done when item 2 was checked as proven by `test-crew.sh`, but no assertion covers the session rule (crew.sh:306) → item reopened; the work adds the assertions named in it.

## Completed

**Summary**: Crew sessions now keep everything that must last in project files rather than their own memory notes.

Fixed in place during the heavymetal plan 69 crew run (2026-10-12), then filed so the record matches the code.

Rework round 1 (2026-10-28): the suite now asserts the session rule on a member (`crew dill 7`, Test 5) and the orcha (`crew orcha plan:3`, Test 6); removing the clause from crew.sh fails both (329 passed, 2 failed), restoring it passes (331 passed, 0 failed).

**Proof**: 2026-10-28 · bash docs/tests/test-crew.sh · pass

### Files changed
docs/sprintbias/ai/crew-setup.md
docs/sprintbias/scripts/crew.sh
docs/tests/test-crew.sh

### Edges found
- regression guard: dropping the clause from the shared Crew rules block now fails the suite for both session kinds (checked by removing it)
- coverage gap: the rule was asserted only on two emit captures (steady member, steady orcha); the forms a person actually runs went unchecked — the exec launch (`./sprint.sh crew dill 7`, the rules passed to the CLI), a fast-mode orcha, a Grok member, and a member with no task. Added one assertion each in `docs/tests/test-crew.sh`; dropping the clause now fails all six (329 passed, 6 failed), restoring it passes (335 passed, 0 failed).

**Breaker**: 12 cases tried · 1 fixed · 0 filed · $0.60

## Rework (round 1)

**Why:** The second Done-when item says it is proven by `bash docs/tests/test-crew.sh`, but nothing in that suite checks the crew session rules. The rule text is in `crew.sh` (Crew rules item 1), yet no test asserts it, so a later edit to the rules block could drop the "never only in a message or your memory notes" clause and the suite would still pass. Only the setup-side wording (`crew-setup.md`) is guarded. Adding one assertion makes the proof match the claim and keeps the heavymetal lesson from regressing.

**Improve:**
- [x] **Session rules are tested** — the rules a crew member's session receives (emit mode) contain "anything that must last goes in a task file or the plan file, never only in a message or your memory notes", asserted in `bash docs/tests/test-crew.sh`.
      Hint: `docs/sprintbias/scripts/crew.sh` "Crew rules:" block; existing emit-mode captures and the `assert_contains` near "Setup keeps the crew in project files" in `docs/tests/test-crew.sh`.

## Questions

**Status: READY**

### Already complete
- `docs/sprintbias/ai/crew-setup.md:50` says the crew lives in project files and "members read the files, not your memory notes"; guarded by `docs/tests/test-crew.sh:331`.
- `docs/sprintbias/scripts/crew.sh:306` (Crew rules item 1, given to members and the orcha) says "anything that must last goes in a task file or the plan file, never only in a message or your memory notes".
- `bash docs/tests/test-crew.sh` passes today: 322 passed, 0 failed.

### Remaining work
- Add an `assert_contains` for "never only in a message or your memory notes" to Test 5 (member, `crew dill 7`) and Test 6 (orcha, `crew orcha plan:3`) in `docs/tests/test-crew.sh`; confirm the suite passes and fails when the clause is removed from crew.sh.
- Check the Rework (round 1) item and Done when item 2 once the assertions land.

### Questions for the developer
None — task is fully defined.
