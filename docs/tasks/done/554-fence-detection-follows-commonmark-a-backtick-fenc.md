# Task 554: Fence detection follows CommonMark: a backtick fence line whose info string holds a backtick (prose like ```` ``` ````) is text, not a fence, in every fence toggle in lib.sh (sprintbias_has_proof, sprintbias_policy_checks, and the other three), status-task.sh and work.sh; one shared awk pattern, with a test-proof-loop case where a Notes line like that sits before ## Completed and the proof still counts

**Feature**: none
**Created**: 2026-11-12
**Docs**: none
**Plan**: 41
**From plan**: 41
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: core
**Tests**: bash docs/tests/test-proof-loop.sh
**Refined**: 0
**Reworked**: 0

## Problem

A task or policy doc that writes about fences in prose (a line that opens with a
backtick run and quotes a fence) toggled every fence reader in the engine, so
everything after it read as code: a real proof line under ## Completed stopped
counting and Check: rules were skipped.

## Done when (automated)

- [x] One shared awk function decides fence lines the CommonMark way: a backtick line whose info string holds a backtick is text (`bash docs/tests/test-proof-loop.sh`)
- [x] A Notes line like that before ## Completed leaves the proof counted, in sprintbias_has_proof and the task index (`bash docs/tests/test-proof-loop.sh`)
- [x] A real fence still hides a proof line inside it (`bash docs/tests/test-proof-loop.sh`)

## Signoff (human)

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/status-task.sh, docs/sprintbias/scripts/work.sh, docs/tests/test-proof-loop.sh, CHANGELOG.md
**Standards:** CommonMark fenced code blocks (spec 4.5); bash 3.2 safe (no case patterns inside command substitution)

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

**Summary**: Every fence reader in the engine now shares one CommonMark rule, so a prose line that quotes a fence in backticks no longer swallows the proof line or rules after it.

Tests run: bash docs/tests/test-proof-loop.sh (130/0), test-work-parallel.sh (78/0), test-dep-work.sh, test-policy.sh, test-consequences.sh, test-rules-checked.sh, test-fast.sh, test-edge-cases.sh, test-status-feedback.sh, test-crew.sh, test-profile.sh, ./sprint.sh validate --commands.

### Files changed
docs/sprintbias/lib.sh
docs/sprintbias/scripts/status-task.sh
docs/sprintbias/scripts/work.sh
docs/tests/test-proof-loop.sh
docs/tests/test-work-parallel.sh
CHANGELOG.md

### Decided
- Decided: the shared pattern is one awk function, sb_fence, held in SPRINTBIAS_AWK_FENCE and prefixed to each awk program, because a function reads as one rule and needs no case patterns inside command substitution (bash 3.2 safe).
- Decided: a fence keeps any indent, because existing readers allow nested list fences; it closes only on a run of its own character, at least as long, with no info string (CommonMark 4.5), so sb_fence takes the caller's state, sb_fence($0, fence). Re-decided by the breaker: the earlier plain open/close toggle broke on the engine's own sent-back report fence (lib.sh, one backtick longer than any run inside it), where an unclosed ``` in the report swallowed the proof after it.
- Decided: test-work-parallel.sh takes the variable's one definition from lib.sh by awk, because it evals work.sh functions without sourcing lib.sh, and a second copy of the pattern would drift.

### Edges found
- fence classes: plain, indented, tilde (backtick info allowed), backtick info string (text), two-backtick run (text), real fence still hides proof; the task index path counts the same proof.
- test harness: test-work-parallel.sh evals _declared_files without lib.sh, so the new variable was unbound (26 failures) until the test loaded it.
- round trips: a sent-back report fence (````) holding a cut-off, unclosed ``` block hid the proof under ## Completed; fixed, sb_fence matches the closer to the opener (docs/sprintbias/lib.sh).
- malformed: a ```bash line inside an open fence closed it, and a ``` line closed a ~~~ fence, so a proof line inside counted; fixed the same way.
- neighbors: the task index (CRLF) and ./sprint.sh status <id> read the same report fence; both now count the proof (docs/tests/test-proof-loop.sh).

### Rules checked
- Prove each Done when with a test that runs without a person — pass (docs/tests/test-proof-loop.sh:181)
- Run the targeted tests for the files you changed — pass (test-proof-loop, test-work-parallel, test-dep-work, test-policy, test-checks, test-rules-checked, test-consequences, test-status-feedback, test-edge-cases, test-fast, all green under /bin/bash)
- Edge cases: round trips — fail, fixed (docs/sprintbias/lib.sh:170; the writer is lib.sh:3133); check rule already filed as #575
- Edge cases: empty, one, many, malformed — fail, fixed (docs/sprintbias/lib.sh:177); check rule already filed as #576
- Fix each known bug in any code the change reaches — fail, fixed (docs/sprintbias/lib.sh:170); check rule already filed as #574
- Edge cases: neighbors that read or write the same data — pass (docs/tests/test-proof-loop.sh, index and status <id> cases)
- Edge cases: again and after (state left by an earlier version) — pass (fix tasks already written with ```` report fences read right; same test)
- Follow the project's written standards (bash 3.2 safe, one shared pattern) — pass (docs/sprintbias/lib.sh:169; no match() so callers' RSTART/RLENGTH stay theirs)

**Breaker**: 7 cases tried · 3 fixed · 0 filed · $1.12

**Proof**: 2026-11-12 · bash docs/tests/test-proof-loop.sh; bash docs/tests/test-work-parallel.sh; bash docs/tests/test-dep-work.sh; bash docs/tests/test-policy.sh; bash docs/tests/test-checks.sh · pass
