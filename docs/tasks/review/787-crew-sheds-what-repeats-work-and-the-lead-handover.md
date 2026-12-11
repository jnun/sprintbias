# Task 787: Crew sheds what repeats work and the lead handover

**Feature**: none
**Created**: 2026-12-03
**Plan**: 52
**From plan**: none
**Depends on**: 786
**Dependents**: none
**Parent**: 759
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-crew.sh, docs/tests/test-agents.sh, docs/tests/test-commands.sh, docs/tests/test-docs.sh
**Refined**: 0
**Reworked**: 0

## Problem

`work` now runs a plan's tasks in parallel with no setup, and crew still carries its own copy of that job. Every agent that loads crew pays for about 1,000 lines of `crew.sh`, a long help page and a guide. Two ways to run a plan confuse people and agents. Crew should cover only what `work` cannot: members with different powers (production access, a provider CLI, credentials) and sessions a person steers.

## Done when (automated)

- [x] `help/crew.md`, `guides/crew.md` and `DOCUMENTATION.md` say crew is for members with different powers or sessions a person steers. They send a plan of clear tasks to `work`. `bash docs/tests/test-docs.sh`
- [x] Crew code, help and guide text that repeat `work`'s parallel run are gone. Notes list what repeats it today. `bash docs/tests/test-crew.sh`
- [x] A lead past its handoff mark hands off in a plain terminal and in tmux. The new lead resumes the plan from `## Crew`. `bash docs/tests/test-crew.sh`
- [x] Test cases that guard only the deleted paths are deleted too. `bash docs/tests/test-crew.sh`
- [x] A test case keeps `crew.sh` under 750 lines and `help/crew.md` under 90. It names the failure it guards: crew regrew to 1,008 lines that repeated `work`. `## Completed` records the counts before and after. `bash docs/tests/test-crew.sh`
- [x] The commands that stay keep working: `crew`, `crew setup`, `crew add`, `crew <name> [id|plan:N]`, `crew up`. `bash docs/tests/test-commands.sh`
- [x] `CHANGELOG.md` has a Changed bullet. `bash docs/tests/test-docs.sh`

## Signoff (human)

## Notes

- Consequence: crew is for members with different powers or sessions a person steers, was "several kinds of work at once" and "a big problem held in one plan", because `work` now runs a plan's tasks in parallel safely with no setup.
- Decided: narrow crew, not retire it, because `work` cannot split work by powers, such as one member holding production access.
- Decided: each cut removes a path that never runs or a second way to do what a remaining path does, and keeps every capability, because the size cut is for clarity.
- Decided: the context count for each subagent goes, because the lead runs no subagents, so it never runs.
- Consequence: a lead hands off in place in every terminal (it writes ### Lead notes, and the new lead resumes from `## Crew`), and the **Handoff:** ready/online/done line leaves plan boards, was a second lead opened beside the first in tmux with a read-back, because `work plan:N` now holds the in-flight work and survives a lead change. An old board's **Handoff:** line reads as plain text.
- Decided: the half-window warning for each crew session and `crew up` stay, because they prevent sessions from drifting past their context and serve sessions a person steers.
- Decided: caps of 750 lines for `crew.sh` and 90 for `help/crew.md`, checked by a test, because a check the shell runs keeps the file from creeping back.
- Decided: this repo's own `docs/crew/` member files stay as they are, because they are our work, not the product.
- What repeats `work` today: `sprintbias_plan_waves` and the lead's "Parallel build" block in `crew.sh`; the lead's subagent runs of plan tasks and its "drain a free wave" path; the takeover step that starts background `work <id>` runs; in the guide and help, the "When to use" rows for several kinds of work and a big problem, the "Split for parallel work" row, and crew shapes that exist only for parallel work (fixer-a, fixer-b). In handoff: the context count for each subagent (`crew.sh` and `handoff.py`), the tmux lead handover (`open_successor`, `close_successor`, `watch_handoff`, the read-back) and the **Handoff:** line.
- Decided: `handoff.py` keeps `--hook-note` and `--hook-handoff` and loses only the subagent side of `--contexts` (`--parent`, the `.sub/` notes), with `test-agents.sh` trimmed to match, because every session SprintBias starts still counts its context through that hook.
- Decided: `command-matrix.md` and `provider-reality.md` KK-46 change in the same work, because each still names the subagent lead and the tmux handover as live behavior.
- Guides: `docs/sprintbias/guides/doc-style.md` for the help and guide text; `docs/sprintbias/guides/test.md` ## Proving work for the test cases.

## References

docs/sprintbias/scripts/crew.sh
docs/sprintbias/scripts/handoff.py
docs/sprintbias/help/crew.md
docs/sprintbias/guides/crew.md
DOCUMENTATION.md

## Grounding

**Touching:** docs/sprintbias/scripts/crew.sh, docs/sprintbias/scripts/handoff.py, docs/sprintbias/help/crew.md, docs/sprintbias/guides/crew.md, DOCUMENTATION.md, docs/guides/command-matrix.md, docs/guides/provider-reality.md, docs/tests/test-crew.sh, docs/tests/test-agents.sh, docs/sprintbias/ai/crew-setup.md, docs/crew/.TEMPLATE-crew.md, docs/sprintbias/default.conf, docs/tests/test-cli-hooks.sh, docs/tests/test-fast.sh, docs/tests/test-manual-lean.sh, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, docs/sprintbias/help/_registry, docs/tests/lib-pty.sh, docs/tests/lib-work-stub.sh

**Sources:** `DOCUMENTATION.md` (product manual; the crew, lead and emit words), `docs/sprintbias/help/_registry` (command catalog; crew's subcommands stay), `docs/guides/command-matrix.md` (crew row says the lead "runs the members as subagents"), `docs/guides/provider-reality.md` (KK-46 describes the subagent count and the tmux lead handover), `docs/guides/running-tests.md` (how we prove work), `CLAUDE.md` (## Human-owned actions)
**Standards:** `docs/sprintbias/guides/doc-style.md` → help and guide text; `docs/sprintbias/guides/test.md` → ## Proving work (the cap test names its failure); `CONTRIBUTING.md` → ## Making a change step 3 (keep the surfaces in step)
**Terms:**
- **crew** — named AI sessions, one file each in `docs/crew/`; a member's *May touch* is its **lane**, the **lead** (`**Lead**: yes`) holds a plan and routes its tasks, and **emit** is sprint.sh handing its prompt to the agent already running it.
**Conflicts:**
- `docs/guides/command-matrix.md` crew row and `crew.sh` `crew up` fallback text say the lead "runs the members as subagents" → reword both to the #786 model (members in their own sessions, the rest to `work plan:N`).
- `docs/guides/provider-reality.md` KK-46 names the subagent count (`handoff.py --contexts --parent`, `<flag>.sub/<agent id>`) and the Claude-only overlap handoff as live behavior → keep the proven facts about Claude transcripts, rewrite the "used by" side to the in-place handoff only.
- `docs/tests/test-agents.sh` checks `handoff.py --contexts --parent` → delete those cases with the code they guard; keep `--hook-note` / `--hook-handoff` cases, which every counted session uses.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `crew.sh` is 1,008 lines; `help/crew.md` 123; `guides/crew.md` 275; no cap test in `test-crew.sh`.
- Still present: `sprintbias_plan_waves` and the "Parallel build" block, the lead's subagent and "drain with the shell pool" rules, the takeover `work <id>` step, `watch_handoff` / `open_successor` / `close_successor`, the **Handoff:** ready/online/done helpers, the per-subagent count in `crew.sh` and `handoff.py --contexts --parent`.
- `help/crew.md` still tells a subagent to return Handoff: #id and describes the tmux lead handover.

### Remaining work
- After #786 lands: delete the paths the Notes list from `crew.sh`, `handoff.py`, help, guide and `DOCUMENTATION.md`; keep `crew`, `crew setup`, `crew add`, `crew <name> [id|plan:N]`, `crew up`.
- Make the lead hand off in place in a plain terminal and in tmux (### Lead notes, resume from `## Crew`), with a `test-crew.sh` case for each.
- Delete the test cases that guard only the removed paths (`test-crew.sh`; the `--parent` cases in `test-agents.sh`).
- Add the cap case (`crew.sh` under 750, `help/crew.md` under 90) naming the 1,008-line regrowth; record the counts before and after.
- Reword the crew row in `command-matrix.md` and KK-46 in `provider-reality.md`; add a Changed bullet to `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.


## Completed

**Summary**: Crew now covers only members with different powers and sessions a person steers; the lead hands off in place through the shared context hook, and the tmux lead handover, the **Handoff:** line, the per-subagent count and the parallel-run text are gone.

Tests run: `bash docs/tests/test-crew.sh`, `bash docs/tests/test-agents.sh`, `bash docs/tests/test-commands.sh`, `bash docs/tests/test-docs.sh` (all pass), and neighbors `test-cli-hooks.sh`, `test-fast.sh`, `test-manual-lean.sh`, `test-no-stale-refs.sh`, `test-session-handoff.sh`, `test-person-only.sh`, `test-sprint.sh` (all pass).

Counts: `crew.sh` 1,008 lines when this task was written, 945 after #786, 691 now; `help/crew.md` 123 → 80; `guides/crew.md` 275 → 267; `handoff.py` 304 → 103; `test-crew.sh` 1,302 → 1,033; `test-agents.sh` 191 → 84.

### Decided
- Consequence: crew is for members with different powers or sessions a person steers, was "several kinds of work at once" and "a big problem held in one plan", because `work` now runs a plan's tasks in parallel safely with no setup.
- Consequence: a lead hands off in place in every terminal: it rewrites ### Lead notes, tells the members, and names `./sprint.sh crew <lead> plan:N`, which the person runs to start the fresh lead in the same terminal or tmux window; the fresh lead resumes from `## Crew`. Was a second lead opened beside the first in tmux with a read-back, or an automatic restart keyed on the board's **Handoff:** ready/online/done line, because `work plan:N` holds the in-flight work and survives a lead change. An old board's **Handoff:** line reads as plain text.
- Consequence: the `CREW_HANDOFF_OVERLAP` config key leaves `default.conf`, was the tmux handover's wait cap, because the handover it capped is gone; a project file that still sets it changes nothing.
- Decided: crew sessions count their context through the shared `--handoff` path in `sprintbias_run_interactive` (`handoff.py --hook-handoff`), and `handoff.py` drops `--contexts` and `--hook-note` with their watcher, because once the subagent count went they were a second way to do what `--hook-handoff` does for every other session; this replaces the Notes line that kept `--hook-note`. Each session reads its own transcript from the hook event, so two terminals running one member need no pid keying.
- Decided: the lead restart is the person's one command, not an automatic loop, because ending a live Claude Code session needs a watcher that kills it, and a crew session is one a person steers; it matches rule 9 for every other session.
- Decided: the lead prompt's "Split for parallel work" row and the crew-setup "disjoint Touching" lane rule go, because `work` keeps parallel tasks apart by Touching.
- Decided: the half-window note for each crew session and `crew up` stay, because they keep sessions fresh and serve sessions a person steers.
- Decided: caps of 750 lines for `crew.sh` and 90 for `help/crew.md`, checked by test-crew.sh Test 6k, because a check the shell runs keeps the file from creeping back.
- Decided: this repo's own `docs/crew/` member files stay as they are, because they are our work, not the product.

### Edges found
- docs drift: `ai/crew-setup.md`, the crew template and `test-fast.sh`/`test-manual-lean.sh` still named the subagent lead, the **Handoff:** line and the read-back; reworded with the rest.
- manual cap: the DOCUMENTATION.md crew rewrite pushed the manual to 2,501 words; trimmed under the 2,500 cap (`test-manual-lean.sh`).

### Files changed
- docs/sprintbias/scripts/crew.sh
- docs/sprintbias/scripts/handoff.py
- docs/sprintbias/help/crew.md
- docs/sprintbias/guides/crew.md
- docs/sprintbias/ai/crew-setup.md
- docs/sprintbias/default.conf
- docs/crew/.TEMPLATE-crew.md
- DOCUMENTATION.md
- docs/guides/command-matrix.md
- docs/guides/provider-reality.md
- docs/tests/test-crew.sh
- docs/tests/test-agents.sh
- docs/tests/test-cli-hooks.sh
- docs/tests/test-fast.sh
- docs/tests/test-manual-lean.sh
- CHANGELOG.md

New tests guard: test-crew.sh Test 6f — a lead past its mark, in a plain terminal and in tmux, gets one note naming ### Lead notes and its restart, opens no second tmux window, writes no **Handoff:** line, and the next start resumes from ## Crew; Test 6g — a member's note names its own restart and the mark source; Test 6k — crew regrowing past 750 lines (help past 90) or bringing back the wave, subagent, tmux-successor or per-subagent count code (it regrew to 1,008 lines that repeated `work`); test-agents.sh — the retired `--contexts` and `--hook-note` modes stay gone.

**Proof**: 2026-12-04 · bash docs/tests/test-crew.sh && bash docs/tests/test-agents.sh && bash docs/tests/test-commands.sh && bash docs/tests/test-docs.sh · pass

## Test log
- `bash docs/tests/test-crew.sh` — "Setup draws lanes for disjoint Touching" and "Setup hands off one start command" failed after the `ai/crew-setup.md` rewrite; the checks now read the new text (a plan of clear tasks goes to work; the lead routes).
- `bash docs/tests/test-fast.sh` — "member (on): no subagent holders" failed: the fast rules from `lib.sh` name a subagent for missing pieces; narrowed the check to the removed "tracks its subagents" text.
- `bash docs/tests/test-manual-lean.sh` — "manual is 2541 words (> 2500)" after the crew rewrite in DOCUMENTATION.md; trimmed to fit.
- Outside this change: `test-plan-board.sh` golden differs by a "You need to do #131 … ship --accept 131" line (plan check's person-task lines, uncommitted plan-start/plan-check work); `test-policy.sh` fails on `work.sh` at 2,892 lines over its 2,750 cap (work.sh, which this task does not touch). Left to that work.

**Breaker**: 16 cases tried · polish



**Polished**: 2026-12-10 · 5 fixed · 0 filed
