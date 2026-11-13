# Plan 41: Rules are docs: we build, test and audit by them

**Created**: 2026-11-12
**Status:** STARTED
**Crew**: lead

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

## Member tasks

<!-- One "- #ID — short title" line per task; [x] means the task is in done/.
     IDs are references — resolve each against docs/tasks/*/ for location. -->

- #540 — Rules live in three plain docs: the map points at how we build, test and audit, and each prompt names the one it needs
- #454 — plan think shapes by the five steps, and a settled correction becomes a policy line
- #541 — Check: lines in the policy docs run the moment a task lands, and again at promote
- #542 — profile check flags dead pointers in crew files and policy docs
- #543 — Prove a harness-started agent loads the project's hooks, on Claude and Grok
- #545 — The audit reports rule by rule with evidence, and the gate tests decisions against the rules
- #564 — Fix #545: The audit reports rule by rule with evidence, and the gate tests decisions against the rules
- #565 — Fix #564: Fix #545: The audit reports rule by rule with evidence, and the gate tests decisions against the rules
- #546 — Baseline an existing project against its policy docs, and show rule coverage
- #544 — Prompts say what to produce, policy docs say how to decide: move rule prose out of lib.sh
- #552 — Our project map and pass-member files point at the policy docs: docs/project.md moves its **Invariants:** line to ## Policy (Build: CLAUDE.md (## Human-owned actions), Test, Audit) and drops its 7 dead paths so profile check is quiet, and docs/crew/checker.md Reads first names the map's Audit doc (docs/sprintbias/guides/audit.md), closing #540's Doc follow-up
- #553 — The Consequence rule reaches the remaining call-recording prompts: docs/sprintbias/ai/refine.md (~76, polish Rework items) and docs/sprintbias/ai/task-creation.md (~70, a filed task's Decided reading) say a call that changes a word people read, a stored or public name, or what a person can do is written as - Consequence: X, was Y, because Z, as #452 did for assume_rule and the chat prompts; test-consequences.sh greps both
- #554 — Fence detection follows CommonMark: a backtick line whose info string holds a backtick is text, not a fence
- #555 — Record #541's Checks: line as a Consequence
- #556 — help/promote.md: the Checks bullet order matches the code
- #562 — Exec work runs the breaker again (test-edge-cases, test-work-parallel red)
- #563 — DOCUMENTATION.md back under its 3,900-word cap
- #549 — Human test for plan 41

## Crew

**Handoff:** online (2026-11-12 21:10)

Approach: #540 wrote the three framework guides (build, test, audit), the
map's `## Policy` lines and `sprintbias_policy`, and wired one pointer line
per phase into each prompt. Everything else points at what #540 wrote: #541
runs `Check:` lines, #542 lints dead pointers, #543 proves hooks load, #454
adds the five steps to plan think, #545 judges rules with evidence (needs
#541 and #452), then #546 baselines and #544 moves rule prose out of lib.sh.

Active: core, docs, profile, providers, checker

- core: now none · next none · idle
- docs: now none · next none · idle (pass-ready)
- profile: now none · next none · idle (pass-ready)
- providers: now none · next none (pass-ready) · idle
- checker: now none · next none · idle

Takeover: #540 from core to lead, because its second run returned with only bookkeeping left (header list, CHANGELOG, Completed, proof) and the manual trim sat with #452.

Done:
- Checker pass on #580: rejected, fix #581 (lib.sh:876 case-sensitive title match). Pass on #581: passes (uppercase-first, spacing, doing/, 4 parallel filings all yield one task).
- #581 (fixes #580) — core (general-purpose subagent, one run) — **Proof**: 2026-11-12 · bash docs/tests/test-rules-checked.sh; bash docs/tests/test-create-task.sh · pass
- #580 — core (general-purpose subagent) — **Proof**: 2026-11-12 · bash docs/tests/test-rules-checked.sh; bash docs/tests/test-create-task.sh; bash docs/tests/test-policy.sh; ./sprint.sh validate --commands; bash docs/tests/run-all.sh · pass
- #572 — lead (fast mode, core idle) — **Proof**: 2026-11-12 · bash docs/tests/test-rules-checked.sh · pass
- #571 — core (general-purpose subagent) — **Proof**: 2026-11-12 · bash docs/tests/test-policy.sh · pass
- #570 — core (general-purpose subagent, two runs) — **Proof**: 2026-11-12 · bash docs/tests/test-policy.sh; bash docs/tests/test-edge-cases.sh; bash docs/tests/test-proof-loop.sh; bash docs/tests/test-finish-rule.sh; bash docs/tests/test-crew.sh; bash docs/tests/test-person-only.sh · pass
- #569 — core (general-purpose subagent) — **Proof**: 2026-11-12 · bash docs/tests/test-policy.sh; bash docs/tests/test-person-only.sh · pass
- #544 — core (general-purpose subagent, four runs) — **Proof**: 2026-11-12 · bash docs/tests/test-policy.sh; bash docs/tests/test-edge-cases.sh; bash docs/tests/test-proof-loop.sh; bash docs/tests/test-finish-rule.sh; bash docs/tests/test-work-parallel.sh; bash docs/tests/test-person-only.sh; bash docs/tests/test-crew.sh · pass
- #568 — core (general-purpose subagent) — **Proof**: 2026-11-12 · bash docs/tests/test-rules-checked.sh · pass
- #566 — core (general-purpose subagent) — **Proof**: 2026-11-12 · bash docs/tests/test-rules-checked.sh · bash docs/tests/test-dep-work.sh · bash docs/tests/test-plan-lifecycle.sh · pass
- #567 — core (same subagent) — **Proof**: 2026-11-12 · bash docs/tests/test-rules-checked.sh · bash docs/tests/test-dep-work.sh · bash docs/tests/test-plan-lifecycle.sh · pass
- #565 — core (general-purpose subagent) — **Proof**: 2026-11-12 · bash docs/tests/test-rules-checked.sh · pass
- #540 — core (general-purpose subagent, two runs), finished by lead — **Proof**: 2026-11-12 · bash docs/tests/test-policy.sh; bash docs/tests/test-profile.sh; bash docs/tests/test-crew.sh; bash docs/tests/test-manual-lean.sh; bash docs/tests/test-proof-loop.sh · pass
- #452 (plan 34) — docs (general-purpose subagent, two runs) — **Proof**: 2026-11-12 · bash docs/tests/test-consequences.sh; bash docs/tests/test-manual-lean.sh; bash docs/tests/test-finish-rule.sh; bash docs/tests/test-plan-think-report.sh; bash docs/tests/test-crew.sh · pass

- #541 — core (general-purpose subagent, three runs) — **Proof**: 2026-11-12 · bash docs/tests/test-checks.sh; bash docs/tests/test-proof-loop.sh; bash docs/tests/test-manual-lean.sh; bash docs/tests/test-promote.sh; bash docs/tests/test-work-parallel.sh; ./sprint.sh validate --commands --docs · pass
- Checker pass on #540: passes; filed #552 (map Invariants → Policy, 7 dead map paths, checker Reads first names audit.md). Pass on #452: passes; filed #553 (refine.md, task-creation.md still lack the Consequence rule).

- #454 — docs (general-purpose subagent, one run) — **Proof**: 2026-11-12 · bash docs/tests/test-five-steps.sh; bash docs/tests/test-plan-think-report.sh; bash docs/tests/test-manual-lean.sh; ./sprint.sh validate --commands --docs; bash docs/tests/run-all.sh · pass
- #555 — lead (plan-file Consequence line) — **Proof**: 2026-11-12 · ./sprint.sh plan check 41; grep · pass
- Checker pass on #554: passes (all 8 fence toggles use sb_fence). #564 rejected: fix #565 (lib.sh:1139-1147 takes the verdict after the last dash, so trailing note text after the verdict hides the fix id; #545 stays held until #565 lands).
- Checker pass on #563, #553, #556: passes (manual at 3,867; every cut has a home elsewhere in the manual).
- Checker pass on #562, #552: passes. Reported test-work-parallel red (SPRINTBIAS_AWK_FENCE unbound at test line 146, _declared_files) from #554 in progress; sent to core.
- Checker pass on #454, #542, #543, #555: passes. #545 rejected: fix #564 (lib.sh:1142 sprintbias_rules_checked splits at the first em dash, so a rule name holding one is skipped and its fix is not held); #545 and its dependents #544, #546 wait on #564.
- Checker pass on #541: passes; filed #555 (done by lead) and #556 (promote help bullet order).
- #545 — core (general-purpose subagent) — **Proof**: 2026-11-12 · bash docs/tests/test-rules-checked.sh; bash docs/tests/test-policy.sh; bash docs/tests/test-promote.sh; bash docs/tests/test-promote-hold.sh; bash docs/tests/test-plan-lifecycle.sh; bash docs/tests/test-audit-code.sh; bash docs/tests/test-proof-loop.sh; bash docs/tests/test-consequences.sh; bash docs/tests/test-crew.sh; bash docs/tests/test-checks.sh; ./sprint.sh validate --docs · pass
- #543 — providers (general-purpose subagent, one run) — **Proof**: 2026-11-12 · bash docs/tests/test-cli-hooks.sh; bash docs/tests/test-policy.sh; ./sprint.sh validate --commands · pass
- #546 — profile (general-purpose subagent, two runs) — **Proof**: 2026-11-12 · bash docs/tests/test-policy.sh docs/tests/test-profile.sh docs/tests/test-rules-checked.sh · pass. run-all 62/62 green at landing.
- #554, #564 — core (general-purpose subagent, one run). #554 **Proof**: 2026-11-12 · bash docs/tests/test-proof-loop.sh; bash docs/tests/test-work-parallel.sh; bash docs/tests/test-dep-work.sh; bash docs/tests/test-policy.sh · pass. #564 **Proof**: 2026-11-12 · bash docs/tests/test-rules-checked.sh; bash docs/tests/test-policy.sh · pass
- #563, #553, #556 — docs (general-purpose subagent, one run). Manual at 3,867 words. #563 **Proof**: 2026-11-12 · bash docs/tests/test-manual-lean.sh; bash docs/tests/test-no-stale-refs.sh; bash docs/tests/test-finish-rule.sh; bash docs/tests/test-five-steps.sh; bash docs/tests/test-proof-loop.sh · pass. #553 **Proof**: 2026-11-12 · bash docs/tests/test-consequences.sh; bash docs/tests/test-finish-rule.sh; bash docs/tests/test-polish-routing.sh · pass. #556 **Proof**: 2026-11-12 · bash docs/tests/test-promote-hold.sh; bash docs/tests/test-rules-checked.sh; ./sprint.sh validate --commands --docs · pass
- #552 — profile (general-purpose subagent, one run) — **Proof**: 2026-11-12 · bash docs/tests/test-profile.sh · pass. profile check is quiet except the staleness line, which clears at the next commit.
- #562 — core (general-purpose subagent, one run): #545's breaker prompt put a case pattern inside $(...), which bash 3.2 cannot parse — **Proof**: 2026-11-12 · bash docs/tests/test-edge-cases.sh; bash docs/tests/test-work-parallel.sh; bash docs/tests/test-checks.sh; bash docs/tests/test-rules-checked.sh · pass
- #542 — profile (general-purpose subagent, one run) — **Proof**: 2026-11-12 · bash docs/tests/test-profile.sh; ./sprint.sh validate --commands · pass. Also moved docs/project.md Invariants → ## Policy (part of #552). run-all: test-edge-cases (18) and test-work-parallel (9) fail with or without the scan, manual at 3,908 words: not #542's.

Next:
- Routed 18:30 by the new orcha: #562 core, #563→#553→#556 docs, #552→#546 profile, checker pass on #454, #542, #543, #545, #555.
- #552 landed → #546 to profile; #553 landed → #556 to docs; #562 landed → #554 then #544 to core
- Route now also (#545 landed): #554 then #544 to core; #546 (built on #545 (landed)) to profile after #552; checker pass on #545 and #543.
- Next for the new orcha: start a core subagent on #565 (backlog/, Crew: core), small lib.sh parser fix; it may run while #544 is in flight only if #544 has landed or the new run stays inside sprintbias_rules_checked (#544 also edits lib.sh). Then checker pass on #565, #546, #544. When all land and plan check 41 reads review: plan close (full suite via ./sprint.sh promote plan:41 </dev/null, then the #549 human test walkthrough).
- Each landing → checker pass

Open calls:
- Decided: #581 (checker reject of #580: open-check title match is case-sensitive, lib.sh:876) to core, because core built #580 and owns lib.sh; the loose substring rule match stays, per #580's ### Decided.
- Decided (core, #570): test-policy adds the two moved sentences to its MARKERS list so every rendered prompt is checked; src/ keeps sprintbias_edge_cases until the person runs ship.sh.
- Decided: #571 (fixes #569) to core after #570, because both edit lib.sh and core built #569.
- Decided (core, #569): the grounding rerun gets only the missing lines, runs before the question and Done-when checks, and the shell writes back the first verdict as the only stamp; sprintbias_set_review_status removes later stamp lines in the last ## Questions.
- Decided (core, #570): the one line naming the six test-loop steps stays in prompts, because it is names only.
- Decided: #569 then #570 to one core subagent, because both edit gate-lib.sh; checker found the #544 gate rerun re-sends the full contract after the question checks, and edge-case and test-loop text still copied into prompts.
- Decided (core, #544): test-person-only's gate stub writes a full ## Grounding, because a real review fills it and the stamp count stays 1.
- Decided (core, #544): sprintbias_grounding_missing prints the missing lines on one comma-separated line; the gate reruns once on a gap and keeps the first verdict.
- Decided: the verdict parser stops at #568 (checker clean sweep); a line two steps off the contract with only " - " separators (e.g. "Login - failed attempts - pass.") may still pick the wrong dash, accepted because the contract writes " — ".
- Decided (core, #568): in the loose tier the earliest " — " hit wins and only a line with none falls back to " - "; failed/passed read as fail/pass (whole word); "→ #N" is the fix id over any earlier #N.
- Decided: #568 (fixes #566) to core, with "failed" read as fail and "→ #N" taking precedence over an earlier #N folded in, because all three are the same parser function and each is a line a reviewer would write.
- Decided (core, #566): two tiers, a strict whole verdict first, then the loose verdict word (any case, a hyphen is no boundary so pass-through stays a name); pass evidence drops leading .,:; and a trailing period.
- Decided (core, #567): evidence is the balanced paren group by depth; an unclosed paren keeps the rest of the line.
- Decided: #566 then #567 to one core subagent, because both rework sprintbias_rules_checked; the checker found #565 too strict (off-form verdicts dropped silently, which brings back #564) and saw evidence leak past ")".
- Decided (core, #565): the verdict is the first " — " or " - " whose tail is a whole verdict (pass/fail, fixed then end or "("; fail then end or "→"), because evidence follows the verdict and rule names are short; a rule name holding a whole verdict reads as its first verdict.
- Decided (core, #562): build the policy text in a local before the breaker prompt instead of rewriting the case, because it keeps the prompt shape identical.
- Decided (profile, #552): our map gets no **Audit:** line, because the repo has no audit doc of its own; the checker reads docs/sprintbias/guides/audit.md directly.
- Decided (profile, #546): "failing" in ### Rules checked counts fail and fail, fixed; an earlier fail matches a rule by case-insensitive substring; the check task title is "Write the check for rule: <rule>", because the title is the dedupe key.
- Decided: #564 to core between #554 and #544, because core built #545 and owns lib.sh.
- Decided (docs, #556): the bullet is renamed "Checks next" and the test asserts the order in promote.sh too, because the code order is the truth.
- Decided (docs, #553): each guide carries one short sentence naming the three trigger classes and the line shape, because the full rule already reaches every worker prompt.
- Decided (core, #580): newtask does the check-task dedupe under the ID lock, shared matcher sprintbias_open_rule_checks; a duplicate exits 0 with "Already open: <path>"; #577 folded into #576, #578/#579 removed.
- Decided (core, #571): set_review_status rewrites the first whole stamp line and drops only later whole stamp lines; review_verdict reads whole stamp lines only, because a stamp is a line of its own.
- Decided: #572 (stale once-count in test-rules-checked after #569's resume splice) built by lead, because core was idle-done and it is a two-line test fix.
- Decided (checker, #570): pass clean; polish --code skipped, because it fixes code inline and core held lib.sh for #571.
- Decided (core, #554): one awk function sb_fence in SPRINTBIAS_AWK_FENCE, prefixed to each awk program; test-work-parallel reads its one definition from lib.sh, because a second copy would drift.
- Decided (core, #564): the verdict separator is the last " — " or " - " before pass or fail, because rule names may hold either dash.
- Decided: #556 to docs after #553, because it is help text and docs is free after #553.
- Decided (docs, #454): the prompt names the five steps only by pointer to build.md; the save offer creates docs/guides/<phase>.md and adds its map line when the map names none.
- Decided: #554 (fence parser) to core after #545, because it is lib.sh/work.sh code core owns; found when #541's proof read as unproven: a Notes line quoting a backtick fence inside backticks opened a fence that never closed. Lead reworded that Notes line so #541 lands.
- Decided (core, #541): a fix task filed for a failing check never holds dependents; the original's **Held** goes back to its earlier value.
- Decided: #552 to profile after #542, because both edit docs/project.md and the map is profile's lane; #553 to docs after #454, because it is prompt text and docs built #452.
- Decided: #540 to core, because most of it is lib.sh (map format, policy function, prompt wiring); its guides and manual lines are Done-when surfaces core may touch.
- Decided: #452 to docs, running beside #540, because it is prompt and report text plus the manual sentence, and it kept core free for #540.
- Decided: #452 owned the DOCUMENTATION.md trim for both tasks, because two builders trimming the same 3,900-word cap at once would race; the manual is at 3,892 words.

### Orcha notes

- Fifth orcha (2026-11-12 21:10): #580 rejected → #581 built by core, checker clean. Nothing left for members. Plan waits only on the person: ./sprint.sh promote plan:41.

- Handoff 4 (2026-11-12, at 105k tokens). Plan is at sign-off: suite green, #549 walkthrough arranged, nothing left for members in the plan. Next orcha: (1) #580 landed with a green full suite (it edited lib.sh after the plan-close suite, and its own run-all is green, so no re-run needed); run checker on it (scoped brief, skip polish --code); (2) hand the person the call list (the board's - Decided: lines plus each member's ### Decided; change one with ./sprint.sh newtask "<the change you want>") and the one sign-off ./sprint.sh promote plan:41. Never answer that approval. 
- Watch: breaker AI can overwrite a task's sb:hint tail and leave ## Completed inside an open comment (#555); has_proof then reads unproven. Fix by hand if seen again; file a task on a second sighting.

- Fourth orcha (2026-11-12): #571 and #572 landed, checker clean on #570 and #571. Plan close started: first promote plan:41 stopped at the breaker gate (17 members unchecked); polish --break plan:41 is running in the background (exec mode). Next: route any breaker fix tasks to the builder (core for lib.sh/gate/work code, docs for prompt/help text), then promote plan:41 again for the full suite. promote also filed 2 doc follow-ups into #519 (backlog, outside the plan).
- Breaker plan:41 done: 17 checked, 51 fixed inline, 0 filed. It filed check tasks #573-#579 in backlog (judged rules that failed twice); parallel runs raced the title dedupe, so #577/#579 duplicate #576 and #578 duplicates #574: filed #580 for core (fix the race, fold the dupes), queued after the suite so lib.sh holds still. #555 read unproven because its ## Completed sat inside an unclosed sb:hint comment (the hint's tail was overwritten); lead replaced the hint with a ## Completed heading, proof reads again. Full suite green (docs/tmp/promote-plan-41-suite.log); promote stopped at the approval, nothing moved. #549 Signoff regrouped as one walkthrough (8 steps, all 11 check lines kept). Plan now waits only on the person: ./sprint.sh promote plan:41. #580 (core) is a follow-up, not a member; it does not hold sign-off. Check tasks #573-#576 stay in backlog as follow-ups.

- Handoff 3 (2026-11-12, at 102k tokens). Third orcha landed #565, #566, #567, #568 (verdict parser, five fix rounds, checker clean sweep on #568: stop there), #544 (four core runs), #569; checker passed #546 and #568.
- Fix chain still open: #544 waits on #569 and #570; #569 waits on #571. plan check 41 shows the Held lines.
- #570 landed before handoff (was: core subagent on #570 run 2 (resuming from its ## Notes: test-proof-loop to test.md, test-policy asserts, docs/guides/field-trial.md:119, Touching line, proof). If it is gone with #570 still in doing/ and no proof, start a fresh core run reading only its ## Notes.
- Next: start core on #571 now, and checker pass on #570 beside it (checker edits no code) (lib.sh:2504-2507 sprintbias_set_review_status splits the last ## Questions at the first stamp text, not the rewritten stamp line; repro and fix in #571 Notes). #571 and #570 both edit lib.sh, so run #571 only after #570 lands. Then checker pass on #570 and #571, routing any fix to core.
- Then plan close: when plan check 41 reads review, run ./sprint.sh promote plan:41 </dev/null once (full suite), route failures to the builder, re-run until green, then the #549 human test walkthrough and the Decided list for the person.
- Checker briefs work best scoped: "file only realistic lines a reviewer writes; stop at first clean sweep". Builders hand off near 100k; brief fresh runs with "read only ## Handoff / ## Notes".
- Manual DOCUMENTATION.md at 3,867 of 3,900 words. test-human-test.sh flaked once; watch it in the full suite. No member has a live terminal; fast mode on; another sprint session shares the checkout but holds no plan 41 task.

## Signoff (human)

<!-- Optional. What only a person can check across the whole plan: real
     hardware, the full flow end to end. plan start gathers these and every
     member's Signoff (human) into one human test, run once the plan lands.
     Agents never wait on it. Leave empty when tests prove everything. -->

- [ ] In heavymetal, after `setup.sh` installs this plan, write the policy
  docs (production writes, SQL parameters and route access, each with
  `Check:` and `Break:` lines), run the baseline audit, then run one real
  plan end to end. The agents cite the rules, a `Check:` line catches a
  planted bad guide before `review/`, `### Rules checked` shows evidence,
  and `profile check` prints coverage and any dead crew pointer.

<!--
AI: Plan guidance is in DOCUMENTATION.md → The pipeline and ./sprint.sh help plan.
A plan lists task IDs; members stay in their own lifecycle folders. Status is
DRAFT | READY | STARTED. Keep it plain text — no emoji, color, or ASCII art.
See docs/sprintbias/guides/doc-style.md
-->
