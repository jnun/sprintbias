# Task 706: Keep one demo: example.py shows start; delete the other 29 demos and the --demo plumbing

**Feature**: none
**Created**: 2026-11-29
**Docs**: none
**Plan**: 48
**From plan**: none
**Depends on**: none
**Dependents**: 710
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-learning-demos.sh, docs/tests/test-no-stale-refs.sh, docs/tests/test-help-resolve.sh, docs/tests/test-command-matrix-smoke.sh, docs/tests/test-python3-needs.sh, docs/tests/test-cleanup-tmp.sh
**Refined**: 0
**Reworked**: 0
**Touching:** docs/sprintbias/learning/, docs/sprintbias/scripts/learn.sh, sprint.sh, docs/sprintbias/help/_registry, docs/sprintbias/scripts/check-commands.sh, docs/sprintbias/scripts/check-docs.sh, docs/sprintbias/help/learn.md, docs/sprintbias/help/crew.md, docs/sprintbias/guides/crew.md, DOCUMENTATION.md, GETSTARTED.md, README.md, setup.sh, docs/guides/command-matrix.md, docs/tests/test-learning-demos.sh, docs/tests/test-no-stale-refs.sh, docs/tests/test-help-resolve.sh, docs/tests/test-python3-needs.sh, docs/tests/test-cleanup-tmp.sh, docs/tests/user-testing.md, docs/tests/learn-sandbox.sh, CHANGELOG.md

## Problem

docs/sprintbias/learning/ ships 30 demos and a README (7,358 lines, 32,563 words); four teach retired commands (align, deps, newtest, split), six are orphans, 43% is one helper block copied 30 times, and every command change drifts them. A new user needs one 20-second look at the loop, not 30. example.py today shows newtask → chat → work, not the `start` front door.

## Done when (automated)

- [x] docs/sprintbias/learning/ holds example.py only; README.md and the other 29 demos are deleted and listed in setup.sh's RETIRED_FRAMEWORK_FILES so an updated project loses them too
- [x] example.py opens with `./sprint.sh start` and walks start → work → review → promote with the current commands, and writes nothing to the project
- [x] `./sprint.sh learn` plays example directly; the registry's 5th field, sprint.sh's --demo handling (sprint.sh:88-120, :303-310, :785) and `--help` Demo line, and the command check's demo check are gone
- [x] help/crew.md, guides/crew.md, DOCUMENTATION.md, help/learn.md, GETSTARTED.md, README.md and docs/guides/command-matrix.md (its `--help` and `--demo` section) carry no pointer to a deleted demo or to `--demo`; test-no-stale-refs.sh fails on a `learn <name>` pointer or a `<cmd> --demo` line in a shipped file (`bash docs/tests/test-no-stale-refs.sh`)
- [x] `./sprint.sh learn session` (any name) plays example and prints one line saying it is the one demo; `<cmd> --help` prints no Demo line (`bash docs/tests/test-help-resolve.sh`, `bash docs/tests/test-learning-demos.sh`)
- [x] test-python3-needs.sh, test-cleanup-tmp.sh and test-help-resolve.sh no longer reach a deleted demo or `--demo`, and pass (`bash docs/tests/test-python3-needs.sh`, `bash docs/tests/test-cleanup-tmp.sh`)
- [x] test-learning-demos.sh checks that example runs under `--fast` and leaves `git status` of a sandbox project unchanged; the named Tests and `./sprint.sh validate --commands` pass

## Signoff (human)

- Run `./sprint.sh learn` in a fresh project: the walk reads as a clear 20-second look at start → work → review → promote, and the banner reads "A recording: your project stays exactly as it is."
- Re-record the README GIF from the new demo (`vhs docs/guides/example.tape`, then upload `tmp/example.gif` to the `demo-assets` release): the GIF README.md shows still plays the old newtask → chat → work walk.

## Notes

Audit: demos auditor (full report). Banner wording becomes positive: "A recording: your project stays exactly as it is." 

Decided (owner, 2026-11-29): the owner approved the full audit ("All of this looks strong"), command retirements included.

- Consequence: `./sprint.sh learn` plays the one demo and `<command> --demo` is gone, was `learn <demo>` with 30 named demos and `--demo` on any command, because one current walk through the loop teaches more than 30 that drift.
- Decided: `learn <name>` with any name plays example and prints one line saying it is the one demo, because a stale pointer in a user's notes then still lands somewhere useful.
- Decided: README.md, GETSTARTED.md and docs/tests/user-testing.md say `./sprint.sh learn` (bare), because the stale-refs check flags every `learn <name>` pointer and one form is simpler to teach.
- Decided: test-learning-demos.sh keeps only checks that hold for example (runs under `--fast --no-color`, exits 0, sandbox `git status` unchanged, names only commands in the registry); its work/promote/crew/status parity checks go with their demos, because parity now lives in the commands' own tests.
- Decided: test-cleanup-tmp.sh drops its cleanup.py case and test-python3-needs.sh drops `learn crew`, `status --demo`, `newtask --demo` and the `learn <demo>` / `<cmd> --demo` needles, because those surfaces are gone; `learn` itself stays a python3-needing command there.
- Decided: check-docs.sh stops exempting `--demo`, because no dispatcher handles it any more; a page that still names it should be caught.
- Decided: setup.sh's RETIRED_FRAMEWORK_FILES gains each deleted file by path (29 demos + learning/README.md), matching its existing context.py/loop.py entries.

## References

The 2026-11-29 six-auditor review (manual, prompts, commands, demos, engine, scripts).

- `docs/sprintbias/scripts/learn.sh` — the catalog launcher
- `sprint.sh:84-121` (print_command_group, demo_for_cmd), `:303-310` (--help Demo line), `:785-808` (--demo intercept)
- `docs/sprintbias/scripts/check-commands.sh:120-150` (field-5 demo guard)
- `docs/sprintbias/scripts/check-docs.sh:60-99` (`--demo` exemption)
- `docs/guides/command-matrix.md:288-300` (Per-command flags — `--help` and `--demo`)
- `setup.sh:1747` (RETIRED_FRAMEWORK_FILES)

## Grounding

**Sources:** `docs/sprintbias/help/_registry` (command catalog; the 5th field leaves), `DOCUMENTATION.md` (product manual; learn entry and demo pointers), `CONTRIBUTING.md` (what ships; learning/ ships via ship.sh), `docs/guides/running-tests.md` (test ladder)
**Standards:** `docs/guides/command-matrix.md` → Per-command flags (retire the `--demo` half; `--help` stays), `docs/sprintbias/guides/doc-style.md` → plain, positive banner and help copy, `CONTRIBUTING.md` → Making a change step 3 (registry, help page, manual and command-matrix move together)
**Terms:**
- None.
**Conflicts:**
- docs/guides/command-matrix.md:297 calls `--help`/`--demo` a symmetric, data-driven pair → that section is rewritten to `--help` alone; the Consequence in Notes covers it.
- README.md, GETSTARTED.md and docs/tests/user-testing.md teach `learn example`, which the new stale-refs check flags → they move to bare `learn` (Decided in Notes).
- Tasks 701 (setup front door), 709 (fewer commands), 711 (help pages) and 713 (manual) edit the same help/manual files → no prerequisite; this task touches only the demo lines, and the runner holds tasks that share a Touching file apart.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- docs/sprintbias/learning/ holds 30 .py demos + README.md (7,358 lines); example.py still walks newtask → chat → work and points at `learn session` (example.py:10, :129-167).
- learn.sh lists a catalog with no name and fails on an unknown name; sprint.sh still reads the 5th field (:88-121), prints the `--help` Demo line (:303-310) and intercepts `--demo` (:785-808); the registry header documents field 5 and most rows carry it; check-commands.sh:120-150 guards field 5.
- setup.sh RETIRED_FRAMEWORK_FILES exists (:1747) with older learning/ entries; none of the 29 are listed.
- All four named Tests exist; test-learning-demos.sh, test-help-resolve.sh:59, test-python3-needs.sh:35/51 and test-cleanup-tmp.sh:274 still depend on deleted demos or `--demo`.

### Remaining work
- Delete the 29 demos and learning/README.md; list each in RETIRED_FRAMEWORK_FILES.
- Rewrite example.py: opens with `./sprint.sh start`, walks start → work → review → promote, positive banner, writes nothing.
- learn.sh plays example for no name or any name (one-line note for a name); drop the registry 5th field, its header text, sprint.sh's demo_for_cmd, Demo line and --demo intercept, and check-commands' field-5 guard; check-docs stops exempting `--demo`.
- Strip demo pointers from help/learn.md, help/crew.md, guides/crew.md, DOCUMENTATION.md, GETSTARTED.md, README.md, command-matrix.md; add the stale-refs check.
- Update test-learning-demos.sh, test-help-resolve.sh, test-python3-needs.sh, test-cleanup-tmp.sh, user-testing.md; run the named Tests and `./sprint.sh validate --commands`; CHANGELOG bullet under ### Changed.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `./sprint.sh learn` now plays one rewritten demo (start → work → review → promote, a recording that writes nothing); the other 29 demos, learning/README.md, the registry's demo field, `--demo`, the `--help` Demo line and their checks are gone, and every doc and test moved with them.

Tests run: `bash docs/tests/test-learning-demos.sh` (23 passed), `test-no-stale-refs.sh` (27), `test-help-resolve.sh` (52), `test-command-matrix-smoke.sh` (141), `test-python3-needs.sh` (12), `test-cleanup-tmp.sh` (62), `./sprint.sh validate --commands` and `--docs` clean. Real-TTY playback of example.py takes 19 s.

### Decided
- Consequence: `./sprint.sh learn` plays the one demo and `<command> --demo` is gone, was `learn <demo>` with 30 named demos and `--demo` on any command, because one current walk through the loop teaches more than 30 that drift.
- Decided: the walk is `start "a booking page for my salon"` → one question with a (suggested) pick → `Build it now? [Y/n]` → work plan 1 moves three tasks next → doing → review → `git status --short` shows the moved task file and the new code → `promote plan:1` → done/, because those are the lines start, work and promote print today and a first plan holds at most three tasks.
- Decided: learn.sh passes on only `--fast` and `--no-color`, and the `NO_COLOR` environment variable turns on `--no-color`, because a whitelist keeps the help page's flag list honest for `validate --docs` and NO_COLOR is the common convention.
- Decided: a name after `learn` prints "There is one demo now; playing it." and plays example; bare `learn` prints no note.
- Decided: the registry row check now caps rows at 4 fields (the demo-name check goes with field 5), because a stray pipe is still the failure it guards.
- Decided: command-matrix.md lists `<cmd> --demo → learn` under Retired names, and its demo placement table becomes one line: one demo, a new command teaches in its help page.
- Decided: docs/tests/learn-sandbox.sh is deleted, because it was referenced nowhere and test-learning-demos.sh now proves the same thing (the demo writes nothing, sandbox `git status` unchanged).
- Decided: the new stale-refs check scans the shipped surface plus README.md for `sprint.sh learn <name>`, a backticked `` `learn <name>` `` and `<word> --demo`; prose that uses the verb "learn" passes.
- Decided: README's GIF alt text describes the new walk; re-recording the GIF is a person's step (under ## Signoff), because uploading the release asset is outward-facing.

### Assumptions
- The re-recorded GIF fits the tape's 21 s window (the demo plays in 19 s under a real TTY).

### Edges found
- Flag surface: learn.md documented `--no-color` while learn.sh parsed no flags, which `validate --docs` flagged once `--demo` was no longer exempt; fixed by the whitelist above.
- Neighbors: setup.sh's prune runs on a project's files, so an update deletes the 30 retired files once `src/` is shipped without them.

### Files changed
- docs/sprintbias/learning/example.py
- docs/sprintbias/learning/README.md (deleted, with the 29 other demos: align, bug, chat, cleanup, crew, deps, feature-plan, gate, learn, newfeature, newidea, newplan, newtask, newtest, parallel, polish, profile, promote, search, session, speedrun, split, status, sync, team-landing, team-signoff, teamwork, validate, work)
- docs/sprintbias/scripts/learn.sh
- sprint.sh
- docs/sprintbias/help/_registry
- docs/sprintbias/scripts/check-commands.sh
- docs/sprintbias/scripts/check-docs.sh
- docs/sprintbias/help/learn.md
- docs/sprintbias/help/crew.md
- docs/sprintbias/guides/crew.md
- DOCUMENTATION.md
- GETSTARTED.md
- README.md
- setup.sh
- docs/guides/command-matrix.md
- docs/tests/test-learning-demos.sh
- docs/tests/test-no-stale-refs.sh
- docs/tests/test-help-resolve.sh
- docs/tests/test-python3-needs.sh
- docs/tests/test-cleanup-tmp.sh
- docs/tests/user-testing.md
- docs/tests/learn-sandbox.sh (deleted)
- CHANGELOG.md

**Proof**: 2026-11-29 · bash docs/tests/test-learning-demos.sh; bash docs/tests/test-no-stale-refs.sh; bash docs/tests/test-help-resolve.sh; bash docs/tests/test-command-matrix-smoke.sh; bash docs/tests/test-python3-needs.sh; bash docs/tests/test-cleanup-tmp.sh; ./sprint.sh validate --commands · pass


**Polished**: 2026-11-29 · 0 fixed · 0 filed
