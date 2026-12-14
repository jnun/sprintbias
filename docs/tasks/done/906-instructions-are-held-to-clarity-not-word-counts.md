# Task 906: Instructions are held to clarity, not word counts

**Feature**: none
**Created**: 2026-12-11
**Plan**: 67
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-policy.sh, bash docs/tests/test-manual-lean.sh
**Refined**: 0
**Reworked**: 0

## Problem

The tests hold instructions to word and line counts: the proof rule at most 181 words, the work prompt under 1,155, the chat prompt 1,100, plan think 1,800, each help page 1,100 and all help 11,000, the manual 2,500, and build/test/audit at 60 lines each. A count measures size, not whether an agent can act on the text, so changes get cut to fit the number when they need to get clearer. A short rule can be vague, and a longer rule that names the exact command, path and moment can be the efficient one. What makes an instruction efficient is that it is positive, clear and actionable, and that it is said once. The standard should say that, and the checks should test it.

## Done when (automated)

- [x] doc-style.md gains ## Instructions: how to write any instruction an agent or person follows (prompt fragments, guides, help, the manual, task templates). Each rule states one action in the positive, with what it acts on and when (`Run ./sprint.sh proof <id> after the last Done when item`); it names exact commands, paths and values rather than descriptions of them; steps come in the order they are done, numbered when order matters; each rule lives in one place and other text points to it; a negation is used only for a rule with no positive form, and then says what to do instead. Each point is one line and carries a short example. `bash docs/tests/test-policy.sh` checks the section and its points.
- [x] The word and line ceilings on instructions are deleted: the proof rule, work prompt, chat prompt, plan think prompt, help page and help total word caps in `test-policy.sh` and `test-plan-think-report.sh`, the manual's word budget in `test-manual-lean.sh`, and the 60-line limit on build/test/audit. The code line caps on `lib.sh` and `work.sh` stay; they cover code, not instructions. `bash docs/tests/test-policy.sh`, `bash docs/tests/test-manual-lean.sh` and `bash docs/tests/test-plan-think-report.sh` pass without them.
- [x] Checks that measure clarity take their place: every negation-led rule line (one starting `Never`, `Do not`, `Don't`, `No `, `Avoid`) in the work, polish and breaker prompt fragments, the three phase guides and the manual must state, on the same line, what to do instead, or appear on a short listed set of rules with no positive form; and no sentence appears word for word in two prompt fragments or in a fragment and a guide (one source per rule). `bash docs/tests/test-policy.sh` covers a fixture line that passes, a bare prohibition that fails with the line named, and a duplicated sentence that fails with both places named.
- [x] The existing text passes the new checks: each failing line is rewritten in the positive or moved to the one place that owns it. `bash docs/tests/test-policy.sh` and `bash docs/tests/test-manual-lean.sh`
- [x] CONTRIBUTING's "Keep `docs/tests/test-policy.sh` under its word cap" now reads "write it by doc-style.md ## Instructions", and the other plan 67 tasks that named a word cap name that section instead.

## Signoff (human)

## Notes

- Decided: clarity checks replace size checks, because an agent pays for text it cannot act on, not for words; a precise long rule beats a vague short one.
- Decided: the code line caps stay, because they cover code growth, a different concern from instruction clarity.
- Decided: the checks are deterministic (negation-led lines, duplicated sentences), and the judgment of whether a rule is clear and actionable stays with the reviewer reading ## Instructions; no AI step is added to the tests.
- Decided: the ## Instructions section's own lines follow its rules, so it reads as the example, as doc-style.md does today.
- Consequence: help, prompts and guides can grow when the growth makes a rule clearer, was capped by count, because the counts pushed clear wording out.
- This runs first in plan 67: #888 and #905 rewrite the worker rules and are judged by this section.
- Decided: the work prompt's second word check (at most 70% of its 1676-word baseline, `test-policy.sh` "work prompt at most 70%") goes with the 1155 cap, because it is the same size ceiling on the same prompt.
- Decided: the manual's never-lines count in `test-manual-lean.sh` (at most 2 lines) is replaced by the new negation check run over the manual, because the new check tests the same concern by what the line says instead of by how many lines.
- Decided: the registry's one-line summary limit (12 words or fewer, `test-policy.sh` "Help budgets") stays, because it fixes the shape of a catalog field printed on one line, not the length of an instruction.
- Decided: the prompt fragments the checks read are the rendered work prompt (the fixture `test-policy.sh` already renders to `docs/tmp/p.0.txt`), `sprintbias_polish_rule` and `sprintbias_break_rule`, because these are what a worker, polisher and breaker load; the negation check matches a line whose first word (after a bullet, number or bold label) is one of the five.
- Decided: the duplicate-sentence check compares whole sentences of at least eight words after whitespace is folded, because short shared phrases (`read it before you start`) are pointers, not copied rules; the policy pointer lines `sprintbias_policy` prints in every prompt are exempt, as they are the one pointer by design.
- Decided: a CHANGELOG `### Changed` bullet records the new doc-style.md ## Instructions section, because doc-style.md ships to users.
- Decided: the "other plan 67 tasks that named a word cap" half of the last Done when item is met as found, because no backlog, next or doing task names a word cap today (grep for "word cap" and "word budget" finds only CONTRIBUTING.md and this task).

## References

docs/sprintbias/guides/doc-style.md
docs/tests/test-policy.sh (the word caps, the 60-line guide limit, line_cap)
docs/tests/test-manual-lean.sh (the manual budget, the never-lines count)
docs/tests/test-plan-think-report.sh (the 1,800-word prompt cap)
CONTRIBUTING.md (Making a change, step 3)
CLAUDE.md (Guiding principles 2 and 4)

## Grounding

**Touching:** docs/sprintbias/guides/doc-style.md, docs/tests/test-policy.sh, docs/tests/test-manual-lean.sh, docs/tests/test-plan-think-report.sh, CONTRIBUTING.md, CHANGELOG.md
**Uses:** docs/tests/lib-work-stub.sh, docs/sprintbias/scripts/work.sh, docs/sprintbias/scripts/plan-think.sh, docs/sprintbias/scripts/chat.sh, docs/sprintbias/help/_registry
**Sources:** `CONTRIBUTING.md` (change steps; step 3 names the word cap), `DOCUMENTATION.md` (the manual, one of the checked texts), `docs/guides/running-tests.md` (how we prove work)
**Standards:** `docs/sprintbias/guides/doc-style.md` → ## Voice (Positive) and the new ## Instructions, the rule for every instruction line; `CLAUDE.md` → Guiding principles 2 and 4.
**Terms:**
- None. The project map lists no glossary.
**Conflicts:**
- `doc-style.md` says it covers the guides in `docs/guides/`; ## Instructions covers every instruction (prompt fragments, guides, help, the manual, task templates) → the new section states its own wider reach in its opening line, and the rest of doc-style.md keeps its current scope.
- `doc-style.md` ## Voice "Short: A doc is context cost" and `CLAUDE.md` principle 2 "Minimize context cost" against deleting the word caps → the work proceeds: context cost is held by the said-once rule and the duplicate-sentence check, and ## Voice "Short" stays as reader guidance, not a count.
- `test-plan-think-report.sh` line `ok "prompt stays at or under 1800 words" [ ... ]` passes whatever the count, because `ok` ignores its extra arguments → the line is deleted with the cap, so no false check remains.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `docs/sprintbias/guides/doc-style.md` has no ## Instructions section; its ## Voice table carries the Positive trait only.
- `docs/tests/test-policy.sh` still holds every cap: the 60-line build/test/audit limit (Shipped guides), the 181-word proof rule, the work prompt's 70%-of-1676 and below-1155 checks, the chat prompt's 1,100, and the help pages' 1,100 each and 11,000 total. The code `line_cap` on `lib.sh` (6000) and `work.sh` (2750) is the part that stays.
- `docs/tests/test-manual-lean.sh` holds the 2,500-word budget and the at-most-2 never-lines count; `docs/tests/test-plan-think-report.sh` holds the 1,800-word cap (a check that always passes).
- No negation-led line check or duplicate-sentence check exists. A grep of build.md, test.md, audit.md, DOCUMENTATION.md and the polish and breaker fragments finds no line led by Never, Do not, Don't, No or Avoid today; the breaker fragment's flaky-test line carries a mid-line "never", which the line-led check leaves alone.
- `test-policy.sh` (302 passed) and `test-manual-lean.sh` (117 passed) are green now.

### Remaining work
- Add ## Instructions to doc-style.md, one line and one example per point, written by its own rules; `test-policy.sh` checks the section and each point.
- Delete the instruction word and line caps listed above; keep `line_cap` and the registry's 12-word summary check.
- Add the negation-led line check (with its short allow-list) and the duplicate-sentence check to `test-policy.sh`, each with a passing fixture, a failing fixture that names the line, and a duplicate fixture that names both places.
- Rewrite or move any current line the new checks flag (the rendered work prompt is the one text not yet scanned).
- Change CONTRIBUTING.md step 3's word-cap line to "write it by doc-style.md ## Instructions"; add the CHANGELOG bullet.

### Questions for the developer
None — task is fully defined.

## Test log

- 2026-12-11 · proof failed: bash docs/tests/test-policy.sh, bash docs/tests/test-manual-lean.sh, bash docs/tests/test-plan-think-report.sh · exit 127 · failed all 3 runs

      bash: docs/tests/test-policy.sh,: No such file or directory

  Explained: the proof command joined the scripts with commas, which `proof` runs as one shell line; rerun joined with `&&`, all green.

## Completed

**Summary**: doc-style.md gains ## Instructions, the instruction word and line caps are deleted from the tests, and test-policy.sh now checks clarity instead: negation-led lines must name the path, and a rule sentence lives in one prompt fragment or guide.

Tests run: `bash docs/tests/test-policy.sh` (308 passed), `bash docs/tests/test-manual-lean.sh` (115 passed), `bash docs/tests/test-plan-think-report.sh` (141 passed), `bash docs/tests/test-commands.sh`, `bash docs/tests/test-docs.sh`, `bash docs/tests/test-positive-language.sh` (32 passed).

New tests and what each guards (test-policy.sh "Clarity"):
- the five ## Instructions points, the section's reach line and its proof example: a rewrite of doc-style.md that drops a point.
- a prohibition with its path passes; a bare prohibition fails with `label:line`; a listed no-positive-form rule passes: a worker writing "Never X." into a prompt, guide or the manual.
- a duplicated sentence fails naming both places; short phrases and the `We test by` pointer repeat freely: a rule copied into a second prompt fragment or a fragment and a guide.
- polish and the breaker carry `sprintbias_break_attack` whole: the attack rule's one home being forked into two copies.

### Decided
- Decided: a negation-led line passes when it says "instead" or carries a second clause after `;`, `:` or an em dash, because that is the deterministic form of "names what to do on the same line"; whether that clause is a real direction stays with the reviewer reading ## Instructions.
- Decided: the no-positive-form list starts empty (a file the test fills per run, so a fixture can prove it), because no current line needs it.
- Decided: polish and the breaker both render `sprintbias_break_attack`; the duplicate check counts it as its own fragment and compares the two renders without it, because a shared function is one source in code, and the check is about one source per rule.
- Decided: the check helpers print python errors into their output, so a crashed scan fails its `eq` check instead of passing as "nothing found".
- Decided: the ## Instructions examples sit in table cells without backticks, because doc-style.md ## Tables keeps backticks out of cells.
- Decided: ## Voice "Positive" points at ## Instructions instead of restating the negation rule, so the rule is said once; ## Voice "Short" stays as reader guidance.
- Decided: the chat prompt render stays in test-policy.sh, because the four-modes and handoff checks read it; only its word count went.
- Decided: the "other plan 67 tasks" half of the last Done when item is met as found: #890 already names doc-style.md ## Instructions, and #905's mention of the word cap is its Conflicts note about the state this task changes.
- Consequence: help, prompts, guides and the manual can grow when the growth makes a rule clearer, was capped by count (181, 1155, 1100, 1800, 2500, 11000 words; 60 lines), because the counts pushed clear wording out.

### Edges found
- Missed scope: four instruction line caps outside the three named scripts (test-proof.sh proof rule <= 10 lines, test-finish-rule.sh rule <= 31, gate question procedure <= 12 and contract <= 210, test-fast.sh fast rules <= 6) survived the build; #890's new proof-rule line tripped the first. Deleted during plan 67's run; output bounds (proof's 40-line failure log, help's 16-line screen) stay.
- shared helper: polish and breaker both render `sprintbias_break_attack`, which the first duplicate scan flagged as three copied sentences.
- silent pass: a python error in the scanner printed nothing to stdout, so the real-text checks passed; fixed by folding stderr into the output.

### Files changed
- docs/sprintbias/guides/doc-style.md
- docs/tests/test-policy.sh
- docs/tests/test-manual-lean.sh
- docs/tests/test-plan-think-report.sh
- docs/tests/test-proof.sh
- docs/tests/test-finish-rule.sh
- docs/tests/test-fast.sh
- CONTRIBUTING.md
- CHANGELOG.md

**Proof**: 2026-12-11 · bash docs/tests/test-policy.sh && bash docs/tests/test-proof.sh && bash docs/tests/test-finish-rule.sh && bash docs/tests/test-fast.sh · pass

**Breaker**: 22 cases tried · polish

**Polished**: 2026-12-13 · 8 fixed · 0 filed
