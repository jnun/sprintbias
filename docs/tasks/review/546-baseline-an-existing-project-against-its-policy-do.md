# Task 546: Baseline an existing project against its policy docs, and show rule coverage

**Feature**: none
**Created**: 2026-11-12
**Docs**: none
**Plan**: 41
**From plan**: none
**Depends on**: 540 541 545
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: profile
**Tests**: docs/tests/test-policy.sh docs/tests/test-profile.sh docs/tests/test-rules-checked.sh
**Refined**: 0
**Reworked**: 0

## Problem

When a project first writes its policy docs, its existing code was never
checked against them, so the rules guard new changes while old violations
stay hidden. Some rules also have no proof yet, and nobody can see which ones
are guarded by a command, an attack or only judgment. A project needs one
baseline pass that turns old violations into fix tasks, and a coverage line
that shows which rules still lack a check. Owner: jnun.

## Done when (automated)

- [ ] `docs/sprintbias/guides/audit.md` (#540) describes the baseline in its
  own words (it states the rule, it does not cite one): file one task, "Audit
  the code against our policy docs." It is done when each finding is a fix
  task with a `file:line` and the rule it breaks, all grouped under one plan.
  Running every `Check:` line (`sprintbias_policy_checks`, #541) over the
  whole tree is the first step. The guide stays within #540's 40-line limit.
  Proven by `bash docs/tests/test-policy.sh` (guide text present once).
- [ ] `profile` and `chat` offer that `newtask` line once, when a map first
  gains `## Policy`: the profile prompt carries the offer only when the map
  it updates (or creates) had no `## Policy` section, and only when no task
  with that title exists in any `docs/tasks/` folder; the Conversation Method
  (`docs/sprintbias/ai/conversation.md`) carries one line with the same two
  conditions. Proven by `bash docs/tests/test-policy.sh` (cases: map without
  Policy → offer in the profile prompt; map with Policy → no offer; baseline
  task already in backlog/ or done/ → no offer; offer line in
  conversation.md exactly once).
- [ ] `./sprint.sh profile check` prints one coverage line when the map
  names policy docs: `▸ Rules: 12 · 7 checked · 3 attacked · 2 judged`. A
  rule is a top-level bullet in a policy doc the map's `## Policy` lines
  name (an old `**Invariants:**` map read as Build counts too): "checked"
  means it has a `Check:` line, "attacked" means it has a `Break:` line and
  no `Check:`, and "judged" means neither. The line is information only: it
  never changes the exit code, and the `sprintbias_profile_check` nudge that
  `work` and `plan start` print stays silent about it. Proven by
  `bash docs/tests/test-profile.sh`, with a case each for:
  - no `## Policy` section, and Policy docs with zero rules (no line);
  - mixed rules (counts match);
  - a rule with both `Check:` and `Break:` (counted once, as checked);
  - `- Check: ...` written as its own bullet (attached to the rule above,
    not counted as a rule);
  - bullets inside a fenced code block (skipped);
  - a section-form pointer (`docs/guides/rules.md` (## Data)) counts only
    that section;
  - a map line naming a missing file (skipped, no crash; the missing path
    is still reported as today);
  - the same doc named on two lines (counted once);
  - a CRLF doc (same counts);
  - a current map with Policy docs (green line and the coverage line, exit 0)
    and a stale one (exit 1 as today), run twice with the same output.
- [ ] When `### Rules checked` (#545) shows a judged rule failing in one
  task, a later breaker run that finds the same rule failing files one task
  to write that rule's check, unless one is already open. The breaker prompt
  lists the earlier judged-rule fails it can match (read with
  `sprintbias_rules_checked` across `docs/tasks/*/`) and the instruction to
  file once. The filed task writes the check command and records the
  proposed `Check:` line under `### Doc follow-ups`, since policy docs are
  governing (#540). Proven by `bash docs/tests/test-rules-checked.sh`, with a
  case each for: no earlier fails (prompt unchanged); one earlier fail
  (listed once); an earlier fail on a rule that now has a `Check:` line (not
  listed); an open check task already filed for that rule (not listed); and
  the same prompt built twice (same text).
- [ ] `bash docs/tests/run-all.sh` and `./sprint.sh validate --docs` pass.
  CHANGELOG.md gets one bullet under `## Unreleased` → `### Added`.

## Signoff (human)

- [ ] In heavymetal, write its policy docs, run the baseline task with
  `./sprint.sh work`, and look over the plan it files. Each fix task names
  one rule and one `file:line`, and the old guides that told people to type
  SQL against production show up.

## Notes

- Decided: the baseline is a task, not a command, because the audit-task flow
  already turns findings into tasks and a new command costs every agent
  context.
- Decided: a judged rule gets a check only after it fails twice, because
  automation comes last, for rules that have proven they matter.
- Decided: the coverage line prints from the `profile check` command only,
  not from `sprintbias_profile_check`, because that helper's contract is
  "prints nothing and returns 0 when current" and `work` / `plan start` use
  it as a drift nudge.
- Decided: coverage counts the project's own policy docs, not the framework
  guides, because the line tells the project which of its rules still lack a
  check; the framework guides are defaults maintained upstream.
- Decided: a rule with both `Check:` and `Break:` counts as checked, because
  the strongest proof wins (plan 41 Decided).
- Decided: the "fails twice" match is made by the breaker from the listed
  earlier fails, not by shell string compare, because `### Rules checked`
  names rules in short free text that differs between runs; the shell's part
  is the list and the dedupe filter, which the test proves.
- Decided: the filed check task proposes the `Check:` line under Doc
  follow-ups rather than editing the policy doc, because policy docs are
  governing and only a person changes a rule (#540).
- Decided: "once" for the baseline offer means no task with that title
  exists in any folder, because a done baseline must not be offered again
  and the title is the one stable key.
- Decided: `audit.md` states the baseline's done condition itself, because
  no shipped doc holds an "audit-task rule" to cite (see Conflicts).

### Handoff (profile, 2026-11-12)

Done so far (all green: test-policy.sh 134/0, test-profile.sh 118/0, test-rules-checked.sh 40/0):
- audit.md gains ## Baseline (one bullet; 27 lines). conversation.md gains the one-time offer sentence after "A correction that holds for good".
- lib.sh (my own functions, inserted just above sprintbias_run_checks; index lines under sprintbias_policy_checks): sprintbias_policy_rules, sprintbias_rule_coverage, SPRINTBIAS_BASELINE_TITLE, sprintbias_baseline_offer, sprintbias_judged_fails, sprintbias_judged_fails_rule. sprintbias_break_rule now splices $(sprintbias_judged_fails_rule "$1") right after $(sprintbias_rules_contract).
- profile.sh: check prints sprintbias_rule_coverage after the green line and before exit 1 (exit code unchanged); the prompt appends $_BASELINE_OFFER after the write-limit line.
- test-policy.sh: baseline cases added (audit.md text once, conversation.md offer once, no map / no Policy / Policy CRLF / task in backlog / task in done / longer title / built twice).

Next step:
1. test-profile.sh: add the coverage cases listed in Done when (no Policy, zero rules, mixed counts, Check+Break counted once as checked, "- Check:" own bullet, fenced bullets skipped, section-form pointer, missing file, same doc twice, CRLF doc, current map exit 0 with green + coverage line, stale map exit 1, run twice same output). Call profile.sh check in a sandbox like Test 10b.
2. test-rules-checked.sh: judged-fails cases (no earlier fails = breaker prompt unchanged; one earlier fail listed once; rule that now has a Check: line not listed; open "Write the check for rule: <rule>" task not listed; built twice same text). Breaker prompt via lib sprintbias_break_rule.
3. CHANGELOG.md ## Unreleased ### Added bullet; bash docs/tests/run-all.sh; ./sprint.sh validate --docs; fill ## Completed and land.

Decided so far (copy into ### Decided):
- Decided: "failing" in ### Rules checked counts both fail and fail, fixed, because a fixed fail still shows the rule broke once.
- Decided: an earlier fail matches a checked rule or an open check task by case-insensitive substring either way, because rules are named in short free text; the breaker makes the final "same rule" call.
- Decided: the check task title is "Write the check for rule: <rule>", because the title is the one stable key the dedupe reads.
- Decided: the baseline offer counts a task only on the exact title, because a longer title is a different task.

## References

docs/sprintbias/lib.sh (profile check ~1373-1455)
docs/sprintbias/ai/conversation.md
docs/sprintbias/scripts/profile.sh

## Grounding

**Sources:** `docs/project.md` (project map: stack, layout, sources of truth), `docs/sprintbias/lib.sh` (map format ~1310-1365 and `sprintbias_profile_check` ~1374, breaker rule ~833-900, shared helpers), `docs/sprintbias/scripts/profile.sh` (profile prompt and `profile check` exit ~61-68), `docs/sprintbias/ai/conversation.md` (Conversation Method shared by every chat), `docs/sprintbias/guides/audit.md` (new in #540; the audit policy guide), `docs/sprintbias/help/_registry` (command catalog; no new command here), `DOCUMENTATION.md` (product manual), `CLAUDE.md` (guiding principles, shipped-file grep), `CONTRIBUTING.md` (change steps), `docs/guides/running-tests.md` (test ladder), `docs/plans/41-rules-are-docs-we-build-test-and-audit-by-them.md` (plan goals G2, G3 and Decided)
**Standards:** `docs/sprintbias/guides/doc-style.md` → whole guide (wording of the audit.md paragraph and prompt lines); `docs/guides/command-matrix.md` → none needed, no command or flag added; `CLAUDE.md` → How we work (five steps: the coverage line is a reader over #540/#541 formats, no new field); rule format → `docs/sprintbias/guides/test.md` (written by #540: top-level bullet, optional `Check:` / `Break:`); profile check output → follows the existing `▸ ` one-line form in `sprintbias_profile_check`. No new rule needed.
**Terms:**
- None. The project has no glossary; #486 (LEXICON.md) is queued.
**Conflicts:**
- Task cited "the audit-task rule"; no shipped doc states one (it is a maintainer memory only) → `audit.md` states the done condition itself (Decided in Notes).
- Coverage line vs `sprintbias_profile_check`'s "prints nothing when current" contract (lib.sh ~1370) → the line prints from the `profile check` command only (Decided).
- Filing a task "to write that rule's Check: line" vs #540's policy docs being governing (agents never edit a rule or its `Check:` line) → the filed task builds the command and proposes the line under `### Doc follow-ups` (Decided).
- #541 lets `Check:` be its own bullet (`- Check: ...`), which a naive "top-level bullet = rule" count would treat as a rule → such bullets attach to the rule above (case in Done when).
- `audit.md`, `sprintbias_policy`, `sprintbias_policy_checks`, `sprintbias_rules_checked`, `test-policy.sh`, `test-rules-checked.sh` do not exist yet → built by #540, #541, #545; recorded in **Depends on** (541 added).
- Our own `docs/project.md` still carries `**Invariants:**` with no `## Policy` → it reads as Build per #540, so coverage on this repo counts `CLAUDE.md` (## Human-owned actions); refreshing the map is #540's Doc follow-up, not this task.

**Touching:** docs/sprintbias/guides/audit.md, docs/sprintbias/lib.sh, docs/sprintbias/scripts/profile.sh, docs/sprintbias/ai/conversation.md, docs/tests/test-policy.sh, docs/tests/test-profile.sh, docs/tests/test-rules-checked.sh, CHANGELOG.md

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `docs/sprintbias/guides/` holds no `audit.md`, `build.md` or `test.md` (#540 writes them).
- `sprintbias_profile_check` (lib.sh ~1374) checks paths, stamp and drift only; no Policy section, no rule counting.
- `profile.sh` `check` (~61-68) prints the green line or exits 1; no coverage output.
- No `sprintbias_policy`, `sprintbias_policy_checks` or `sprintbias_rules_checked` in lib.sh; no `test-policy.sh` or `test-rules-checked.sh` in `docs/tests/`.
- `conversation.md` and the profile prompt have no baseline offer.

### Remaining work
- Baseline paragraph in `audit.md` (within 40 lines) and its test-policy.sh assertion.
- One-time baseline offer in the profile prompt (map without `## Policy`, no task with that title) and one line in conversation.md, with tests.
- Rule coverage reader and the `▸ Rules:` line in `profile check`, exit code unchanged, with the listed test-profile.sh cases.
- Breaker prompt lists earlier judged-rule fails (filtered for rules with a `Check:` and rules with an open check task) and the file-once instruction, with test-rules-checked.sh cases.
- CHANGELOG bullet; run-all.sh and validate --docs green.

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

## Completed

**Summary**: `profile check` prints a rule coverage line for the project's policy docs, `profile` and `chat` offer the one baseline audit task when a map first gains `## Policy`, and the breaker lists earlier judged-rule fails so a rule that fails twice gets one task to write its check.

### Files changed
docs/sprintbias/guides/audit.md
docs/sprintbias/ai/conversation.md
docs/sprintbias/lib.sh
docs/sprintbias/scripts/profile.sh
docs/tests/test-policy.sh
docs/tests/test-profile.sh
docs/tests/test-rules-checked.sh
CHANGELOG.md

### Decided
- Decided: "failing" in ### Rules checked counts both fail and fail, fixed, because a fixed fail still shows the rule broke once.
- Decided: an earlier fail matches a checked rule or an open check task by case-insensitive substring either way, because rules are named in short free text; the breaker makes the final "same rule" call.
- Decided: the check task title is "Write the check for rule: <rule>", because the title is the one stable key the dedupe reads.
- Decided: the baseline offer counts a task only on the exact title, because a longer title is a different task.
- Decided: the earlier-fails block splices onto the rules contract line with its own leading newline, because with no earlier fails the breaker prompt must read exactly as before (no stray blank line).

### Edges found
- Empty, one, many, malformed (many): the baseline offer read task titles with `sed -n '1s/…/p'` over every task file; sed numbers lines across files, so only the first file's title counted and a baseline task behind any other task file was offered again. Fixed with awk `FNR == 1` (lib.sh `sprintbias_baseline_offer`).
- Empty, one, many, malformed (many): the open "Write the check for rule:" dedupe had the same sed bug, so an open check task behind another open task was missed and the breaker was told to file a duplicate. Fixed with awk `FNR == 1` over the open files that exist (awk stops at an unmatched glob such as an empty `blocked/`, which sed skipped).
- Round trips: a CRLF baseline title is still found (test-policy.sh).

### Rules checked
- Prove each Done when with a test that runs without a person — pass (docs/tests/test-profile.sh:621, docs/tests/test-rules-checked.sh:306)
- Each test sets up what it needs — pass (docs/tests/test-rules-checked.sh:293, docs/tests/test-policy.sh:256)
- Edge cases: again and after — pass (docs/tests/test-profile.sh:637, docs/tests/test-rules-checked.sh:313)
- Edge cases: round trips — pass (docs/tests/test-profile.sh:660, docs/tests/test-policy.sh:283)
- Edge cases: empty, one, many, malformed — fail, fixed (docs/sprintbias/lib.sh:841, docs/sprintbias/lib.sh:876)
- Neighbors: code that reads or writes the same data — pass (docs/tests/test-profile.sh:663, `sprintbias_profile_check` nudge silent)
- Follow the project's written standards (prompt fragment carries contract + policy line) — pass (docs/sprintbias/lib.sh:1190, docs/sprintbias/lib.sh:1217)
- Fix each known bug in any code the change reaches — pass (docs/sprintbias/lib.sh:876)
- Done when met and **Proof**: passed — pass (docs/tests/test-policy.sh:281)

The empty/one/many rule failed earlier with no Check: line (#540, #542, #544, #545, #556, #564, #565), so it has now failed twice: filed #576 to write its check.

**Breaker**: 14 cases tried · 2 fixed · 0 filed · $0.96

**Proof**: 2026-11-12 · bash docs/tests/test-policy.sh docs/tests/test-profile.sh docs/tests/test-rules-checked.sh · pass
