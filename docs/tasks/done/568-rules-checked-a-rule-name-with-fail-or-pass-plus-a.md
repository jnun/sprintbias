# Task 568: Rules checked: a rule name with ' - fail' or ' - pass' plus a near-contract verdict reads the wrong verdict (Retry - fail closed — pass. gives Retry, fail)

**Feature**: none
**Created**: 2026-11-12
**Docs**: none
**Plan**: none
**From plan**: 41
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: #566
**Crew**: core
**Tests**: docs/tests/test-rules-checked.sh
**Refined**: 0
**Reworked**: 0

## Problem

<!-- sb:hint  Clear, simple language. Concisely define the problem at a high
     level — who is stuck, what is wrong, why it matters. 2–5 short sentences.
     User-story height — not a build plan. -->

The loose tier in sprintbias_rules_checked (docs/sprintbias/lib.sh, the `tier == 2` hit) takes the earliest separator of either kind, so a rule name that holds ` - fail ...` or ` - pass...` wins over the real ` — ` verdict whenever that verdict is near-contract. `- Retry - fail closed — pass.` reads as rule `Retry`, fail (a pass turns into a rule fail that sprintbias_judged_fails then lists); `- Retry - fail closed — Pass (a.sh:1)` the same; `- Retry - fail closed — fail: #13` keeps #13 but cuts the rule to `Retry`; `- Login - pass/fail logging — pass, a.sh:3` reads rule `Login` with evidence `/fail logging — pass, a.sh:3`. Each pairs two forms the tests already accept (the #565 rule name, the #566 near-contract verdict). Fix: in the loose tier a ` — ` hit wins over a ` - ` hit, since the contract writes ` — `; a line with only ` - ` hits keeps the first one.

## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [ ] `- Retry - fail closed — pass.` and `- Retry - fail closed — Pass (a.sh:1)` parse as rule `Retry - fail closed`, pass; `- Retry - fail closed — fail: #13` as that rule, fail, #13; `- Login - pass/fail logging — pass, a.sh:3` as rule `Login - pass/fail logging`, pass, `a.sh:3` (`bash docs/tests/test-rules-checked.sh`)
- [ ] Hyphen-only lines still read: `- Docs - fail - #21` as Docs, fail, #21, and the #565/#566/#567 cases pass (`bash docs/tests/test-rules-checked.sh`)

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

docs/sprintbias/lib.sh (sprintbias_rules_checked)
docs/tests/test-rules-checked.sh

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/tests/test-rules-checked.sh
**Standards:** docs/sprintbias/guides/test.md ## Rule format (the `### Rules checked` contract in sprintbias_rules_contract writes ` — `); docs/sprintbias/guides/test.md ## Edge cases

<!-- sb:hint  The gate adds ## Grounding here before work (sources, standards,
     terms, conflicts). The worker keeps one line in it current: the files it
     expects to change, full repo-relative paths, comma-separated, so
     parallel runs let tasks that share a file take turns,
     for example **Touching:** src/auth/login.ts, src/auth/session.ts -->

<!-- sb:hint  After work only — audit trail of what was touched. Helps committers,
     later audits, and "what broke?" recovery. List the product files you
     edited to complete the task — one repo-relative path per line. Leave this
     task file out: its folder location and git history already track it. Copy
     the two headings below to column 0
     (UNINDENTED — they are indented here only so a fresh, unworked task is not
     mistaken for a finished one), then list the paths under "Files changed":

       ## Completed

       **Summary**: <one plain sentence: what changed, for someone reading
       the project's history>

       ### Files changed
       src/auth/login.ts
       docs/tests/test-login.sh

       **Proof**: 2026-11-12 · <targeted test commands> · pass

     The **Proof** line means the task has landed: its tests passed and the
     tasks waiting on it may start. Leave it out while a test still fails.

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

     Keep the headings and **Proof** wording exact: the runner reads them
     word for word. Fill this in after work. -->

<!-- sb:hint
AI: Full task-writing guidance is in docs/sprintbias/ai/task-creation.md
Keep it plain text — no emoji, color, or ASCII art. See docs/sprintbias/guides/doc-style.md
-->

## Completed

**Summary**: The Rules checked reader's loose fallback now prefers a ` — ` verdict over a ` - ` one, reads `failed`/`passed` as verdict words, and takes the `#N` after `→` as the fix id, so dashed rule names keep their whole name.

Tests run: `bash docs/tests/test-rules-checked.sh` (81 passed: the 72 existing plus 9 new), `bash -n docs/sprintbias/lib.sh`.

Overlap: #544 (core) also edits docs/sprintbias/lib.sh; this task changed only sprintbias_rules_checked and re-read the file right before the edit.

### Files changed
docs/sprintbias/lib.sh
docs/tests/test-rules-checked.sh

### Decided
- Decided: in the loose tier the earliest ` — ` hit wins, and only a line with no ` — ` hit falls back to the earliest ` - ` hit, because the contract writes ` — ` and a rule name may hold ` - fail ...`; the whole-verdict tier keeps taking the earliest separator of either kind, since its stricter match already avoids the bug.
- Decided: `failed` reads as fail in the loose tier (and `failed, fixed` as fixed), and `passed` reads as pass for symmetry, because both are the same verdict in past tense; `failedover`-style words stay non-verdicts (whole word only).
- Decided: when a fail line holds `→ #N`, that #N is the fix id over any earlier #N, because `→ #N` is the contract's fix slot and an earlier #N is a note (`see #9`).
- Decided: no CHANGELOG line, because the `### Rules checked` reader is itself still under `## Unreleased` (the "Audits report rule by rule" entry covers it).

### Edges found
- Separator precedence: `- Retry - fail closed — pass.` read rule `Retry`, fail; now `Retry - fail closed`, pass.
- Separator precedence: `- Login - pass/fail logging — pass, a.sh:3` read rule `Login`; now the whole name with evidence `a.sh:3`.
- Verdict word: `- Logs — failed → #14` was skipped; now fail, #14.
- Fix id: `- Logs — fail (see #9) → #16` held #9; now #16.

**Proof**: 2026-11-12 · bash docs/tests/test-rules-checked.sh · pass
