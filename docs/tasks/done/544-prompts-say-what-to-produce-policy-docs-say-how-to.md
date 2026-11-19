# Task 544: Prompts say what to produce, policy docs say how to decide: move rule prose out of lib.sh

**Feature**: none
**Created**: 2026-11-12
**Docs**: none
**Plan**: 41
**From plan**: none
**Depends on**: 540 541 545
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: core
**Tests**: docs/tests/test-policy.sh docs/tests/test-edge-cases.sh docs/tests/test-proof-loop.sh docs/tests/test-finish-rule.sh docs/tests/test-work-parallel.sh
**Refined**: 0
**Reworked**: 0

## Problem

`lib.sh` pastes rule prose into prompts: `sprintbias_grounding_rule` (gate,
work), `sprintbias_standards_rule` (crew), `sprintbias_doc_sync_rule` (work),
`sprintbias_edge_cases` (gate, breaker), `sprintbias_proof_rule` (work, crew)
and `sprintbias_break_rule` (work, polish). Every run carries all of it
whether or not it applies, and a user cannot read or change the rules their
agents follow. Prompts should say what to produce, and the policy docs
should say how to decide. Owner: jnun.

## Done when (automated)

- [ ] Each fragment above is split in two:
  - **The output contract stays in the prompt:** section and line formats the
    shell or a later step reads, such as `## Grounding`, `**Sources:**`,
    `**Standards:**`, `**Terms:**`, `**Conflicts:**`, `### Doc follow-ups`,
    `### Edges found`, `## Test log`, `**Breaker**:`, `**Proof**:`, and the
    `### Rules checked` contract #545 adds.
  - **The judgment moves into the framework guide for its phase** (#540's
    `docs/sprintbias/guides/build.md`, `test.md`, `audit.md`): how to find,
    improve or write a standard, how to settle a conflict, which sources to
    update directly, the edge-case classes, the test-loop order, and how the
    breaker picks cases. Each judgment lives in exactly one guide.

  Each prompt then carries its `sprintbias_policy` line in place of the
  judgment. Proven by `bash docs/tests/test-policy.sh`: for each of the six
  fragments, its contract headings are present and a marker sentence of its
  moved judgment is absent from the fragment and present in exactly one
  guide.
- [ ] The edge-case classes live once, in `test.md`; `sprintbias_edge_cases`
  and every copy of the class text leave the prompts. The gate, the proof
  loop and the breaker point at `test.md` through `sprintbias_policy test`.
  Proven by `bash docs/tests/test-edge-cases.sh` (rewritten: no prompt
  carries `Round trips: every form`, and each of those three prompts carries
  the test policy line once).
- [ ] The breaker draws its attacks first from the `Break:` lines of the
  rules the change touches, then from the edge-case classes in `test.md`.
  Proven by `bash docs/tests/test-edge-cases.sh` (the breaker prompt names
  `Break:` lines and carries no edge-case class text).
- [ ] A skipped pointer shows up as a failed check, not a silent miss, for
  the two outputs the moved judgment produces that no shell check reads yet:
  - **Gate grounding:** new `sprintbias_grounding_missing FILE` prints the
    names of the `## Grounding` lines (`**Sources:**`, `**Standards:**`,
    `**Terms:**`, `**Conflicts:**`) a task lacks, or `## Grounding` when the
    section is missing. A gate run that stamps READY or COMPLETE on a task
    with a gap resumes the gate once naming the gap; a gap left after that
    prints one warning line naming the task and lines, and the verdict
    stands. Proven by `bash docs/tests/test-policy.sh` (cases: full section,
    no section, one line missing, all lines missing, a CRLF file, the lines
    under a different `##` heading, a `## Grounding` with trailing spaces,
    and the check run twice gives the same output).
  - **Breaker line:** a breaker run that exits 0 without writing a
    `**Breaker**:` line gets `**Breaker**: not run (no line written, <date>)
    — re-run: ./sprint.sh polish --break <id>`, the same form the timeout and
    sign-off paths write, so promote's sign-off sees it. Proven by
    `bash docs/tests/test-proof-loop.sh` (stub breaker that writes nothing:
    line appended once; run twice: still one line; stub that writes the line:
    left unchanged).
- [ ] The work exec prompt for a fixture task is at least 30% fewer words
  than its baseline. The baseline is measured at the start of this task's
  work (after #540, #541 and #545 have landed), as `wc -w` of
  `_task_prompt` for one fixed fixture task, and recorded with its date in
  `docs/tests/test-policy.sh`, which asserts the new count is at most 70% of
  it. Proven by `bash docs/tests/test-policy.sh`.
- [ ] Neighbors keep working: `bash docs/tests/test-edge-cases.sh`,
  `test-proof-loop.sh`, `test-finish-rule.sh`, `test-work-parallel.sh`,
  `test-profile.sh`, `test-policy.sh` and every other test that pins prompt
  text pass after updating. `./sprint.sh validate --commands`,
  `bash docs/tests/run-all.sh` and the emit tier (`--emit`) pass.
  CHANGELOG.md gets one bullet under `## Unreleased` → `### Changed`.

## Signoff (human)

- [ ] In heavymetal, run `./sprint.sh plan start` and `./sprint.sh work` on a
  small plan. Gated tasks still get a full `## Grounding`, landed tasks still
  carry `### Edges found` and Doc follow-ups, and nothing reads thinner than
  before.
- [ ] Read `build.md`, `test.md` and `audit.md` as a newcomer would: the moved
  judgment reads as plain rules a project could adopt, not as prompt text.

## Notes

- Decided: move one fragment at a time with the suite green after each,
  because these strings are pinned by many tests and a single big swap hides
  which move broke what.
- Decided: this task runs last in the plan, because it builds on the guides
  (#540) and the checks (#541) that catch a skipped pointer, and on the
  rule-conflict and `### Rules checked` text #545 adds to the same fragments.
- Decided: the gate carries `sprintbias_policy build`, `test` and `audit`,
  and #540's per-caller map in `test-policy.sh` is updated to match, because
  the gate grounds design calls (build), writes edge-case checks into Done
  when (test) and judges readiness (audit); one home per judgment beats a
  copy in audit.md.
- Decided: one sentence stays in `sprintbias_doc_sync_rule`: policy docs and
  instruction files are governing, so a needed change goes under
  `### Doc follow-ups`. That is an invariant where the wrong action (an agent
  weakening a rule to pass its check) is costly, so it stays in the prompt;
  the descriptive-vs-governing judgment for other sources moves to
  `build.md`, and #540's assertion on the fragment still holds.
- Decided: #540's 40-line cap per guide rises to 60 in `test-policy.sh`,
  because the moved judgment adds about 40 lines across the three guides and
  splitting a phase guide in two would add files every prompt points at;
  60 still fits one screen-and-a-half read. Owner: jnun can lower it with a
  newtask.
- Decided: the third outcome covers the gate's `## Grounding` lines and the
  `**Breaker**:` line only, because every other contract output already has
  a shell reader (`sprintbias_grounding_conflicts`, `sprintbias_lift_edges`,
  `sprintbias_doc_followups`, `sprintbias_has_proof`), and `### Edges found`
  and `### Doc follow-ups` are rightly absent when there is nothing to list.
- Decided: a grounding gap warns and never blocks, because helper checks
  never stop the main flow and the gap is repaired by the one resume.
- Decided: the baseline is taken after the prerequisites land, because they
  add text to the same prompts, and a baseline taken today would credit this
  task with their growth.
- Decided: conflict settling and the Decided-against-policy check move to build.md ## Grounding, not audit.md, because the work prompt that fills ## Grounding carries only the build and test lines, and this keeps clear of audit.md, which #546 is editing.
- Consequence: an agent now has to open a guide to see judgment it used to be
  handed. Only the deterministic checks, the `Check:` lines and the shell checks on the
  output contract, protect against a skipped read, which is why they come
  first.

## References

docs/sprintbias/lib.sh (grounding ~663; standards ~706; doc sync ~725; edge cases ~790; proof ~807; breaker ~845; break_run ~886; sign-off "not run" line ~1049; grounding_conflicts ~1259)
docs/sprintbias/scripts/gate-lib.sh (~197-199), work.sh (_TASK_RULES ~1356, _task_prompt ~1371, emit ~1408-1450), crew.sh (~339-347), polish.sh (~201)
docs/tests/test-edge-cases.sh, test-proof-loop.sh, test-finish-rule.sh, test-work-parallel.sh, test-profile.sh
docs/tasks/next/540-rules-live-in-three-plain-docs-the-map-points-at-h.md, 541-checks-a-project-s-fast-checks-run-the-moment-a-ta.md, 545-the-audit-reports-rule-by-rule-with-evidence-and-t.md

## Grounding

**Sources:** `docs/project.md` (stack, layout, commands), `docs/sprintbias/lib.sh` (shared prompt fragments and helpers), `docs/sprintbias/scripts/` (gate-lib, work, crew, polish callers), `docs/sprintbias/guides/` (framework guides; build/test/audit from #540), `docs/guides/running-tests.md` (test ladder), `CONTRIBUTING.md` (change steps), `CLAUDE.md` (guiding principles; shipped-file grep), `CHANGELOG.md` (user-facing log)
**Standards:** `CLAUDE.md` → Guiding principles (minimize context cost; instruct positively; a plain "never" only for costly invariants); `docs/sprintbias/guides/doc-style.md` → Voice, For Agents (guide wording); `CONTRIBUTING.md` → Making a change, step 3 (no rule yet for prompt fragments; write it): "A prompt fragment in lib.sh carries the output contract the shell reads and a `sprintbias_policy` line; the judgment behind it lives once in the phase guide (`build.md`, `test.md`, `audit.md`)."
**Terms:** None. (No glossary yet; #486 creates LEXICON.md.)
**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/gate-lib.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/crew.sh, docs/sprintbias/scripts/polish.sh, docs/sprintbias/guides/build.md, docs/sprintbias/guides/test.md, docs/sprintbias/guides/audit.md, docs/tests/test-policy.sh, docs/tests/test-edge-cases.sh, docs/tests/test-proof-loop.sh, docs/tests/test-finish-rule.sh, docs/tests/test-crew.sh, docs/tests/test-person-only.sh, CONTRIBUTING.md, CHANGELOG.md
**Conflicts:**
- #540 caps each guide at 40 lines vs the judgment this task moves in → cap rises to 60 (see Decided).
- #540 gives the gate only the audit line vs the gate needing edge cases and the standards loop → gate carries all three lines; #540's per-caller assertions updated (see Decided).
- #540 asserts `sprintbias_doc_sync_rule` lists the Build/Test/Audit docs as governing vs moving source judgment out → that one invariant sentence stays in the prompt (see Decided).
- #545 adds rule-conflict text to `sprintbias_grounding_rule` and the `### Rules checked` contract to the breaker → the contract stays in the prompt; the rule-conflict judgment moves to `audit.md` with the rest, and #545's "named exactly once" assertion is retargeted to the guide plus a one-line pointer.
- `test-edge-cases.sh` and `test-proof-loop.sh` pin `sprintbias_edge_cases` in three prompts → those assertions are rewritten to the test policy line; that is this task's intended change, not a regression.
- No written rule for what a prompt fragment carries → written in `CONTRIBUTING.md` (maintainer file, never ships) as part of this task.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- The six fragments in `docs/sprintbias/lib.sh` (~663-875) still carry their full judgment; current sizes: grounding 362 words, standards 127, doc sync 150, proof 347 (with the 81-word edge cases), breaker 379.
- `sprintbias_policy`, `docs/sprintbias/guides/build.md|test.md|audit.md` and `docs/tests/test-policy.sh` do not exist yet (#540 builds them).
- No shell check reads the `## Grounding` lines after a gate run; a breaker that exits 0 without a `**Breaker**:` line gets no fallback line (only timeouts and the sign-off path write one).

### Remaining work
- Once #540, #541 and #545 land: record the `_task_prompt` word baseline in `test-policy.sh`.
- Split each fragment: contract in the prompt, judgment into one guide; drop `sprintbias_edge_cases`; point callers at their policy lines (gate: all three).
- Breaker prompt draws from `Break:` lines first, then `test.md`.
- Add `sprintbias_grounding_missing` with the gate resume-then-warn, and the breaker "no line written" fallback.
- Rewrite the pinned assertions; write the prompt-fragment rule in `CONTRIBUTING.md`; CHANGELOG bullet; full suite and emit tier green.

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

**Summary**: The work, gate, crew, polish and breaker prompts now carry only their output contracts and a policy line, the judgment lives once in build.md, test.md and audit.md, and the gate resumes once (then warns) when a READY or COMPLETE task lacks ## Grounding lines.

Word counts: work exec prompt 1676 → 1155 words (68.9%; test-policy.sh asserts at most 70%). Guides: build.md 35 lines, test.md 43, audit.md 27 (cap 60).

Tests run: test-policy 149/0, test-edge-cases 236/0, test-proof-loop 134/0, test-finish-rule 159/0, test-work-parallel 78/0, test-crew 385/0, test-person-only 96/0, test-done-when 28/0, test-open-questions 29/0, test-rules-checked 81/0, test-next-action 41/0, test-plan-lifecycle 392/0; validate --commands and --docs pass. Full run-all.sh left to the orcha at plan close.

Files changed:
docs/sprintbias/lib.sh
docs/sprintbias/scripts/gate-lib.sh
docs/sprintbias/scripts/work.sh
docs/sprintbias/scripts/crew.sh
docs/sprintbias/scripts/polish.sh
docs/sprintbias/guides/build.md
docs/sprintbias/guides/test.md
docs/sprintbias/guides/audit.md
docs/tests/test-policy.sh
docs/tests/test-edge-cases.sh
docs/tests/test-proof-loop.sh
docs/tests/test-finish-rule.sh
docs/tests/test-crew.sh
docs/tests/test-person-only.sh
CONTRIBUTING.md
CHANGELOG.md
docs/sprintbias/scripts/edges.sh
docs/sprintbias/help/promote.md
docs/tests/test-profile.sh

### Decided
- Decided: sprintbias_grounding_missing prints the missing lines on one comma-separated line, because the gate's warning quotes it as is.
- Decided: the gate resume keeps the first verdict and doesn't re-read the stamp, because Done when says the verdict stands, and the resume prompt says to keep the stamp.
- Decided: test-person-only's gate stub writes a full ## Grounding instead of the test pinning two gate calls, because a real review fills ## Grounding and the stamp count should stay 1.

### Edges found
- again and after: a gate stub that stamps READY without ## Grounding got the new resume and appended a second READY stamp; fixed in the stub (test-person-only.sh).
- malformed: a task that quotes the ## Grounding format in a fenced block counted as grounded, so the gate skipped its resume; sprintbias_grounding_missing now skips fences (lib.sh), with tests in test-policy.sh.
- neighbors: sprintbias_grounding_conflicts read conflict bullets from a fenced example the same way; it now skips fences (lib.sh, test-profile.sh).
- neighbors: ./sprint.sh edges labelled the new "no line written" not-run lines as "crash or timeout"; the label and promote's help now name all three (edges.sh, help/promote.md, test-edge-cases.sh).
- round trips: the gate's resume prompt cited build.md ## Grounding without the build policy line, so the agent had no path to it; the resume now carries sprintbias_policy build (gate-lib.sh, test-policy.sh).

**Breaker**: 11 cases tried · 4 fixed · 0 filed · $1.36

### Rules checked
- Prove each Done when with a test that runs without a person — pass (docs/tests/test-policy.sh:279, docs/tests/test-proof-loop.sh:127)
- Each test sets up what it needs, no .env/network/clock — pass (docs/tests/test-proof-loop.sh:122, SPRINTBIAS_TODAY pinned)
- Fix each known bug in any code the change reaches — fail, fixed (docs/sprintbias/lib.sh sprintbias_grounding_missing / sprintbias_grounding_conflicts fence skip)
- Edge cases: round trips — fail, fixed (docs/sprintbias/scripts/gate-lib.sh resume prompt carries the build policy line)
- Edge cases: again and after — pass (docs/tests/test-policy.sh already-grounded re-gate; docs/tests/test-proof-loop.sh timeout line then clean re-run)
- Edge cases: empty, one, many, malformed — fail, fixed (docs/tests/test-policy.sh fenced example, empty file, ### subsection)
- Edge cases: neighbors that read or write the same data — fail, fixed (docs/sprintbias/scripts/edges.sh:161, docs/tests/test-edge-cases.sh:602)
- Follow the project's written standards (prompt fragment carries contract + policy line) — fail, fixed (docs/sprintbias/scripts/gate-lib.sh resume prompt; CONTRIBUTING.md step 3)
- Governing sources stay as written; changes go to Doc follow-ups — pass (no policy doc or instruction file edited by the breaker)

Repeat rule fails (fixed here, failed before): their write-the-check tasks are already filed as #573 (neighbors), #574 (fix each known bug), #575 (round trips), #576 (empty, one, many, malformed); none filed again.

**Proof**: 2026-11-12 · bash docs/tests/test-policy.sh; bash docs/tests/test-edge-cases.sh; bash docs/tests/test-proof-loop.sh; bash docs/tests/test-finish-rule.sh; bash docs/tests/test-work-parallel.sh; bash docs/tests/test-person-only.sh; bash docs/tests/test-crew.sh; bash docs/tests/test-profile.sh · pass
