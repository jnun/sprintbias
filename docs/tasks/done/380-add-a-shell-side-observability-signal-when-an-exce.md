# Task 380: Add a shell-side observability signal when an excellence audit exceeds the warm-route cap

**Feature**: none
**Created**: 2026-08-27
**Docs**: none
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-audit-excellence.sh, docs/tests/test-plan-polish.sh (new)
**Refined**: 2
**Reworked**: 0

## Problem

An excellence audit may file at most 1 to 2 of its findings straight into
`next/`; the rest go to `backlog/`. That cap keeps `next/` trustworthy, but
only the prompt states it. When a run files 5 tasks into `next/`, the shell
prints a normal `FILED — 5 (5 → next/, ...)` line, and `plan polish` rolls it
into its summary the same way. Nobody sees that the cap was broken.

## Done when (automated)

- [x] When one excellence run files more than the cap into `next/`,
      `polish-judge.sh` prints a warning to stderr naming the count and the
      cap. The tasks still land and the exit code is unchanged. `bash
      docs/tests/test-audit-excellence.sh` asserts the warning for a stub run
      that files 3 into `next/`, and no warning for a run that files 2.
- [x] `plan polish` adds one line under its final `▸ Done:` summary when any
      member warm-routed over the cap, naming the count of such members, the
      cap, and their task ids (e.g. `Warning: 2 member(s) warm-routed over
      the cap of 2: 380, 412`). With no member over the cap the line is absent. `bash
      docs/tests/test-plan-polish.sh` (new) asserts both cases.
- [x] The cap is one named value in `lib.sh` that both scripts read. `bash
      docs/tests/test-audit-excellence.sh` asserts every prose site that
      states the cap (`ai/audit-excellence.md`, the prompt in
      `polish-judge.sh`, `help/polish.md`, `sprintbias_excellence_rules` in
      `lib.sh`, and both prompts in `plan-polish.sh`) states the same number
      as that value.
- [x] `bash docs/tests/run-all.sh` passes.

## Signoff (human)

None: the automated checks cover it.

## Notes

- Decided: warn only. Over-cap tasks still land where the judge filed them;
  the run does not fail. Warm-routing stays the judge's call.
- Reuse the counts already computed: `NEXT_FILED` in `polish-judge.sh` (a
  before/after count of `next/`) and the per-member `**Routing**:` lines
  `plan-polish.sh` sums into `NEXT_TASKS`.
- `test-audit-excellence.sh` already drives `polish.sh` with a stub CLI. A stub
  that writes 3 task files into `docs/tasks/next/` during the run makes
  `NEXT_FILED` read 3.
- Prose today says "1–2" with an en dash; keep the cap at 2.
- Decided: `plan polish` gets one summary line, not a per-member warning,
  because each member's `polish-judge.sh` run already prints its own stderr
  warning inside that member's section; a second per-member warning would
  duplicate it. Decide which members are over the cap from the per-member `rn`
  that `plan-polish.sh` already parses out of each `**Routing**:` line.
- Decided: the signals cover the exec (shell-run) paths only, because emit
  mode (`polish-judge.sh` line ~247, the `sprintbias_orchestration_capable`
  branch of `plan-polish.sh`) hands filing to the host agent and the shell
  never counts `next/` there; the shared cap value still reaches those
  prompts, so they state the same number.
- Decided: the warning follows the scripts' existing stderr shape (`echo "⚠ …"
  >&2`, like the `✗ …` errors at `polish-judge.sh:31-45`), because that is
  the closest local example.

## References

docs/sprintbias/scripts/polish-judge.sh
docs/sprintbias/scripts/plan-polish.sh
docs/sprintbias/lib.sh
docs/sprintbias/ai/audit-excellence.md
docs/sprintbias/help/polish.md
docs/tests/test-audit-excellence.sh

## Grounding

**Sources:** `CLAUDE.md` (guiding principles, shipped-vs-dev rules), `CONTRIBUTING.md` (change steps, surfaces to keep in step), `docs/sprintbias/lib.sh` (shared helpers; `sprintbias_excellence_rules` at ~4420 is the shared excellence prompt), `docs/sprintbias/ai/audit-excellence.md` (excellence protocol, warm-route rule at ~108-115), `docs/sprintbias/help/polish.md` (user-facing polish help, cap at ~69), `docs/guides/running-tests.md` (test ladder).
**Standards:** `docs/sprintbias/guides/doc-style.md` → plain wording for the warning line; `CONTRIBUTING.md` → Making a change (step 3 surfaces, step 4 CHANGELOG bullet under `### Changed`). Stderr warning shape: no written rule; follow the nearest example (`polish-judge.sh` prints `✗ …` errors to stderr) with a `⚠` prefix for a non-fatal warning.
**Terms:**
- **warm-route** — no glossary yet (LEXICON.md is task 486); read as "file a finding straight into `next/` instead of `backlog/`", per `ai/audit-excellence.md` ~108.
- **cap** — no glossary; read as "the most findings one excellence run may warm-route" (today 2).
**Conflicts:**
- No project glossary exists (`docs/sprintbias/LEXICON.md` absent) → use the readings above; suggest adding "warm-route" when task 486 writes LEXICON.md.
- `test-audit-excellence.sh` drives `polish.sh`, while the warning lives in `polish-judge.sh` → drive the deep-judge path (`polish --task`/`polish-judge.sh`) with a stub that writes files into the temp `docs/tasks/next/`; either entry point satisfies the criterion as long as `polish-judge.sh` emits the warning.
- `docs/tests/test-plan-polish.sh` does not exist → the work creates it (marked "(new)" in Tests).
**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/polish-judge.sh, docs/sprintbias/scripts/plan-polish.sh, docs/sprintbias/ai/audit-excellence.md, docs/sprintbias/help/polish.md, docs/tests/test-audit-excellence.sh, docs/tests/test-plan-polish.sh, CHANGELOG.md

## Refine (round 2)

**Sharpened:** The cap-consistency check now covers all six prose sites
(adding `lib.sh` and the two `plan-polish.sh` prompts). The `plan polish`
criterion is now one over-cap line under the final summary, since each judge
run already warns per member.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `polish-judge.sh:275-283` computes `NEXT_FILED` and `ROUTING` but prints no over-cap warning.
- `plan-polish.sh:326-355` sums per-member `rn` into `NEXT_TASKS` and prints `▸ Done:` with no over-cap line.
- No named cap value in `lib.sh`; the "1–2" is hard-coded prose in `lib.sh:4430`, `polish-judge.sh:230`, `plan-polish.sh:246,271`, `ai/audit-excellence.md:115`, `help/polish.md:69`.
- `docs/tests/test-plan-polish.sh` does not exist; `test-audit-excellence.sh` has no cap assertions.

### Remaining work
- Add one named cap value (2) in `lib.sh`; have both scripts (and their prompts / `sprintbias_excellence_rules`) read it.
- `polish-judge.sh`: stderr warning naming count and cap when `NEXT_FILED` > cap; land tasks and keep exit code.
- `plan-polish.sh`: one `Warning: N member(s) warm-routed over the cap of 2: <ids>` line under `▸ Done:` when any member's `rn` > cap.
- Tests: extend `test-audit-excellence.sh` (3 → warns, 2 → silent, prose sites match the value); add `test-plan-polish.sh` (over-cap line present / absent); `bash docs/tests/run-all.sh` passes.
- CHANGELOG bullet under `## Unreleased`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Excellence audits now warn when one run files more than the warm-route cap (2, named once as `SPRINTBIAS_WARM_ROUTE_CAP` in `lib.sh`) into `next/`: `polish-judge.sh` prints a stderr warning and `plan polish` adds one roll-up line under `▸ Done:`; every prompt reads the shared value and the static docs state the same number.

Tests run: `bash docs/tests/test-audit-excellence.sh` (36 pass), `bash docs/tests/test-plan-polish.sh` (8 pass), `bash docs/tests/run-all.sh` (51/51 scripts green), `./sprint.sh validate --commands` (clean).

### Decided
- Decided: the cap is a plain constant (`SPRINTBIAS_WARM_ROUTE_CAP=2`), not a config key, because the task asks for one named value and nobody has asked to tune it.
- Decided: prose now says "at most 2" instead of "1–2", because "1–N" reads oddly if the cap ever drops to 1, and "at most" is the rule the warning enforces.
- Decided: `sprintbias_excellence_rules` uses an unquoted heredoc so it can expand the cap; its body has no other `$` or backticks, so nothing else changes.
- Decided: the static docs (`ai/audit-excellence.md`, `help/polish.md`) state the literal number, and the test reads the value from `lib.sh` and checks they agree, since markdown can't read a shell variable.
- Decided: the `polish-judge.sh` warning ends with `./sprint.sh chat next` so the reader has a next step; the `plan polish` line is indented two spaces like the other `→` lines under `▸ Done:`.

### Edges found
- Boundary: exactly at the cap (2) is silent; over it (3) warns. Both are tested.
- Mixed plan: a plan where some members are over the cap and some aren't (3, 1, 4) names only the over-cap ids (900, 902). A plan with members at 2 and 0 prints no line.
- Crash (fixed): a `plan polish` member whose verdict is FILED but filed nothing renders `Routing: —`; the `rn` grep found no match, tripped `set -euo pipefail`, and aborted the plan before the other members and the `▸ Done:` summary. `plan-polish.sh` now tolerates the no-match (`|| true` on the Tasks filed / Routing parses). `test-plan-polish.sh` Tests 2–3.
- Test blind spot (fixed): both stubs filed with `seq 1 "$n"`, and BSD `seq 1 0` counts down, so the "0 filed" member actually filed 2, hiding the crash above. Both stubs now use a while loop.
- Parse: next/ and backlog/ counts that differ, and two-digit counts (`12 → next/, 3 → backlog/`), name only the member over the cap on next/; backlog/ volume never warns. `test-plan-polish.sh` Test 4.
- Again: a second `plan polish` over already-judged members prints no stale over-cap line. Test 5.
- Count scope: five tasks already in next/ plus one filed is silent; zero filed is silent; a run that files 3 then errors still warns and keeps the same exit code as a non-warning run. `test-audit-excellence.sh` Test 7b.
- Rendered prompts: the `plan polish` emit prompt states "up to 2 per member" with no unexpanded variable. Test 6.

### Files changed
docs/sprintbias/lib.sh
docs/sprintbias/scripts/polish-judge.sh
docs/sprintbias/scripts/plan-polish.sh
docs/sprintbias/ai/audit-excellence.md
docs/sprintbias/help/polish.md
docs/tests/test-audit-excellence.sh
docs/tests/test-plan-polish.sh
CHANGELOG.md

**Breaker**: 12 cases tried · 2 fixed · 0 filed · $1.02

### Doc follow-ups
- `docs/sprintbias/LEXICON.md` — add "warm-route" (file a finding straight into `next/` instead of `backlog/`) when task 486 writes the glossary.

**Proof**: 2026-10-27 · bash docs/tests/test-audit-excellence.sh; bash docs/tests/test-plan-polish.sh; bash docs/tests/run-all.sh · pass
