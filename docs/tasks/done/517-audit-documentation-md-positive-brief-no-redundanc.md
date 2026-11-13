# Task 517: Audit DOCUMENTATION.md: positive, brief, no redundancy, no unused commands or broken ideas

**Feature**: none
**Created**: 2026-11-10
**Docs**: none
**Plan**: 38
**From plan**: none
**Depends on**: 509
**Dependents**: 512
**Parent**: none
**Fixes**: none
**Crew**: demos
**Tests**: docs/tests/test-manual-lean.sh docs/tests/test-finish-rule.sh docs/tests/test-crew.sh docs/tests/test-human-test.sh docs/tests/test-fast.sh docs/tests/test-help-resolve.sh docs/tests/test-person-only.sh docs/tests/test-proof-loop.sh docs/tests/test-setup-detection.sh
**Refined**: 0
**Reworked**: 0

## Problem

<!-- sb:hint  Clear, simple language. Concisely define the problem at a high
     level — who is stuck, what is wrong, why it matters. 2–5 short sentences.
     User-story height — not a build plan. -->

Every agent loads DOCUMENTATION.md before it works, so each word costs context in every session. The manual has grown to about 5,200 words. It mixes positive rules with prohibitions, repeats itself across sections, names steps and commands few projects use, and still carries ideas that later work replaced or broke. A smaller manual leaves agents more room for the work.


## Done when (automated)

<!-- sb:hint  What done looks like, proven by a machine. Each outcome is an
     observable check; name the test or command that proves it in backticks
     (`bash docs/tests/test-login.sh`, `npm test -- login`). When these pass, an
     agent may land the task. A line that lists cases names a check per
     case; an example stands for its class (other formats, re-runs, empty
     input). For a library or detailed technical fix, state the new technical
     needs as outcomes — still not a step outline. -->

- [ ] Every rule is stated as the path to take ("Do X"). A "never" stays only for an invariant where the wrong action is costly, such as commit, push, sync or secrets, and each one left is listed under `### Decided` with its reason. `grep -ciE '\bnever\b|\bdo not\b|\bdon.t\b' DOCUMENTATION.md` is no higher than that list.
- [ ] The manual is at least 25% smaller (`wc -w DOCUMENTATION.md` at or below 3,900, from 5,233 on 2026-11-10), and every rule it had is still reachable: kept, merged into another rule, or moved to the help page or guide that owns it (named under `### Decided`).
- [ ] Each fact is stated once: a rule that two sections both state lives in one place, and the other points to it.
- [ ] Each command, flag, config key or step the audit finds unused or broken is retired from every surface it is on (`help/_registry`, `help/<cmd>.md`, the manual, the command matrix), or filed with `./sprint.sh newtask` when retiring it touches code beyond those. Each one is listed under `### Decided` with the evidence (no caller, no test, or replaced by what).
- [ ] Each tool the manual names is marked required only when a command cannot work without it (bash, git, python3, an AI CLI for AI commands); every other tool reads as a suggestion, and the command it helps still runs without it with a one-line warning.
- [ ] An idea that later work replaced or broke is removed, such as old plan-state words, `--why`, or a superseded flow. `./sprint.sh validate --commands` and `./sprint.sh validate --docs` pass, and `bash docs/tests/run-all.sh` is green.
- [ ] The manual stays general for any project: `grep -nE 'ship\.sh|CONTRIBUTING|this repo' DOCUMENTATION.md` prints nothing (the `src/auth/...` path in the Touching example is a sample path and stays).
- [ ] Each test in **Tests** that greps the manual still checks the same behavior after the trim (`bash docs/tests/test-fast.sh`, `bash docs/tests/test-finish-rule.sh`, `bash docs/tests/test-proof-loop.sh`, `bash docs/tests/test-human-test.sh`, `bash docs/tests/test-person-only.sh`, `bash docs/tests/test-crew.sh` all pass, and a test whose quoted wording moved is updated to the new wording, never deleted).

## Signoff (human)

<!-- sb:hint  What only a person can judge: user stories to try, screens to
     look at, real hardware to try. Never holds the work: in a plan these
     gather into one human test, run at the end. Leave empty when a machine
     proves everything. -->

- [ ] Read the trimmed manual top to bottom as a new agent would: each rule reads as the path to take, plain and short, and no fact is said twice.
- [ ] Skim the `### Decided` list of retired commands, moved rules and kept "never" lines, and agree with each.

## Notes

<!-- sb:hint  Optional helpful hints that assist the developer: constraints, edge
     cases, gotchas. Guidance from answered questions also lives here when it
     shapes how (and is not already a success criterion). Leave empty if none. -->

- Decided (person, 2026-11-10): audit DOCUMENTATION.md by five rules: 1. always positive rules, "Do X" over "Do not do Y"; 2. always clear and brief, never wordy, never unclear; 3. remove redundancy, and the extra steps or unused commands, to shrink the lexicon and footprint; 4. always remove dumb ideas and broken concepts; 5. smaller instructions leave more memory to work; 6. avoid dependencies that are not absolutely necessary: a helpful tool (tmux, for one) is a suggestion with a plain warning, never a blocker, unless the task cannot be done without it.
- Decided (agent, 2026-11-10): it runs last in plan 38, after #509, so it trims the manual in its final shape. Plan 39's #512 waits on it, so the repair rules are written into the lean manual.
- Decided (agent, 2026-11-10): lane demos, which owns the manual. Core's plan check, status and plan fix sections are in scope for the trim; only their meaning stays.
- The four lenses in the development rules (agent bias, context cost, common language, positive instruction) are the judge; the tie-breaker is "simple, clean, fast, common language, biased toward action."
- Tests that grep the manual for wording (the Tests list) are rewritten when a rule they check moves, never weakened: the same behavior stays checked.
- Decided (gate, 2026-11-10): the word target stays at 3,900, although the manual is now 5,251 words (it was 5,233 when the task was written), because the target is the fixed goal and #505-#510 still land changes first.
- Decided (gate, 2026-11-10): `**Depends on**: 509` is enough, because 509 already waits on 505-508 and 510, which retire `--why` and the old plan-state words in code; the manual trim follows their final shape.
- Decided (gate, 2026-11-10): the "Words used here" glossary stays in the manual, trimmed, and no LEXICON.md is made here, because #486 owns the one lexicon; 517 keeps its terms consistent so #486 can lift them.
- Decided (gate, 2026-11-10): a fact checked as "stated once" is proven by a person's read (Signoff), because no shell check can tell a restated rule from a pointer to it.

### Handoff (demos, 2026-11-10)

Done so far:
- Claimed: in doing/, **Crew**: demos. Told lead and core.
- Lead's order: hold every edit to DOCUMENTATION.md, help/_registry and docs/guides/command-matrix.md until #509 (core) is in review/ with proof, because core's loop rewrites those files whole. Lead will message demos when 509 lands. Until then, edit only help/plan.md and the six test files, and draft the trims here.
- Baseline: `wc -w DOCUMENTATION.md` = 5,361 (it grew while 505-510 landed). The target is still 3,900 or below.
- `--why` is already gone from help/plan.md and _registry. The manual still says "latches STARTED" (Commands block, plan start); the stale-refs strip allows it, but the trim drops it anyway.
- Evidence on unused commands (counts: tests / script refs / done tasks): align 0/0/2, newtest 0/0/1, deps 0/1/1, split 0/0/1. Each is a retirement candidate. Retiring one touches sprint.sh dispatch and scripts, so file each as `./sprint.sh newtask "Retire <cmd>…" --from-plan 38` instead of retiring it here.

Anchors the tests need in the manual (keep each word for word, or update the test in the same change):
- test-finish-rule.sh: `**Chat asks; work finishes.**`; a `### Fast mode` section holding "Fast mode adds reach"; the manual must not say "Ask only goal questions" or "Raise decisions one at a time". It also scans for the old blocked/ meaning ("needs a decision", "decision or clarification", "scope fork", "not defined well enough").
- test-fast.sh: `^### Fast mode`, `Decided: X, because Y`.
- test-human-test.sh: the line after `**human test**` contains "walkthrough".
- test-person-only.sh: `**person-only task**`.
- test-proof-loop.sh: "build, test, adjust, resolve, fix, submit, in that order". The `**Test loop** (every worker)` paragraph (up to its blank line) walks the steps in order: "Build the smallest", "test it with", "adjust what", "resolve known conflicts", "fix every known bug", "submit to", with "; " between steps.
- test-no-stale-refs.sh: no STARTED / LANDED / SIGNED OFF outside the stripped forms, and no "not started" except "planned, not started". It also needs these exact strings: "line is only plan start's record", "never a state", "A plan that reads blocked needs", "a task in `blocked/` cannot start yet", "spent its budget cap (a budget stop: its plan reads `doing (… paused)`, not blocked)", "sits in `blocked/` stamped `budget` while its plan reads `doing (… paused)`".
- test-crew.sh:841: no "Raises decisions" or "Escalate".
- check-commands.sh: every registry command keeps a `sprint.sh <cmd>` line in the manual.

Trim plan (the next step: draft it in docs/tmp/517-DOCUMENTATION.draft.md, apply it once 509 lands):
1. Glossary: cut the entries the body already defines (lane, crew, Active:, emit, handoff, orcha → one line each, or point to Crew). Keep the human test, person-only task and plan states anchors.
2. Merge the repeats: Rule 9 handoff and Crew rule 5 → one rule, with Crew pointing to it. Decided/finishing in Rule 6, Test loop and Fast mode → state it once (Rule 6). The landed/Proof format appears in the glossary, Distinctions and Test loop → keep it in Distinctions. Owner: human appears in the glossary and Task fields → keep one.
3. Move detail to the page that owns it: Breaker limits → help/work.md; Known edges, Standards loop and Docs in step → guides or `help profile`; Installing → GETSTARTED.md (keep 2 lines); the chat folder-sweep card comment → help/chat.md; the Fast mode details past its anchors → help/fast.md; the crew tmux and handoff mechanics → guides/crew.md.
4. Never lines: keep "never" only for commit/push/sync/secrets and "never make task files by hand" (ID collisions), and list each under ### Decided.

Open calls: none. Each move is decided by the owning-page rule in doc-style.md.

Update: #509 has landed in review/ with proof (lead, 2026-11-10). The hold is lifted: apply the trim on top of 509's changes. The checker's breaker pass (polish --break plan:38) may touch docs at the same time, so edit with the Edit tool only, never a whole-file rewrite. Land #517 in review/ with **Proof** and report it to lead.

### Handoff 2 (demos, 2026-11-10)

Done (all by Edit, on top of 509): intro, glossary (lane/orcha/Active:/emit/crew merged into one **crew** entry; handoff entry dropped, rule 9 owns it), Rules 1-9 (rule 1 now holds the `git mv` line), Principles, Structure tree, Distinctions (bare-number rule moved here from Breaker), Task fields, Task sections, Test loop (anchors kept: "Build the smallest", "; test it with", "; adjust what", "; resolve known conflicts", "; fix every known bug", "; submit to"), Edge cases, Breaker, Pipeline, Commands header and chat/plan start lines (folder-sweep comment dropped, help/chat.md already has it; "latches STARTED" dropped; "never make task files by hand" replaced by "(rule 2)").
State: `wc -w` 4,673 (target 3,900: cut ~775 more). never-grep count 2: Principles line 4 (quotes the word; keep, list it) and Project map "never copies" (reword to "pointers only").

Next step, in order:
1. **Fix test-no-stale-refs.sh line ~289**: the manual now says "not a state" (was "never a state"); change the `"never a state"` want-string to `"not a state"`. The other five want-strings are still in the manual.
2. Delete the `## Moving tasks` section (rule 1 holds it now).
3. Solo: trim to ~90 words. Crew: trim to ~300; rule 5 → "Hand off by rule 9; the orcha keeps its state in the plan's `## Crew` and sets `**Handoff:** ready` (mechanics: guides/crew.md)"; drop the tmux window/`<folder>-plan-N` detail and the fast-on bends paragraph (guides/crew.md lines 185-186, help/crew.md 108 already hold them; leave one line: "With fast on, holds and lanes bend: help crew"). Keep no "Raises decisions"/"Escalate" (test-crew.sh:841).
4. Creating work → 2 lines. Provider and model: keep TEST_SUITE, config.local precedence, budget lines, tightened.
5. Fast mode: keep `### Fast mode` heading, "Fast mode adds reach", the two bullets; cut the rest to 3 lines (help/fast.md holds detail). No "Ask only goal questions".
6. Project map: add "its **Invariants:** line names the rules every change keeps"; Standards loop → 2 lines; Known edges → 1 line pointing to `help promote`/`help profile`; Docs in step → 3 lines.
7. Installing → 4 lines: setup.sh/curl, re-run to update, "Needs bash, git, python3, and Claude Code or Grok Build for AI commands; tmux and gh are suggestions: a command warns and goes on without them" (check GETSTARTED says python3 optional; align: CONTRIBUTING says required. Decide and record).
8. File: `./sprint.sh newtask "Retire align…" --from-plan 38` and likewise newtest, deps, split (evidence: no test and no script caller for each; split has a learn demo, #345). Not filed yet.
9. Tests: the 8 in **Tests** plus test-no-stale-refs.sh, `./sprint.sh validate --commands`, `--docs`; CHANGELOG `### Changed` bullet; ## Completed with ### Decided (each kept never, each moved rule and its new home) and **Proof**.

Moved-rule log so far (for ### Decided): folder-sweep card detail → help/chat.md; Breaker limits/scorecard → help work; Held "shows in plan check/status" → help promote; handoff glossary entry → rule 9; Invariants line → project map (step 6); full-suite reuse kept in Distinctions.

## Completed

**Summary**: The manual (DOCUMENTATION.md) was trimmed from 5,361 to 3,897 words: each rule is stated once as the path to take, detail moved to the help page or guide that owns it, tool needs were made accurate, and four unused commands were filed for retirement.

Tests run: the eight in **Tests**, `bash docs/tests/test-no-stale-refs.sh`, `./sprint.sh validate --commands`, `./sprint.sh validate --docs`, `bash docs/tests/run-all.sh`. Checks: `wc -w DOCUMENTATION.md` = 3,897 (after the breaker's fixes); the never-grep counts 2 (both listed below); the ship.sh/CONTRIBUTING/this-repo grep prints nothing.

### Files changed
DOCUMENTATION.md
CHANGELOG.md
docs/tests/test-manual-lean.sh

### Decided
- Decided: "never a state" stays word for word in the plan-states glossary entry (restored from "not a state"), because it states a costly invariant (the plan file's Status latch is never a plan state) and test-no-stale-refs.sh pins it; core owns that test, so it is unchanged.
- Decided: the Principles line 4 quote of "never" stays, because it names the rule itself, not a prohibition.
- Decided: "never make task files by hand" became "(rule 2)" and "pointers, never copies" became "pointers only", because rule 2 states the path and the positive form says the same.
- Decided: `## Moving tasks` is deleted, because rule 1 holds the `git mv SRC DEST || mv SRC DEST` line.
- Decided: Solo's stop-short and loop-hold detail moved to `help loop`, and the `--parallel`/`--fast`/`--jobs`/`--refill` flags to `help loop` / `help work` (`--parallel`'s 2 jobs lives in `help work`, not `help fast`), because those pages own the flags.
- Decided: Crew rule 5 (handoff) points to rule 9, and the orcha read-back/online/done mechanics, the tmux session names and the fast-on takeover rules moved to `help crew` and `docs/sprintbias/guides/crew.md`, which already hold them.
- Decided: Crew rule 4 drops "asks you only goal questions" and states "decides like every agent (rule 6)", because rule 6 is the one finishing rule.
- Decided: Fast mode keeps its heading, "Fast mode adds reach" and the two bullets; `--jobs`, the banner and the safest-on-a-dev-server advice moved to `help fast`.
- Decided: Provider and model keeps TEST_SUITE, config.local precedence and the budget keys in one paragraph; `work --max` lives in `help work`.
- Decided: Known edges detail moved to `help promote` and `help profile`; Standards loop and Docs in step are kept, shortened; the project map gains its **Invariants:** line.
- Decided: Installing is one paragraph; the Prepend/Overwrite/dotfiles options live in `GETSTARTED.md` and setup.sh's `More options?`.
- Decided: required tools are bash, git and an AI CLI for AI commands, plus `gh` for `sync --all` only (sync.sh exits without it); `python3` and `tmux` read as suggestions, because GETSTARTED.md lists python3 as optional and the scripts guard it with `command -v python3`. CONTRIBUTING.md's maintainer list (python3 required) is about running the test suite and stays.
- Decided: two anchors wrapped across lines ("a task in `blocked/` cannot start yet", "sits in `blocked/` stamped `budget` while its plan reads `doing (… paused)`") were rewrapped onto one line each, because test-no-stale-refs.sh greps one line.
- Decided: retiring align, newtest, deps and split touches sprint.sh dispatch and scripts, so each is filed instead of retired here, with evidence (tests / script callers / done tasks): align 0/0/2, filed as #524; newtest 0/0/1, filed as #525; deps 0/1/1, filed as #526; split 0/0/1 (only the #345 learn demo), filed as #527.

### Edges found
- broken prose: the trim left "`crew up plan:N` gives each member the plan's `Active:` line names its own session", two verbs and no subject; now "starts each member the plan's `Active:` line names in its own session" (test-manual-lean.sh, section 6).
- dropped invariant: "production credentials stay yours" left with the old Fast mode paragraph, so the manual no longer named secrets as the person's; rule 5 now ends "Secrets stay the person's." (test-manual-lean.sh, section 5). It is the costly invariant the Done when names (commit, push, sync, secrets).
- inaccurate Decided: `--parallel` was logged as moved to `help fast`; it lives in `help work`. The Decided line is corrected; the rule was reachable all along.

**Breaker**: 57 cases tried · 2 fixed · 0 filed · $1.22

**Proof**: 2026-11-10 · bash docs/tests/test-manual-lean.sh docs/tests/test-python3-needs.sh docs/tests/test-finish-rule.sh docs/tests/test-crew.sh docs/tests/test-human-test.sh docs/tests/test-fast.sh docs/tests/test-help-resolve.sh docs/tests/test-person-only.sh docs/tests/test-proof-loop.sh docs/tests/test-setup-detection.sh docs/tests/test-no-stale-refs.sh; ./sprint.sh validate --commands --docs; bash docs/tests/run-all.sh (56/56) · pass

## References

<!-- sb:hint  Direct paths to docs or files known to be related. One path per
     line. Leave empty if none. -->

DOCUMENTATION.md
docs/sprintbias/help/_registry
docs/sprintbias/help/plan.md
docs/guides/command-matrix.md
docs/sprintbias/guides/doc-style.md

## Grounding

**Sources:** `DOCUMENTATION.md` (the product manual and its "Words used here" glossary), `docs/sprintbias/help/_registry` (command catalog, source of truth for commands and flags), `docs/sprintbias/help/<cmd>.md` (per-command detail a moved rule can land in), `docs/guides/command-matrix.md` (maintainer command matrix), `CLAUDE.md` (the four lenses and the tie-breaker that judge the audit)
**Standards:** `docs/sprintbias/guides/doc-style.md` → Voice (Common, Positive, Flat, Short) and For Agents; `CLAUDE.md` → Guiding principles 2 and 4 (context cost; instruct positively, a plain "never" only for costly invariants); `CONTRIBUTING.md` → Making a change, step 3 (a retired command or flag leaves every surface in the same change)
**Terms:**
- **sprint** — the tasks in `next/`, ready to build now.
- **plan states** — the manual's current entry is one of the ideas under audit (DRAFT → READY → STARTED; not started → STARTED → LANDED → SIGNED OFF); its replacement is the folder-word plan state #510 lands.
**Conflicts:**
- The manual still says `plan check --why` (line 303) and the old plan-state words (line 43), and `help/_registry` and `help/plan.md` still carry `--why` → #505-#510 change that code first; 517 trims the manual to match whatever they land, and retires a leftover surface only when the code no longer has it.
- The project has no separate glossary or lexicon file; the manual's "Words used here" is the glossary → use it; #486 makes LEXICON.md later.
- Task baseline says 5,233 words; the file now has 5,251 → keep the 3,900 target (Decided above).
- The Tests list greps the manual for exact phrases (`### Fast mode`, `Decided: X, because Y`, `**person-only task**`, `**human test**`, the test-loop line) → keep those anchors or update the test to the new wording in the same change.

**Touching:** DOCUMENTATION.md, docs/sprintbias/help/_registry, docs/sprintbias/help/plan.md, docs/guides/command-matrix.md, docs/tests/test-fast.sh, docs/tests/test-finish-rule.sh, docs/tests/test-proof-loop.sh, docs/tests/test-human-test.sh, docs/tests/test-person-only.sh, docs/tests/test-crew.sh

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked on 2026-11-10:
- `wc -w DOCUMENTATION.md` is 5,251 (target 3,900 or below).
- The never/do-not/don't grep counts 9 lines (lines 43, 126, 178, 183, 206, 227, 284, 296, 489); none are listed under `### Decided` yet.
- `--why` is still in the manual (line 303), `help/_registry` (plan row) and `help/plan.md`; the old plan-state words are still in the manual (line 43). Both wait on #505-#510.
- tmux already reads as optional (lines 374-376: without tmux it warns and goes on).
- No `ship.sh`, `CONTRIBUTING` or "this repo" text is in the manual.

### Remaining work
- Rewrite prohibitions as the path to take; keep a "never" only for costly invariants and list each under `### Decided`.
- Cut the manual to 3,900 words or fewer: merge repeated rules, move detail to the help page or guide that owns it, and record where each moved rule went.
- Retire unused or broken commands, flags, keys and steps from every surface (or file a newtask when code is touched), with evidence.
- Mark only bash, git, python3 and an AI CLI as required; every other tool reads as a suggestion.
- Remove `--why`, the old plan-state words and any superseded flow once #505-#510 have landed.
- Keep or update the manual-grep tests; run `./sprint.sh validate --commands`, `./sprint.sh validate --docs` and `bash docs/tests/run-all.sh`.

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

       **Proof**: 2026-11-10 · <targeted test commands> · pass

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
