# Task 545: The audit reports rule by rule with evidence, and the gate tests decisions against the rules

**Feature**: none
**Created**: 2026-11-12
**Docs**: none
**Plan**: 41
**From plan**: none
**Depends on**: 452 540 541
**Held**: fix #564
**Dependents**: 546
**Parent**: none
**Fixes**: none
**Crew**: core
**Tests**: docs/tests/test-rules-checked.sh
**Refined**: 0
**Reworked**: 0

## Problem

Some rules need reasoning that no command can check, for example "personal
data stays out of logs" or "an API change keeps old clients working." Today
an audit ends in one PASS or FAIL, so nobody can see which rules were checked,
against which lines, or which rule a change quietly broke. Decisions slip
past the rules too: a `- Decided:` line can go against a written rule, and
nothing names it. Each landed change should get a verdict per rule with
evidence, and each decision should be tested against the rules before code
exists. Owner: jnun.

## Done when (automated)

- [ ] The breaker (`sprintbias_break_rule`, which runs on every landed task by
  default) also judges the change against the policy rules it touches. Its
  prompt carries the `sprintbias_policy audit` line (#540) and this output
  contract under `## Completed`:

      ### Rules checked
      - <rule, short> — pass (<file:line>)
      - <rule, short> — fail, fixed (<file:line>)
      - <rule, short> — fail → #N

  It lists only the rules the change touches, and every verdict cites a
  `file:line`. A failure it cannot fix is filed with `newtask` and named; the
  task keeps its **Proof**: line (its own tests pass) and is held by the rule
  below. The contract text lives once in lib.sh and both the breaker and
  `polish --code` splice it. Proven by `bash docs/tests/test-rules-checked.sh`
  (new): the contract is in the breaker prompt exactly once.
- [ ] New `sprintbias_rules_checked FILE` prints one tab-separated line per
  verdict (rule, verdict `pass` / `fixed` / `fail`, evidence or fix id).
  Proven by `bash docs/tests/test-rules-checked.sh`, with a case each for: a
  stub breaker that writes the section (parsed); no section and an empty
  section (prints nothing, returns 0); one and several verdicts (order kept);
  `fail -> #N` written with an ASCII arrow (read like `→`); a malformed line
  with no verdict word (skipped, no crash); a CRLF task file (no `\r` in the
  output); the section followed by another `###` heading (parsing stops
  there); and the same file read twice (same output).
- [ ] `polish --code` writes the same `### Rules checked` section into the
  task's `## Completed` when it audits a task, and prints it in its summary
  when it audits plain files with no task, so a manual audit and the
  automatic one report alike. Both the exec and emit prompts carry the
  contract once. Proven by `bash docs/tests/test-rules-checked.sh`.
- [ ] A `fail → #N` line holds the task through the existing hold rule:
  `sprintbias_held_fixes` returns #N alongside any `**Held**:` fix, so
  `promote` keeps the task in `review/` until #N is in `done/`,
  `sprintbias_dep_landed` releases dependents once #N lands, and
  `plan check` lists the task in its "⚠ Held" block. Proven by
  `bash docs/tests/test-rules-checked.sh` (cases: #N in backlog → held; #N in
  done → promotes; #N missing → held; two fails, one fix done → held; a
  `**Held**:` fix plus a rules fail → both named; a `fail, fixed` line alone
  → not held). `bash docs/tests/test-promote.sh` and the plan check tests
  still pass.
- [ ] The grounding contract (`sprintbias_grounding_rule`, shared by the gate
  and work) tests each `- Decided:` line against the policy rules. A decision
  that goes against a rule is rewritten as a `- Consequence:` line in #452's
  format whose `because` names the rule and its doc, so the person sees it.
  Proven by `bash docs/tests/test-rules-checked.sh` (the gate prompt text
  names the rule-conflict case exactly once).
- [ ] `docs/sprintbias/help/promote.md` (where the hold rule is stated once)
  names the rules-fail hold in one sentence. `./sprint.sh validate --docs`
  and `bash docs/tests/run-all.sh` pass. CHANGELOG.md gets one bullet under
  `## Unreleased` → `### Added`.

## Signoff (human)

- [ ] In heavymetal, plant a log line that prints a customer's email in a
  task's change and run `./sprint.sh work`. The breaker's
  `### Rules checked` shows the logging rule as `fail, fixed` with the line.

## Notes

- Decided: the breaker judges the rules, with no new pass, because it already
  runs a fresh agent on every landed task, and one more read costs less than
  one more agent run.
- Decided: verdicts cover only the rules the change touches, because a full
  checklist on every task would bury the one that failed.
- Decided: a `fail → #N` holds `done/`, not `review/`, because forward motion
  continues while a broken rule never closes.
- Decided: the rules-fail hold reuses the `**Held**:` rule
  (`sprintbias_held_fixes`), and plan check shows it in its existing "⚠ Held"
  block rather than "Why it is not landed", because one hold rule keeps
  promote, plan check and dependents in agreement, and the Held block is
  already where plan check names a task waiting on its fix.
- Decided: a rule fail the breaker files keeps the task's **Proof**: line,
  unlike a failing test (which removes it), because the task's own tests pass
  and the hold already stops it from closing; removing proof would also stop
  its dependents.
- Decided: the parser accepts `->` as well as `→`, because agents and people
  type the ASCII arrow.
- Decided: `polish --code` on plain files with no task prints the section in
  its summary, because there is no task file to write it into.

### Plan (core)
1. lib.sh: `sprintbias_rules_contract` (one string), spliced in break rule (+ policy audit line) and polish --code exec/emit prompts.
2. lib.sh: `sprintbias_rules_checked FILE` awk parser.
3. lib.sh: `sprintbias_held_fixes` also reads `fail → #N` under ### Rules checked.
4. Grounding rule: Decided against a rule -> Consequence naming rule and doc.
5. help/promote.md sentence, CHANGELOG bullet, test-rules-checked.sh.

## References

docs/sprintbias/lib.sh (sprintbias_break_rule ~843; grounding rule ~663)
docs/sprintbias/scripts/polish.sh (code audit prompt ~395-430)
docs/sprintbias/scripts/promote.sh
docs/sprintbias/scripts/plan-check.sh
docs/tasks/next/452-plan-think-work-and-crew-surface-consequences-call.md (Consequence format)
docs/sprintbias/lib.sh (sprintbias_held_fixes ~2351, sprintbias_dep_landed ~2327, sprintbias_grounding_rule ~663)
docs/sprintbias/scripts/promote.sh (task_held_by ~257)
docs/sprintbias/scripts/plan-check.sh (Held block ~208)
docs/sprintbias/help/promote.md (the hold rule, ~41 and ~104)
docs/tasks/next/540-rules-live-in-three-plain-docs-the-map-points-at-h.md (sprintbias_policy, which prompt carries which line)

## Grounding

**Sources:** `docs/sprintbias/lib.sh` (break rule, grounding rule, hold rule, dep landed), `docs/sprintbias/scripts/polish.sh` (code audit prompts), `docs/sprintbias/scripts/promote.sh` (hold gate), `docs/sprintbias/scripts/plan-check.sh` (Held block), `docs/sprintbias/help/promote.md` (the hold rule, stated once), `DOCUMENTATION.md` (product manual), `docs/guides/running-tests.md` (unit-script contract), `CLAUDE.md` (principles, Human-owned actions)
**Standards:** `docs/guides/running-tests.md` → unit-script contract (new `test-rules-checked.sh`: sandboxed project, stub AI CLI, ends `Results: N passed, M failed`); `docs/sprintbias/lib.sh` → `sprintbias_grounding_rule` / `sprintbias_assume_rule` as the pattern for one shared rule string spliced into prompts (the Rules checked contract follows it); `docs/sprintbias/help/promote.md` → the hold rule (one rule, stated once; the rules-fail hold joins it); #452 → the `- Consequence:` line format; `docs/sprintbias/guides/doc-style.md` → help wording.
**Terms:**
- None. The project has no glossary yet (#486 plans `LEXICON.md`).
**Touching:** docs/sprintbias/lib.sh (sprintbias_break_rule, sprintbias_grounding_rule, sprintbias_held_fixes, new sprintbias_rules_contract / sprintbias_rules_checked), docs/sprintbias/scripts/polish.sh, docs/sprintbias/help/promote.md, docs/tests/test-rules-checked.sh, CHANGELOG.md
**Conflicts:**
- Done when asked plan check to list the held task under "Why it is not landed", but plan check already lists a review/ task waiting on its fix under "⚠ Held", and promote's hold rule already reads **Held**: fixes → reuse that rule and block (Decided in Notes).
- The breaker rule removes **Proof**: for a case it cannot fix, which would stop the task landing at all, against the Notes' forward motion → a rule fail keeps proof and holds by the Held rule (Decided in Notes).
- #540 gives the breaker only the `test` policy line → this task adds the `audit` line to the breaker as well; #540's test checks each line appears once, which still holds.
- The Consequence format comes from #452 (next/), which the original Depends on omitted → added 452 to Depends on.
- No glossary defines "policy rule" or "Rules checked" → reading: a top-level bullet in the docs the map's Policy lines name (#540's format); suggest adding both to `LEXICON.md` (#486).

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `sprintbias_break_rule` (lib.sh ~845) has no policy line and no `### Rules checked` contract; `grep -rn "Rules checked"` over lib.sh and scripts/ finds nothing.
- `sprintbias_rules_checked` and `docs/tests/test-rules-checked.sh` do not exist.
- `polish --code` prompts (polish.sh ~404-430) end in a single VERDICT line, with no per-rule section.
- The hold rule exists: `sprintbias_held_fixes` / `sprintbias_dep_landed` (lib.sh ~2327-2365), `task_held_by` (promote.sh ~257) and plan check's "⚠ Held" block (plan-check.sh ~208) read only the `**Held**:` line.
- `sprintbias_grounding_rule` (lib.sh ~663) has no rule-conflict case; `sprintbias_policy` (#540) and the Consequence format (#452) are not built yet.

### Remaining work
- One shared Rules checked contract in lib.sh, spliced into the breaker and both `polish --code` prompts; the breaker also gets the `sprintbias_policy audit` line.
- `sprintbias_rules_checked FILE` parser with the listed cases.
- `sprintbias_held_fixes` reads `fail → #N` lines, so promote, dep landed and plan check hold the task.
- Grounding rule: a Decided line against a rule becomes a Consequence naming the rule.
- `help/promote.md` sentence, CHANGELOG bullet, new test, run-all and validate --docs pass.

### Questions for the developer
None — task is fully defined.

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

## Test log

- 2026-11-12 · sent back: sprintbias_rules_checked splits each verdict line at the FIRST ' — ' (docs/sprintbias/lib.sh:1142), so a rule whose short name holds an em dash is skipped as malformed and its hold is lost. Failing case: '- Logs — no customer email — fail → #12' under ### Rules checked prints nothing and sprintbias_held_fixes omits 12, so promote closes the task while #12 is open. Split at the last ' — ' (or ' - ') that is followed by pass/fail, and add the case to test-rules-checked.sh. → fix #564

## Completed

**Summary**: The breaker and `polish --code` now write a `### Rules checked` section with a per-rule verdict and `file:line`, `sprintbias_rules_checked` reads it, a `fail → #N` line holds the task through the existing hold rule, and the grounding rule turns a decision against a policy rule into a Consequence that names the rule.

Tests run: test-rules-checked.sh (new, 40 cases), test-policy.sh, test-promote.sh, test-promote-hold.sh, test-plan-lifecycle.sh, test-audit-code.sh, test-proof-loop.sh, test-consequences.sh, test-edge-cases.sh, test-crew.sh, test-checks.sh, validate --docs. run-all.sh is left to plan close (orcha's rule).

### Files changed
docs/sprintbias/lib.sh
docs/sprintbias/scripts/polish.sh
docs/sprintbias/help/promote.md
docs/tests/test-rules-checked.sh
docs/tests/test-policy.sh
CHANGELOG.md

### Decided
- Decided: the rules-fail hold lives inside `_sprintbias_held_ids`, because every hold consumer (held_fixes, dep_landed, promote's task_held_by, plan check's Held block, held_open_fixes) already reads it, so one change keeps them in agreement.
- Decided: the section check in `_sprintbias_held_ids` is a fork-free bash read, not grep, because plan check and status have a fixed subprocess bound (test-plan-lifecycle) and grep per task broke it.
- Decided: `sprintbias_break_run` no longer adds a second phase line for test or audit, because the breaker prompt now carries both itself; test-policy.sh expects audit x1 on breaker prompts.
- Decided: the polish verifier (read-only) does not get the contract, because it cannot write the section; the fixer and the emit prompt each carry it once.
- Decided: a `fail` line that names the task itself does not loop, because dep_landed's seen-guard already reads it as not landed.

### Edges found
- performance: a grep per hold lookup pushed plan check over its subprocess bound; replaced with a bash read.
- duplicate: the sign-off breaker run carried the audit line twice; dropped the extra.
- round trips: `- Logs – fail → #12` (en dash, as autocorrect and many agents write it) parsed to nothing, so #12 no longer held the task; the en dash now reads as the em dash.
- round trips: a bold or backticked verdict (`**fail** → #12`, `` `fail → #12` ``), a `*` bullet, a tab before the dash, and a `### Rules Checked` / `### Rules checked:` / `####` heading each dropped the hold; all now read, and `_sprintbias_held_ids` and `sprintbias_judged_fails` find the section in any heading case.
- many: `fail → #12, #13` held only #12, so promote could close the task while #13 was open; every id after the arrow now holds.
- malformed: `fail → 12` (no `#`) dropped the hold; it now reads as #12.
- neighbors: a `### Rules checked` example inside a fenced block in a task's notes was read as real verdicts and could hold the task; fenced blocks are skipped (shared `sb_fence`).

### Rules checked
- Prove each Done when with a test that runs without a person — pass (docs/tests/test-rules-checked.sh:175)
- Edge cases: round trips — fail, fixed (docs/sprintbias/lib.sh:1111)
- Edge cases: empty, one, many, malformed — fail, fixed (docs/sprintbias/lib.sh:1140)
- Edge cases: again and after — pass (docs/tests/test-rules-checked.sh:142)
- Neighbors: code that reads or writes the same data — fail, fixed (docs/sprintbias/lib.sh:2962)
- Fix each known bug in any code the change reaches — pass (docs/sprintbias/lib.sh:1100)
- Each Decided: line holds up against the project's goals — pass (docs/sprintbias/lib.sh:2944)

The two repeat rule fails (round trips; empty, one, many, malformed) already have their check tasks, #575 and #576, so none was filed again.

**Breaker**: 20 cases tried · 8 fixed · 0 filed · $1.17

**Proof**: 2026-11-12 · bash docs/tests/test-rules-checked.sh (97/0); bash docs/tests/test-policy.sh; bash docs/tests/test-promote.sh; bash docs/tests/test-promote-hold.sh; bash docs/tests/test-plan-lifecycle.sh; bash docs/tests/test-audit-code.sh; bash docs/tests/test-proof-loop.sh; bash docs/tests/test-consequences.sh; bash docs/tests/test-edge-cases.sh; bash docs/tests/test-crew.sh; bash docs/tests/test-checks.sh; ./sprint.sh validate --docs · pass
