# Task 495: Bring project docs in step with landed work

**Feature**: none
**Created**: 2026-10-27
**Docs**: none
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-crew.sh
**Refined**: 0
**Reworked**: 0

## Problem

Landed work changed what project documents describe, or found gaps in
them (a missing term, a moved source). Each item under ## Follow-ups names
the document, what must change, and the task it came from.

## Done when (automated)

- [x] Every item under ## Follow-ups is checked off with the document now
      stating the current facts, or struck with a one-line reason.
- [x] The four lexicon items (#492, #493, #380, #382 outcomes) sit in task
      486's ## Notes as terms its LEXICON.md must define, and are struck here
      with "moved to #486": `grep -n 'warm-route' docs/tasks/*/486-*.md`
      and `grep -n 'orcha' docs/tasks/*/486-*.md` each print a line.
- [x] The crew's take-over step leaves a dead doing/ task for `work` to
      resume in place instead of requeueing it to next/, in both
      `docs/sprintbias/guides/crew.md` (Take over row) and the orcha prompt in
      `docs/sprintbias/scripts/crew.sh`: `grep -rn 'requeue' docs/sprintbias`
      prints nothing, and `bash docs/tests/test-crew.sh` passes with its
      take-over assertion updated to the new wording.
- [x] The two stray `### Fixed` bullets (`plan check`, `**Fixes:** #N`) sit
      under `## Unreleased` → `### Fixed` in `CHANGELOG.md`, and nothing sits
      between the intro and `## Unreleased`:
      `awk '/^## Unreleased/{exit} /^### /' CHANGELOG.md` prints nothing.
- [x] Project-map items are settled: no follow-up names the project map, and
      `./sprint.sh profile check` reports only that no map exists yet (this
      repo has none).
- [x] `./sprint.sh validate --commands` and `bash docs/tests/run-all.sh` pass.

## Signoff (human)

- [ ] Read the new Take over row in `docs/sprintbias/guides/crew.md`: a new
      orcha knows what to do with a dead doing/ task without asking.

## Notes

- Decided: the lexicon items move to task 486 instead of waiting on it,
  because no LEXICON.md exists yet and 486 (which creates it) is the one
  place that defines terms; holding this task on 486 would park the other
  two fixes. Copy each item's text with its source task number.
- Decided: take-over no longer requeues, because `work` now resumes a doing/
  task whose run is over in place (`docs/sprintbias/scripts/work.sh`, "Resume
  doing/ first") and skips one whose run is live; requeueing would drop the
  resume log and the `## Outcome` stamp. Keep the rest of the step (Handoff
  online, message members, continue from Next).
- Decided: the CHANGELOG bullets are moved now rather than left for their
  author, because the follow-up names their exact home and the move changes
  no wording.
- Decided: the generated "`profile check` is clean" line is read as "clean or
  no map yet" here, because no follow-up touches the map and creating one is
  out of scope; filed as #499 (the tracker generator in
  `docs/sprintbias/lib.sh` writes that line even when no map exists).

## References

docs/tasks/backlog/486-organize-and-streamline-sprintbias-s-language-and.md
docs/sprintbias/guides/crew.md
docs/sprintbias/scripts/crew.sh
docs/sprintbias/scripts/work.sh
docs/tests/test-crew.sh
CHANGELOG.md
docs/sprintbias/lib.sh

## Grounding

**Sources:** `docs/sprintbias/guides/crew.md` (crew roles and orcha steps), `docs/sprintbias/scripts/crew.sh` (orcha prompt text), `docs/sprintbias/scripts/work.sh` (doing/ resume behavior), `CHANGELOG.md` (user-facing change log, Unreleased sections), `DOCUMENTATION.md` (Words used here; no LEXICON.md yet), `docs/tasks/backlog/486-*.md` (the future LEXICON.md)
**Standards:** `docs/sprintbias/guides/doc-style.md` → plain, positive wording for the crew.md row; `CONTRIBUTING.md` → Making a change, step 4 (bullets under `## Unreleased` → `### Fixed`).
**Terms:**
- None. The project has no glossary yet; LEXICON.md is task 486's to create.
**Conflicts:**
- Follow-ups name `docs/LEXICON.md` and `docs/sprintbias/LEXICON.md`; neither exists, and #486 suggests `docs/sprintbias/LEXICON.md` → Decided: hand all four items to #486, whose path call stands.
- crew.md and crew.sh tell a new orcha to requeue dead doing/ tasks; work.sh now resumes them in place → the docs follow the code (work.sh is the source of truth).
- `test-crew.sh:264` asserts the old requeue wording → update the assertion with the prompt.
- Generated Done when demands a clean `profile check`; this repo has no map, so it exits 1 → Decided above; filed as #499.
**Touching:** docs/sprintbias/guides/crew.md, docs/sprintbias/scripts/crew.sh, docs/tests/test-crew.sh, CHANGELOG.md, docs/tasks/backlog/486-organize-and-streamline-sprintbias-s-language-and.md

<!-- sb:doc-followups -->
## Follow-ups

- [x] ~~`docs/LEXICON.md` (task 486) — add RELEVANT/OUTDATED (person-facing judgment) next to the STATUS value STALE (routing), and WORKABLE/NEEDS UPDATE, so the two vocabularies stay distinct. (from #492)~~ moved to #486
- [x] ~~`docs/LEXICON.md` — add "plan", "member" and "orcha" when task 486 creates the lexicon. (from #493)~~ moved to #486
- [x] ~~`docs/sprintbias/LEXICON.md` — add "warm-route" (file a finding straight into `next/` instead of `backlog/`) when task 486 writes the glossary. (from #380)~~ moved to #486
- [x] `docs/sprintbias/guides/crew.md` — "Take over" requeues dead `doing/` tasks to `next/`; `work` now resumes them in place, so the orcha step can lean on that. (from #382)
- [x] ~~LEXICON.md (#486) — add the `## Outcome` results `failed`, `incomplete`, `budget`, `blocked`. (from #382)~~ moved to #486
- [x] `CHANGELOG.md` — two `### Fixed` bullets (`plan check`, `**Fixes:** #N`) sit above `## Unreleased` in the working tree, outside any section; they belong under Unreleased → Fixed. Left for their author. (from #426)

## Questions

**Status: READY**

### Already complete
- None — no matching implementation found. Checked: no LEXICON.md anywhere;
  `docs/sprintbias/guides/crew.md:125` and `docs/sprintbias/scripts/crew.sh:365`
  still say requeue to next/; `CHANGELOG.md` still has the two `### Fixed`
  bullets above `## Unreleased`; `./sprint.sh profile check` exits 1 with
  "No project map yet".
- The behavior the crew docs must catch up to is in place:
  `docs/sprintbias/scripts/work.sh` "Resume doing/ first" resumes a dead
  doing/ task in place and skips a live one.

### Remaining work
- Copy the four lexicon follow-ups into #486's Notes; strike them here.
- Rewrite the Take over step in crew.md and crew.sh to leave dead doing/
  tasks for `work` to resume; update the `test-crew.sh` assertion.
- Move the two stray CHANGELOG bullets under Unreleased → Fixed.
- Check off or strike every Follow-ups item; run validate and run-all.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The crew's take-over step now leaves dead doing/ tasks for `work` to resume in place instead of requeueing them, the two stray CHANGELOG `### Fixed` bullets moved under `## Unreleased`, and the four lexicon follow-ups moved to task 486.

Tests run: `bash docs/tests/test-crew.sh` (336 passed), `./sprint.sh validate --commands` (all surfaced), `bash docs/tests/run-all.sh` (53 of 53 scripts green), `grep -rn 'requeue' docs/sprintbias` (empty), `awk '/^## Unreleased/{exit} /^### /' CHANGELOG.md` (empty), `./sprint.sh profile check` (only "No project map yet").

### Files changed
- docs/sprintbias/guides/crew.md
- docs/sprintbias/scripts/crew.sh
- docs/tests/test-crew.sh
- CHANGELOG.md
- docs/tasks/backlog/486-organize-and-streamline-sprintbias-s-language-and.md

### Decided
- Decided: the take-over step has the orcha start `work <id>` for each dead doing/ task itself instead of waiting on "the next work run" (replaces leaving it to whichever run comes next), because an orcha on the subagent path may start none, and `work <id>` already skips a task a live run holds.
- Decided: the take-over wording says why the task stays (the next work run resumes it with its log and ## Outcome), because a new orcha acts surer on a rule with its reason; the git mv instruction is dropped since nothing moves.
- Decided: no CHANGELOG bullet for the take-over change, because the bullet for `work` resuming doing/ tasks (Unreleased → Changed) already covers the user-facing behavior and the orcha prompt only catches up to it.

### Edges found
- Neighbors: `test-crew.sh` gains an assert_not_contains so the old requeue wording cannot return to the orcha prompt.
- Neighbors: a new orcha on the subagent path may never start another `work` run, so "the next work run resumes it" stranded a dead pool task in doing/ and `plan check` never read LANDED; the take-over step (crew.sh prompt and crew.md row) now has the orcha start `SPRINTBIAS_MODE=exec ./sprint.sh work <id> </dev/null` for each such task in the background (`work <id>` resumes a dead doing/ task in place and refuses one a live run holds). Fixed; `test-crew.sh` asserts the command.

**Breaker**: 7 cases tried · 1 fixed · 0 filed · $0.70

### Assumptions
- A new orcha reading the Take over row understands that `work` (any run, or the crew's own pool) picks up the dead doing/ task; confirmed in Signoff.

**Proof**: 2026-10-28 · bash docs/tests/test-crew.sh · bash docs/tests/test-work-resume.sh · bash docs/tests/test-dep-work.sh · ./sprint.sh validate --commands · pass
