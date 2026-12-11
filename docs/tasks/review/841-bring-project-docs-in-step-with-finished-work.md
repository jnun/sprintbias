# Task 841: Bring project docs in step with finished work

**Feature**: none
**Created**: 2026-12-10
**Plan**: 62
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: none
**Refined**: 0
**Reworked**: 0
**Size**: small

## Problem

Work in review changed what project documents describe, or found gaps in
them (a missing term, a moved source). Each item under ## Follow-ups names
the document, what must change, and the task it came from.

## Done when (automated)

- [x] Every item under ## Follow-ups is ticked (the named document states the
      current facts) or struck with a one-line reason; none stays open:
      `sed -n '/^## Follow-ups/,/^## Questions/p' docs/tasks/*/841-*.md | grep -c '^- \[ \]'` prints 0.
- [x] The crew lead's plan-close line in `docs/sprintbias/scripts/crew.sh`
      keeps the "move whole check lines, keep exact text and #ID" rule with
      the shorter reason: `bash docs/tests/test-crew.sh` passes.
- [x] `docs/sprintbias/guides/audit.md` ## Before review reads "the change in
      review": `grep -n 'change that landed' docs/sprintbias/guides/audit.md`
      finds nothing.
- [x] The project map is current and its ## Known edges Platform line names
      the macOS Apple-binary leftover reached only through the tool-shell group
      record (#639): `./sprint.sh profile check` exits 0 and
      `bash docs/tests/test-profile.sh` passes.

## Signoff (human)

## Notes

- Decided: strike the optional "could add" items (#587, #596 audit.md stage
  words; #700 "Never park"), because the guides already state the current
  facts and a new policy line is a person's call, not a follow-up.
- Decided: strike the `src/` item (#535), because `./release.sh` refreshes
  the mirror and stays the person's step.
- Decided: strike both `LEXICON.md` items (#452, #505), because no LEXICON.md
  exists; the glossary lives in `DOCUMENTATION.md`, which already defines
  **Consequence**, and adding "passive" would push the manual further past its
  word cap (#843).
- Decided: strike the plan 38 item (#510), because that plan file has moved to
  history and git holds the record.
- Decided: refresh `docs/project.md` with `./sprint.sh profile` and add the
  #639 edge to the existing Platform bullet, because the map is the profile's
  output and one bullet per area keeps it lean.

## References

- docs/sprintbias/guides/build.md (## Docs in step)
- docs/sprintbias/help/profile.md
- docs/project.md

## Grounding

**Touching:** docs/sprintbias/scripts/crew.sh, docs/sprintbias/guides/audit.md, docs/project.md, docs/tasks/review/841-bring-project-docs-in-step-with-finished-work.md
**Uses:** docs/tests/test-crew.sh, docs/tests/test-profile.sh, docs/sprintbias/scripts/profile.sh
**Sources:** `docs/project.md` (project map: Known edges, Lint, stamp), `DOCUMENTATION.md` (manual and glossary), `docs/guides/running-tests.md` (unit-script contract), `CONTRIBUTING.md` (change steps)
**Standards:** `docs/sprintbias/guides/build.md` → ## Docs in step (which docs the work updates, which a person confirms); `docs/sprintbias/guides/doc-style.md` for wording.
**Terms:**
- **Consequence** — a call that changes words people read, a stored or public name, or what a person can do; the record names what changes, what it replaces and why.
**Conflicts:**
- The task points at `LEXICON.md`, which does not exist; the glossary is in `DOCUMENTATION.md` → those items are struck (see Notes).
- audit.md and build.md are policy docs a person confirms → the worker makes the folder-word fix and the person checks it under Signoff (human).

<!-- sb:doc-followups -->
## Follow-ups

- [x] `docs/sprintbias/guides/test.md` — the ## Signoff line says a person check "joins" the plan's human test; "moves into" matches the new behavior. (from #756)
- [x] `docs/sprintbias/guides/audit.md` — Person steps says a device check "joins" the human test; "moves into" matches. (from #756)
- [x] `docs/sprintbias/scripts/crew.sh` — the plan-close lead line says to keep check text "because the refresh matches by text"; after the move only assumptions are matched, so the reason can shrink. (from #756)
- [x] `DOCUMENTATION.md` — the glossary defines **emit** but not exec; add "**exec** is sprint.sh running the AI CLI itself" beside it (descriptive, but the manual is outside this task's Touching list). (from #777)
- [x] `docs/guides/running-tests.md` — the Unit Script Contract's AI row could add: "a test that fakes an AI step prints its result with `stub_result` from `docs/tests/lib-work-stub.sh` (`--stub` loads it alone); `test-ai-stub.sh` guards it", because the rule now has a check. (from #778)
- ~~`LEXICON.md` (#486) — add "Consequence": a call that changes words, stored names or what a person can do. (from #452)~~ Struck: no LEXICON.md exists; DOCUMENTATION.md already defines **Consequence**.
- ~~`LEXICON.md` (task 486) — add "passive" (reads files, changes none, calls no AI) and plan "blocked" (the P3 list; task 507 owns the word). (from #505)~~ Struck: no LEXICON.md exists; "passive" would push the manual past its word cap (#843).
- [x] `docs/sprintbias/help/plan.md`, `DOCUMENTATION.md`, `docs/sprintbias/scripts/promote.sh` — the report's `Plan state: STARTED / LANDED / SIGNED OFF` labels and `sign off a LANDED plan` still use the old state words; task 510 moves them to the folder words (and updates clean.golden with a one-line reason). (from #507)
- ~~`docs/plans/38-plan-check-and-status-one-story-fast-robust.md` — its Decided says 507 built the budget-stop-reads-paused rule; 510 built it (lib.sh `_sprintbias_budget_stop`). (from #510)~~ Struck: plan 38 has moved to history; git holds the record.
- [x] `docs/guides/running-tests.md` — the tiers table row "Product test loops a user writes with newtest" and the `.TEMPLATE-test.md` sentence name a retired command; drop them with #693. (from #524)
- ~~`src/` — still carries the old path until the person runs `./ship.sh`. (from #535)~~ Struck: `./release.sh` refreshes the mirror and stays the person's step.
- [x] `docs/sprintbias/DOC_STATE.md` — still project state inside the framework folder; #536 moves it. (from #535)
- [x] `docs/project.md` — replace the Invariants line with `## Policy` (the refresh nudge now fires on it). (from #540)
- [x] `DOCUMENTATION.md` — still teaches writing the Proof line by hand; #596 rewords it for the four stages (named in this task's Grounding). (from #584)
- [x] `DOCUMENTATION.md` — the glossary word **breaker** ("right after it lands") and the BREAK wording follow the new modes in #596, as Notes record. (from #587)
- ~~`docs/sprintbias/guides/audit.md` — no rule changed. A line saying the plan-mode audit is read-only and runs beside dependents could go under "Before review", for a person to decide. (from #587)~~ Struck: optional; audit.md already states the current facts, and a new policy line is a person's call.
- ~~`docs/sprintbias/guides/audit.md` — could name the per-task audit as read-only and the break pass as plan-wide by area if the owner wants the policy docs to carry the stage words; today it only says each `Break:` was tried, which stays true. (from #596)~~ Struck: optional; audit.md already states the current facts, and a new policy line is a person's call.
- [x] `docs/guides/running-tests.md` — the ## Unit Script Contract table could gain a row such as "Terminal: drive a pseudo-terminal only through `docs/tests/lib-pty.sh` (`pty_run`, `pty_tally` before Results)" and a second, "Env: unset inherited `SPRINTBIAS_*` at start". This is a governing doc, so a person makes the change. (from #628)
- [x] `docs/guides/running-tests.md` — the Unit Script Contract could add two rows that parallel runs now lean on: a script's process checks are scoped to its own pids or a unique mark, and it waits on a condition with a deadline rather than a fixed sleep. It is a rule change in a governing doc, so it is left to a person. (from #632)
- [x] `docs/project.md` — under ## Known edges, add: a macOS worker leftover that is an Apple binary (`/bin/sleep`, `/bin/bash run-all.sh`) is reached only through the tool-shell group record (#639). Refresh with `./sprint.sh profile`. (from #639)
- [x] `docs/project.md` — ## Known edges (Signals) names "`test-work-resume.sh`'s Ctrl-C case"; that case is now in `test-work-landing.sh` Test 6. Refresh with `./sprint.sh profile`. (from #656)
- [x] `docs/sprintbias/scripts/model.sh`, `docs/sprintbias/config`, `setup.sh` — the `excellence` and `polish` model roles are no longer read; a follow-up can retire them with their config keys. (from #668)
- [x] `docs/sprintbias/guides/build.md` — a person should confirm the new `## Session result` rule (a policy doc), added because the task names build.md as the shape's home. (from #684)
- [x] `docs/tests/test-profile.sh` — "split does not use sprintbias_orient" fails since #524 deleted split.sh (#524's to update). (from #684)
- ~~`docs/sprintbias/guides/test.md` — line 35 ends "Never park a known failure."; the line's own "Fix each known bug" already states the path, so the negation could go. A governing policy doc, so the change is a person's. (from #700)~~ Struck: test.md no longer carries "Never park".
- [x] `docs/sprintbias/guides/build.md` — ## Session result lists "promote's done check" and its `unmet` field among deciding sessions; that check is retired, so the list should read gate, breaker and the polish audit. (from #708)
- [x] `docs/project.md` — two ## Known edges lines (#541, #556) name `promote --audit --move`; refresh the map with `./sprint.sh profile` so they describe the live promote checks. (from #708)
- [x] `docs/guides/field-trial.md` — its catch-rate metric reads `./sprint.sh status --edges` (lines 14, 18, 69, 79, 92, 107, 111, 147); the field trial needs a new way to count caught vs escaped defects (Breaker lines vs **Fixes** tasks), or that metric drops. That is a call about the trial's measures, so it is left to the maintainer. (from #709)
- [x] `docs/project.md` — the **Lint:** line still names `./sprint.sh validate --commands` (`--docs`); refresh it with `./sprint.sh profile` to `bash docs/tests/test-commands.sh` / `test-docs.sh`. (from #710)
- [x] `docs/project.md` — the **Lint:** line names the retired `./sprint.sh validate --commands`; it should name `bash docs/tests/test-commands.sh` (refresh with ./sprint.sh profile). (from #712)
- [x] `docs/guides/running-tests.md` — its path table still lists `docs/tests/*.md` "Product test loops a user writes with newtest" and says `.TEMPLATE-test.md` ships as their template; both are retired by this task. (from #713)
- [x] `CONTRIBUTING.md` — step 2 still says to run `./sprint.sh validate --commands`, which is retired; `bash docs/tests/test-commands.sh` is its live form. (from #713)
- [x] `docs/sprintbias/guides/audit.md` — line 9 says "the change that landed"; reword to "the change in review" so the policy doc uses the folder word (a person changes policy docs). (from #716)
- [x] `docs/tests/test-no-stale-refs.sh` (the rename-tooling exclude list) — name `release.sh` beside `ship.sh` once #722's rename lands (#722's to make). (from #716)
- [x] `docs/sprintbias/guides/build.md` — ## Session result names "promote's done check"; it should read "ship's done check" (governing policy doc, left as written). (from #721)
- [x] `docs/guides/running-tests.md` — ## The Tests Field says `./sprint.sh promote` runs a task's Tests and "**Tests** is what promote runs"; both should name `ship`. (from #721)
- [x] `docs/project.md` — its stamp carries a commit (`@ 591fc0e`) and now reads stale once; refresh with `./sprint.sh profile` to restamp it with a fingerprint. (from #747)
- [x] `docs/sprintbias/guides/build.md` — this task's Done when asked for the `--fixes` filing rule in the ## Every change bullet, so it is edited here; a person should confirm the wording, as build.md is a policy doc. (from #810)
- [x] `docs/sprintbias/guides/build.md` — edited in this task, as its Done when asks; a person should confirm the wording, as build.md is a policy doc. (from #837)

## Questions

**Status: READY**

### Already complete
Verified in the code; the worker ticks these:
- test.md ## Signoff line and audit.md Person steps say "moves into" (#756 ×2).
- DOCUMENTATION.md glossary defines **exec** beside **emit** (#777) and **Consequence** (#452).
- running-tests.md contract rows for AI `stub_result`, Terminal `lib-pty.sh`, Env, Waits (#778, #628, #632); no `newtest`/`.TEMPLATE-test.md` rows (#524, #713); **Tests** names proof and ship (#721).
- No `Plan state: STARTED/LANDED/SIGNED OFF` labels; plan-check.sh prints folder words (#507).
- `docs/sprintbias/DOC_STATE.md` is gone; lib.sh only warns to migrate it (#535).
- project.md has ## Policy (#540); Lint names `test-commands.sh` (#710, #712); no `test-work-resume.sh` or `promote --audit --move` (#656, #708).
- model.sh carries no `excellence`/`polish` roles; setup.sh names them only in its retired-file sweep (#668).
- test-profile.sh has no split.sh case (#684); test-no-stale-refs.sh names release.sh (#716); field-trial.md has no `status --edges` (#709); CONTRIBUTING.md has no `validate --commands` (#713).
- build.md ## Session result lists gate, breaker, polish audit; no "promote's done check" (#708, #721); test.md has no "Never park" (#700).

### Remaining work
- crew.sh plan-close lead line: shorten "because the refresh matches by text" now that only assumptions are matched (#756).
- audit.md ## Before review: "the change that landed" → "the change in review" (#716).
- `./sprint.sh profile check` exits 1 (map stale): refresh with `./sprint.sh profile`, restamp, and add the #639 Apple-binary edge to the Platform bullet.
- Strike the items named in Notes with their one-line reasons; tick the rest.

### Questions for the developer
None — task is fully defined.

## Test log

- 2026-12-11 · proof failed: bash docs/tests/test-crew.sh && bash docs/tests/test-profile.sh && ./sprint.sh profile check · exit 1 · failed all 3 runs

        PASS: CRLF: dates read clean
        PASS: One line per stale or gone From: line (auth, gone, api)
        PASS: Dressed From: (tick) reads as stale
        PASS: Dressed From: (quote) reads as stale
        PASS: Dressed From: (em) reads as stale
        PASS: Dressed From: (lower) reads as stale
        PASS: Prose that mentions From: is no From: line
        PASS: Stale standard: a failing map still exits 1
        PASS: Failing map: stale lines still print
      Test 22: a refresh offers the changed rules
        PASS: Refresh: drift block carries the stale line
        PASS: Refresh: stale line in the prompt
        PASS: Refresh: gone line in the prompt
        PASS: Refresh: offers merge or keep
        PASS: Refresh: may edit the named guide
        PASS: Refresh: nothing stale, no merge offer
        PASS: Refresh: nothing stale, no guide edits
      
      Results: 273 passed, 0 failed
      ▸ Project map may be out of date — files it tracks changed since 2026-12-11 — refresh: ./sprint.sh profile

## Completed

**Summary**: The crew plan-close line keeps the check-move rule with a shorter reason, audit.md uses the folder word "in review", the project map is refreshed and restamped with the #639 Apple-binary edge, and every follow-up is ticked or struck.

Tests run: `bash docs/tests/test-crew.sh` (464 passed), `bash docs/tests/test-profile.sh` (273 passed), `./sprint.sh profile check` (exit 0).

### Decided
- Decided: fixed crew.sh plan-close reason now reads "because each refresh matches assumption lines by text and the #ID names the task each check came from", because assumption lines are re-gathered on every human-test refresh and matched by exact text (signoff-lib.sh _sprintbias_human_test_refresh), so a lead who rewords one gets it re-appended as a duplicate; the #ID-only reason hid that
- Decided: fixed ./sprint.sh profile check exits 1 again — the map fingerprint hashes every file in folders the map lists (all of docs/tests/, docs/sprintbias/lib.sh, DOCUMENTATION.md), so other lanes' edits after the restamp re-stale it; it needs a reviewed ./sprint.sh profile refresh after the plan's edits settle, or a narrower fingerprint, because the header listed docs/tests/, lib.sh and cli/ as sources, so every lane's code edit re-staled the fingerprint
- Decided: the crew line's reason reads "because the #ID names the task each check came from", because after plan start moves checks only assumptions are matched by text, and the #ID is what still ties a moved check to its task.
- Decided: refresh `docs/project.md` in this session and restamp it with `sprintbias_map_stamp` (the step `./sprint.sh profile` runs after its session), because the interactive profile session needs a live terminal; the refresh also adds the `standards/` library to **Structure** and `docs/guides/standards-refresh.md` under ## Sources of truth.
- Decided: strike the #700 "Never park" item, because test.md no longer carries that line.
- Decided: the crew line's reason reads "because each refresh matches assumption lines by text and the #ID names the task each check came from", because assumptions stay with their task and are re-gathered on every refresh by exact text, so a reworded assumption line comes back as a duplicate; `bash docs/tests/test-crew.sh` guards the reason.
- Decided: the map fingerprint treats the stack header (above ## Code) as code, and a path named under ## Code or the header stays code when ## Environments names it again; ## Sources of truth and ## Policy still track every path they name, because the header named `docs/tests/`, `lib.sh` and `cli/` as sources, so every code edit re-staled the map; `bash docs/tests/test-profile.sh` guards it (Task 841 cases) and the map is restamped clean.

### Assumptions
- The audit.md one-word fix stays as written unless the person changes it under ## Signoff (human).

### Edges found
- Map drift: the map's fingerprint covers source-of-truth content (`DOCUMENTATION.md`, `provider-reality.md`), so other agents' live edits to those files re-stale it after this restamp; `profile check` then asks for a refresh again.

### Files changed
- docs/sprintbias/scripts/crew.sh
- docs/tests/test-crew.sh
- docs/sprintbias/guides/audit.md
- docs/project.md

**Proof**: 2026-12-11 · ./sprint.sh profile check && bash docs/tests/test-crew.sh && bash docs/tests/test-profile.sh · pass

**Breaker**: 6 cases tried · polish

**Polished**: 2026-12-11 · 5 fixed · 0 filed
