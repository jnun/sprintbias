# Task 462: No budget cap by default; a project sets one when it wants a ceiling

**Feature**: none
**Created**: 2026-10-12
**Docs**: none
**Plan**: 35
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-edge-cases.sh
**Refined**: 0
**Reworked**: 1

## Problem

The shipped config capped work at $10, audits at $5 and the breaker at $2, and lib.sh filled an empty value with $5, $3 and $2, so "Empty = no cap" was not true. The goal is finished work; a cap stops agents mid-task and costs the person time.

## Done when (automated)

- [x] The shipped config leaves BUDGET_WORK, BUDGET_AUDIT and BUDGET_BREAK empty, and sourcing lib.sh with the shipped config and the env unset gives all three empty. Proven by a Test 9 case in `bash docs/tests/test-edge-cases.sh`
- [x] A value set in config.local still caps: BUDGET_BREAK=5.00 reads back as 5.00 (existing Test 9 case), and a work run on the claude-code tier with BUDGET_WORK set passes `--budget` to the CLI. Proven by `bash docs/tests/test-edge-cases.sh`
- [x] `work --max` with BUDGET_WORK and BUDGET_BREAK set in config.local sends no `--budget` to the CLI for that run. Proven by `bash docs/tests/test-edge-cases.sh`
- [x] DOCUMENTATION.md says agents run with no spending cap by default, that a project sets one with BUDGET_WORK=5.00 (and BUDGET_AUDIT, BUDGET_BREAK) in config or config.local, Claude Code only, and that `work --max` clears it for one run. Proven by `grep -n "BUDGET_WORK=5.00" DOCUMENTATION.md`
- [x] The suite stays green: `bash docs/tests/run-all.sh` and `./sprint.sh validate --commands`

## Signoff (human)

- Read the new budget sentence in DOCUMENTATION.md: a newcomer understands there is no cap and how to set one.

## Notes

- Decided: the breaker's cap no longer depends on BUDGET_WORK being set, because with no default those two are independent; `--max` now clears both.
- Decided: the boxes from the first pass are unchecked, because rework round 1 found the manual sentence and the default/`--max` tests missing; the code itself (config, lib.sh, work.sh, help/work.md) is already right.
- Decided: the manual sentence goes in the config section of DOCUMENTATION.md, right after the config.local precedence paragraph (~line 433), because that is where KEY=VALUE overrides are taught; keep it to one or two sentences matching help/work.md:155-156.
- Decided: capture CLI args with the stub pattern from docs/tests/test-proof-loop.sh (PATH-shimmed `claude` stub, SPRINTBIAS_PROVIDER=claude-code, SPRINTBIAS_CLI=claude) so `sprintbias_budget_capable` is true and `--budget` would be sent if armed; on any other tier no `--budget` is sent regardless, so a non-claude stub would prove nothing.

## References

docs/sprintbias/config
docs/sprintbias/lib.sh
docs/sprintbias/scripts/work.sh
docs/sprintbias/help/work.md
DOCUMENTATION.md
docs/tests/test-edge-cases.sh
docs/tests/test-proof-loop.sh

## Grounding

**Sources:** `docs/sprintbias/config` (shipped defaults and their comments), `docs/sprintbias/lib.sh` (config precedence via sprintbias_cfg, budget resolution ~4676-4683, sprintbias_budget_capable ~3721), `docs/sprintbias/scripts/work.sh` (`--max` ~218-224, `--budget` args ~1345), `DOCUMENTATION.md` (user manual, config section ~420-436), `docs/sprintbias/help/work.md` (work help), `docs/tests/test-edge-cases.sh` (Test 9, breaker caps), `CLAUDE.md` (dev rules stay out of shipped files)
**Standards:** `docs/sprintbias/guides/doc-style.md` → plain-language manual prose; `CONTRIBUTING.md` → Making a change (keep surfaces in step, CHANGELOG bullet for a user-facing change). No new design calls.
**Terms:** None — the project has no glossary or lexicon yet (task 486 will add LEXICON.md).
**Conflicts:**
- Done when boxes checked vs the code and manual (DOCUMENTATION.md has no budget sentence; Test 9 never checks the empty default or `--max`) → boxes unchecked; the remaining work is the manual sentence and the tests.
- DOCUMENTATION.md folder table (line ~152) says a blocked task "spent its budget cap", which reads as if a cap always exists → keep it (true when a project sets one); the new sentence states the default, so the two read together.
- Task 383 (backlog) would redefine `work --max` as a bounded high ceiling, against this task's "`--max` clears the caps" → this task proves today's behavior; 383 owns any change and updates this test when it lands.
- The repo's own `docs/sprintbias/config.local` exists → tests run in a sandbox copy, so the dev config.local does not leak into the assertions.
- CHANGELOG 0.0.141 already logged the no-cap code change → the new `### Fixed` bullet covers only the manual sentence.
**Touching:** `DOCUMENTATION.md`, `docs/tests/test-edge-cases.sh`, `CHANGELOG.md`, this task file

## Completed

**Summary**: Agents run with no spending cap unless the project sets one (such as BUDGET_WORK=5.00); the manual now says so, and a test proves the empty default and that `work --max` sends no cap.

Fixed in place during the heavymetal plan 69 crew run (2026-10-12), then filed so the record matches the code. Rework round 1 (2026-10-28) added the manual sentence and the tests.

Tests run: `bash docs/tests/test-edge-cases.sh` (Test 9: all 8 budget cases pass), `./sprint.sh validate --commands` (green), `grep -n "BUDGET_WORK=5.00" DOCUMENTATION.md` (line 438). `bash docs/tests/run-all.sh` (53 of 53 scripts green on the rerun; see ## Test log).

**Proof**: 2026-10-28 · bash docs/tests/test-edge-cases.sh (Test 9, 205 pass) · bash docs/tests/test-proof-loop.sh · grep -n "BUDGET_WORK=5.00" DOCUMENTATION.md · ./sprint.sh validate --commands · pass

### Decided
- Decided: the test checks `--max-budget-usd` (what claude.sh turns `--budget` into) in the args a PATH-shimmed `claude` receives, because that is what reaches the real CLI; the shim hands off to the existing edge-cases stub so the task lands and the breaker runs too, which proves BUDGET_BREAK is sent and is then cleared by `--max`.
- Decided: a third case (no config.local) asserts no budget is sent at all, because that is the default a person actually gets.

### Edges found
- Neighbors: the breaker run after a landed task receives BUDGET_BREAK from config.local (`--max-budget-usd 2.50`) and none under `--max`; both now asserted.
- Malformed: `BUDGET_WORK=$ 5` (a space after the dollar sign) warned and ran uncapped; `_sprintbias_budget` now trims after stripping `$`, so it reads as 5. Tested with `'5.00'` and `-5` (warns).
- Again and after: a budget typo warned three times on one `./sprint.sh status`, because status sources lib.sh in three sibling subshells. The warning now shows once per run: `_sprintbias_budget` sets the variable in-process (`printf -v`) and exports a warned-once marker, and `cmd_status` marks the budgets warned after its first source.
- Neighbors (not filed): `deps.sh` reads `SPRINTBIAS_BUDGET_DEPS`, which lib.sh never resolves from config, so it is env-only and unnormalized; it is undocumented and empty by default, which fits no cap by default.
- Neighbors (not this task): mid-run, `test-edge-cases.sh` "lost proof: next command" / "stays in review/" failed with or without this task's lines (another agent's in-progress `promote.sh` change); on the rerun both pass.

### Files changed
docs/sprintbias/config
docs/sprintbias/lib.sh
docs/sprintbias/scripts/work.sh
docs/sprintbias/help/work.md
DOCUMENTATION.md
docs/tests/test-edge-cases.sh
sprint.sh
CHANGELOG.md

**Breaker**: 22 cases tried · 2 fixed · 0 filed · $0.82

## Test log

- `bash docs/tests/run-all.sh` (first run) — 52 of 53 scripts passed; `test-edge-cases.sh` failed "lost proof: next command" / "lost proof: stays in review/" because of another agent's `promote.sh` change in progress (the same failures with this task's lines removed). Rerun: 53 of 53 green.

## Rework (round 1)

**Why:** The code does what the task asks: the shipped config leaves all three budgets empty, `lib.sh` sources to empty values, and `work --max` clears the work and breaker caps. But two of the three Done when (automated) items are checked without being true. DOCUMENTATION.md no longer says anything about budgets except "spent its budget cap" in the folder table; the `BUDGET_BREAK` (no cap by default) sentence was dropped in the manual rewrite, and `BUDGET_WORK=5.00` never appears. `test-edge-cases.sh` only proves that a `BUDGET_BREAK` set in config.local is read. It never checks the empty default or `--max`, so a stray default could come back unnoticed. Both fixes are small and bounded and need no design call.

**Improve:**
- [x] **Manual states the budget default** — DOCUMENTATION.md says agents run with no spending cap by default, that a project sets one with `BUDGET_WORK=5.00` (and `BUDGET_AUDIT`, `BUDGET_BREAK`) in config or config.local, Claude Code only, and that `work --max` clears it for one run; `grep -n "BUDGET_WORK=5.00" DOCUMENTATION.md` finds it.
      Hint: the config/tuning section, or next to the Breaker limits (`BREAK_MAX_TURNS`, `BREAK_TIMEOUT`); one or two sentences, matching docs/sprintbias/help/work.md:155-156.
- [x] **Test proves no cap by default and `--max` clears it** — `bash docs/tests/test-edge-cases.sh` asserts that sourcing lib.sh with the shipped config and the env unset gives empty BUDGET_WORK, BUDGET_AUDIT and BUDGET_BREAK, and that a `work --max` run with BUDGET_WORK and BUDGET_BREAK set in config.local sends no `--budget` to the CLI.
      Hint: Test 9 in docs/tests/test-edge-cases.sh; docs/tests/test-proof-loop.sh:251 already drives work.sh with a stub CLI and SPRINTBIAS_BUDGET_WORK=5, which you can reuse to capture the CLI args.

## Questions

**Status: READY**

### Already complete
- `docs/sprintbias/config:86-95` ships BUDGET_WORK, BUDGET_AUDIT and BUDGET_BREAK empty, with a comment naming BUDGET_WORK=5.00 and Claude Code only.
- `docs/sprintbias/lib.sh:4679-4683` reads the three budgets from env → config.local → config with no fallback default; sourcing it here prints all three empty.
- `docs/sprintbias/scripts/work.sh:221-224` clears SPRINTBIAS_BUDGET_WORK and SPRINTBIAS_BUDGET_BREAK under `--max`; `work.sh:1345` and `lib.sh:892` only send `--budget` when a value is set and the tier is budget-capable.
- `docs/sprintbias/help/work.md:155-156` says no cap by default and how to set BUDGET_WORK=5.00.
- `docs/tests/test-edge-cases.sh` Test 9 proves a config.local BUDGET_BREAK=5.00 is read.

### Remaining work
- DOCUMENTATION.md: one or two sentences in the config section stating no cap by default, BUDGET_WORK=5.00 (and BUDGET_AUDIT, BUDGET_BREAK) in config or config.local, Claude Code only, and `work --max` clearing it for one run.
- test-edge-cases.sh Test 9: assert empty budgets from the shipped config with the env unset; assert a claude-code-tier work run with BUDGET_WORK set sends `--budget`, and the same run with `--max` sends none.
- Run `bash docs/tests/run-all.sh` and `./sprint.sh validate --commands`; add a CHANGELOG `### Fixed` bullet if the manual change is user-facing.

### Questions for the developer
None — task is fully defined.
