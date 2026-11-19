# Task 419: Crew lanes and task holds stall work in fast mode

**Feature**: none
**Created**: 2026-10-10
**Docs**: none
**Plan**: 30
**From plan**: none
**Depends on**: 415, 417
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: none
**Refined**: 0
**Reworked**: 1

## Problem

Crew members must stay in their member file's lane, a task held by another member is off-limits, and the lead never writes code and sends every decision to the person. When a holder stalls or a lane is idle, work waits instead of moving.

## Done when (automated)

- [x] With fast on, a member's crew prompt lets it take a task held by another member: message the holder first, and when `./sprint.sh agents` shows no live session for the holder, set **Crew** to itself, leave one takeover line on the plan's ## Crew board, and continue (`bash docs/tests/test-fast.sh` checks the crew prompt in emit mode)
- [x] With fast on, the member prompt treats May touch as a routing preference, not a wall; the **Touching:** announcement and the never-revert-others rule stay in the prompt (`bash docs/tests/test-fast.sh`)
- [x] With fast on, the lead prompt lets the lead build and carries the #417 fast rule block in place of "Raise decisions for the human one at a time", asking the person only goal questions (`bash docs/tests/test-fast.sh`)
- [x] With fast off, member and lead prompts are unchanged: the existing rules 2 and 3 and "Leave product code to the members" are present and no takeover text appears (`bash docs/tests/test-crew.sh` and `bash docs/tests/test-fast.sh`)
- [x] help/crew.md and guides/crew.md describe the fast behavior; `./sprint.sh validate --docs` passes
- [x] `bash docs/tests/run-all.sh` passes

## Signoff (human)

- [ ] Run a two-member crew with fast on; stop one member mid-task and watch the other take it over

## Notes

The **Crew** field stays the claim. A takeover leaves one line on the plan's ## Crew board: who took what from whom, and why.

Branch on #415's `sprintbias_fast_on` inside crew.sh `cmd_start` (rules 2 and 3 for members, the last lead bullet for the lead) and splice #417's `sprintbias_fast_rules` into the same `rules` string. Keep the fast wording short and positive; it loads in every crew session.

The human-owned invariants hold in fast mode too: the human approves, commits and ships (rule 6), and promote plan:N stays the human's sign-off.

Add one line to the Crew section of DOCUMENTATION.md pointing at the fast behavior, and a CHANGELOG bullet under Unreleased.

## References

docs/sprintbias/scripts/crew.sh
docs/sprintbias/help/crew.md
docs/sprintbias/guides/crew.md
docs/sprintbias/lib.sh (sprintbias_parallel_rule, the Touching and never-revert text)
docs/tests/test-crew.sh
docs/tasks/next/415-add-a-clear-fast-on-off-switch.md
docs/tasks/next/417-fast-mode-lets-agents-decide-and-ask-only-goal-que.md

## Grounding

**Sources:** `CLAUDE.md` (guiding principles; positive instruction, human-owned actions), `CONTRIBUTING.md` (surfaces kept in step, test ladder), `DOCUMENTATION.md` (Crew section: claims, lanes, ## Crew board), `docs/plans/30-fast-mode-autonomous-agents-fewer-blockers.md` (plan Goal and Policy), `docs/sprintbias/scripts/crew.sh` (member and lead start prompts), `docs/sprintbias/lib.sh` (prompt fragments, fast helpers from #415/#417)
**Terms:**
- None. (No glossary; docs/sprintbias/project.md does not exist yet.)
**Conflicts:**
- The original brief named `docs/sprintbias/tests/test-fast.sh`; the suite lives in `docs/tests/` and #415 creates `docs/tests/test-fast.sh` → use `docs/tests/test-fast.sh`.
- `sprintbias_fast_on` and `sprintbias_fast_rules` do not exist yet in lib.sh → produced by #415 and #417; recorded under **Depends on**, not a blocker.
- The lead rule "Leave product code to the members ... Raise decisions for the human one at a time" (crew.sh ~line 237) and guides/crew.md (orcha: "no product code"; "A task in doing/ held by someone else is theirs — Ask the lead") contradict fast behavior → keep them as the steady text and add the fast variant beside them in the prompt and docs.
- CONTRIBUTING step 3 keeps DOCUMENTATION.md in step with user-facing behavior; the brief named only help and guide → add one line to DOCUMENTATION.md's Crew section as well.
- Rework round 1 vs the landed code: the fast takeover test ("`./sprint.sh agents` shows no live session for the holder") reads every subagent holder as stalled, while the orcha prompt (crew.sh, "Run the members yourself as subagents") runs members as subagents by default → the orcha confirms a subagent holder's stall; `agents` alone decides only when neither holder nor orcha has a live session. The orcha's existing "Taking over" requeue (no live session and no **Crew** field) is a separate path and stays as is.

**Touching:** docs/sprintbias/scripts/crew.sh, docs/tests/test-fast.sh, docs/sprintbias/help/crew.md, docs/sprintbias/guides/crew.md, DOCUMENTATION.md, CHANGELOG.md

## Questions

**Status: READY**

### Already complete
The original Done when list landed and is verified in the code:
- `docs/sprintbias/scripts/crew.sh:289-299` — `hold_rules` fast/steady branch (takeover of a held task; May touch as a routing preference); steady rules 2 and 3 unchanged.
- `docs/sprintbias/scripts/crew.sh:342-343` — `orcha_build` fast line ("you build too"); steady "Leave product code to the members" kept.
- `docs/tests/test-fast.sh:245-276` — "Crew holds and lanes (task 419)" block covers member and orcha prompts, fast on and off.
- `docs/sprintbias/guides/crew.md:184-186`, `docs/sprintbias/help/crew.md:79-82,100`, `DOCUMENTATION.md:386-389` — fast takeover and lane wording.

Rework round 1 is not yet done: the fast `hold_rules` text still takes over on "`./sprint.sh agents` shows no live session for the holder" alone, with no orcha check for subagent holders; the `orcha_build` fast line takes over when "a member stalls" with no "subagent has returned or stopped" condition; test-fast.sh asserts the old wording; the three doc rows name only the `agents` check.

### Remaining work
- Fast `hold_rules` (crew.sh): message the holder or the orcha; take the task only when the orcha confirms the holder stalled, or when neither holder nor orcha has a live session in `./sprint.sh agents`.
- Fast `orcha_build` (crew.sh): the orcha takes over only tasks whose subagent has returned or stopped.
- `docs/tests/test-fast.sh`: assert the new wording with fast on and its absence with fast off; `bash docs/tests/test-crew.sh` stays green (steady text byte-for-byte).
- guides/crew.md "A stalled hold can be taken over" row, help/crew.md "take over a stalled task" line, DOCUMENTATION.md Crew line: name the orcha check for subagent holders. `./sprint.sh validate --docs`, `bash docs/tests/run-all.sh` pass.
- Refresh the **Proof** line and tick the Rework boxes.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: In fast mode a crew member takes over a held task only when the orcha confirms the holder stalled or neither has a live session, and the orcha takes over only tasks whose subagent has returned or stopped, so a busy subagent's task is never taken.

Fast branches in `crew.sh cmd_start`: member rules 2 and 3 (takeover of a stalled hold; May touch as a routing preference) and the lead's last bullet (lead builds; goal questions only). The #417 `sprintbias_fast_rules` block was already spliced into the shared `rules` string, so the lead carries it too. Steady prompts are byte-for-byte as before.

### Assumptions
- Decided: the takeover line format is `Takeover: #id from <holder> to <name>, because <why>`, because the notes ask for who/what/whom/why in one line.
- Decided: the lead's fast bullet keeps "You plan, route, unblock and check landed work" and adds building, because the lead still holds the plan.
- Decided (rework 1): the member prompt names why the orcha decides ("the orcha tracks its subagents, which ./sprint.sh agents never lists"), because the reason keeps an agent from falling back on `agents` alone.
- Decided (rework 1): a member in its own terminal stays subject to the `agents` check in the orcha's fast line, because the orcha has no subagent signal for it.
- Decided: guides/crew.md keeps its steady rows (orcha "no product code", "Ask the lead") and gains a fast-rule table beside them, per Grounding.

### Files changed
- docs/sprintbias/scripts/crew.sh
- docs/tests/test-fast.sh
- docs/sprintbias/help/crew.md
- docs/sprintbias/guides/crew.md
- DOCUMENTATION.md
- CHANGELOG.md

Tests run (breaker): `bash docs/tests/test-fast.sh` (139 pass), `bash docs/tests/test-crew.sh` (335 pass), `./sprint.sh validate --docs` and `--commands` (clean), `bash docs/tests/run-all.sh` (53/53 scripts green).

### Edges found
- Hold detection: a subagent holder never appears in `./sprint.sh agents`, so the holder-only check read every subagent hold as stalled; fixed by making the orcha the authority for subagent holders.
- Prompt coherence: a fast orcha got the member's rule 2, which told it to message "the orcha" (itself), wait for the orcha's confirmation, and take over only when `agents` showed no live orcha, which never holds for a running orcha, contradicting its own takeover line; fixed: a fast orcha's rule 2 points at its takeover line (`crew.sh` `take_held`).
- Doc layout: the help/crew.md "take over a stalled task" row and the DOCUMENTATION.md Crew paragraph ran past the wrap width; rewrapped.

**Breaker**: 15 cases tried · 2 fixed · 0 filed · $0.65

**Proof**: 2026-10-28 · bash docs/tests/test-fast.sh; bash docs/tests/test-crew.sh; ./sprint.sh validate --docs --commands; bash docs/tests/run-all.sh · pass

## Rework (round 1)

**Why:** The takeover test, "no live session for the holder in `./sprint.sh agents`", is wrong for the crew's default setup. A member the orcha runs as a subagent (guides/crew.md: "otherwise the orcha runs it as a subagent") never appears in `agents` under its crew name and cannot receive a message. So in fast mode, a member in its own terminal, or the orcha's next subagent, reads every subagent-held task in doing/ as stalled and takes it while the subagent is still building it. Two agents then work one task, which is the collision that holds exist to prevent. The fix is a few sentences in the fast prompt plus matching tests and doc rows, so it fits in one more pass.

**Improve:**
- [x] **Subagent-held tasks are not taken over** — with fast on, the member prompt's takeover step treats the orcha as the authority on subagent holders. The member messages the holder or the orcha, and takes the task only when the orcha confirms the holder has stalled, or when neither has a live session in `./sprint.sh agents`. The orcha prompt takes over only tasks whose subagent has returned or stopped. Steady text stays unchanged (`bash docs/tests/test-fast.sh` asserts the new wording on and its absence off; `bash docs/tests/test-crew.sh` stays green).
      Hint: `hold_rules` in `crew.sh cmd_start` (fast branch); the `orcha_build` fast line; the "Crew holds and lanes (task 419)" block in docs/tests/test-fast.sh.
      - Decided: the orcha confirms the stall, because it starts and tracks every subagent, and `agents` cannot see them.
- [x] **Docs match the takeover rule** — the "A stalled hold can be taken over" row in guides/crew.md, the help/crew.md "take over a stalled task" line, and the DOCUMENTATION.md Crew line all name the orcha check for subagent holders (`./sprint.sh validate --docs`; `bash docs/tests/run-all.sh`).
