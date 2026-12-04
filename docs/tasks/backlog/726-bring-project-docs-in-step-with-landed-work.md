# Task 726: Bring project docs in step with landed work

**Feature**: none
**Created**: 2026-11-29
**Docs**: none
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: none
**Refined**: 0
**Reworked**: 0

## Problem

Landed work changed what project documents describe, or found gaps in
them (a missing term, a moved source). Each item under ## Follow-ups names
the document, what must change, and the task it came from.

## Done when (automated)

- [ ] Every item under ## Follow-ups is resolved: the named document states
      the current facts, or the item is struck with a one-line reason.
- [ ] Project-map items are settled: `./sprint.sh profile check` is clean.

## Signoff (human)

<!-- sb:hint  What only a person can judge: user stories to try, screens to
     look at, real hardware to try. Never holds the work: in a plan these
     gather into one human test, run at the end. Leave empty when a machine
     proves everything. -->

- [ ]

## Notes

<!-- sb:hint  Optional helpful hints that assist the developer: constraints, edge
     cases, gotchas. Guidance from answered questions also lives here when it
     shapes how (and is not already a success criterion). Leave empty if none. -->

## References

<!-- sb:hint  Direct paths to docs or files known to be related. One path per
     line. Leave empty if none. -->

<!-- sb:hint  The gate adds ## Grounding here before work (sources, standards,
     terms, conflicts). The worker keeps one line in it current: the files it
     expects to change, full repo-relative paths, comma-separated, so
     parallel runs let tasks that share a file take turns,
     for example **Touching:** src/auth/login.ts, src/auth/session.ts -->

<!-- sb:hint  After work only — audit trail of what was touched. Helps committers,
     later audits, and "what broke?" recovery. List the product files you
     edited to complete the task — one repo-relative path per line. Leave this
     task file out: its folder location already tracks it. Copy
     the two headings below to column 0
     (UNINDENTED — they are indented here only so a fresh, unworked task is not
     mistaken for a finished one), then list the paths under "Files changed":

       ## Completed

       **Summary**: <one plain sentence: what changed, for someone reading
       the project's history>

       ### Files changed
       src/auth/login.ts
       docs/tests/test-login.sh

     Then prove it: ./sprint.sh proof <id> "<targeted test command>" runs the
     command and, on a pass, writes the **Proof** line last in ## Completed.
     That line means the task has landed: its tests passed and the tasks
     waiting on it may start.

     Each call you made while working (a format, a limit, a reading of the
     task) goes under ## Completed; the person sees it at the end of the run:

       ### Decided
       one bullet per call: - Decided: X, because Y

     What only a person can confirm (a device, a live account) goes under
     ## Completed too; it joins the plan's human test:

       ### Assumptions
       - The scanner sends one line per barcode

     When the work made a source of truth wrong and updating it is out of
     scope (or it is a governing source), add under ## Completed:

       ### Doc follow-ups
       - `docs/GLOSSARY.md` — add "plan"; the code now uses it

     Keep the headings exact: the runner reads them word for word. Fill this in after work. -->

<!-- sb:hint
AI: Full task-writing guidance is in docs/sprintbias/ai/task-creation.md
Keep it plain text — no emoji, color, or ASCII art. See docs/sprintbias/guides/doc-style.md
-->

<!-- sb:doc-followups -->
## Follow-ups

- [ ] `docs/guides/field-trial.md` — its catch-rate metric reads `./sprint.sh status --edges` (lines 14, 18, 69, 79, 92, 107, 111, 147); the field trial needs a new way to count caught vs escaped defects (Breaker lines vs **Fixes** tasks), or that metric drops. That is a call about the trial's measures, so it is left to the maintainer. (from #709)
- [ ] `LEXICON.md` (#486) — add "Consequence": a call that changes words, stored names or what a person can do. (from #452)
- [ ] `LEXICON.md` (task 486) — add "passive" (reads files, changes none, calls no AI) and plan "blocked" (the P3 list; task 507 owns the word). (from #505)
- [ ] `docs/sprintbias/help/plan.md`, `DOCUMENTATION.md`, `docs/sprintbias/scripts/promote.sh` — the report's `Plan state: STARTED / LANDED / SIGNED OFF` labels and `sign off a LANDED plan` still use the old state words; task 510 moves them to the folder words (and updates clean.golden with a one-line reason). (from #507)
- [ ] `docs/plans/38-plan-check-and-status-one-story-fast-robust.md` — its Decided says 507 built the budget-stop-reads-paused rule; 510 built it (lib.sh `_sprintbias_budget_stop`). (from #510)
- [ ] `docs/guides/running-tests.md` — the tiers table row "Product test loops a user writes with newtest" and the `.TEMPLATE-test.md` sentence name a retired command; drop them with #693. (from #524)
- [ ] `src/` — still carries the old path until the person runs `./ship.sh`. (from #535)
- [ ] `docs/sprintbias/DOC_STATE.md` — still project state inside the framework folder; #536 moves it. (from #535)
- [ ] `docs/project.md` — replace the Invariants line with `## Policy` (the refresh nudge now fires on it). (from #540)
- [ ] `DOCUMENTATION.md` — still teaches writing the Proof line by hand; #596 rewords it for the four stages (named in this task's Grounding). (from #584)
- [ ] `DOCUMENTATION.md` — the glossary word **breaker** ("right after it lands") and the BREAK wording follow the new modes in #596, as Notes record. (from #587)
- [ ] `docs/sprintbias/guides/audit.md` — no rule changed. A line saying the plan-mode audit is read-only and runs beside dependents could go under "Before review", for a person to decide. (from #587)
- [ ] `docs/sprintbias/guides/audit.md` — could name the per-task audit as read-only and the break pass as plan-wide by area if the owner wants the policy docs to carry the stage words; today it only says each `Break:` was tried, which stays true. (from #596)
- [ ] `docs/guides/running-tests.md` — the ## Unit Script Contract table could gain a row such as "Terminal: drive a pseudo-terminal only through `docs/tests/lib-pty.sh` (`pty_run`, `pty_tally` before Results)" and a second, "Env: unset inherited `SPRINTBIAS_*` at start". This is a governing doc, so a person makes the change. (from #628)
- [ ] `docs/guides/running-tests.md` — the Unit Script Contract could add two rows that parallel runs now lean on: a script's process checks are scoped to its own pids or a unique mark, and it waits on a condition with a deadline rather than a fixed sleep. It is a rule change in a governing doc, so it is left to a person. (from #632)
- [ ] `docs/project.md` — under ## Known edges, add: a macOS worker leftover that is an Apple binary (`/bin/sleep`, `/bin/bash run-all.sh`) is reached only through the tool-shell group record (#639). Refresh with `./sprint.sh profile`. (from #639)
- [ ] `docs/project.md` — ## Known edges (Signals) names "`test-work-resume.sh`'s Ctrl-C case"; that case is now in `test-work-landing.sh` Test 6. Refresh with `./sprint.sh profile`. (from #656)
- [ ] `docs/sprintbias/scripts/model.sh`, `docs/sprintbias/config`, `setup.sh` — the `excellence` and `polish` model roles are no longer read; a follow-up can retire them with their config keys. (from #668)
- [ ] `docs/sprintbias/guides/build.md` — a person should confirm the new `## Session result` rule (a policy doc), added because the task names build.md as the shape's home. (from #684)
- [ ] `docs/tests/test-profile.sh` — "split does not use sprintbias_orient" fails since #524 deleted split.sh (#524's to update). (from #684)
- [ ] `docs/sprintbias/guides/test.md` — line 35 ends "Never park a known failure."; the line's own "Fix each known bug" already states the path, so the negation could go. A governing policy doc, so the change is a person's. (from #700)
- [ ] `docs/sprintbias/guides/build.md` — ## Session result lists "promote's done check" and its `unmet` field among deciding sessions; that check is retired, so the list should read gate, breaker and the polish audit. (from #708)
- [ ] `docs/project.md` — two ## Known edges lines (#541, #556) name `promote --audit --move`; refresh the map with `./sprint.sh profile` so they describe the live promote checks. (from #708)
- [ ] `docs/project.md` — the **Lint:** line still names `./sprint.sh validate --commands` (`--docs`); refresh it with `./sprint.sh profile` to `bash docs/tests/test-commands.sh` / `test-docs.sh`. (from #710)
- [ ] `docs/project.md` — the **Lint:** line names the retired `./sprint.sh validate --commands`; it should name `bash docs/tests/test-commands.sh` (refresh with ./sprint.sh profile). (from #712)
- [ ] `docs/guides/running-tests.md` — its path table still lists `docs/tests/*.md` "Product test loops a user writes with newtest" and says `.TEMPLATE-test.md` ships as their template; both are retired by this task. (from #713)
- [ ] `CONTRIBUTING.md` — step 2 still says to run `./sprint.sh validate --commands`, which is retired; `bash docs/tests/test-commands.sh` is its live form. (from #713)
- [ ] `docs/sprintbias/guides/audit.md` — line 9 says "the change that landed"; reword to "the change in review" so the policy doc uses the folder word (a person changes policy docs). (from #716)
- [ ] `docs/tests/test-no-stale-refs.sh` (the rename-tooling exclude list) — name `release.sh` beside `ship.sh` once #722's rename lands (#722's to make). (from #716)
- [ ] `docs/sprintbias/guides/build.md` — ## Session result names "promote's done check"; it should read "ship's done check" (governing policy doc, left as written). (from #721)
- [ ] `docs/guides/running-tests.md` — ## The Tests Field says `./sprint.sh promote` runs a task's Tests and "**Tests** is what promote runs"; both should name `ship`. (from #721)
- [ ] `docs/project.md` — its stamp carries a commit (`@ 591fc0e`) and now reads stale once; refresh with `./sprint.sh profile` to restamp it with a fingerprint. (from #747)
- [ ] `DOCUMENTATION.md` — the glossary defines **emit** but not exec; add "**exec** is sprint.sh running the AI CLI itself" beside it (descriptive, but the manual is outside this task's Touching list). (from #777)
- [ ] `docs/sprintbias/guides/test.md` — the ## Signoff line says a person check "joins" the plan's human test; "moves into" matches the new behavior. (from #756)
- [ ] `docs/sprintbias/guides/audit.md` — Person steps says a device check "joins" the human test; "moves into" matches. (from #756)
- [ ] `docs/sprintbias/scripts/crew.sh` — the plan-close lead line says to keep check text "because the refresh matches by text"; after the move only assumptions are matched, so the reason can shrink. (from #756)
- [ ] `docs/guides/running-tests.md` — the Unit Script Contract's AI row could add: "a test that fakes an AI step prints its result with `stub_result` from `docs/tests/lib-work-stub.sh` (`--stub` loads it alone); `test-ai-stub.sh` guards it", because the rule now has a check. (from #778)
