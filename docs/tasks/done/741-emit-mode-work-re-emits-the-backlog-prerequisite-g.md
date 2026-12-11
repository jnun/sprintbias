# Task 741: Emit-mode work re-emits the backlog-prerequisite gate on every run and its work prompt says backlog prerequisites stay put

**Feature**: none
**Created**: 2026-12-01
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-backlog-prereq.sh
**Refined**: 1
**Reworked**: 0

## Problem

Run inside an agent session (emit mode, the default under Claude Code, Cursor
or Grok Build), plain `./sprint.sh work` with a next/ task that Depends on a
backlog/ task prints the readiness-check prompt for the backlog/ task, then the
work prompt, which still tells the agent "Prerequisites still in backlog/ stay
in backlog/ … tell the user to run ./sprint.sh chat <id>" next to a
"Consider: ./sprint.sh chat N" hold line. The two instructions disagree. When
the check keeps the task in backlog/, every later `work` prints the same check
again: exec mode records a fingerprint after the verdict (#736), but emit mode
never sees the verdict, so the agent pays for that check on each run.

## Done when (automated)

- [x] `bash docs/tests/test-work-backlog-prereq.sh` covers emit mode (`SPRINTBIAS_MODE=emit`): the first plain `work` with a next/ task that Depends on a gateable backlog/ task prints the readiness check for that prerequisite, then stops: it prints no work prompt, and its closing lines say to run the check and re-run `./sprint.sh work` (READY → worked with its dependent on the next run)
- [x] In the same test, once the emitted check has kept the prerequisite in backlog/ (the stub edits the file as a check would) and nobody edits it after, the next emit-mode `work` emits no readiness check for it and the run after that emits none either; an edit to the file brings the check back
- [x] In the same test, an emitted check that the agent answered READY (the file now in next/) leaves no entry for it in `docs/tmp/gate-backlog.sums`
- [x] `bash docs/tests/test-work-backlog-prereq.sh` still passes its exec-mode cases (#736)

## Signoff (human)

## Notes

- Found by the breaker on #736: exec mode is covered there; emit mode was left as it was.
- Decided: emit mode prints the backlog/ prerequisite check and stops, like the next/ gate ("Emit mode gates and works in separate passes"), because one rule per mode keeps the agent on one instruction per pass; the extra `work` call is the pass emit mode already expects.
- Decided: emit mode learns a kept verdict on the next run, because the shell never sees the agent's verdict: emitting the check leaves a marker for the file; the next `work` that finds that file still in backlog/ treats it as kept and records its current cksum in `docs/tmp/gate-backlog.sums` (the store #736 uses), so the sum is taken after the check's own edits. An agent that skipped the check gets the same skip; the dependent's hold line still names `./sprint.sh chat N`, and any edit brings the check back.
- Hint: the existing emit readiness block in `work.sh` (next/ unvetted tasks) emits the check and exits ("Emit mode gates and works in separate passes"); the backlog pull-in after it emits and carries on.

## References

docs/sprintbias/scripts/gate-lib.sh (sprintbias_backlog_prereqs, sprintbias_pull_backlog_prereqs)
docs/sprintbias/scripts/work.sh (emit readiness block; backlog pull-in; _advise_dep)
docs/sprintbias/scripts/work-emit.sh (_dep_order_note)
docs/tests/test-work-backlog-prereq.sh
docs/tasks/done/736-bare-work-pulls-in-a-backlog-task-that-queued-next.md

## Grounding

**Touching:** docs/sprintbias/scripts/gate-lib.sh, docs/sprintbias/scripts/work.sh, docs/tests/test-work-backlog-prereq.sh, docs/project.md, CHANGELOG.md

**Sources:** `docs/project.md` (## Known edges: the #736 emit-mode edge this task closes), `DOCUMENTATION.md` (Task fields → `Depends on`: `work` works unfinished prerequisites first, one in `backlog/` through the readiness check), `docs/guides/running-tests.md` (how the test proves it)
**Standards:** `work.sh` emit readiness block → "Emit mode gates and works in separate passes" (emit the check, print the re-run lines, exit 0); `gate-lib.sh` `sprintbias_pull_backlog_prereqs` → a kept verdict records `cksum name` in `docs/tmp/gate-backlog.sums`
**Terms:**
- None.
**Conflicts:**
- `work-emit.sh` `_dep_order_note` says backlog/ prerequisites stay in backlog/ while the pull-in emits a check that may move one to next/ → emit mode stops after the check, so the work prompt only appears when no prerequisite is gateable; the note then stays true and is left as is.
- `docs/project.md` ## Known edges lists the emit-mode edge as open → the worker appends a line for #741 naming the fix (descriptive source, updated in the same task).

## Questions

**Status: READY**

### Already complete
- Exec mode: `sprintbias_pull_backlog_prereqs` (`gate-lib.sh:560`) gates each prerequisite once and records a kept verdict's cksum in `docs/tmp/gate-backlog.sums`; `sprintbias_backlog_prereqs` skips an unchanged kept file (`gate-lib.sh:550`). Covered by `docs/tests/test-work-backlog-prereq.sh` (exec only, `SPRINTBIAS_MODE=exec`).
- The next/ emit gate already emits and exits with re-run lines (`work.sh:887-901`), the pattern this task reuses.
- Emit mode today: the pull-in (`work.sh:947-949`) gets verdict EMIT from `sprintbias_promote_to_sprint`, prints the check, records nothing, and falls through to the work prompt carrying `_dep_order_note`'s "stay in backlog/" line and `_advise_dep`'s "Consider: ./sprint.sh chat N" — the defect.

### Remaining work
- Emit-mode pull-in prints the backlog/ prerequisite check(s), then the re-run lines, and exits 0 with no work prompt.
- Emitting a check leaves a marker per file (under `docs/tmp/`); the next `work` finding that file still in backlog/ records its current cksum in `docs/tmp/gate-backlog.sums` and clears the marker; a file found in next/ clears the marker with no sums entry.
- Emit-mode cases in `docs/tests/test-work-backlog-prereq.sh` for all three Done when lines; exec-mode cases stay green.
- Append a #741 line to `docs/project.md` ## Known edges.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Emit-mode `work` now prints a backlog/ prerequisite's readiness check and stops with re-run lines, and learns a kept verdict on the next run so the check is not re-emitted until the file changes.

Tests run: `bash docs/tests/test-work-backlog-prereq.sh` (31 passed; §6 emit cases fail 5/9 against the old code), `test-commands.sh`, `test-dep-work.sh` (147 passed), `test-edge-cases.sh`, `test-person-only.sh`, `test-session-handoff.sh`, `test-work-cost.sh`, `test-command-matrix-smoke.sh`, `test-finish-rule.sh` — all pass.

### Decided
- Decided: fixed moved the emit re-run lines out of work.sh into sprintbias_pull_backlog_prereqs (gate-lib.sh), leaving a one-line exit in work.sh,, because the change put work.sh at 2757 lines, over its 2750 cap, and failed test-policy.sh
- Decided: emit mode prints the backlog/ prerequisite check and stops, like the next/ gate, because one rule per mode keeps the agent on one instruction per pass.
- Decided: the emitted marker is `docs/tmp/gate-backlog.emitted` (one file name per line), settled at the top of `sprintbias_pull_backlog_prereqs` in both modes, because the next run is the first point the shell can see where the file ended up; a file found in next/ just drops its marker.
- Decided: the kept-sum write moved into a small `_backlog_keep` helper shared by exec verdicts and emit settlement, because both record the same `cksum name` line.
- Decided: the emit re-run lines print from `sprintbias_pull_backlog_prereqs` (gate-lib.sh) and `work.sh` keeps a one-line `exit 0`, because the change put `work.sh` at 2757 lines, over its 2750 cap in `test-policy.sh`; moving the lines out brings it back to 2750.
- Decided: `_dep_order_note` in `work-emit.sh` is left as is, because the work prompt now only appears when no backlog/ prerequisite is gateable, so its "stay in backlog/" line holds.

### Edges found
- mode: an agent that skips the emitted check gets the same skip as a kept verdict on the next run; the dependent's hold line still names `./sprint.sh chat N` and any edit brings the check back (by design, per ## Notes).

### Files changed
- docs/sprintbias/scripts/gate-lib.sh
- docs/sprintbias/scripts/work.sh
- docs/tests/test-work-backlog-prereq.sh
- docs/project.md
- CHANGELOG.md

### Rules checked
- Write a new test from a real failure, named in the test — pass (docs/tests/test-work-backlog-prereq.sh:120, §6 names #741; §7 breaker cases)
- Again and after: run twice, state left by an earlier run — pass (docs/sprintbias/scripts/gate-lib.sh:577, marker settled at the next call; §7 exec-after-emit, --dry-run / work N leave it)
- Empty, one, many, malformed — pass (gate-lib.sh:578 skips blank lines and missing files; §7 shared prerequisite, chain, stale marker)
- Neighbors still work — pass (gate-lib.sh:557 `_backlog_keep` shared with exec verdicts; §5 exec cases green)
- Keep each source of truth in step — pass (docs/project.md:334 Known edges, CHANGELOG.md:12)
- Record each call as a Decided: line — pass (task ### Decided)

**Proof**: 2026-12-01 · bash docs/tests/test-work-backlog-prereq.sh · pass
**Breaker**: 12 cases tried · 0 fixed · 0 filed — emit first run, kept, READY, edit; two dependents sharing one prerequisite; chain 3→2→1 with one READY and one kept; an exec run after an emitted check; --dry-run and `work N` between runs; a stale marker naming a gone file; mutation (settlement removed) fails 5 cases. By design: a person's edit made between the emitted check and the next `work` is taken as the check's own edit, since the shell never sees the verdict. · $1.18

**Polished**: 2026-12-01 · 1 fixed · 0 filed
