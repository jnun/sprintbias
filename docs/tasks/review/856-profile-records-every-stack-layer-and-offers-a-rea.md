# Task 856: Profile records every stack layer and offers a ready audit task

**Feature**: none
**Created**: 2026-12-10
**Plan**: 63
**From plan**: none
**Depends on**: 853
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-profile.sh
**Refined**: 0
**Reworked**: 0

## Problem

For one stack, profile pointed six standards layers at the team's own guides, adopted none, and wrote no line at all for three more layers (_cross-cutting, fastapi, mobile). A layer with no line is a gap nobody sees, and a pointer layer is never compared with later standard updates. Profile also suggests `./sprint.sh newtask "Audit the code against our policy docs"`, which creates an empty task the person must write.

## Done when (automated)

- [x] The STANDARDS offer in `docs/sprintbias/scripts/profile.sh` tells the session to write one ## Sources of truth line for every layer on the stack's row: adopted, the team's own, or later; a layer the person skips is written as later; a refresh re-offers each layer that is missing or later; `bash docs/tests/test-profile.sh` (create and update prompts both carry the rule).
- [x] `docs/sprintbias/standards/_index.md` ## Adopt gives the later line's exact form beside the adopted and team's-own forms, and `./sprint.sh profile check` stays green on a map holding a later line; `bash docs/tests/test-profile.sh`.
- [x] Profile's one audit offer covers both kinds of layer: each adopted layer, and each layer pointed at the team's own document, gets a one-time comparison with its standard in that task; with no adopted or pointed layer and a ## Policy already present, no offer prints; once the task exists in any docs/tasks/ folder, no offer prints; `bash docs/tests/test-profile.sh` and `bash docs/tests/test-policy.sh`.
- [x] The audit task profile files is filled in, never a bare title: its Problem names the adopted and pointed layers, its Done when names the `docs/sprintbias/guides/audit.md` ## Standards routine, the report path `docs/history/<YYYY-MM-DD>-standards-audit.md` and a backticked check, and its Notes say the project's own guide wins where it differs from the standard; a body built from a fixture map passes the readiness check's brief rule (Done when names a backticked test or command); `bash docs/tests/test-profile.sh`.

## Signoff (human)

## Notes

- Field report: the person adopted _cross-cutting, fastapi and mobile by hand after profile left them out.
- Consequence: a layer the person defers now writes `**<Layer>:** later — not adopted yet` under ## Sources of truth, was "Later records nothing; the next refresh offers it again", because a layer with no line is a gap nobody sees.
- Consequence: profile's audit offer files a filled task (run `./sprint.sh newtask` with the existing baseline title `Audit the code against our policy docs`, then write its body), was an offer to run a bare `newtask` the person had to write, because an empty task stalls at the readiness check. The title stays, so the existing dedupe in `sprintbias_baseline_offer` and `test-policy.sh` keep working.
- Decided: one audit task covers the policy docs' `Check:` lines and every adopted or pointed layer, because two audit tasks over the same code would duplicate findings; it follows audit.md ## Standards (one fix task per gap, grouped under one plan).
- Decided: the profile session's write rule widens to the one task file it creates, because the body is written by the session that knows the layers; the body's shape is fixed text in profile.sh so a test can check it (strict policy beats re-deciding).
- Decided: the report lands at `docs/history/<YYYY-MM-DD>-standards-audit.md`, because docs/history/ already holds dated records of why an area is the way it is.
- Decided: the chat conversation's same bare offer in `docs/sprintbias/ai/conversation.md` is out of scope, because it is a different code path; filed as #866.
- Depends on 853, which also edits profile.sh (TEST_SUITE); the two run in sequence.

## References

docs/sprintbias/scripts/profile.sh
docs/sprintbias/standards/_index.md (Stacks table)
docs/sprintbias/guides/audit.md (## Standards)
docs/sprintbias/help/profile.md
docs/tests/test-profile.sh (Tests 19-21)
docs/tests/test-policy.sh (baseline offer)

## Grounding

**Touching:** docs/sprintbias/scripts/profile.sh, docs/sprintbias/standards/_index.md, docs/sprintbias/help/profile.md, docs/tests/test-profile.sh, docs/tests/test-policy.sh, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/create-task.sh, docs/sprintbias/scripts/gate-lib.sh, docs/sprintbias/guides/audit.md
**Sources:** `docs/sprintbias/help/_registry` (command catalog; profile's flags are unchanged), `DOCUMENTATION.md` (product manual; its profile text changes only if it describes "later"), `docs/guides/running-tests.md` (test ladder)
**Standards:** `docs/sprintbias/standards/_index.md` → ## Adopt (pointer line forms); `docs/sprintbias/guides/audit.md` → ## Standards (the audit routine the task names); `docs/tasks/.TEMPLATE-task.md` → task rules (the filled body's shape)
**Terms:**
- None.
**Conflicts:**
- `_index.md` ## Adopt and `help/profile.md` say later records nothing → the work changes both to the later line, per the Consequence in Notes.
- `audit.md` ## Standards runs "on request" only → profile's filed task is that request; audit.md stays as written.

## Questions

**Status: READY**

### Already complete
- `profile.sh` STANDARDS offer (task 829): matches the stack to a ## Stacks row and offers adopt / team's own / later; adopted guides are created per ## Adopt (Test 19).
- `sprintbias_stale_standards` (task 830) flags adopted guides older than their standard (Test 21).
- `sprintbias_baseline_offer` offers the baseline title once, deduped across docs/tasks/ (test-policy.sh), but as a bare `newtask`.
- Missing: later writes no line; skipped layers write nothing; pointed layers get no comparison; the filed task is empty.

### Remaining work
- Later and skipped layers write a later line; refresh re-offers missing or later layers; _index.md and help/profile.md state the form.
- The audit offer covers adopted and pointed layers and files a filled task under the baseline title.
- Tests in test-profile.sh for each Done when line; update test-policy.sh's offer string; CHANGELOG bullet.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Profile now writes a Sources of truth line for every layer on the stack's row (later included), and its one audit offer covers adopted and pointed layers and files the baseline task with a fixed, filled body.

Tests run: `bash docs/tests/test-profile.sh` (316 passed), `bash docs/tests/test-policy.sh` (all baseline cases pass; 2 failures are lib.sh's line cap and a comment block at lib.sh:5586, code this task did not touch), `bash docs/tests/test-commands.sh` (green).

### Decided
- Decided: fixed a `— the team’s own standard` line with a curly apostrophe is read as a pointed layer under any locale (`team[^ ]*s own standard`), because a C-locale awk reads ’ as three bytes, so the layer dropped out of the audit offer and body
- Consequence: a layer the person defers now writes `**<Layer>:** later — not adopted yet` under ## Sources of truth, was "Later records nothing; the next refresh offers it again", because a layer with no line is a gap nobody sees.
- Consequence: profile's audit offer files a filled task (`./sprint.sh newtask "Audit the code against our policy docs"`, then the fixed body), was an offer to run a bare `newtask`, because an empty task stalls at the readiness check.
- Decided: the shell reads a layer line by its ## Adopt wording (`— adopted from the … standard`, `— the team's own standard`, `later — not adopted yet`), because the wording already names the kind and no folder lookup is needed (new `sprintbias_standards_layers` in profile.sh).
- Decided: the offer condition is read from the map at prompt time (no ## Policy, or an adopted or pointed layer); a layer first adopted in an update session on a map that already has ## Policy and no layers gets the offer at the next refresh, because the shell cannot see what the session will write, and the Done when fixes "no offer" for that map.
- Decided: the body lists the layers the map records when profile starts, and the session adds those adopted or pointed in the same session, because the session writes the map after the prompt is built.
- Decided: a team's-own line matches `team[^ ]*s own standard`, because an AI often writes the curly `team’s` and a C-locale awk reads it as three bytes, so the pointed layer dropped out of the audit offer.

### Edges found
- quoting: an apostrophe inside a double-quoted `${var:+…}` expansion broke the prompt string (unexpected EOF); reworded the write rule.
- CRLF map: a pointed-only map with CRLF line endings still yields the offer (Test 24).

### Tests added
- test-profile.sh Test 19 (extended): create and update prompts carry the every-layer, skipped-is-later and re-offer rules.
- Test 23: ## Adopt states the later form beside the other two; profile check is green on a map holding a later line.
- Test 24: offer prints for adopted/pointed layers with ## Policy, names them, skips later layers; no offer with only later layers; no offer once the task exists.
- Test 25: the body built from a fixture map names the ## Standards routine, report path and backticked check, and passes `sprintbias_done_when_testable`.
- test-policy.sh baseline block: adopted layer with ## Policy brings the offer back once; a later-only layer does not.

### Files changed
- docs/sprintbias/scripts/profile.sh
- docs/sprintbias/standards/_index.md
- docs/sprintbias/help/profile.md
- docs/tests/test-profile.sh
- docs/tests/test-policy.sh
- CHANGELOG.md

**Proof**: 2026-12-11 · bash docs/tests/test-profile.sh · pass

**Breaker**: 46 cases tried · polish

**Polished**: 2026-12-11 · 6 fixed · 2 filed
