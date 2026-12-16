# Task 993: setup.sh into another project installs only released code

**Feature**: none
**Created**: 2026-12-15
**Plan**: 78
**From plan**: none
**Depends on**: 990, 991
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-release.sh, bash docs/tests/test-release-tag.sh, bash docs/tests/test-setup-guard.sh, bash docs/tests/test-setup-guard-update.sh, bash docs/tests/test-setup-detection.sh, bash docs/tests/test-start.sh
**Refined**: 0
**Reworked**: 0

## Problem

SprintBias builds itself, and today the copy it runs is the copy it edits: `./sprint.sh` runs `docs/sprintbias/`, the workers edit `docs/sprintbias/`, and `release.sh` mirrors `docs/` into `src/`. A run reloads those files from disk all along (each look-again round's `work.sh`, every proof's `proof.sh` and `lib.sh`, plan start, the breaker, the CLI wrappers), so in plan 76 the run that built #968 proved #964 and #976 with the `lib.sh` and `work.sh` #968 was editing. The person's decision (2026-12-15): this repo runs SprintBias exactly as an installed project does, `docs/` and `docs/sprintbias/` being the installed copy; all editing happens in `src/`; `./release.sh`, run when the work is done, is the one thing that changes the installed copy.

Under the new model `src/` holds work in progress between releases, so `./setup.sh ../mindoverlabs` would install unreleased code into a client project.

## Done when (automated)

- [x] Goal, other projects get only released code: `release.sh` records each release's file manifest (the relative path and hash of every file under `src/` that `setup.sh` installs, the manifest itself left out) in `src/.release-manifest`, written before its install gate runs; `./setup.sh <project>` compares `src/` with it and, when `src/` has changes since the last release (a file changed, added or removed), prints one line naming the release command and the `--unreleased` flag, exits non-zero and leaves the project byte-identical. With `--unreleased` (before or after the path, as `--force` takes) it installs as today. `bash docs/tests/test-release.sh`
- [x] Fails safe: a `src/` with no manifest (before the first release that writes one) or a manifest that does not parse reads as unreleased, with the same line. `bash docs/tests/test-release.sh`
- [x] The manifest never installs: `src/.release-manifest` is in setup.sh's skip list, and an installed project holds no copy of it. `bash docs/tests/test-release.sh`
- [x] An install from a clean `src/` (no changes since its release) runs as today with no extra line, and a re-run of setup.sh on a project updates it as before; the source folder `sb_release_src` builds carries a manifest of its own files, so every setup test installs without the flag. `bash docs/tests/test-setup-guard-update.sh`, `bash docs/tests/test-setup-guard.sh`, `bash docs/tests/test-release-tag.sh`

## Signoff (human)

None — the scripts prove it.

## Notes

- Decided: refuse with a named flag rather than warn and install, because installing half-built code into a client project is the failure this guards; the flag keeps a deliberate trial possible.
- Decided: the scripts that run setup.sh's start (setup-guard, setup-guard-update, setup-detection, start) join **Tests**, because the new check runs before every install they make.
- Decided: depends on #991 too, because #991 rewrites test-release.sh's framework path and this task's checks build on it.
- Consequence: `./setup.sh <project>` gains an `--unreleased` flag and refuses to install from a `src/` changed since its release, was install whatever `src/` holds, because under plan 78 `src/` holds work in progress between releases.
- Decided: the manifest is `src/.release-manifest`, a hidden file beside `src/.gitignore.template`, because it describes `src/` and travels with it in a GitHub tag archive; setup.sh skips it like the other metadata files.
- Decided: hashes come from `cksum` (POSIX, on every macOS and Linux host, no git needed), because setup.sh runs from a curl download where git may be absent, and the check guards against accidental drift, not tampering.
- Decided: `sb_release_src` in `docs/tests/lib-release-src.sh` writes the manifest for the folder it builds, through the same function release.sh uses, because that folder stands in for a release and every setup test installs from it.
- Decided: the check runs after the target path and source-repo checks and before any write, beside the live-run check, so a refusal writes nothing.
- `install.sh` (the curl bootstrap) installs from a GitHub tag, whose committed `src/.release-manifest` matches its `src/`, and needs no change; its `@main` fallback refuses when `main` holds unreleased `src/` changes, which is the intended result.
- Source: the person's decision, 2026-12-15.

## References

release.sh (its distribution manifest and install gate)
setup.sh (argument parsing near `--force`, the live-run check, `SKIP_FILES`, the src/ walk)
docs/tests/lib-release-src.sh (`sb_release_src`)
install.sh (tag archive, `@main` fallback)
docs/tasks/next/990-release-sh-installs-src-into-this-repo-the-way-set.md (creates test-release.sh)

## Grounding

**Touching:** release.sh, setup.sh, install.sh, docs/tests/lib-release-src.sh, docs/tests/test-release.sh, docs/tests/test-github-sync.sh, CHANGELOG.md
**Uses:** docs/tests/lib-setup-guard.sh, install.sh, src/
**Sources:** `CONTRIBUTING.md` (repo map and change steps; step 5 names `./setup.sh <project>`), `docs/guides/running-tests.md` (test ladder)
**Standards:** None — no design calls beyond the flag, which follows setup.sh's existing `--force` form.
**Terms:**
- None.
**Conflicts:**
- `docs/tests/test-release.sh` does not exist yet; #990 creates it → this task adds its cases there after #990 lands (Depends on 990).
- `sb_release_src` builds its folder from `docs/sprintbias/` today and #991 moves it to `src/` → this task adds the manifest write after #991 lands (Depends on 991).
- CONTRIBUTING.md step 5 says `./setup.sh <project>` tries the new version anywhere, true only after a release → Doc follow-up for #992's CONTRIBUTING pass: name `--unreleased` for a trial of unreleased `src/`.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `release.sh`: its "Distribution manifest" (line 46) is the mirror path list, not a per-file hash record; nothing writes `src/.release-manifest`.
- `setup.sh`: parses only `--force` (line ~1205); no released/unreleased check; `SKIP_FILES` (line 1509) has no manifest entry.
- `docs/tests/test-release.sh` does not exist (#990 creates it); `sb_release_src` writes no manifest.

### Remaining work
- One shared function writes and checks the manifest (path + `cksum` of each installable `src/` file); `release.sh` writes it before the install gate.
- `setup.sh`: `--unreleased` flag; refuse with one line and a non-zero exit, before any write, on a changed, missing or unreadable manifest; skip the manifest at install.
- `sb_release_src` writes the manifest for its folder.
- test-release.sh cases: clean install, changed/added/removed file refused byte-identical, missing and corrupt manifest refused, `--unreleased` installs, manifest absent from the installed project.
- `setup.sh` usage header and a CHANGELOG bullet.

### Questions for the developer
None — task is fully defined.

## Test log

- 2026-12-16 · re-check: prerequisite #990 was sent back (fix #1008); re-run this task's tests once #1008 lands
- 2026-12-16 · re-check: prerequisite #990 was sent back (fix #1009); re-run this task's tests once #1009 lands
- 2026-12-16 · re-check: prerequisite #990 was sent back (fix #1010); re-run this task's tests once #1010 lands
- 2026-12-16 · re-check: prerequisite #991 was sent back (fix #1011); re-run this task's tests once #1011 lands




## Completed

**Summary**: `release.sh` now writes `src/.release-manifest` (cksum of every src/ file) before its install gate, and `./setup.sh <project>` refuses with one line and writes nothing when src/ no longer matches it, unless `--unreleased` is given.

### Decided
- Consequence: `./setup.sh <project>` gains an `--unreleased` flag and refuses to install from a `src/` changed since its release, was install whatever `src/` holds, because under plan 78 `src/` holds work in progress between releases.
- Consequence: `install.sh` forwards `--unreleased` to setup.sh as it forwards `--force`, was install.sh treating it as the target path, because the refusal line names `<install command> --unreleased <path>` and a curl user must be able to run it; this departs from the task note that install.sh needs no change.
- Decided: the manifest functions (`sb_manifest_sums`, `sb_manifest_write`, `sb_manifest_released`) live in setup.sh beside `sb_release_sums`, because setup.sh runs alone from a curl download; release.sh and `sb_release_src` call them by sourcing setup.sh (release.sh's `sb_setup`).
- Decided: the manifest covers every file under src/ except itself, bytecode, `.DS_Store` and `docs/sprintbias/tmp/` (so `VERSION`, `.gitignore.template` and `.github/` count), because each of those changes what an install lays down; tmp/ and bytecode are generated, as in `sb_release_fingerprint`.
- Decided: release.sh writes the manifest before the install gate and puts the previous one back when the gate, the second live-run check, Ctrl-C or a kill stops the release before the bump (`MANIFEST_PENDING`, read by install_gate's traps), then rewrites it after the bump, because the bump changes `src/VERSION` and a stopped release must leave src/ reading as it did. (Breaker: was the gate and the live-run check only; a kill during the install gate left unreleased src/ reading as released.)
- Decided: `src/.release-manifest` joins release.sh's `SHIP_MUST_TRACK`, because a tag archive without it makes every curl install refuse.
- Decided: a parse check needs the header line and one or more `cksum size path` lines, because anything else is not a manifest release.sh wrote.
- Decided: the dry run's install-gate line names the manifest write in parentheses, keeping its `Install gate: would install` wording, which test-release-tag.sh matches.
- Decided: `src/DOCUMENTATION.md` stays as written, because projects install released tags and the refusal line itself names the flag; the manual would carry the flag at context cost for a case agents rarely meet.

### Edges found
- Path form: a `TMPDIR` ending in `/` gives `T//dir`, and setup.sh's resolved target differs; the test resolves its project root with `pwd`.
- Test reach: `test-github-sync.sh` ran this repo's `setup.sh` from its unreleased src/ and would refuse; it now installs from `sb_release_src`.
- Stopped release: the run-during-gates stop leaves the previous manifest in place (test-release.sh section 6).
- Again and after: a release killed (Ctrl-C, TERM) during its install gate left the new manifest, so `./setup.sh <client>` installed unreleased src/ with no flag; install_gate's traps now restore it (test-release.sh section 9).
- Round trips: the refusal printed the project path unquoted, so for `my app` the pasted command installed nowhere (exit 1); the path is now `printf %q`-quoted (test-release.sh section 9).
- Round trips: the GETSTARTED one-liner fetches `main` (install.sh `REF` defaults to `main`, not a tag), so any push of unreleased src/ to main, or this setup.sh on main before a release commits `src/.release-manifest`, makes every new curl install refuse and tell the user to run `./release.sh` (filed as #1006).

### Tests
- `bash docs/tests/test-release.sh` — 117 passed (114, plus the breaker's 3). New section 9 guards: the manifest is written, lists `VERSION`, leaves itself out, is skipped at install and git-trackable; a clean src/ installs and re-runs; a changed, added or removed file, a missing manifest, a non-manifest and a bad line each refuse with the one line and a byte-identical project; `--unreleased` before or after the path installs and copies no manifest; a release of changed src/ passes its install gate (manifest written first) and then installs without the flag; a bumped release covers the new `VERSION`. Section 6 now guards the manifest restore on a stopped release.
- `bash docs/tests/test-release-tag.sh` 66 passed; `test-setup-guard.sh` 72; `test-setup-guard-update.sh` 25; `test-setup-detection.sh` 238; `test-start.sh` 183.
- Neighbors on changed code: `test-github-sync.sh` 155, `test-upgrade-layout.sh` 42, `test-files-only.sh` 67, `test-shell.sh` 103, `test-commands.sh` green, `test-tests-use-src.sh` 27 — all pass.

### Doc follow-ups
- `CONTRIBUTING.md` — step 5 says `./setup.sh <project>` tries the new version anywhere; true after a release. Name `./setup.sh --unreleased <project>` for a trial of unreleased src/ (for #992's CONTRIBUTING pass).
- `docs/guides/running-tests.md` — `sb_release_src` now writes a release manifest; a test that runs `setup.sh` into a project installs from `sb_release_src`, never from this repo's own `setup.sh`, which refuses until src/ is released.

### Rules checked
- Prove each Done when with the fewest, fastest checks — pass (docs/tests/test-release.sh:273)
- Each check fails when the behavior breaks — pass; the two new breaker checks fail on the unfixed code (docs/tests/test-release.sh:354)
- Each test case names the failure it guards — pass (docs/tests/test-release.sh:349, :357)
- Each test sets up its own data, no network or clock — pass (docs/tests/test-release.sh:278)
- Trial runs go in the scratch folder — pass (docs/tmp/scratch/break-993/)
- Record each call as a Decided: line — pass (docs/tasks/doing/993-setup-sh-into-another-project-installs-only-releas.md, ### Decided)
- Each Decided: line holds up against the project's goals — fail, fixed (release.sh:385 restore now also on Ctrl-C/kill)
- Keep each source of truth in step — pass; CONTRIBUTING and running-tests gaps listed as Doc follow-ups
- Development rules stay in development files (no `release.sh` named to users) — fail → #1006 (setup.sh:1460 refusal names ./release.sh to curl users of the `main` one-liner, install.sh:38)
- Leave changes you did not make as they are — pass; the `--force` line keeps its form (setup.sh:1452)

**Breaker**: 17 cases tried · 2 fixed · 1 filed · $1.75

### Files changed
- setup.sh
- release.sh
- install.sh
- docs/tests/lib-release-src.sh
- docs/tests/test-release.sh
- docs/tests/test-github-sync.sh
- CHANGELOG.md

**Proof**: 2026-12-16 · bash docs/tests/test-release.sh; bash docs/tests/test-release-tag.sh; bash docs/tests/test-setup-guard.sh; bash docs/tests/test-setup-guard-update.sh; bash docs/tests/test-setup-detection.sh; bash docs/tests/test-start.sh · pass
