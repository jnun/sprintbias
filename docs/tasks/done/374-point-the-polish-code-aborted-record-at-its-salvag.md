# Task 374: Point the polish --code aborted record at its salvage/step log for a debug trail

**Feature**: none
**Created**: 2026-08-21
**Docs**: none
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-audit-code.sh
**Refined**: 2
**Reworked**: 0

## Problem

When `polish --code` aborts and salvages its landed edits, the record it leaves
points at no log. The `## Audit (aborted ...)` note in the task and the ABORTED
terminal report name the verifier's verdict and stop, so a person debugging a
FAIL has no trail to follow. Every other polish exit names a log. Also, when a
verifier step aborts after an earlier fixer step landed edits, the note says
"Edits landed: yes" but drops the "Delta banked" pointer to that fixer's patch.

## Done when (automated)

- [x] On an aborted `--code` run, the ABORTED terminal report names the aborted
      step's log, and also the salvage log when a salvage verifier ran.
      `bash docs/tests/test-audit-code.sh` asserts both paths appear in output.
- [x] The `## Audit (aborted ...)` note written to the task carries a `Log:`
      line naming the same log(s). `bash docs/tests/test-audit-code.sh` asserts
      it in the task file.
- [x] Whenever the note says "Edits landed: yes", its `Delta banked` line lists
      every non-empty patch captured this run, in step order; the ABORTED
      report's `Banked delta` line lists the same patches.
      `bash docs/tests/test-audit-code.sh` covers two stub sequences:
      (a) verifier abort: call 1 edits a file and ends `VERDICT: FIXED`,
      call 2 returns max-turns; the note and report name step 1's patch and
      step 2's log.
      (b) fixer abort after an earlier fixer: call 1 edits and ends FIXED,
      call 2 ends `VERDICT: FAIL`, call 3 edits and returns max-turns, call 4
      (salvage verifier) ends `VERDICT: PASS`; the note and report name both
      patches (steps 1 and 3), step 3's log, and the salvage log.
- [x] The abort paragraph in `docs/sprintbias/help/polish.md` says the aborted
      note names the step and salvage logs and the banked patches.
      `./sprint.sh validate --commands` and `./sprint.sh validate --docs` pass.
- [x] `CHANGELOG.md` has a `### Fixed` bullet under `## Unreleased` for this.
- [x] `bash docs/tests/run-all.sh` passes.

## Signoff (human)

None: the automated checks cover it.

## Notes

- Scope is the record only: the ABORTED report and the aborted note. Keep the
  salvage control flow, the double-abort guard, and finished-run verdict parsing
  as they are.
- Log paths already exist: `LOG_FILE` (step log) and `SALVAGE_LOG` (salvage
  verifier log) in `polish.sh`. The UNCLEAR branch's "Inspect the log tail in
  $LOG_DIR/" line is the model to match.
- Delta gap: `SALVAGE_PATCH` is set only in the fixer-abort branch, and
  `_capture_step_delta` resets `STEP_PATCH` on every call. Keep banked patches
  in their own variable, recording only non-empty deltas
  (`_capture_step_delta` leaves `STEP_PATCH` empty when a step landed
  nothing), so a later verifier abort can still name them.
- `test-audit-code.sh` has no abort case yet. Its stub CLI prints one fixed
  JSON result. Add a stub that edits a file and then returns a max-turns result
  (`{"is_error":true,"subtype":"error_max_turns",...}`, the shape
  `test-run-interpret.sh` uses) to drive the abort and salvage path.
- The verifier-abort case needs a stateful stub (a call counter in a temp
  file): call 1 edits a file and ends `VERDICT: FIXED`, call 2 returns the
  max-turns result. A fixed-output stub cannot reach that branch.
- Decided: `Delta banked` lists every non-empty patch from the run, not just
  the latest, because each patch holds only its own step's delta, so one
  patch alone gives a partial trail when several fixers landed edits.
- `polish.sh` carries uncommitted edits from other work (plan-arg parsing near
  the top, the refine `PERSON` case near line 1321). Build on the working
  tree as it stands; keep those edits, and never stash, reset, or revert them.
- Task 375 also edits the ABORTED report (adds turn count and cost to the
  abort line). Neither task depends on the other. Whichever lands second
  merges its line into the other's output and keeps both pieces.

## References

docs/sprintbias/scripts/polish.sh
docs/sprintbias/help/polish.md
docs/tasks/done/371-salvage-a-polish-code-abort-keep-landed-edits-veri.md
docs/tests/test-audit-code.sh
docs/tests/test-run-interpret.sh
docs/tasks/backlog/375-surface-interpreted-run-cost-and-turns-in-the-hone.md

## Grounding

**Sources:** `docs/sprintbias/scripts/polish.sh` (the `--code` loop, salvage path, aborted note and ABORTED report), `docs/sprintbias/help/polish.md` (user-facing abort paragraph), `docs/sprintbias/help/_registry` (command catalog; no change expected, flags unchanged), `CHANGELOG.md` (user-facing change log), `docs/tests/test-audit-code.sh` (polish --code suite), `docs/tests/test-run-interpret.sh` (max-turns result shape)
**Standards:** `docs/sprintbias/scripts/gate.sh` → report lines `Log: $SPRINTBIAS_GATE_LOG` (lines ~422/429) and `loop.sh` → `Log: …` (line ~400): an error or abort report names its log on a `Log:` line with the full path. No written guide holds this rule; follow the shared code pattern (`Log: <path>`, one path per log, step log first then salvage log). `docs/sprintbias/guides/doc-style.md` → plain text, no emoji for the help paragraph.
**Terms:**
- None. The project has no glossary yet (LEXICON.md is task 486).
**Conflicts:**
- The "names its log on a `Log:` line" rule lives only in code (gate.sh, loop.sh), not in a guide → follow the code pattern here; Doc follow-up: add it to the lexicon/output conventions when task 486 lands.
- Task 375 edits the same ABORTED report → no dependency; whichever lands second merges both lines (as Notes say).
- `polish.sh` has uncommitted edits from other work → build on the working tree as is (as Notes say).

**Touching:** `docs/sprintbias/scripts/polish.sh`, `docs/tests/test-audit-code.sh`, `docs/sprintbias/help/polish.md`, `CHANGELOG.md`

## Refine (round 2)

**Sharpened:** `Delta banked` now lists every non-empty patch, and two stub
sequences (verifier abort, fixer abort after an earlier fixer) prove both
logs and all patches. Added the help/polish.md and CHANGELOG updates, plus
guidance to keep the uncommitted polish.sh edits and merge with task 375.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `polish.sh:879` and `:921` print `Delta banked` / `Banked delta` only from `SALVAGE_PATCH`, which is set only in the fixer-abort branch (`:718`); a verifier abort after an earlier fixer drops the patch.
- Neither the aborted note (`:863-884`) nor the ABORTED report (`:915-938`) names `LOG_FILE` (`:689`) or `SALVAGE_LOG` (`:739`).
- `test-audit-code.sh` has no abort/salvage case.
- `help/polish.md:94-97` does not mention logs or banked patches.
- No CHANGELOG entry for this.

### Remaining work
- Bank every non-empty step patch in a run-level list, in step order; print it on the note's `Delta banked` and the report's `Banked delta` lines whenever edits landed.
- Add `Log:` naming the aborted step log (and the salvage log when the salvage verifier ran) to both the note and the ABORTED report.
- Add the two stateful-stub cases (verifier abort; fixer abort after an earlier fixer plus salvage PASS) to `test-audit-code.sh`.
- Update the abort paragraph in `help/polish.md`; add a `### Fixed` CHANGELOG bullet; run validate and `run-all.sh`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: When `polish --code` aborts, its aborted note and ABORTED report now name the aborted step's log and the salvage log, and list every patch banked during the run in step order.

Tests run: `bash docs/tests/test-audit-code.sh` (32 passed), `./sprint.sh validate --commands`, `./sprint.sh validate --docs`, `bash docs/tests/run-all.sh` (49/49 scripts green).

### Decided
- Decided: `_capture_step_delta` appends each non-empty patch to a run-level `BANKED_PATCHES` array, because it is the one place both the normal and the abort path write a patch, so neither can drop one; `SALVAGE_PATCH` is removed as redundant.
- Decided: the note writes one `- **Log**: <path>` line per log (step log first, then salvage log) and the report one `  Log: <path>` line per log, following the gate.sh/loop.sh `Log: <path>` pattern; multiple patches join with ", " on the single `Delta banked` / `Banked delta` line.
- Decided: `Log:` lines print on every aborted run, including one where no edits landed, because the debug trail matters most then.
- Decided: the sequence stub runs as `claude` on PATH (with `SPRINTBIAS_RETRIES=0`), because the default profile does not read Claude's `error_max_turns` shape; the temp repo stages `sample.py` without committing, since polish falls back to `git diff` when there is no HEAD.

### Edges found
- Test robustness: an empty log variable would still match `Log: `; the tests assert each log and patch file exists before matching it.
- Collision: step patches were named `diff-polish-code-stepN-<timestamp>.patch` with no task name, while `work` runs `polish --code` per task in parallel background jobs. Two tasks aborting in the same second wrote the same patch path, so one task's note named another task's patch. Patch names now carry the task name like the logs do (`diff-polish-code-<task>-stepN-<timestamp>.patch`); Test 12.

**Breaker**: 6 cases tried · 1 fixed · 0 filed (first-step abort with no edits, double abort, fixer abort with no new delta after earlier edits, a run that never started, re-run after an abort, same-second patch names across tasks; Tests 7–12 in `test-audit-code.sh`) · $0.80

### Files changed
- docs/sprintbias/scripts/polish.sh
- docs/tests/test-audit-code.sh
- docs/sprintbias/help/polish.md
- CHANGELOG.md

### Notes
- Task 375 (backlog) also edits the ABORTED report's abort line; this task adds only lines after the edits/verifier block, so 375 merges by touching its own line.
- `CHANGELOG.md` has a `### Fixed` block above `## Unreleased` from other work (not mine); left as is, but it likely belongs under `## Unreleased`.

**Proof**: 2026-10-27 · bash docs/tests/test-audit-code.sh (60 passed); ./sprint.sh validate --commands; ./sprint.sh validate --docs · pass
