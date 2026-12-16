# Plan 78: Build in src/, run the released install

**Finished**: 2026-12-16 · **Members**: 12

## Goal

This repo runs SprintBias exactly as an installed project does: `docs/` and `docs/sprintbias/` are the installed copy, all editing happens in `src/`, and `./release.sh`, run when the work is done, is the one thing that changes what runs. The SprintBias running a build is never the one being changed, the tests exercise `src/`, and other projects get only released code.

## Why

We have been building the plane while flying it: a run reloads `docs/sprintbias/` from disk while its workers edit it, so in plan 76 the run that built #968 proved other tasks with the `lib.sh` and `work.sh` #968 was editing. The person's decision, 2026-12-15. This plan runs before plan 77, so plan 77 builds in `src/`.

## Decided

- Decided: #993 depends on #991 as well as #990, because #991 rewrites every test script's framework path (test-release.sh among them) and #993's new release-manifest checks in test-release.sh build on that path instead of being rewritten after it; #991's Dependents now name #992 and #993.
- Decided: #990 stops a release while `docs/tmp/run.lock` names a live run, and an install that fails midway leaves the installed copy whole with a re-run that completes it, both in test-release.sh, because replacing the running copy mid-run is the exact failure this plan prevents.
- Decided: #991's shared setup stops with one line when `src/` lacks the framework, never falling back to the installed copy, and its full-suite run is `ship plan:78` at close, because a silent fallback would test the old code and look green.
- Decided: #992's open-task path rewrite is safe to re-run and test-no-stale-refs.sh fails on a `src/src/` path or a dev doc naming `docs/sprintbias/` as the edit place, because a prefix rewrite run twice doubles the prefix and the old rule would otherwise come back unnoticed.
- Decided: #993 treats a missing or unreadable release manifest as unreleased and leaves the project byte-identical on refusal, because a client install must fail safe.
- Decided: each member's first Done when line names the part of the Goal it delivers (#990 release is the one thing that changes what runs, #991 tests exercise src/, #992 all editing in src/, #993 other projects get only released code), because the plan reads as built when each part is proven.
- Decided: no member merged, no Signoff (human) item moved, because the four members change distinct areas and every member's Signoff already reads none.

## What changed

- #990 — release.sh installs src/ into this repo the way setup.sh installs any project: `./release.sh` now gates `src/`, bumps, and installs `src/` into this repo through setup.sh's one named entry (`sb_release_install`), stopping on a live run or a hand edit in the installed copy, with a one-time docs/ → src/ switch for a repo that has no install record yet. (docs/tasks/done/990-release-sh-installs-src-into-this-repo-the-way-set.md)
- #1010 — Fix #990: bash docs/tests/test-run-all-summary.sh fails: The release-stamp case now gives its fixture the real `setup.sh`, so `sb_release_src` can write the release manifest, and it checks that the manifest was written. (docs/tasks/done/1010-fix-990-bash-docs-tests-test-run-all-summary-sh-fa.md)
- #1009 — Fix #990: bash docs/tests/test-files-only.sh fails: The git-call guard's allow-list now clears the unreleased-src stop message in `setup.sh`, which only prints the person's `git checkout <tag>` step and runs no git. (docs/tasks/done/1009-fix-990-bash-docs-tests-test-files-only-sh-fails.md)
- #1008 — Fix #990: bash docs/tests/test-release-tag.sh fails: `./release.sh publish` downloads main's commit and tags it only when that commit's own setup.sh finds its src/ matching its src/.release-manifest; otherwise it names the differing files and the step to take. (docs/tasks/done/1008-fix-990-bash-docs-tests-test-release-tag-sh-fails.md)
- #1002 — Fix #990: bash docs/tests/test-release.sh fails: On the switch release, `release.sh` now mirrors `docs/` into `src/` before the suite gate, so the gate and its stamp fingerprint cover the code the release ships, and an edit made only in the installed copy reruns the suite. (docs/tasks/done/1002-fix-990-bash-docs-tests-test-release-sh-fails.md)
- #991 — Tests exercise src/, the code being built, not the installed copy in docs/: Every test script now copies, sources and runs the framework from `src/` through one shared path (`SB_SRC` in the new `docs/tests/lib-src.sh`), a guard script keeps it that way, and the suite's pass stamp and release build follow `src/`. (docs/tasks/done/991-tests-exercise-src-the-code-being-built-not-the-in.md)
- #1011 — Fix #991: bash docs/tests/test-tests-use-src.sh fails: The release-tag test now matches the `    sprint.sh` output line with `grep -cx` rather than an anchored regex. The anchored regex's `$` made the src/ guard treat a quoted output pattern as a path into the installed copy. (docs/tasks/done/1011-fix-991-bash-docs-tests-test-tests-use-src-sh-fail.md)
- #992 — Agents edit src/: the repo map, the change steps and open tasks name src/ paths: The dev docs now say edit `src/` and `./release.sh` installs it into `docs/`, `test-no-stale-refs.sh` enforces that (and scans `src/` instead of the installed copy), and the open tasks' Touching, Uses and References paths name `src/`. (docs/tasks/done/992-agents-edit-src-the-repo-map-the-change-steps-and.md)
- #993 — setup.sh into another project installs only released code: `release.sh` now writes `src/.release-manifest` (cksum of every src/ file) before its install gate, and `./setup.sh <project>` refuses with one line and writes nothing when src/ no longer matches it, unless `--unreleased` is given. (docs/tasks/done/993-setup-sh-into-another-project-installs-only-releas.md)
- #1006 — The curl one-liner installs the latest release, and setup.sh's unreleased refusal names a step a curl user can take: install.sh with no `SPRINT_REF` now installs the latest GitHub release (falling back to `main` with one line), and a curl install's unreleased refusal names `SPRINT_REF=<tag>` or `--unreleased` instead of `./release.sh`. (docs/tasks/done/1006-the-curl-one-liner-installs-the-latest-release-and.md)
- #997 — Tests for plan 78: Build in src/, run the released install: Every member's tests and the full suite passed on the plan as built. (docs/tasks/done/997-tests-for-plan-78-build-in-src-run-the-released-in.md)
- #1012 — Human test for plan 78: Build in src/, run the released install (docs/tasks/done/1012-human-test-for-plan-78-build-in-src-run-the-releas.md)

## Follow-ups

- #1001 — smoke-grok-spine.sh: GROK_AGENT=1 reads exec, not emit (docs/tasks/review/1001-smoke-grok-spine-sh-grok-agent-1-reads-exec-not-em.md)
