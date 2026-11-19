# Plan 41: Rules are docs: we build, test and audit by them

**Finished**: 2026-11-17 · **Members**: 18

## Goal

G1. A project writes its rules in three plain docs, how we build, how we test
and how we audit, named on the map's `## Policy` lines. Every agent reads the
current text by pointer ("We build by `docs/guides/build.md`"), and no prompt
or instruction file carries a copy. (#540, #454)
G2. Every rule carries its proof next to it: a `Check:` command, run the
moment a task lands and again before `done/`; a `Break:` attack the breaker
tries on changed code; or, failing both, a judged verdict with `file:line`
evidence under `### Rules checked`. Decisions are tested against the rules
before code exists, and only a person changes a rule. (#541, #545)
G3. An existing project gets one baseline audit that turns old violations
into fix tasks, and a coverage line shows which rules still lack a check.
(#546)
G4. A pointer that leads nowhere, and a hard stop that does not load, are
found by a shell check or a recorded proof, not by an incident. (#542, #543)
G5. Prompts carry what to produce; the guides carry how to decide. The work
prompt shrinks by at least 30%. (#544)

## Why

Every rule copied into a prompt or an instruction file is one more place it
can go stale, and every line a prompt carries thins the agent's attention for
the task. The heavymetal survey shows what that costs: restated rules that
missed a new one, a production rule no agent was pointed at, crew pointers to
a file that does not exist, and a policy lint that ran only after the change
had landed. This plan cuts that exposure four ways:

- One text per rule, in a doc the project owns, so a change reaches every
  agent at once and survives every upgrade.
- Checkable rules are checked in seconds, while the author still has the
  change in mind. A mistake costs a repair round, not a fix task found days
  later.
- Silent failures (dead pointers, unloaded hooks) become loud.
- Smaller prompts, so agents spend their attention on the work.

Every step is a doc line or one config key, so a wrong call is undone by
editing a file. That keeps the bias for action safe: ship, watch, and fix
forward. Requirement owner: jnun.

## Decided

- Decided: order is 540; then 454, 541, 542 and 543 in any order; then 545;
  then 546; and 544 last, because every task points at the guides 540
  writes, 545 builds on the checks 541 runs, and 544 moves judgment out of
  prompts only once the checks that catch a skipped read exist.
- Decided: #452 (plan 34) runs in the first wave beside #540, because #454
  and #545 wait on it; it stays a plan 34 member, and the orcha routes it
  like one of ours.
- Decided: #454 joins this plan from plan 34, because its five steps are now
  a line in `build.md` reached by pointer, not prompt text.
- Decided: the strongest proof that fits each rule wins: a command, then an
  attack, then judgment. A judged rule that fails twice gets a check,
  because automation comes last, for rules that have proven they matter.
  Owner: jnun.
- Decided: rule verdicts come from the breaker, which already runs on every
  landed task, so judging adds no agent run.
- Decided: no new commands, statuses or task fields. Policy is three map
  lines, checks are `Check:` lines on the rules themselves, and deploy impact is lines in `audit.md`,
  because each new word costs every agent context and a doc line costs
  nothing until it applies. Owner: jnun.
- Decided: deleted from the heavymetal proposal: session claims outside a
  task (`doing/` is the claim, and governing files already route to Doc
  follow-ups), a `**Release:**` or Deploy-impact field (now lines in
  `audit.md`), per-task invariant lines (Build is one pointer), and starter
  docs written by `profile` (the framework guides are the default).
- Consequence: a task whose change still fails a rule's `Check:` command after two repair rounds gets a `**Checks:** failing — #N` line in its ## Completed (one #N per failing rule, each a task titled `Fix check: <rule>`), and promote moves nothing until the checks pass, then rewrites the line to `**Checks:** pass`; was no such line, title or hold, because the failure must be visible in the task file. It is a line in ## Completed, not a new task field. (#541, #555)

## What changed

- #540 — Rules live in three plain docs: the map points at how we build, test and audit, and each prompt names the one it needs: The framework ships three short policy guides (build, test, audit), the project map names a project's own policy docs in a `## Policy` section, and each prompt points at its phase's docs instead of carrying rule text. (docs/tasks/done/540-rules-live-in-three-plain-docs-the-map-points-at-h.md)
- #454 — plan think shapes by the five steps, and a settled correction becomes a policy line: `plan think` now shapes plans by the five steps through its one `sprintbias_policy build` pointer and ends with a Deleted list in both run modes, and the conversation guide turns a correction the person settles for good into a line in the project's policy doc. (docs/tasks/done/454-sprintbias-ships-a-default-policy-and-turns-a-pers.md)
- #541 — Check: lines in the policy docs run the moment a task lands, and again at promote: `Check:` lines in the policy docs are now run, not just read. `sprintbias_policy_checks` (lib.sh) lists them from the framework guides and the map's `## Policy` docs; `sprintbias_run_checks` runs each with a 300 s timeout and builds the failure report. `work` (exec) runs them as each task lands, resumes the worker for up to 2 repair rounds, then files one *Fix check: <rule>* task per rule (reused across tasks) and writes `**Checks:** failing — #N`; emit mode lists the step for host agents. `promote` runs them once per invocation before any Tests (and before the plan:N suite), exits 1 moving nothing on a failure, and rewrites the failing line to `**Checks:** pass` on the tasks it closes. One line each in help/work.md, help/promote.md and DOCUMENTATION.md (manual held at 3,900 words by trimming the project-map paragraph); CHANGELOG bullet under Added. (docs/tasks/done/541-checks-a-project-s-fast-checks-run-the-moment-a-ta.md)
- #542 — profile check flags dead pointers in crew files and policy docs: `profile check` now scans crew files and the map's Policy docs for repo paths that do not exist and prints one line naming each dead path and the file that cites it. (docs/tasks/done/542-profile-check-flags-dead-pointers-in-crew-files-an.md)
- #543 — Prove a harness-started agent loads the project's hooks, on Claude and Grok: A new offline test fails any harness flag or setting that would make a Claude or Grok agent skip a project's hooks, the smoke guide gains a live hook step, and the audit guide tells projects to list their hard stops and, on Grok, trust the folder. (docs/tasks/done/543-prove-a-harness-started-agent-loads-the-project-s.md)
- #545 — The audit reports rule by rule with evidence, and the gate tests decisions against the rules: The breaker and `polish --code` now write a `### Rules checked` section with a per-rule verdict and `file:line`, `sprintbias_rules_checked` reads it, a `fail → #N` line holds the task through the existing hold rule, and the grounding rule turns a decision against a policy rule into a Consequence that names the rule. (docs/tasks/done/545-the-audit-reports-rule-by-rule-with-evidence-and-t.md)
- #564 — Fix #545: The audit reports rule by rule with evidence, and the gate tests decisions against the rules: A Rules checked verdict line now reads its verdict after the last dash before pass or fail, so a rule name that holds a dash keeps its verdict and its fail hold. (docs/tasks/done/564-fix-545-the-audit-reports-rule-by-rule-with-eviden.md)
- #565 — Fix #564: Fix #545: The audit reports rule by rule with evidence, and the gate tests decisions against the rules: The Rules checked parser now splits each line at the first dash followed by a whole verdict (pass then end or "(", fail, fixed then end or "(", fail then end or "→"), so a dash in the evidence or a note after the verdict no longer steals the rule or drops the fix id. (docs/tasks/done/565-fix-564-fix-545-the-audit-reports-rule-by-rule-wit.md)
- #546 — Baseline an existing project against its policy docs, and show rule coverage: `profile check` prints a rule coverage line for the project's policy docs, `profile` and `chat` offer the one baseline audit task when a map first gains `## Policy`, and the breaker lists earlier judged-rule fails so a rule that fails twice gets one task to write its check. (docs/tasks/done/546-baseline-an-existing-project-against-its-policy-do.md)
- #544 — Prompts say what to produce, policy docs say how to decide: move rule prose out of lib.sh: The work, gate, crew, polish and breaker prompts now carry only their output contracts and a policy line, the judgment lives once in build.md, test.md and audit.md, and the gate resumes once (then warns) when a READY or COMPLETE task lacks ## Grounding lines. (docs/tasks/done/544-prompts-say-what-to-produce-policy-docs-say-how-to.md)
- #552 — Our project map and pass-member files point at the policy docs: docs/project.md moves its **Invariants:** line to ## Policy (Build: CLAUDE.md (## Human-owned actions), Test, Audit) and drops its 7 dead paths so profile check is quiet, and docs/crew/checker.md Reads first names the map's Audit doc (docs/sprintbias/guides/audit.md), closing #540's Doc follow-up: Our project map no longer names 7 dead paths (short folder names now sit outside backticks) and the checker's member file reads the framework audit guide first. (docs/tasks/done/552-our-project-map-and-pass-member-files-point-at-the.md)
- #553 — The Consequence rule reaches the remaining call-recording prompts: docs/sprintbias/ai/refine.md (~76, polish Rework items) and docs/sprintbias/ai/task-creation.md (~70, a filed task's Decided reading) say a call that changes a word people read, a stored or public name, or what a person can do is written as - Consequence: X, was Y, because Z, as #452 did for assume_rule and the chat prompts; test-consequences.sh greps both: polish's Rework items and chat's decided questions now write a call that changes a word people read, a stored or public name, or what a person can do as a Consequence line, and test-consequences.sh checks both guides. (docs/tasks/done/553-the-consequence-rule-reaches-the-remaining-call-re.md)
- #554 — Fence detection follows CommonMark: a backtick fence line whose info string holds a backtick (prose like ```` ``` ````) is text, not a fence, in every fence toggle in lib.sh (sprintbias_has_proof, sprintbias_policy_checks, and the other three), status-task.sh and work.sh; one shared awk pattern, with a test-proof-loop case where a Notes line like that sits before ## Completed and the proof still counts: Every fence reader in the engine now shares one CommonMark rule, so a prose line that quotes a fence in backticks no longer swallows the proof line or rules after it. (docs/tasks/done/554-fence-detection-follows-commonmark-a-backtick-fenc.md)
- #555 — Record #541's new **Checks:** task line as a Consequence in plan 41 ## Decided, which says no new task fields: add a Consequence line (the **Checks:** failing/pass line and the 'Fix check: <rule>' task title, was none) so the plan and the landed work agree: Plan 41's ## Decided records #541's `**Checks:**` line, its `Fix check:` fix task and promote's hold as a Consequence, worded to match the code. (docs/tasks/done/555-record-541-s-new-checks-task-line-as-a-consequence.md)
- #556 — help/promote.md: the 'Checks first' bullet sits above 'The breaker first', but promote.sh runs promote_checks after the breaker (line 1058 after 1037; plan:N 663 after 633); reorder the bullets or reword so the order matches the code: help promote now lists the breaker before the Check: commands ("Checks next — after the breaker"), matching the order promote.sh runs them, and test-promote-hold.sh checks both orders. (docs/tasks/done/556-help-promote-md-the-checks-first-bullet-sits-above.md)
- #562 — Exec work runs the breaker again: test-edge-cases.sh (18 fails: 'exec: worker then breaker (2 prompts)' got 1, 'breaker prompt sent' missing, 'unfixed failure: lands unproven') and test-work-parallel.sh (9 fails) went red after #541 (_post_land/_land_checks in work.sh) and #545 (sprintbias_break_run phase lines, _sprintbias_held_ids) landed; find which change stopped the breaker prompt in exec mode, fix it, keep test-checks.sh and test-rules-checked.sh green: The breaker runs again after a task lands: its prompt no longer holds a case statement inside a command substitution, which macOS bash 3.2 cannot parse. (docs/tasks/done/562-exec-work-runs-the-breaker-again-test-edge-cases-s.md)
- #563 — DOCUMENTATION.md is back under its 3,900-word cap (test-manual-lean.sh reads 3,908 after #541, #454, #545 and #543 each edited it): trim 8+ words without losing a rule, keeping the Check: and settled-correction sentences in The project map: The manual is back under its 3,900-word cap (3,937 to 3,869) by cutting repeated wording; every rule still has one home. (docs/tasks/done/563-documentation-md-is-back-under-its-3-900-word-cap.md)
- #549 — Human test for plan 41: Rules are docs: we build, test and audit by them (docs/tasks/done/549-human-test-for-plan-41-rules-are-docs-we-build-tes.md)

## Follow-ups

- #566 — Rules checked: a fail line with a near-contract verdict (fail - #12, fail (#12), fail: #12) is skipped, so #12 silently stops holding the task (docs/tasks/done/566-rules-checked-a-fail-line-with-a-near-contract-ver.md)
- #567 — Rules checked: a note after the evidence paren (pass (a.sh:1) - see #9) leaks into the evidence (docs/tasks/done/567-rules-checked-a-note-after-the-evidence-paren-pass.md)
- #568 — Rules checked: a rule name with ' - fail' or ' - pass' plus a near-contract verdict reads the wrong verdict (Retry - fail closed — pass. gives Retry, fail) (docs/tasks/done/568-rules-checked-a-rule-name-with-fail-or-pass-plus-a.md)
- #569 — Gate grounding resume re-sends the whole gate contract: keep the first verdict's stamp and invariants after it (docs/tasks/done/569-gate-grounding-resume-re-sends-the-whole-gate-cont.md)
- #570 — Work and crew prompts still copy test.md judgment: drop the test-loop prose and the edge-case class list beside the test policy line (docs/tasks/done/570-work-and-crew-prompts-still-copy-test-md-judgment.md)
- #571 — sprintbias_set_review_status keeps the stamp line when the stamp text also appears mid-line in the last ## Questions section (docs/tasks/done/571-sprintbias-set-review-status-keeps-the-stamp-line.md)
- #572 — test-rules-checked counts the grounding rule once in the gate contract, not across gate-lib, since #569's resume prompt splices it a second time on purpose (docs/tasks/done/572-test-rules-checked-counts-the-grounding-rule-once.md)
- #580 — Parallel breakers file one check task per rule: 'Write the check for rule' dedupe holds under polish --break plan:N, and the duplicates #577, #579 (of #576) and #578 (of #574) fold into the first (docs/tasks/done/580-parallel-breakers-file-one-check-task-per-rule-wri.md)
