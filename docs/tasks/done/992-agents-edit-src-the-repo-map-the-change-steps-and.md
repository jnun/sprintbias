# Task 992: Agents edit src/: the repo map, the change steps and open tasks name src/ paths

**Feature**: none
**Created**: 2026-12-15
**Plan**: 78
**From plan**: none
**Depends on**: 990, 991
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-no-stale-refs.sh, bash docs/tests/test-validate-tasks.sh
**Refined**: 0
**Reworked**: 0

## Problem

SprintBias builds itself, and today the copy it runs is the copy it edits: `./sprint.sh` runs `docs/sprintbias/`, the workers edit `docs/sprintbias/`, and `release.sh` mirrors `docs/` into `src/`. A run reloads those files from disk all along (each look-again round's `work.sh`, every proof's `proof.sh` and `lib.sh`, plan start, the breaker, the CLI wrappers), so in plan 76 the run that built #968 proved #964 and #976 with the `lib.sh` and `work.sh` #968 was editing. The person's decision (2026-12-15): this repo runs SprintBias exactly as an installed project does, `docs/` and `docs/sprintbias/` being the installed copy; all editing happens in `src/`; `./release.sh`, run when the work is done, is the one thing that changes the installed copy.

Every development rule and every open task still says to edit `docs/sprintbias/`: CLAUDE.md, CONTRIBUTING.md (the repo map and ## Making a change step 1, "Edit the live file: under docs/"), `docs/guides/`, and the **Touching:**, **Uses:** and References paths of open tasks such as plan 77's.

## Done when (automated)

- [x] Goal, all editing happens in `src/`: CLAUDE.md and CONTRIBUTING.md say it once each: edit `src/`; `./release.sh` installs it into `docs/`; `docs/sprintbias/`, the root `sprint.sh`, `DOCUMENTATION.md`, `GETSTARTED.md` and the templates are the installed copy, changed only by a release. CONTRIBUTING's flow diagram and "How a change reaches users" read `src/ ──./release.sh──▶ docs/` (this repo) and `src/ ──./setup.sh──▶` (a user's project); the repo map's Ships column and ## Making a change step 1 read the same way. `bash docs/tests/test-no-stale-refs.sh`
- [x] `test-no-stale-refs.sh` gains a check that fails on a dev doc (CLAUDE.md, CONTRIBUTING.md, `docs/project.md`, `docs/guides/`) naming `docs/sprintbias/` (or `docs/`) as the place to edit, and its old "reversed source-of-truth" check (`src/ is (the )?source of truth|edit in src`) and the header comment calling `src/` a mirror regenerated from `docs/sprintbias` are retired, so the suite enforces the new rule and no longer the old one. Each new check is proved on a probe line that trips it. `bash docs/tests/test-no-stale-refs.sh`
- [x] Every open task (backlog/, next/, doing/) has its **Touching:**, **Uses:** and References paths under the shipped tree rewritten from `docs/sprintbias/…` (and the root shipped files) to `src/…`, by one shell pass whose list goes under ## Completed: `docs/sprintbias/X` → `src/docs/sprintbias/X`, `docs/<folder>/.TEMPLATE-*` → `src/docs/<folder>/.TEMPLATE-*`, and a bare root `sprint.sh`, `DOCUMENTATION.md`, `GETSTARTED.md` → `src/…`; `docs/sprintbias.conf`, `.local.conf`, `.state`, `docs/tests/`, `docs/guides/` and the task, plan and history folders stay as written. review/, done/ and history stay as written, and every open task still validates. The pass is safe to re-run: a second run changes no file, and no open task names a `src/src/` path (`test-no-stale-refs.sh` checks it). `bash docs/sprintbias/scripts/validate-tasks.sh`, `bash docs/tests/test-no-stale-refs.sh`
- [x] `docs/guides/` (running-tests, command-matrix, provider-reality: KK-07 reads edit `src/` → `./release.sh` → `docs/`, and its file table names `src/docs/sprintbias/…`) and `docs/project.md` (**Structure**, **New code goes**, **Build**) name `src/` as the place to edit and test. `bash docs/tests/test-no-stale-refs.sh`

## Signoff (human)

None — the scripts prove it.

## Notes

- Decided: rewrite open tasks by shell, because the change is a path prefix and every open task needs it before its worker reads it.
- Decided: the path rewrite maps `docs/sprintbias/` to `src/docs/sprintbias/` (the real layout of `src/`), matching only a `docs/sprintbias/` not already preceded by `src/`, because that anchor is what makes a second run a no-op.
- Decided: `docs/project.md` joins this task's dev docs, because its **New code goes** line tells every worker to put code in `docs/sprintbias/` and the map is a source of truth every task reads first; the rest of its drift stays with #947.
- Decided: README.md line 113 ("Don't edit `docs/sprintbias/`") stays, because it already says the installed copy is not the edit place.
- Decided: the old "edit in src" check in `test-no-stale-refs.sh` is retired, not inverted in place, because it guards the rule this plan reverses; the new check guards the new rule.
- Decided: rewriting other open tasks' files is not a code conflict, because they are task text the shell reads, not shared code; this task runs after #990 and #991 so their own Touching lines are already written against `src/`.
- Source: the person's decision, 2026-12-15.

## References

CLAUDE.md, CONTRIBUTING.md (repo map, ## Making a change)
docs/guides/running-tests.md, docs/guides/command-matrix.md, docs/guides/provider-reality.md
docs/project.md (Structure, New code goes, Build)
docs/tests/test-no-stale-refs.sh
docs/plans/78-build-in-src-run-the-released-install.md (## Decided)

## Grounding

**Touching:** CLAUDE.md, CONTRIBUTING.md, docs/project.md, docs/guides/running-tests.md, docs/guides/command-matrix.md, docs/guides/provider-reality.md, docs/tests/test-no-stale-refs.sh, open task files under docs/tasks/backlog/, docs/tasks/next/ and docs/tasks/doing/
**Uses:** src/docs/sprintbias/scripts/validate-tasks.sh, docs/tests/test-validate-tasks.sh, release.sh (the install direction #990 sets)

**Sources:** `CLAUDE.md` (development rules, shipped-file rule), `CONTRIBUTING.md` (repo map, change steps), `docs/project.md` (Structure, New code goes, Build), `docs/guides/running-tests.md` (test ladder), `docs/guides/command-matrix.md`, `docs/guides/provider-reality.md` (KK-07, file table)
**Standards:** `docs/sprintbias/guides/doc-style.md` → ## Instructions (state the edit place positively, once); `docs/guides/running-tests.md` → unit-script contract (the new check's PASS/FAIL lines)
**Terms:**
- None.
**Conflicts:**
- `test-no-stale-refs.sh` (lines 164-168) fails on "edit in src", the exact rule this task writes → retire that check and its header comment in the same change.
- CLAUDE.md line 7 calls `docs/sprintbias/`, `DOCUMENTATION.md`, `sprint.sh` "the product source you edit", and CONTRIBUTING's diagram runs `docs/ → src/` → rewrite both to edit `src/`, released into `docs/`.
- `docs/project.md` **New code goes** names `docs/sprintbias/` as where code goes and #947 owns the map's drift → this task updates the edit-place lines; the rest stays with #947.
- `docs/guides/running-tests.md` is also in #991's Touching → this task depends on #991 and edits after it lands.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- CLAUDE.md line 7 and CONTRIBUTING.md lines 19-28, 41, 57 still name `docs/` as the edit place and `src/` as the mirror.
- `docs/project.md` lines 11, 12, 19 still put new code in `docs/sprintbias/`.
- `docs/guides/provider-reality.md` KK-07 and its file table (lines 256-264) name `docs/sprintbias/…`.
- `test-no-stale-refs.sh` still fails on "edit in src" (lines 164-168) and has no `src/src/` or edit-place check.
- 20 open task files under backlog/ and next/ name `docs/sprintbias/` paths; doing/ is empty.

### Remaining work
- Rewrite CLAUDE.md and CONTRIBUTING.md (diagram, repo map, step 1) to edit `src/`, released into `docs/`.
- Update `docs/project.md` edit-place lines and the three guides.
- In `test-no-stale-refs.sh`: retire the "edit in src" check; add the dev-doc edit-place check and the open-task `src/src/` check, each proved on a probe.
- Run the anchored, re-runnable path rewrite over backlog/ and next/ task files; list them under ## Completed; validate.

### Questions for the developer
None — task is fully defined.

## Test log

- 2026-12-16 · re-check: prerequisite #990 was sent back (fix #1008); re-run this task's tests once #1008 lands
- 2026-12-16 · re-check: prerequisite #990 was sent back (fix #1009); re-run this task's tests once #1009 lands
- 2026-12-16 · re-check: prerequisite #990 was sent back (fix #1010); re-run this task's tests once #1010 lands
- 2026-12-16 · re-check: prerequisite #991 was sent back (fix #1011); re-run this task's tests once #1011 lands




## Completed

**Summary**: The dev docs now say edit `src/` and `./release.sh` installs it into `docs/`, `test-no-stale-refs.sh` enforces that (and scans `src/` instead of the installed copy), and the open tasks' Touching, Uses and References paths name `src/`.

### Decided
- Decided: CLAUDE.md ## Human-owned actions stays as written, including its "edited and tested under `docs/`" line, because the session rules keep that section human-owned; the new edit-place check allows that one exact line until the person changes it (### Doc follow-ups).
- Decided: `docs/guides/running-tests.md` changes only its ## Fresh Install description (the release now installs into this repo; the gates run before any change), because its rules and Check: lines stay as written; #991 had already written its src/ paragraph.
- Decided: `test-no-stale-refs.sh` now scans `src/` and drops the installed copy (`docs/sprintbias/`, root `sprint.sh`, `DOCUMENTATION.md`, `GETSTARTED.md`), because `src/` is what people edit and what ships, so a stale reference is caught before a release instead of after it.
- Decided: the edit-place check reads one Perl regex (was one grep -E regex; changed by the breaker) over CLAUDE.md, CONTRIBUTING.md, `docs/project.md` and `docs/guides/*.md`: its edit branch needs an edit/change verb that reaches `docs/` with no `src/` in between and no "don't", "not" or "never" before it, proved first on eleven probe lines (each old phrasing this task removed, plus "Make your change in `docs/sprintbias/scripts/`") and six lines it must pass (`src/` forms, `docs/sprintbias.local.conf`, "Edit in `src/`, then release into `docs/`", "Don't edit `docs/sprintbias/`"), because the grep form failed correct lines and missed a "change" line, and a check that cannot fail proves nothing.
- Decided: `test-no-stale-refs.sh` carries `# sb:tests-installed-copy` (added by the breaker), because it names the installed copy's paths only as text (its scan exclusion and the old dev-doc lines its probes quote) and #991's guard read those as loads; every shipped-file check in it reads `src/`.
- Decided: the `src/src/` check needs a path character after `src/src/`, because this task's own text names the bare form `src/src/` as a word.
- Decided: the path rewrite also covers doing/ (this task's own **Uses:** line), as Done when names it; Problem, Notes and Done when text stay as written, because those describe history and Tests commands run the installed copy.
- Decided: **Tests** names only `docs/tests/` scripts (`test-no-stale-refs.sh`, `test-validate-tasks.sh`), because the proof accepts entries under a test root only; `bash docs/sprintbias/scripts/validate-tasks.sh` stays a check run by hand (below), and `test-validate-tasks.sh` covers the script.
- Decided: no CHANGELOG bullet, because only development docs, a dev test and our own task files changed; nothing under `src/` changed.

### Rewrite pass
One run of `docs/tmp/scratch/992/rewrite.py` (python3 -I) over backlog/, next/ and doing/, on `**Touching:**` and `**Uses:**` lines and the ## References section, outside fences: `docs/sprintbias/` → `src/docs/sprintbias/`, `docs/<folder>/.TEMPLATE-` → `src/docs/<folder>/.TEMPLATE-`, a bare `sprint.sh`, `DOCUMENTATION.md`, `GETSTARTED.md` → `src/…`; each pattern skips a path preceded by a word character, `/`, `.` or `-`, so `src/…`, `./sprint.sh` and `docs/sprintbias.conf` are left alone. A second run changed no file. Files changed:
- `docs/tasks/backlog/897-fast-mode-checks-the-tests-keep-their-data-apart-b.md`
- `docs/tasks/backlog/898-fast-mode-holds-tasks-apart-on-shared-code-only-an.md`
- `docs/tasks/backlog/900-the-pointer-check-honors-a-guide-s-note-that-its-p.md`
- `docs/tasks/backlog/901-profile-check-names-a-stack-layer-with-no-line-and.md`
- `docs/tasks/backlog/903-the-policy-audit-proposes-a-verdict-for-each-gap.md`
- `docs/tasks/backlog/923-grok-headless-sessions-deny-commit-push-and-whole.md`
- `docs/tasks/backlog/949-ship-plan-n-yes-closes-the-plan-without-the-y-n-pr.md`
- `docs/tasks/backlog/977-a-flaky-test-outside-the-plan-s-own-files-no-longe.md`
- `docs/tasks/backlog/979-a-change-that-touches-only-test-files-gets-a-short.md`
- `docs/tasks/backlog/981-plan-start-runs-its-readiness-reviews-in-parallel.md`
- `docs/tasks/backlog/983-the-new-files-check-holds-a-task-only-for-files-it.md`
- `docs/tasks/backlog/984-a-batch-of-tasks-built-in-one-session-gets-one-bre.md`
- `docs/tasks/backlog/988-the-breaker-s-load-trials-run-inside-a-time-budget.md`
- `docs/tasks/backlog/989-a-plan-s-test-task-runs-its-member-commands-in-par.md`
- `docs/tasks/doing/992-agents-edit-src-the-repo-map-the-change-steps-and.md`

### Checks run
- `bash docs/tests/test-no-stale-refs.sh` — 44 passed, 0 failed (new: the edit-place probes, the dev-doc edit-place scan, the `src/src/` probes, the open-task `src/src/` scan).
- The edit-place regex run over the HEAD copies of CONTRIBUTING.md, `docs/project.md`, provider-reality.md and command-matrix.md flags each old edit-place line (diagram, "is live", "mirrors `docs/`", step 1, Structure, New code goes, KK-07, the release row).
- `bash docs/sprintbias/scripts/validate-tasks.sh` — all task files valid.
- `bash docs/tests/test-validate-tasks.sh` — 250 passed, 0 failed.
- Rewrite re-run: no file changed; no open task names `src/docs/sprintbias.`, `src/docs/tests` or `src/docs/guides`.

### New tests guard
- "the edit-place check trips on each old phrasing and passes the src/ forms": the check itself can fail (a dev doc sending a worker to edit the running copy, the plan 76 failure).
- "dev docs name src/ as the place to edit": a dev doc telling workers to edit `docs/sprintbias/` comes back.
- "the src/src/ check trips on a doubled prefix" and "no open task names a src/src/ path": a prefix rewrite run twice.

### Edges found
- Again and after: a second run of a prefix rewrite doubles `src/`; the lookbehind on `/` makes it a no-op, and the `src/src/` scan catches a doubled path.
- Neighbors: `./sprint.sh` commands and `docs/sprintbias.conf` / `.local.conf` sit next to shipped paths in the same lines; the lookbehind and the `/` anchor keep them as written.
- Round trips: the old diagram put two spaces before `──`, and step 1's `**` sits between `docs/`` and "is live"; the regex allows both.

- Neighbors (breaker): the change made `bash docs/tests/test-tests-use-src.sh` fail on six lines of `test-no-stale-refs.sh` (its scan exclusion, the edit-place regex and four probe strings); fixed with the guard's `# sb:tests-installed-copy` mark and a reason.
- Round trips (breaker): the edit-place check failed correct dev-doc lines "Edit in `src/`, then release into `docs/`." and "Don't edit `docs/sprintbias/`" (README's own wording), and passed "Make your change in `docs/sprintbias/scripts/`"; fixed in the regex, each now a probe.

### Doc follow-ups
- `CLAUDE.md` ## Human-owned actions — "Your part ends once you have edited and tested under `docs/`" should read under `src/` (and `docs/` for tests and tasks); it is human-owned, so it stays, and `test-no-stale-refs.sh` allows that exact line until it changes (drop the allowance then).
- `docs/project.md` — **Deploy** still says `release.sh` mirrors `docs/` → `src/` and commits, tags and pushes; **Language**, **Patterns** and **Error handling** name `docs/sprintbias/` paths (#947).
- `README.md` line 113 ("Don't edit `docs/sprintbias/`") already holds, as ## Notes decided.

### Files changed
- CLAUDE.md
- CONTRIBUTING.md
- docs/project.md
- docs/guides/running-tests.md
- docs/guides/command-matrix.md
- docs/guides/provider-reality.md
- docs/tests/test-no-stale-refs.sh
- docs/tasks/backlog/897-fast-mode-checks-the-tests-keep-their-data-apart-b.md
- docs/tasks/backlog/898-fast-mode-holds-tasks-apart-on-shared-code-only-an.md
- docs/tasks/backlog/900-the-pointer-check-honors-a-guide-s-note-that-its-p.md
- docs/tasks/backlog/901-profile-check-names-a-stack-layer-with-no-line-and.md
- docs/tasks/backlog/903-the-policy-audit-proposes-a-verdict-for-each-gap.md
- docs/tasks/backlog/923-grok-headless-sessions-deny-commit-push-and-whole.md
- docs/tasks/backlog/949-ship-plan-n-yes-closes-the-plan-without-the-y-n-pr.md
- docs/tasks/backlog/977-a-flaky-test-outside-the-plan-s-own-files-no-longe.md
- docs/tasks/backlog/979-a-change-that-touches-only-test-files-gets-a-short.md
- docs/tasks/backlog/981-plan-start-runs-its-readiness-reviews-in-parallel.md
- docs/tasks/backlog/983-the-new-files-check-holds-a-task-only-for-files-it.md
- docs/tasks/backlog/984-a-batch-of-tasks-built-in-one-session-gets-one-bre.md
- docs/tasks/backlog/988-the-breaker-s-load-trials-run-inside-a-time-budget.md
- docs/tasks/backlog/989-a-plan-s-test-task-runs-its-member-commands-in-par.md
- docs/tasks/doing/992-agents-edit-src-the-repo-map-the-change-steps-and.md

### Rules checked
- Each check fails when the behavior it proves breaks — fail, fixed (docs/tests/test-no-stale-refs.sh:183: probes now include the false-hit and missed forms)
- Each test case names the failure it guards — pass (docs/tests/test-no-stale-refs.sh:175, :233)
- Trial runs and scratch scripts go in docs/tmp/ — pass (docs/tmp/scratch/992/rewrite.py)
- A new test runs in seconds — pass (test-no-stale-refs.sh, ~2s)
- Neighbors: other code reading the same data still works — fail, fixed (docs/tests/test-no-stale-refs.sh:18, test-tests-use-src.sh green)
- Again and after: run twice — pass (rewrite.py --dry-run changes no file; docs/tests/test-no-stale-refs.sh src/src/ scan)
- Each Decided: line holds up — fail, fixed (edit-place Decided line rewritten)
- Done when met and **Proof**: passed — pass (**Proof** line)

**Breaker**: 18 cases tried · 2 fixed · 0 filed · $1.29

**Proof**: 2026-12-16 · bash docs/tests/test-no-stale-refs.sh; bash docs/tests/test-validate-tasks.sh; bash docs/tests/test-tests-use-src.sh · pass
