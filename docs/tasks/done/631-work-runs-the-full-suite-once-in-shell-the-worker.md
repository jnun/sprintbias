# Task 631: A plan member's worker runs its task's Tests; the full suite runs once at plan close

**Feature**: none
**Created**: 2026-11-18
**Docs**: docs/guides/running-tests.md
**Plan**: 44
**From plan**: none
**Depends on**: none
**Dependents**: 635
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-policy.sh
**Refined**: 0
**Reworked**: 0

## Problem

Tasks often name the full suite in their Done when ("`bash docs/tests/run-all.sh`
is green"), and the worker runs it, because the task's own line outranks the
rule it reads in `test.md` ("the full suite runs once, at plan close"). The
suite takes over 10 minutes, longer than an AI tool call may run, so the
worker sends it to the background, starts it again and polls; on 2026-11-18
that wait ate task 478's whole run. `promote plan:N` already runs the
project's full suite (`TEST_SUITE`) once at plan close, so a plan member's
worker has no reason to run it.

## Done when (automated)

- [x] The worker prompt's test rule says that for a task in a plan, a Done when
  line naming the project's full suite is met at plan close
  (`promote plan:N`), and the worker runs the task's **Tests** and the
  targeted tests for the files it changed; a task in no plan runs that line
  itself (`bash docs/tests/test-policy.sh` greps the work prompt for both
  halves).
- [x] The work prompt stays inside `test-policy.sh`'s word caps
  (`bash docs/tests/test-policy.sh`).
- [x] The rule names "the project's full suite" in general words: the shipped
  prompt text carries no `run-all.sh` (`bash docs/tests/test-policy.sh`).

## Signoff (human)

- During the plan's next `work` run, a member whose Done when names the full
  suite finishes without starting it, and `promote plan:N` runs it once.

## Notes

- Shipped files describe this generally ("the project's full test suite"),
  with no reference to this repo's `run-all.sh`.
- Decided: the rule goes in the prompt, not in a new shell step in `work`,
  because `promote plan:N` already runs `TEST_SUITE` once with a fingerprint
  stamp (lib.sh:3682, `sprintbias_plan_suite`); a second suite run after each
  landing would duplicate it and slow every plan run.
- Decided: the line goes in `sprintbias_proof_rule` (lib.sh), next to the
  test loop the worker already reads, because the plan-close sentence in
  `test.md` reaches the worker only as a pointer and loses to the task's own
  line.
- Decided: `DOCUMENTATION.md`, `help/promote.md` and `test.md` already say
  the full suite runs once at plan close (DOCUMENTATION.md:159,
  test.md:10), so no doc changes, because each already holds it once.
- Decided: a task in no plan still runs a full-suite line itself, because no
  plan close reaches it; #632 keeps that run under 3 minutes.
- Decided: the sentence is static text in `sprintbias_proof_rule`, not
  rendered per task, because the same function feeds work exec, work emit
  (queue-wide) and crew, and the worker already reads its task's **Plan**.
- Decided: the new text fits the word budget the prompt has today (the
  `test-policy.sh` fixture renders 1123 words against a strict cap below
  1155, so about 30 words); if the sentence needs more, trim other lines of
  `sprintbias_proof_rule` rather than raise the cap, because the caps hold
  the guides-not-prompts rule from #544 and #570.

## References

docs/sprintbias/lib.sh (`sprintbias_proof_rule`, `sprintbias_plan_suite`)
docs/sprintbias/guides/test.md
docs/tests/test-policy.sh

**Touching:** docs/sprintbias/lib.sh, docs/tests/test-policy.sh, CHANGELOG.md

## Grounding

**Sources:** `docs/guides/running-tests.md` (test ladder; Policy: Test), `CLAUDE.md` (## Human-owned actions; Policy: Build), `DOCUMENTATION.md` (manual: full suite once at plan close, line 159), `docs/sprintbias/lib.sh` (`sprintbias_proof_rule`, `sprintbias_plan_suite`)
**Standards:** `docs/sprintbias/guides/test.md` → line 10 (targeted tests per change; the full suite runs once, at plan close), `CLAUDE.md` → Development rules stay in development files (shipped prompt text names no `run-all.sh`), `CLAUDE.md` → Guiding principles 2 (minimize context cost: the word cap)
**Terms:**
- None. (The project map lists no glossary.)
**Conflicts:**
- A task's Done when naming the full suite vs `test.md`'s "the full suite runs once, at plan close" → the prompt rule settles it for plan members: the plan-close run meets that line; the task's own line no longer outranks the guide.
- This repo's `docs/sprintbias/config` has `TEST_SUITE=` empty (project map: "currently empty"), so `promote plan:N` here prints "No full suite" and runs none → the shipped rule is correct for any project that sets `TEST_SUITE`; setting it in this repo is a project-config call outside this task's Touching, recorded here, and the rule still holds once it is set.

## Questions

**Status: READY**

### Already complete
- `promote plan:N` runs `TEST_SUITE` once per plan with a fingerprint stamp
  (`sprintbias_plan_suite`, docs/sprintbias/lib.sh:3688), and reruns it after
  a break pass that changed code (lib.sh:3927).
- `test.md:10`, `DOCUMENTATION.md:159` and `help/promote.md:38` already say the
  full suite runs once, at plan close.
- The shipped worker prompt carries no `run-all.sh` today (only a lib.sh
  comment at 3620 names it; that is not prompt text).
- `test-policy.sh` already caps the work prompt (1123 words now; caps 1173
  and below 1155) and passes: 195 passed, 0 failed.
- Missing: `sprintbias_proof_rule` (lib.sh:1149) has no plan-member line;
  the worker sees only the policy pointer to test.md.

### Remaining work
- Add the plan-member sentence to `sprintbias_proof_rule`: in a plan, a Done
  when line naming the project's full suite is met at plan close
  (`promote plan:N`); run the task's **Tests** and the targeted tests for the
  files changed; in no plan, run that line.
- Extend `test-policy.sh` to grep the rendered work prompt (exec fixture
  `p.0.txt`) for both halves and for the absence of `run-all.sh`.
- Keep the prompt under both word caps.
- One `### Changed` bullet in `CHANGELOG.md` under `## Unreleased`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The worker prompt's test rule now says a plan member's full-suite Done when line is met at plan close (`promote plan:N`), so the worker runs the task's **Tests** and targeted tests; a task in no plan runs the line itself.

Tests run: `bash docs/tests/test-policy.sh` (199 passed), `bash docs/tests/test-proof-loop.sh` (236 passed), `bash docs/tests/test-finish-rule.sh` (160 passed), `bash docs/tests/test-edge-cases.sh` (274 passed), `./sprint.sh validate --commands` (clean). Negative check: altering the rule's last sentence fails its `test-policy.sh` grep.

### Decided
- Decided: the sentence reads "A Done when line naming the project's full suite: in a plan, plan close (promote plan:N) meets it; run the task's **Tests** and targeted tests. In no plan, run it.", because it fits the word cap (1153 of below 1155) with no other line trimmed; "targeted tests" carries test.md's meaning (tests for the files changed), so "for the files you changed" was cut to fit.
- Decided: the submit and new lines are reflowed into longer lines, because `test-proof-loop.sh` caps `sprintbias_proof_rule` at 10 lines; the words are unchanged.
- Decided: `test-policy.sh` greps the rendered exec prompt (`p.0.txt`) for three fragments of the rule and for no `run-all.sh`, because that fixture is the one the word caps already measure.

### Edges found
- line cap: `test-proof-loop.sh` caps the proof rule at 10 lines, apart from the word cap; a new sentence must fit both.
- wording: `test-proof-loop.sh` pins "build, test, adjust, resolve, fix, submit, in that order", so that phrase cannot be trimmed to save words.

### Files changed
docs/sprintbias/lib.sh
docs/tests/test-policy.sh
CHANGELOG.md

### Rules checked
- Done when 1: the worker prompt carries the plan-member rule (plan close meets a full-suite line; run **Tests** and targeted tests; no plan → run it) — pass (docs/sprintbias/lib.sh:1192). `test-policy.sh` greps the rendered exec prompt for all three fragments (docs/tests/test-policy.sh:221-227).
- Done when 2: the work prompt stays under both word caps — pass (docs/tests/test-policy.sh:208-212). It renders 1153 words against the "below 1155" cap, and `test-policy.sh` gives 199 passed, 0 failed.
- Done when 3: the shipped prompt text has no `run-all.sh` — pass (docs/tests/test-policy.sh:228). The new sentence says "the project's full suite".
- Proof-rule line cap of 10 lines and the pinned "build, test, adjust, resolve, fix, submit, in that order" phrase — pass (docs/sprintbias/lib.sh:1187-1192). The submit bullet was reflowed with its words unchanged, and `test-proof-loop.sh` gives 236 passed, 0 failed.
- One rule reaches every worker surface, so work exec, work emit and crew all get it — pass (docs/sprintbias/scripts/work.sh:1564, work.sh:1578, crew.sh:343). All three use `$(sprintbias_proof_rule)`, so the static sentence matches the Decided line.
- Agrees with the sources of truth (test.md:10 "the full suite runs once, at plan close"; DOCUMENTATION.md:159; help/promote.md:38) — pass. The prompt now says the same thing as the guide instead of losing to the task's own line, and no doc needed a change.
- Development rules stay in development files (shipped text names no `ship.sh`, `src/` or `run-all.sh`) — pass (docs/sprintbias/lib.sh:1192).
- Decided: the plan-close run meets a member's full-suite line even when `TEST_SUITE` is empty — pass (docs/sprintbias/lib.sh:3729-3730). With an empty `TEST_SUITE`, `promote plan:N` prints "No full suite: TEST_SUITE is empty… Set it…", so the missing gate shows up at close and is not dropped silently. This repo's own empty `TEST_SUITE` (docs/sprintbias/config:116) is recorded under Grounding → Conflicts as a project-config call outside this task's Touching.
- The new test fixture isolation (unsets inherited `SPRINTBIAS_*`, renders from a framework copy) — pass (docs/tests/test-policy.sh:26-28, 169-172). This keeps the renders stable while another run is live. The quoting fix at :375 corrects a backtick command substitution that was in the expected string.
- CHANGELOG has one plain `### Changed` bullet under `## Unreleased` — pass (CHANGELOG.md:30). The `### Fixed` bullet at :59 belongs to task 630, not this one.

**Proof**: 2026-11-18 · bash docs/tests/test-policy.sh · pass
