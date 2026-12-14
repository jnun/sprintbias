# Plan 66: The harness manages scratch work

**Finished**: 2026-12-11 · **Members**: 4

## Goal

Testing and trying things is managed by the harness: every run gets its own scratch folder under docs/tmp/, a throwaway file left in the tracked tree stops the task from landing, scratch is cleaned when the task lands, and docs/tmp/ stays ignored in every install while root tmp/ stays the developer's. The project map stops flagging globs as missing and catches up with finished work.

## What changed

- #885 — The harness gives every run its own scratch folder in docs/tmp and keeps throwaway files out of the tree: Every worker, polish lane and breaker session now gets its own `docs/tmp/scratch/<id or lane>/` folder as `SPRINTBIAS_SCRATCH`. A new **New files** landing step holds a task in doing/ when its session left an unnamed new file outside `docs/tmp/`, after one repair round. The scratch folder is removed when the task lands in review/ or done/. (docs/tasks/done/885-the-harness-gives-every-run-its-own-scratch-folder.md)
- #877 — profile check reads a glob path in the project map (docs/x/*-lib.sh) as missing; match it as a glob: `sprintbias_profile_check` counts a listed glob as present when `compgen -G` finds a match, and `sprintbias_map_fingerprint` tracks the files a ## Sources of truth or ## Policy glob matches. (docs/tasks/done/877-profile-check-reads-a-glob-path-in-the-project-map.md)
- #880 — Bring `docs/project.md` in step with finished work: The ## Known edges timing bullet in `docs/project.md` now states the 60 s `slow:` budget and the outside-load stretch in place of the old 100 s landing bound, and the map is re-stamped so `./sprint.sh profile check` exits 0. (docs/tasks/done/880-bring-docs-project-md-in-step-with-finished-work.md)
- #892 — Fix plan 66: full suite fails after polish: help/work.md trimmed to its 1100-word cap (three wordy phrases shortened, every rule kept); test-work-forks, test-files-only, test-proof and test-edge-cases-signoff already pass after polish's repairs (the forks failure was load in the full run). (docs/tasks/done/892-fix-plan-66-full-suite-fails-after-polish.md)
