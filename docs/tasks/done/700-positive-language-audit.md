# Task 700: Shipped agent-facing text instructs positively, and a test keeps it that way

**Feature**: none
**Created**: 2026-11-28
**Docs**: none
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-positive-language.sh
**Refined**: 1
**Reworked**: 0

## Problem

Some of the shipped text that agents read still states rules as
prohibitions ("don't X", "never Y"). Under ambiguity a model drifts toward the
forbidden behavior, which breaks guiding principle 4 (Instruct positively).
A one-time rewrite lasts only until the next negation lands, so the rule needs
a shell check that keeps it true.

## Done when (automated)

- [x] `bash docs/tests/test-positive-language.sh` passes on the tree. It scans
      the in-scope files (see Notes) and fails, naming file:line, on a
      prohibition list: two or more adjacent lines (bullets, numbered items or
      plain lines) that each open with a negation (never, don't, do not,
      avoid, must not).
- [x] The same test proves the check on fixtures in a temp folder
      (`bash docs/tests/test-positive-language.sh`), one case each:
      - two adjacent negation-led bullets fail, and the failure names file:line;
      - two adjacent numbered items, and two plain lines, fail;
      - a bold or capitalized opener (`- **Never** x`, `DON'T x`) counts;
      - a lone "never" line passes; two negation lines split by a blank line
        or a positive line pass;
      - an empty file and a file with no negation pass;
      - in a `.sh` file, `#` comments and printed messages outside a prompt
        heredoc are skipped; negation-led lines inside a heredoc count.
- [x] The Positive trait in `docs/sprintbias/guides/doc-style.md` and the
      positive-instruction guidance in `docs/sprintbias/ai/task-creation.md`
      state the full standard: explicit, simple, direction-based instructions,
      with a negation only for a rule that has no positive form
      (`grep -n "no positive form" docs/sprintbias/guides/doc-style.md docs/sprintbias/ai/task-creation.md`
      finds a line in each).
- [x] `bash docs/tests/test-policy.sh` passes (word cap holds after any
      `lib.sh` prompt edit), and `./sprint.sh validate --commands` passes.

## Signoff (human)

- [ ] Skim the diff: each instruction in scope reads as an explicit, simple
      direction to follow; each rewritten line keeps its meaning; each
      negation left in place is a lone line whose rule has no positive form.

## Notes

- Scope (the text agents read as instruction): `docs/sprintbias/ai/`, prompt
  heredocs in `docs/sprintbias/lib.sh` and `docs/sprintbias/scripts/`,
  `docs/sprintbias/guides/`, `docs/sprintbias/help/`, `DOCUMENTATION.md`,
  `GETSTARTED.md`. Out of scope: code comments, printed status messages, and
  `docs/sprintbias/learning/` demos.
- Standard: instructions to agents are explicit, clear, simple and easy to
  follow, in productive, direction-based language. A list of what to do beats
  a list of what to avoid. A negation is the exception, kept only for a rule
  that has no positive form (#242: positive-first, not negation-banned).
- Baseline 2026-11-28: no prohibition lists in scope, so the test passes on the
  current tree and the rewrite pass works line by line.
- Rewrite pattern: "don't inline a build plan" becomes "link the guide".
  Follow `docs/sprintbias/guides/doc-style.md` (Positive trait).
- Edits to shipped files: grep each for `ship.sh`, `src/`, `CONTRIBUTING` and
  "this repo" before finishing (CLAUDE.md). A `lib.sh` prompt edit keeps
  `docs/tests/test-policy.sh` under its word cap.
- Decided: scope is agent-facing instruction text only, because principle 4 is
  about steering models, and comments or demos steer none.
- Decided: the guard is a shell test, not an AI audit, because shell checks are
  fast and deterministic and hold the rule after this pass.
- Decided: the line-by-line rewrite ("each instruction states what to do") is
  judged at Signoff, not by a test, because whether a negation has a positive
  form is a reading call; the test guards only the list shape.
- Decided: the test keeps its scanner as one function it runs on the tree and
  on mktemp fixtures, because one code path proves both.
- Decided: in `.sh` files the scan reads only heredoc bodies, because comments
  and printed messages are out of scope and would flood the check.
- Decided: no dependency on #486 (LEXICON), because this task adds no term;
  if #486 lands first, follow its wording.

## References

CLAUDE.md
docs/sprintbias/guides/doc-style.md
docs/sprintbias/ai/task-creation.md
docs/tasks/done/242-ship-the-guiding-principles-in-manual-and-task-aut.md
docs/tests/test-policy.sh
docs/tests/run-all.sh

## Grounding

**Sources:** `CLAUDE.md` (guiding principle 4, the shipped-file grep rule), `DOCUMENTATION.md` (manual, in scope), `docs/sprintbias/help/_registry` (command catalog; validate --commands), `docs/guides/running-tests.md` (unit-script contract: sandboxed, ends `Results: N passed, M failed`)
**Standards:** `docs/sprintbias/guides/doc-style.md` → ## Voice (Positive trait), the rule for each rewrite; `docs/sprintbias/ai/task-creation.md` → ## Instruct positively; `docs/guides/running-tests.md` → unit-script contract for the new test.
**Terms:**
- None. (The map lists no glossary; #486 will add LEXICON.md.)
**Touching:** docs/tests/test-positive-language.sh, docs/sprintbias/guides/doc-style.md, docs/sprintbias/ai/task-creation.md, docs/sprintbias/lib.sh, CHANGELOG.md
**Conflicts:**
- The Positive trait in doc-style.md ("State the path as the rule. Name the thing to do.") lacks the exception CLAUDE.md principle 4 states ("Use a negation only for a rule that has no positive form") → the work extends the trait and task-creation.md to match CLAUDE.md, which stays as written.
- Scope names prompt heredocs in `scripts/`, but those files are mostly code with comments (out of scope) → the scan reads heredoc bodies only (Decided in Notes).

## Refine (round 1)

**Sharpened:** Filled the stub. Scope is the agent-facing instruction text,
and a new shell test fails on prohibition lists, so the rule holds after a
line-by-line positive rewrite.

## Questions

**Status: READY**

### Already complete
- Baseline holds: a scan of `docs/sprintbias/{ai,guides,help,scripts}/`, `lib.sh`, `DOCUMENTATION.md` and `GETSTARTED.md` finds no two adjacent negation-led lines (about 7 lone ones).
- `docs/sprintbias/ai/task-creation.md:80-91` (## Instruct positively) already says rewrite each "don't do X" as the positive outcome and allows a lone "never"; it lacks the phrase "no positive form".
- `docs/sprintbias/guides/doc-style.md:49` has the Positive trait, without the exception.
- `docs/tests/run-all.sh` picks up any `test-*.sh`, so the new test joins the suite with no wiring.
- `docs/tests/test-positive-language.sh` does not exist yet.

### Remaining work
- Write `docs/tests/test-positive-language.sh` with the tree scan and the fixture cases listed under Done when.
- Extend the Positive trait (doc-style.md) and ## Instruct positively (task-creation.md) with the full standard, each holding "no positive form".
- Rewrite in-scope negation-led instructions as positive directions where a positive form exists; keep `test-policy.sh` under its word cap.
- Grep each edited shipped file for `ship.sh`, `src/`, `CONTRIBUTING`, "this repo"; add one CHANGELOG bullet.

### Questions for the developer
None — task is fully defined.

## Test log
- `bash docs/tests/run-all.sh`: 60 passed, 0 failed (262s); `test-start.sh` failed beside the others and passed alone (listed Flaky), and passed in a targeted run before; the change touches no file it reads.

## Completed

**Summary**: A new shell test fails on any prohibition list in the shipped agent-facing text, and the writing guides now state the full positive-instruction standard, with the few "do not" lines that had a positive form rewritten.

Tests run: `/bin/bash docs/tests/test-positive-language.sh` (17 passed), `bash docs/tests/test-policy.sh` (206 passed), `./sprint.sh validate --commands` (pass), `test-start.sh`, `test-create.sh`, `test-profile.sh` (all pass), `bash docs/tests/run-all.sh` (see Test log).


### Edges found
- bash 3.2 parse: an apostrophe in a heredoc inside `$(...)` breaks the parse; fixtures are written outside command substitution.
- Word boundary: "Nevertheless" and "Avoidance" open with a negation's letters; the fixture proves they pass.
- Malformed (heredoc parse): a `<<<"word"` here-string opened a false heredoc whose body swallowed the rest of the file, so printed messages were scanned; fixed by dropping `<<<` before the match (docs/tests/test-positive-language.sh).
- Malformed (heredoc parse): a full-line comment naming `cat <<PROMPT` opened a false heredoc the same way; fixed: a full-line comment opens none.
- Round trip (heredoc form): a `<<\WORD` heredoc, a form bash prompts use, was never opened, so its body went unscanned; fixed: a backslashed terminator counts.
- Round trip (markdown form): a checkbox bullet (`- [ ] Never x`, the Done when shape) was not read as a bullet, so a prohibition list of checkboxes passed; fixed: the `[ ]`/`[x]` box is stripped before the match.

### Decided
- Decided: fixed the opener match ignores emphasis marks and doubled spaces anywhere in it, because `- Do **not** commit.` / `- Do  not push.` passed as non-negations
- Decided: fixed scanner reads a wrapped bullet's indented continuation as part of its item, so a prohibition list of wrapped bullets fails and a continuation that opens with "never" is no opener, because the old scanner let any wrapped negation bullet break the run, so the common 80-column list form passed
- Decided: the scanner normalizes a line before matching (strips indentation, `>` quotes, `-`/`*`/`+` and `N.`/`N)` markers, a `[ ]`/`[x]` checkbox, leading `*`, `_` and backticks, case, and curly apostrophes), because bold, capitalized and curly-quoted openers are the same instruction.
- Decided: a word that merely starts with a negation ("Nevertheless", "Avoidance") is no match, because the opener must end at a word boundary.
- Decided: a run of two or more prints every line of the run as file:line, because the rewrite needs each line named.
- Decided: heredoc detection covers `<<`, `<<-`, quoted and backslashed (`<<\WORD`) terminators, drops `<<<` here-strings before the match, and opens nothing from a full-line comment, because those are the forms the scripts use and a false open scans the rest of the file; a `<<-` body ends at its tab-led terminator. (Breaker: added the backslash and comment rules and the here-string drop; the old `<<<` skip missed `<<<"word"`.)
- Decided: fixtures are written with a plain heredoc and a variable, not inside `$(...)`, because bash 3.2 misparses an apostrophe in a heredoc inside command substitution.
- Decided: rewrote doc-style.md "Do not hand-count padding." as "the Align step does the padding", doc-style.md "Never an empty line." as "so every field keeps its line", and lib.sh's map prompt "Do not open .env files that hold real values." as "read them from .env.example and the code, and leave .env files that hold real values unopened", because each has a positive form.
- Decided: kept `ai/start.md` "Never ask them to choose a framework.", because it is a lone line anchoring the step's invariant right after its positive rule, and `test-start.sh` guards it.
- Decided: a wrapped list item (an indented line with no marker, under an item) belongs to its item, neither opening nor breaking a run, and the opener ignores emphasis marks and doubled spaces anywhere in it, because the guides wrap bullets at 80 columns and write `Do **not**`; both forms of a prohibition list had passed (polish, docs/tests/test-positive-language.sh fixtures `wrapped.md`, `emph.md`, `wrapped.sh`).
- Decided: fixed `scripts/work.sh` over its 2900-line cap (2905; test-policy.sh failed) by tightening five comment lines (run journal, landing steps, parallel runner, a double blank), because the cap says delete rather than raise, and comments were the cheapest lines to cut with no behavior change.
- Decided: kept the lone hits `help/plan.md:122` (a wrapped continuation, not an opener) and `help/shell.md:103` ("Don't see it?", a heading question, not a rule), because neither is an instruction.

### Doc follow-ups
- `docs/sprintbias/guides/test.md` — line 35 ends "Never park a known failure."; the line's own "Fix each known bug" already states the path, so the negation could go. A governing policy doc, so the change is a person's.

### Rules checked
- Prove each Done when case with a test that runs without a person — pass (docs/tests/test-positive-language.sh: fixtures per case, mktemp sandbox)
- New tests come from a real failure, named in the test — pass (docs/tests/test-positive-language.sh "Breaker cases" section, each from a case above)
- Each test sets up what it needs, no .env/network/clock — pass (docs/tests/test-positive-language.sh: `TMP="$(mktemp -d)"` with trap)
- Fix each known bug the change reaches — pass (four scanner defects fixed in place, docs/tests/test-positive-language.sh scan())
- Edge cases: round trips, again, empty/one/many/malformed — pass (docs/tests/test-positive-language.sh fixtures; rerun identical)
- Each Decided: line holds up — pass (the heredoc Decided line now also names `<<\WORD` and the comment rule; others hold)
- Positive instruction standard (CLAUDE.md principle 4) — pass (docs/sprintbias/guides/doc-style.md Positive trait; docs/sprintbias/ai/task-creation.md ## Instruct positively)
- Shipped files carry no dev rules — pass (grep of doc-style.md and task-creation.md finds only generic `src/auth/` example paths)

**Breaker**: 7 cases tried · 4 fixed · 0 filed — Fixed four scanner defects (here-string and comment lines read as heredoc openers, backslashed heredocs and checkbox bullets missed), each now proven by a fixture. · $0.67

### Files changed
- docs/tests/test-positive-language.sh
- docs/sprintbias/guides/doc-style.md
- docs/sprintbias/ai/task-creation.md
- docs/sprintbias/lib.sh
- CHANGELOG.md

**Proof**: 2026-11-28 · /bin/bash docs/tests/test-positive-language.sh · pass

**Polished**: 2026-11-28 · 3 fixed · 0 filed
