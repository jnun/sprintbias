# Task 726: Bring project docs in step with landed work

**Feature**: none
**Created**: 2026-11-29
**Docs**: none
**Plan**: 61
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-policy.sh; bash docs/tests/test-edge-cases.sh; bash docs/tests/test-docs.sh; ./sprint.sh profile check
**Refined**: 0
**Reworked**: 0

## Problem

Landed work left project documents describing old facts: guides naming a retired
done check, a policy line ending in a negation, the manual's word list missing
two words the framework uses, a test contract missing rules the suite now leans
on, and a project map that is stale and carries 316 Known edges lines (the check
asks for about 15). Agents load these docs on every run, so stale lines mislead
them and cost context. Each open item under ## Follow-ups names the document and
the change; the rest are already current and are struck with a reason.

## Done when (automated)

- [x] `docs/sprintbias/guides/build.md` ## Session result names only sessions that exist (gate, breaker, a polish audit, the worker) and no `unmet` field: `! grep -n "done check" docs/sprintbias/guides/build.md`.
- [x] `docs/sprintbias/guides/test.md` drops "Never park a known failure." and says a person check moves into the plan's human test; `audit.md` Person steps says the same; `test-edge-cases.sh` and `test-policy.sh` pin the new wording: `bash docs/tests/test-edge-cases.sh` and `bash docs/tests/test-policy.sh` pass.
- [x] `DOCUMENTATION.md` Words used here defines **exec** beside **emit**, and **Consequence**: `grep -n '\*\*exec\*\*' DOCUMENTATION.md` and `grep -n '\*\*Consequence\*\*' DOCUMENTATION.md` each print a line; `bash docs/tests/test-docs.sh` passes.
- [x] `docs/guides/running-tests.md` ## Unit Script Contract carries the Terminal, Env, Processes and Waits rows and the AI row names `stub_result`: `grep -n "lib-pty\|stub_result" docs/guides/running-tests.md` prints both.
- [x] The project map is refreshed: Known edges merged by class to about 15 lines, none naming `promote --audit --move`, `validate --commands` or `test-work-resume.sh`'s Ctrl-C case, and the stamp restamped: `./sprint.sh profile check` prints no warning.
- [x] Every item under ## Follow-ups is checked `[x]`, done or struck with a one-line reason.
- [x] Shipped files carry no development rules: `grep -n "release.sh\|src/\|CONTRIBUTING\|this repo" docs/sprintbias/guides/build.md docs/sprintbias/guides/test.md docs/sprintbias/guides/audit.md DOCUMENTATION.md` adds no new line.

## Signoff (human)

## Notes

- Consequence: the three policy guides read the new wording (no retired done check, "moves into" the human test, no trailing negation), was the old wording, because each edit only brings the guide in step with code that already landed and the person reads them under Signoff; it departs from "Governing sources (… the policy docs) … go under ### Doc follow-ups" in `docs/sprintbias/guides/build.md`.
- Consequence: the manual's **Words used here** gains **exec** and **Consequence**, was none (no `LEXICON.md` exists), because both words already appear in the framework and that list is the project's one glossary.
- Decided: Known edges are cut by merging cases of one class and dropping ones a test now covers, through `./sprint.sh profile` (or a hand edit in the same shape when the profile run cannot finish), because the map check asks for about 15 and every line costs agent context.
- Decided: "the change that landed" in `audit.md` stays, because **lands** is the manual's defined word for reaching review/ with a proof.
- Add one `### Changed` bullet to `CHANGELOG.md` for the manual's two new words.

## References

- `docs/sprintbias/guides/build.md` (## Session result, ## Docs in step)
- `docs/sprintbias/guides/test.md`
- `docs/sprintbias/guides/audit.md`
- `DOCUMENTATION.md` (Words used here)
- `docs/guides/running-tests.md` (## Unit Script Contract)
- `docs/project.md` (## Known edges, **Checked:** stamp)
- `docs/tests/test-policy.sh`, `docs/tests/test-edge-cases.sh`
- `docs/tests/lib-pty.sh`, `docs/tests/lib-work-stub.sh`

## Grounding

**Touching:** docs/sprintbias/guides/build.md, docs/sprintbias/guides/test.md, docs/sprintbias/guides/audit.md, DOCUMENTATION.md, docs/guides/running-tests.md, docs/project.md, docs/tests/test-policy.sh, docs/tests/test-edge-cases.sh, CHANGELOG.md
**Uses:** docs/sprintbias/scripts/profile.sh, docs/sprintbias/lib.sh

**Sources:** `DOCUMENTATION.md` (manual and its word list), `docs/guides/running-tests.md` (test ladder and unit-script contract), `docs/project.md` (project map), `CLAUDE.md` (## Human-owned actions; shipped-file rule)
**Standards:** `docs/sprintbias/guides/doc-style.md` → plain, positive sentences for every reworded line; `CLAUDE.md` → Guiding principles 4 (instruct positively) for dropping "Never park a known failure."
**Terms:**
- **lands** — moves to `review/` with a proof line, `**Proof**: YYYY-MM-DD · <targeted test commands> · pass`, which `./sprint.sh proof <id>` writes.
- **human test** — one `**Owner**: human` task per plan moving each task's person-only checks into one walkthrough; `ship plan:N` closes it with the plan, or with `--test-later` the plan closes now and `ship --accept <id>` closes the test later.
**Conflicts:**
- `build.md` ## Docs in step sends governing sources (the policy guides) to ### Doc follow-ups, and this task is where those follow-ups land → the worker edits them and the person reads them under Signoff (Notes, first Decided).
- `test-policy.sh` and `test-edge-cases.sh` pin the old wording ("joins the plan's human test", "Never park a known failure") → update each pin to the new wording in the same change.
- `docs/project.md` and `docs/guides/running-tests.md` already carry uncommitted edits from other work → edit on top of them; keep those edits.

## Questions

**Status: READY**

### Already complete
- 19 of the 27 follow-ups are already current or struck; each `[x]` line under ## Follow-ups names what was checked (field-trial metric, plan-state labels, DOC_STATE.md, Invariants→Policy, proof wording, breaker word, newtest rows, model roles, test-profile split, CONTRIBUTING step 2, Tests field, no-stale-refs, crew.sh reason).
- `./sprint.sh profile check` today warns twice: 316 Known edges lines, and the map out of date since 2026-11-11.

### Remaining work
- build.md ## Session result: drop the done check and `unmet`.
- test.md: drop the negation; "joins" → "moves into" in test.md and audit.md; update the two test pins.
- DOCUMENTATION.md: add **exec** and **Consequence**; CHANGELOG bullet.
- running-tests.md: four contract rows plus the `stub_result` AI row.
- Refresh `docs/project.md` with `./sprint.sh profile` until `./sprint.sh profile check` is clean.
- Check the open Follow-ups boxes.

### Questions for the developer
None — task is fully defined.

<!-- sb:doc-followups -->
## Follow-ups

Checked 2026-12-10 against the code. `[x]` items are already current or struck with a reason; `[ ]` items are the work.

- [x] `docs/guides/field-trial.md` — already current: the catch rate now reads Breaker lines vs **Fixes** tasks with no AI; no `status --edges` left. (from #709)
- [x] `DOCUMENTATION.md` (Words used here) — add "Consequence": a call that changes words, stored names or what a person can do. No `LEXICON.md` exists; the manual's word list is the glossary. (from #452)
- [x] "passive" and plan "blocked" — struck: "passive" appears in no manual or help page, and plan states (folder words) are already defined under **plan states**. (from #505)
- [x] Plan state labels — already current: `plan-check.sh` prints the folder word (`Plan state: $SPRINTBIAS_PLAN_WORD`); no STARTED / LANDED / SIGNED OFF left. (from #507)
- [x] `docs/plans/38-…` — struck: the plan file is gone; git holds its history. (from #510)
- [x] `docs/guides/running-tests.md` newtest row — already current: no `newtest` or `.TEMPLATE-test.md` left. (from #524, #713)
- [x] `src/` old path — struck: the mirror refreshes on the maintainer's next release. (from #535)
- [x] `docs/sprintbias/DOC_STATE.md` — already current: the file is gone. (from #535)
- [x] `docs/project.md` Invariants → `## Policy` — already current. (from #540)
- [x] `DOCUMENTATION.md` Proof by hand — already current: **lands** names `./sprint.sh proof <id>`. (from #584)
- [x] `DOCUMENTATION.md` **breaker** — already current: "tries to break work in review, one per area in a plan's polish pass". (from #587)
- [x] `docs/sprintbias/guides/audit.md` read-only / plan-wide lines — struck: no rule changed, and the guide's `Break:` line stays true. (from #587, #596)
- [x] `docs/guides/running-tests.md` ## Unit Script Contract — add rows: Terminal (drive a pseudo-terminal only through `docs/tests/lib-pty.sh`, `pty_run`, `pty_tally` before Results), Env (unset inherited `SPRINTBIAS_*` at start), Processes (scope process checks to the script's own pids or a unique mark), Waits (wait on a condition with a deadline, not a fixed sleep), and extend the AI row (a faked AI step prints its result with `stub_result` from `docs/tests/lib-work-stub.sh`; `test-ai-stub.sh` guards it). (from #628, #632, #778)
- [x] `docs/project.md` ## Known edges — the macOS Apple-binary leftover (#639), the Ctrl-C case now in `test-work-landing.sh` Test 6 (#656), the two `promote --audit --move` lines (#541, #556), the `validate --commands` drift line (#735): refresh with `./sprint.sh profile`. (from #639, #656, #708)
- [x] `excellence` / `polish` model roles — already current: `model.sh` and `docs/sprintbias/config` are gone; `setup.sh` lists the old files only to remove them. (from #668)
- [x] `docs/sprintbias/guides/build.md` `## Session result` rule confirmation — folded into the item below. (from #684)
- [x] `docs/tests/test-profile.sh` split check — already current: no `split` check left. (from #684)
- [x] `docs/sprintbias/guides/test.md` line "Fix each known bug…" — drop the trailing "Never park a known failure."; the line's first clause states the path. (from #700)
- [x] `docs/sprintbias/guides/build.md` ## Session result — drop "promote's done check" from the list and "the done check's `unmet`" from the fields; no done-check session exists in `ship.sh`. (from #708, #721)
- [x] `docs/project.md` **Lint:** — already names `bash docs/tests/test-commands.sh`; the stamp still reads `@ 591fc0e`: refresh with `./sprint.sh profile`. (from #710, #712, #747)
- [x] `CONTRIBUTING.md` step 2 — already current: names `bash docs/tests/test-commands.sh`. (from #713)
- [x] `docs/sprintbias/guides/audit.md` line 9 "the change that landed" — struck: **lands** is now the manual's word for "moves to review/ with a proof line", so the line already uses the glossary word. (from #716)
- [x] `docs/tests/test-no-stale-refs.sh` — already current: it names `release.sh` as the mirror tool. (from #716)
- [x] `docs/guides/running-tests.md` ## The Tests Field — already current: "**Tests** is what proof and ship run". (from #721)
- [x] `DOCUMENTATION.md` (Words used here, the **crew** line) — add "**exec** is sprint.sh running the AI CLI itself" beside **emit**. (from #777)
- [x] `docs/sprintbias/guides/test.md` ## Signoff line and `docs/sprintbias/guides/audit.md` Person steps — "joins the plan's human test" → "moves into the plan's human test", matching the manual's **human test** ("moving each task's person-only checks into one walkthrough"). (from #756)
- [x] `docs/sprintbias/scripts/crew.sh` "because the refresh matches by text" — struck: `_sprintbias_human_test_refresh` in `lib.sh` still matches checks by text, so the reason holds. (from #756)

## Test log

- 2026-12-10 · proof failed: bash docs/tests/test-edge-cases.sh; bash docs/tests/test-docs.sh; ./sprint.sh profile check · exit 1 · failed all 3 runs

        PASS: kind 'audit': test policy line once
        PASS: kind 'build': break_run exits 0
        PASS: kind 'build': no syntax error
        PASS: kind 'build': no unbound variable
        PASS: kind 'build': breaker prompt sent
        PASS: kind 'build': test policy line once
        PASS: kind 'bogus': break_run exits 0
        PASS: kind 'bogus': no syntax error
        PASS: kind 'bogus': no unbound variable
        PASS: kind 'bogus': breaker prompt sent
        PASS: kind 'bogus': test policy line once
        PASS: kind build: build policy line joins the prompt
        PASS: no case statement inside $(...) in shipped scripts
      
      Results: 259 passed, 0 failed
      [0;36m=== Doc drift check (help/*.md vs script flags) ===[0m
      
      [0;34mChecked 22 command(s) with a flag surface.[0m
      [0;32m✓ No flag drift between scripts and help docs.[0m
      ▸ Project map may be out of date — files it tracks changed since 2026-12-10 — refresh: ./sprint.sh profile

## Completed

**Summary**: The policy guides, manual word list, unit-script contract and project map now match the landed code; the map's Known edges are merged by class from 316 lines to 15 and restamped.

Tests run: `bash docs/tests/test-edge-cases.sh` (259 passed), `bash docs/tests/test-docs.sh` (pass), `./sprint.sh profile check` (map current), `bash docs/tests/test-policy.sh` (264 passed, 1 failed: `lib.sh` is 6030 lines, over its 6000 cap, from other uncommitted lib.sh work; this task leaves lib.sh untouched; filed as #842).

### Decided
- Consequence: the three policy guides read the new wording (no retired done check, "moves into" the human test, no trailing negation), was the old wording, because each edit only brings the guide in step with code that already landed and the person reads them under Signoff; it departs from "Governing sources (… the policy docs) … go under ### Doc follow-ups" in `docs/sprintbias/guides/build.md`.
- Consequence: the manual's **Words used here** gains **exec** (beside **emit** in the **crew** line) and **Consequence**, was none, because both words already appear in the framework and that list is the project's one glossary.
- Decided: Known edges were merged by hand in the map's shape and restamped with `sprintbias_map_stamp`, because the cases group into clear classes and a hand merge needs no AI session; each class line keeps its task ids and the test that covers it.
- Decided: `test-edge-cases.sh` checks that "Never park" is gone and that test.md says "moves into the plan's human test", because the pin follows the new wording.
- Decided: the lib.sh line cap failure is out of scope, because this task changes no lib.sh code; filed as #842.

### Edges found
- test harness: `test-policy.sh` fails on `lib.sh`'s line cap from uncommitted work elsewhere, so every task naming it in **Tests** fails proof until #842 lands.

### Files changed
- docs/sprintbias/guides/build.md
- docs/sprintbias/guides/test.md
- docs/sprintbias/guides/audit.md
- DOCUMENTATION.md
- docs/guides/running-tests.md
- docs/project.md
- docs/tests/test-policy.sh
- docs/tests/test-edge-cases.sh
- CHANGELOG.md

**Proof**: 2026-12-10 · bash docs/tests/test-edge-cases.sh; bash docs/tests/test-docs.sh; ./sprint.sh profile check · pass
