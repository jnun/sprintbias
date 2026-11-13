# Task 540: Rules live in three plain docs: the map points at how we build, test and audit, and each prompt names the one it needs

**Feature**: none
**Created**: 2026-11-12
**Docs**: none
**Plan**: 41
**From plan**: none
**Depends on**: none
**Dependents**: 454 541 542 543 544 545 546
**Parent**: none
**Fixes**: none
**Crew**: lead
**Tests**: docs/tests/test-policy.sh docs/tests/test-profile.sh docs/tests/test-crew.sh docs/tests/test-manual-lean.sh
**Refined**: 0
**Reworked**: 0

## Problem

A project's rules reach agents as prose pasted into prompts or copied into
instruction files, so a rule changed in one place goes stale everywhere else.
In heavymetal, agent files restated "Rules 0-11" and missed Rule 12, and the
"never hand-edit production" rule sat in a runbook no agent was pointed at. A
project should write its rules in three plain docs, how we build, how we test
and how we audit, and every agent should read the current text by pointer: "We
build by `docs/guides/build.md`." Owner: jnun.

## Done when (automated)

- [ ] The framework ships three short default guides,
  `docs/sprintbias/guides/build.md`, `test.md` and `audit.md`. Each is at most
  40 lines of positive rules that any project can use.
  - `build.md` opens with the five steps: question the requirement and name
    its owner, delete, simplify, speed up, automate last.
  - `test.md` says how work is proven.
  - `audit.md` says what is checked before `review/` and before release: data
    or schema migrations, new config or secret names (never values), effect
    on existing users, and person steps, which join the plan's human test.

  Proven by `bash docs/tests/test-policy.sh` (new): each file exists, has at
  most 40 lines, and its grep for `ship.sh|src/|CONTRIBUTING|this repo` comes
  back empty.
- [ ] The guides define one rule format: a rule is a top-level bullet in
  plain words, optionally followed by `Check:` (a fast command that proves
  it), `Break:` (the attack the breaker tries on changed code) or both. A
  rule with neither is judged. The format text lives in `test.md` only, and
  `test.md` shows one example of each, with SQL parameters and route access
  as the examples. Proven by `bash docs/tests/test-policy.sh`: the format
  text is in exactly one guide, each `Check:` example line carries its
  command as the first backticked span (the form #541's
  `sprintbias_policy_checks` reads), and each `Break:` example sits under a
  top-level rule bullet.
- [ ] Policy docs are governing sources: `sprintbias_doc_sync_rule` lists the
  map's Build, Test and Audit docs with the instruction files, so an agent
  records a needed change under `### Doc follow-ups` and never edits a rule
  or its `Check:` line directly. Proven by `bash docs/tests/test-policy.sh`.
- [ ] The project map format (`lib.sh`, map format ~1320-1365) gains a
  `## Policy` section with `**Build:**`, `**Test:**` and `**Audit:**` lines
  naming the project's own docs. The `**Invariants:**` line and its RULES
  bullet are removed. A map that still has `**Invariants:**` and no
  `**Build:**` line is read as Build, and `profile check` prints a refresh
  nudge for it. `profile check` treats the Policy paths like any listed path
  (a missing one is reported). Proven by `bash docs/tests/test-profile.sh`
  (cases: Policy map, old Invariants map, map with neither, a section-form
  pointer such as `CLAUDE.md` (## Rules), a CRLF map, and check run twice
  gives the same output). The existing Invariants assertions in
  `test-profile.sh` and `test-crew.sh` are rewritten for `**Build:**`, and
  `crew-setup.md` and `guides/crew.md` point Reads first at the map's Policy
  lines.
- [ ] New `sprintbias_policy build|test|audit` prints one line, for example:
  "We build by `docs/sprintbias/guides/build.md`, then the project's
  `docs/guides/build.md`; read both before you start, and the project's doc
  wins where they differ." The project half appears only when the map names a
  doc that exists. Proven by `bash docs/tests/test-policy.sh` (cases: no map,
  map without Policy, map with each line, a line naming a missing file, an
  old Invariants-only map read as build, a section-form pointer kept with its
  section, a CRLF map, and an unknown phase word, which prints nothing and
  returns non-zero).
- [ ] Each phase's prompt carries only its own lines, and `sprintbias_orient`
  carries none:
  - `work` (exec and emit) and crew member sessions: build and test.
  - The breaker (`sprintbias_break_rule`) and the proof loop
    (`sprintbias_proof_rule`): test.
  - The gate, `polish`, `promote --audit`, the breaker sign-off before
    promote (`sprintbias_break_signoff`) and the orcha session: audit.

  Proven by `bash docs/tests/test-policy.sh`: each caller's prompt holds its
  lines exactly once, and no prompt contains a marker sentence from any of
  the three guides.
- [ ] `DOCUMENTATION.md` explains the Policy section in at most three
  sentences, trimmed elsewhere so that `bash docs/tests/test-manual-lean.sh`
  passes. `./sprint.sh validate --docs` and `bash docs/tests/run-all.sh` pass.
  CHANGELOG.md gets one bullet under `## Unreleased` → `### Added`.

## Signoff (human)

- [ ] In heavymetal, put "Never hand-edit production data; use a host command
  with preview and an audit row" in `docs/guides/build.md` and add the map's
  `**Build:**` line. Run `./sprint.sh work` on a task that touches production
  data: the agent names the rule and follows it.

## Notes

- Decided: each prompt carries a pointer, never the rule text, because one
  text per rule cannot drift and the project owns and edits it. Owner: jnun.
- Decided: the framework guide comes first and the project's doc wins,
  because the framework holds general best practice that ships with every
  upgrade and the project's rules must outrank it and survive setup.sh.
- Decided: Invariants folds into Build, because "rules every change keeps" is
  how we build, and dropping it leaves one term fewer.
- Decided: policy docs are governing, because an agent whose check fails
  must fix the code, not weaken the rule; only a person changes a rule.
  Owner: jnun.
- Decided: deploy-impact questions live in `audit.md`, not a new task or
  plan field, because a doc line costs nothing until it applies and the
  project can word it for its own stack.
- The five steps move here from #454; #454 keeps `plan think` and the
  save-a-rule flow.
- Decided: the rule format text lives in `test.md`, because the examples sit
  there and one home keeps it from drifting.
- Decided: this task proves the `Check:` line shape with its own grep, and
  #541 adds the parser and its test, because #541 depends on this task and
  cannot be a prerequisite of it.
- Decided: crew members get build and test, and the orcha (which checks
  landed work and runs sign-off) gets audit; a pass member whose Job is
  review reaches `audit.md` through its Reads first, which `crew setup`
  writes from the map's Policy lines, because crew roles are free text and a
  pointer in the member file is the one place that knows the Job.
- Decided: a map pointer in section form (`CLAUDE.md` (## Human-owned
  actions)) counts as existing when its path exists, and the printed line
  keeps the section, because that is the form the map format already
  teaches.
- Decided: our own `docs/project.md` keeps its Invariants line until the
  next `./sprint.sh profile`; the refresh nudge it triggers is the intended
  path, recorded as a Doc follow-up.
- The manual is at 3,898 of 3,900 words: the Policy sentences replace the
  current **Invariants:** sentence (DOCUMENTATION.md ~392) and need a trim
  elsewhere.
- Examples in the shipped guides stay free of `src/` paths (the ship grep
  in Done when would catch them).

### Handoff (core, 2026-11-12, second)
Done so far:
- Guides: docs/sprintbias/guides/build.md, test.md, audit.md (rule format + fenced examples in test.md only).
- lib.sh: sprintbias_policy_doc, sprintbias_policy; doc_sync_rule lists policy docs as governing; proof_rule and break_rule carry test; break_run takes a phase arg, break_signoff passes audit; map format ## Policy (Invariants line + RULES bullet replaced); profile check refresh nudge for an Invariants map.
- Wiring: work.sh (build), crew.sh (members build, orcha audit), gate-lib.sh, polish.sh, polish-judge.sh, promote.sh (audit). crew-setup.md, guides/crew.md, test-crew.sh, test-profile.sh updated.
- test-profile.sh: assert_not_contains defined; 82 passed, 0 failed.
- test-crew.sh: its one FAIL ("Orcha duty: list the crew's calls for the human") is #452's in-flight crew.sh plan-close edit (Consequence lines listed first); left to #452. Note the overlap under ## Completed.
- docs/tests/test-policy.sh written: 122 passed, 0 failed (guides, rule format, sprintbias_policy cases, doc sync, each caller's prompt line counts incl. work exec/emit, crew member/orcha/fast orcha, gate, proof/break rules, break_run with audit, promote --audit, polish sweep/deep-judge/--code emit, exec-only polish/promote sites by source).
- DOCUMENTATION.md ~388-393: map intro shortened ("maps where to look:") and the Invariants sentence replaced by two Policy sentences. Manual is at 3913 words: 13 over the 3,900 cap.
Next steps:
1. Trim >= 13 words in DOCUMENTATION.md (re-read first; #452 also edits it). Candidate: "(layout, words, style, an API or data shape)" in **Standards are a loop.** (no test pins it). Run bash docs/tests/test-manual-lean.sh.
2. CHANGELOG.md ## Unreleased ### Added: one bullet (three policy guides, map ## Policy section, each prompt points at its phase's doc).
3. lib.sh header helper list (~line 38/83): add sprintbias_policy / sprintbias_policy_doc.
4. Run the Tests line, ./sprint.sh validate --docs --commands; fill ## Completed (Summary, Files changed, ### Decided, ### Doc follow-ups, overlap with #452), Proof, move to review/.
Extra Decided for ### Decided:
- Decided: the work emit prompt carries the test line twice when the breaker is on (worker, plus the breaker subagent's own prompt it hands over), because those are two sessions' prompts; test-policy.sh checks each once.
Decided so far (copy into ### Decided):
- Decided: Policy lines are read only inside ## Policy, because ## Commands already has **Build:** and **Test:** lines.
- Decided: rule-format examples sit in a fenced block in test.md, because a parser reading top-level bullets would otherwise run the examples as the framework's own rules; #541's parser skips fenced blocks.
- Decided: the policy guides use bullets, not doc-style tables, because the rule format is a top-level bullet the Check: parser reads.
- Decided: `gate <folder>` vetting (gate.sh) carries no policy line, because it judges task-file quality, not work; the next/ gate (gate-lib.sh) carries audit.
- Decided: a fast orcha that also builds carries build, test (via proof_rule) and audit, each once.
- Doc follow-up: `docs/project.md` — replace Invariants with ## Policy (refresh nudge now fires on it).

## References

docs/sprintbias/lib.sh (sprintbias_orient ~646; map format ~1309-1365; profile check ~1373-1455)
docs/sprintbias/scripts/work.sh, gate-lib.sh, polish.sh, promote.sh, crew.sh
docs/crew/.TEMPLATE-crew.md
docs/tests/test-profile.sh
docs/tests/test-finish-rule.sh (pattern for prompt-text tests)
docs/tests/test-crew.sh (~377-440, Invariants assertions)
docs/sprintbias/ai/crew-setup.md (~29, ~42), docs/sprintbias/guides/crew.md (~65)
DOCUMENTATION.md (~392, ## The project map)
docs/tasks/backlog/541-*.md (the Check: parser this task's format feeds)

## Grounding

**Sources:** `docs/sprintbias/lib.sh` (map format, profile check, orient, doc sync, proof and break rules), `docs/sprintbias/guides/` (shipped framework guides), `DOCUMENTATION.md` (product manual), `CONTRIBUTING.md` (what ships, change steps), `CLAUDE.md` (## Human-owned actions, the current Invariants pointer; principles and the five steps), `docs/guides/running-tests.md` (test ladder, unit-script contract), `docs/project.md` (our own map)
**Standards:** `docs/sprintbias/guides/doc-style.md` → whole guide (the three new guides and the manual sentences); `docs/guides/running-tests.md` → unit-script contract (new `test-policy.sh`: sandboxed, ends `Results: N passed, M failed`); `CLAUDE.md` → Guiding principles 4 (rules stated positively; plain never only for costly invariants) and Development rules stay in development files (ship grep); `sprintbias_map_format` RULES (pointer form, section form for a part of a file) for the `## Policy` lines; rule format for policy docs → new, written in `docs/sprintbias/guides/test.md` by this task.
**Terms:**
- None. The project has no glossary yet (#486 plans `LEXICON.md`).
**Conflicts:**
- Done when tested the format with `sprintbias_policy_checks` (#541), but #541 depends on this task → this task proves the line shape with its own grep; #541 adds the parser test (Decided in Notes).
- The task lists "crew builders" and "crew checker and signoff passes", but crew roles are free text with one member prompt and one orcha prompt in `crew.sh` → members carry build and test, the orcha carries audit, pass members reach audit via Reads first (Decided in Notes).
- `crew-setup.md`, `guides/crew.md`, `DOCUMENTATION.md` and tests name the **Invariants:** line this task removes → update them in this task; the old-map fallback keeps existing projects working.
- `sprintbias_doc_sync_rule` is a fixed heredoc and lists governing sources by kind → it reads the map's Policy lines (with the framework guides) when present and keeps its kind list.
- Our `docs/project.md` uses **Invariants:** → kept until the next profile run; Doc follow-up: `docs/project.md` — replace Invariants with `## Policy`.
- No glossary defines "policy doc" or the rule format → reading: the three docs the map's Policy lines name; suggest adding both to `LEXICON.md` (#486).
**Touching:** docs/sprintbias/guides/build.md, docs/sprintbias/guides/test.md, docs/sprintbias/guides/audit.md, docs/sprintbias/lib.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/crew.sh, docs/sprintbias/scripts/gate-lib.sh, docs/sprintbias/scripts/polish.sh, docs/sprintbias/scripts/polish-judge.sh, docs/sprintbias/scripts/promote.sh, docs/sprintbias/ai/crew-setup.md, docs/sprintbias/guides/crew.md, docs/tests/test-policy.sh, docs/tests/test-profile.sh, docs/tests/test-crew.sh, DOCUMENTATION.md, CHANGELOG.md

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `docs/sprintbias/guides/` holds crew.md, doc-style.md, sprint_command.md, use_chat.md; no build.md, test.md or audit.md.
- `docs/tests/test-policy.sh` does not exist; no `sprintbias_policy` or `sprintbias_policy_checks` in lib.sh.
- `sprintbias_map_format` (lib.sh ~1309-1365) still carries **Invariants:** and its RULES bullet; no `## Policy` section.
- `sprintbias_doc_sync_rule` (lib.sh ~725) is a fixed heredoc naming governing sources by kind only.
- `sprintbias_orient` (lib.sh ~646) carries no policy text, which matches the goal.
- DOCUMENTATION.md is 3,898 words (cap 3,900); `test-manual-lean.sh` passes today.

### Remaining work
- Write the three guides (at most 40 lines each, positive, ship-clean), the rule format and examples in `test.md`.
- Add `sprintbias_policy build|test|audit` with the old-Invariants fallback and section-form pointers.
- Map format gains `## Policy`; Invariants line and its RULES bullet removed; `profile check` refresh nudge for an old map.
- `sprintbias_doc_sync_rule` lists the Policy docs as governing.
- Wire the lines into work (exec and emit), crew member and orcha prompts, proof and break rules, gate, polish, promote --audit and break sign-off; none in orient.
- Update crew-setup.md, guides/crew.md, test-crew.sh and test-profile.sh from Invariants to Policy.
- Manual: Policy in at most three sentences, trimmed to stay under 3,900 words; CHANGELOG bullet; new `docs/tests/test-policy.sh`; validate --docs and run-all pass.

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

**Summary**: The framework ships three short policy guides (build, test, audit), the project map names a project's own policy docs in a `## Policy` section, and each prompt points at its phase's docs instead of carrying rule text.

Tests run: test-policy.sh 122/0, test-profile.sh 82/0, test-crew.sh 385/0, test-manual-lean.sh 57/0, test-proof-loop.sh 125/0, test-finish-rule.sh 159/0, test-consequences.sh 51/0; validate --docs --commands clean. Built by core (two runs), finished by lead.

### Files changed
docs/sprintbias/guides/build.md
docs/sprintbias/guides/test.md
docs/sprintbias/guides/audit.md
docs/sprintbias/lib.sh
docs/sprintbias/scripts/work.sh
docs/sprintbias/scripts/crew.sh
docs/sprintbias/scripts/gate-lib.sh
docs/sprintbias/scripts/polish.sh
docs/sprintbias/scripts/polish-judge.sh
docs/sprintbias/scripts/promote.sh
docs/sprintbias/ai/crew-setup.md
docs/sprintbias/guides/crew.md
docs/tests/test-policy.sh
docs/tests/test-profile.sh
docs/tests/test-crew.sh
docs/tests/test-proof-loop.sh
DOCUMENTATION.md
CHANGELOG.md

### Decided
- Decided: Policy lines are read only inside ## Policy, because ## Commands already has **Build:** and **Test:** lines.
- Decided: rule-format examples sit in a fenced block in test.md, because a parser reading top-level bullets would otherwise run the examples as the framework's own rules; #541's parser skips fenced blocks.
- Decided: the policy guides use bullets, not doc-style tables, because the rule format is a top-level bullet the Check: parser reads.
- Decided: `gate <folder>` vetting (gate.sh) carries no policy line, because it judges task-file quality, not work; the next/ gate (gate-lib.sh) carries audit.
- Decided: a fast orcha that also builds carries build, test (via proof_rule) and audit, each once.
- Decided: the work emit prompt carries the test line twice when the breaker is on (worker, plus the breaker subagent's prompt it hands over), because those are two sessions' prompts; test-policy.sh checks each once.
- Decided: the proof-loop rule length bound in test-proof-loop.sh is 20 lines, because the test-policy pointer adds one line.
- Overlap: #452 (lower id) owned the crew.sh plan-close text and the manual trim for both tasks; this task built around both.

### Doc follow-ups
- `docs/project.md` — replace the Invariants line with `## Policy` (the refresh nudge now fires on it).

### Edges found
- Round trips: a bulleted Policy line (`- **Build:** `docs/guides/build.md``) was ignored, so the prompt dropped the project's doc and profile check kept nudging; it now reads, as does a bulleted old **Invariants:** line (lib.sh:696-702, :1915-1916).
- Malformed: a map naming the framework guide itself (`**Test:** `docs/sprintbias/guides/test.md``) made the prompt point at one file twice ("We test by X, then the project's X"); a framework guide is no project doc now (lib.sh:708).
- Malformed: a section name with parentheses (`CLAUDE.md` (## Rules (core)) — …) was cut to "(## Rules (core)"; the section stays whole and the description after " — " is dropped (lib.sh:710-712).
- Round trips: a `./docs/guides/build.md` pointer printed with its `./`; the prefix is dropped (lib.sh:706).

**Breaker**: 12 cases tried · 4 fixed · 0 filed · $0.95

### Rules checked
- Question the requirement, name its owner — pass (docs/sprintbias/guides/build.md:9; the 40-line cap was re-decided to 60 by #544, docs/tasks/review/544-prompts-say-what-to-produce-policy-docs-say-how-to.md:151, and test-policy.sh:35 checks 60)
- Record each call as a Decided: line — pass (this file, ### Decided)
- Keep sources of truth in step / governing sources go to Doc follow-ups — pass (docs/sprintbias/lib.sh doc_sync_rule; docs/project.md now has ## Policy and no **Invariants:**, so the Doc follow-up is met)
- Prove each Done when case without a person — pass (docs/tests/test-policy.sh:77-112)
- Each test sets up what it needs — pass (docs/tests/test-policy.sh:24, mktemp sandbox)
- Edge cases: round trips — fail, fixed (docs/sprintbias/lib.sh:696-706; docs/tests/test-policy.sh:114)
- Edge cases: again and after (old Invariants map, run twice) — pass (docs/tests/test-policy.sh:101-112)
- Edge cases: empty, one, many, malformed — fail, fixed (docs/sprintbias/lib.sh:708-712; docs/tests/test-policy.sh:114)
- Existing users: old maps keep working — pass (docs/sprintbias/lib.sh:702, Invariants read as build plus the refresh nudge)

**Proof**: 2026-11-12 · bash docs/tests/test-policy.sh (174/0); bash docs/tests/test-profile.sh (135/0); bash docs/tests/test-crew.sh (386/0); bash docs/tests/test-manual-lean.sh (58/0); bash docs/tests/test-proof-loop.sh (133/0); ./sprint.sh validate --commands --docs clean · pass
