# Task 964: profile offers a Check: line for each fast rule check the project already has

**Feature**: none
**Created**: 2026-12-14
**Plan**: 76
**From plan**: none
**Depends on**: none
**Size**: small
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-profile.sh
**Refined**: 0
**Reworked**: 0

## Problem

`Check:` lines under a policy doc's rules are the project's fast rule checks: `work` runs them as each task lands, with up to two repair rounds, whatever the task's **Tests** line says. A client project had exactly such checks (grep guards, a sync-registry test, plist checks, a one-minute compile) and none as `Check:` lines (`profile check`: 0 checked), so a task that broke the registry landed. The profile session counts rules as checked or judged but never offers to turn the checks a project already has into `Check:` lines.

## Done when (automated)

Delivers plan 76's Goal: a project's fast rule checks become `Check:` lines that run on every task.

- [x] The profile prompt has one rule: find the project's fast checks (a lint, a grep guard, a registry or contract test, a compile that runs in about a minute or less) and offer each as a `Check:` line under the policy rule it enforces, written once the person confirms, since only a person changes a rule. `bash docs/tests/test-profile.sh`
- [x] The prompt's write rule allows that one edit: a confirmed `Check:` line under a rule in a policy doc the map's ## Policy names, and nothing else outside the map. `bash docs/tests/test-profile.sh`
- [x] The rule leaves the full suite and simulator or device runs to `TEST_SUITE`, so a `Check:` line stays fast. `bash docs/tests/test-profile.sh`
- [x] A one-shot profile pass (no live session) lists the offers in its reply and writes no `Check:` line; with no policy doc under the map's ## Policy, the prompt has it list the offers with one plain line that no policy doc holds them, and write none. `bash docs/tests/test-profile.sh`

## Signoff (human)

None — the scripts prove it.

## Notes

- Decided: an offer in the profile session, because policy docs are the person's and `Check:` is already the one mechanism that runs a rule check on every task.
- Decided: widen `_WRITE_RULE` (profile.sh:223) with one clause in the `_ADOPT_RULE` pattern, because today the prompt says it may write only the map, so an offer it may not write would stall at the person's yes.
- Decided: a check that enforces no written rule is offered with a one-line rule for it, because a `Check:` line belongs to a rule (`sprintbias_policy_rules`) and has no home alone.
- Decided: the one-shot clause follows the same test as the existing yellow Note (exec mode and no live session); emit mode keeps the confirm-then-write rule, because the host agent that runs an emitted prompt can ask the person.
- Decided: `help/profile.md` and the `DOCUMENTATION.md` profile sentence name the offer in one line each, because a new thing profile does is a user-facing change and the surfaces stay in step.
- Source: client feedback on plan 4 (2026-12-14), items 3 and 5.

## References

docs/sprintbias/scripts/profile.sh (the profile prompt, `sprintbias_rule_coverage`)
docs/sprintbias/lib.sh (`sprintbias_policy_checks`, `sprintbias_run_checks`)
docs/sprintbias/guides/test.md (rules and their Check: lines)
DOCUMENTATION.md (`Check:` lines)

## Grounding

**Touching:** docs/sprintbias/scripts/profile.sh, docs/tests/test-profile.sh, docs/sprintbias/help/profile.md, DOCUMENTATION.md, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh (`sprintbias_interactive_ok`, `sprintbias_run_interactive`, `sprintbias_policy_rules`, `sprintbias_cfg`)

**Sources:** `docs/sprintbias/scripts/profile.sh` (the profile prompt and its write rule), `DOCUMENTATION.md` (`Check:` lines, only a person changes a rule), `docs/sprintbias/help/profile.md` (what profile does), `docs/guides/running-tests.md` (unit-script contract)
**Standards:** `docs/sprintbias/guides/test.md` → ## Rule format (a `Check:` line is a fast command indented under its rule, first backticked span); `docs/sprintbias/guides/doc-style.md` → ## Instructions (the new prompt rule states the path positively)
**Terms:**
- None.
**Conflicts:**
- `_WRITE_RULE` (profile.sh:223) says "Do not modify any other files", and the create-mode form allows only the map and a new project's build guide → the work adds one clause beside `_ADOPT_RULE`: a confirmed `Check:` line under a rule in a doc the map's ## Policy names.
- The prompt is built before profile.sh knows it falls back to one-shot (the `sprintbias_interactive_ok` check sits after `APPEND_PROMPT`) → move that check above the prompt and add the one-shot clause (list the offers, write none) only on that path; the test's `_render` runs with `</dev/null`, which is that path.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `profile.sh` counts rules (`sprintbias_rule_coverage`) but its prompt has no rule that finds a project's fast checks or offers them as `Check:` lines.
- `_WRITE_RULE` (profile.sh:223, :298) allows only the map (and a new project's build guide); `_ADOPT_RULE` adds the adopted-guide clauses only.
- The prompt names TEST_SUITE (`_SUITE_RULE`) but never sets the fast/slow line between it and a `Check:` line.
- `test-profile.sh` `_render` (Task 702) already captures the rendered prompt through a stub `claude`; it has no case for `Check:` offers.

### Remaining work
- Add the prompt rule: find the fast checks (lint, grep guard, registry or contract test, a compile of about a minute or less), offer each as a `Check:` line under the policy rule it enforces (a one-line rule for a check with none), write once the person confirms.
- Widen the write rule with one clause: a confirmed `Check:` line under a rule in a policy doc the map's ## Policy names.
- State in the rule that the full suite and simulator or device runs stay with `TEST_SUITE`.
- One-shot path (exec, no live session): list the offers, write none; with no ## Policy doc, list them with one line that no policy doc holds them.
- `test-profile.sh` cases for each line above via `_render`, the no-Policy map case included; one line each in `help/profile.md` and `DOCUMENTATION.md`; a CHANGELOG bullet under ### Added.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: The profile prompt now finds the project's fast checks and offers each as a `Check:` line under the policy rule it enforces, writing it only once the person confirms in a live session, and listing the offers without writing in a one-shot pass or when no policy doc exists.

### Decided
- Decided: an offer in the profile session, because policy docs are the person's and `Check:` is already the one mechanism that runs a rule check on every task.
- Decided: the write-rule clause joins `_ADOPT_RULE` (after the map write rule) only on the live path, because a one-shot pass writes no `Check:` line, so it gets no permission to.
- Decided: `_ONE_SHOT` (exec mode and no live session) is computed once above the prompt and reused by the yellow Note, because the prompt and the Note follow the same test; emit mode keeps confirm-then-write, since its host agent can ask the person.
- Decided: the no-Policy case is prompt text in every mode, because in create mode the session itself may write the map's ## Policy, so only the session knows whether a policy doc exists when it offers.
- Decided: the TEST_SUITE line's "(the one write outside the map you may make)" now reads "(a write outside the map you may make)", because the `Check:` clause made it false.

### Checks run
- `bash docs/tests/test-profile.sh` — 359 passed, 0 failed (Test 14c new).
- `bash docs/tests/test-docs.sh`, `bash docs/tests/test-commands.sh` — clean.

**Test 14c** guards: the prompt finds fast checks and offers them under their rule; the full suite and device runs stay with TEST_SUITE; a one-shot pass (exec, no tty) lists and writes none and gets no write clause; a live (emit) session writes once confirmed and its write rule allows that edit; the no-Policy line is present; update mode carries the clause; no stray backslash; TEST_SUITE no longer claims to be the only outside write.

### Edges found
- prompt-contradiction: the TEST_SUITE line called itself "the one write outside the map", false once the `Check:` clause exists; reworded and guarded.
- Round trips: a ## Policy line naming a framework guide (`**Build:** \`docs/sprintbias/guides/build.md\``, a form lib.sh accepts) let the write clause put a `Check:` line in a file setup.sh replaces on update; the clause and the no-Policy line now name policy docs outside docs/sprintbias/ (profile.sh:360, :369). Guarded by Test 14c's breaker case (test-profile.sh:911).
- Round trips: a section-scoped ## Policy line (`\`docs/guides/rules.md\` (## Testing)`) let a new one-line rule and its `Check:` land outside that section, where `sprintbias_policy_checks` never reads it; the clause now keeps it inside the named section (profile.sh:361).

### Files changed
- docs/sprintbias/scripts/profile.sh
- docs/tests/test-profile.sh
- docs/sprintbias/help/profile.md
- DOCUMENTATION.md
- CHANGELOG.md

### Rules checked
- Rule format: a `Check:` line is a fast command, first backticked span, indented under its rule — pass (docs/sprintbias/scripts/profile.sh:366)
- Full suite runs on its own, outside the task; Check: lines stay fast — pass (docs/sprintbias/scripts/profile.sh:368)
- Only a person changes a rule (DOCUMENTATION.md) — pass (docs/sprintbias/scripts/profile.sh:347, one-shot writes none)
- Each test case names the real failure it guards — pass (docs/tests/test-profile.sh:862, :908)
- Each Check: written is one `work` runs (policy docs the map names, their section) — fail, fixed (docs/sprintbias/scripts/profile.sh:360)
- Shipped files carry no development-only references — pass (docs/sprintbias/scripts/profile.sh; only a pre-existing "src/" example at :325)

**Breaker**: 10 cases tried · 2 fixed · 0 filed · $0.86

**Proof**: 2026-12-15 · bash docs/tests/test-profile.sh · pass
