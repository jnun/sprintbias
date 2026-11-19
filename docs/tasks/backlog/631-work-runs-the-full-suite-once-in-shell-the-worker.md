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

- [ ] The worker prompt's test rule says that for a task in a plan, a Done when
  line naming the project's full suite is met at plan close
  (`promote plan:N`), and the worker runs the task's **Tests** and the
  targeted tests for the files it changed; a task in no plan runs that line
  itself (`bash docs/tests/test-policy.sh` greps the work prompt for both
  halves).
- [ ] The work prompt stays inside `test-policy.sh`'s word caps
  (`bash docs/tests/test-policy.sh`).
- [ ] The rule names "the project's full suite" in general words: the shipped
  prompt text carries no `run-all.sh` (`bash docs/tests/test-policy.sh`).

## Signoff (human)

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

## References

docs/sprintbias/lib.sh (`sprintbias_proof_rule`, `sprintbias_plan_suite`)
docs/sprintbias/guides/test.md
docs/tests/test-policy.sh

**Touching:** docs/sprintbias/lib.sh, docs/tests/test-policy.sh, CHANGELOG.md
