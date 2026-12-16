# Task 1006: The curl one-liner installs the latest release, and setup.sh's unreleased refusal names a step a curl user can take

**Feature**: none
**Created**: 2026-12-16
**Plan**: 78
**From plan**: none
**Depends on**: none
**Found by**: agent
**Dependents**: none
**Parent**: none
**Fixes**: #993
**Crew**: none
**Tests**: bash docs/tests/test-setup-guard-update.sh, bash docs/tests/test-setup-guard.sh, bash docs/tests/test-release.sh
**Refined**: 0
**Reworked**: 0

## Problem

The GETSTARTED one-liner (`curl -fsSL https://raw.githubusercontent.com/jnun/sprintbias/main/install.sh | bash`) fetches `main`, because install.sh defaults `REF` to `main`. Since #993, setup.sh refuses a src/ that differs from `src/.release-manifest`, so every new user's install refuses whenever main carries unreleased src/ (and today, before a release commits the manifest, always). The refusal tells them "Release them with ./release.sh", a dev-only tool a user does not have, which breaks CLAUDE.md's rule that development steps stay out of what users see. Found by the breaker on #993; the fix waits on a release that commits `src/.release-manifest` and is tagged.


## Done when (automated)

- [x] With no `SPRINT_REF`, install.sh asks GitHub for the latest release, prints its tag as the Ref, and downloads that tag's archive; a stubbed `curl` first on PATH answers the lookup and serves the fixture release, and the test reads the URLs it was asked for. `bash docs/tests/test-setup-guard-update.sh`
- [x] When the lookup fails or returns no tag (stub exits non-zero; stub answers with no `tag_name`), install.sh says so in one line and installs `main`; with `SPRINT_REF` set, it makes no lookup and installs that ref. `bash docs/tests/test-setup-guard-update.sh`
- [x] An unreleased refusal run with `SPRINTBIAS_SETUP_CMD` set (the curl path) names a release ref (`SPRINT_REF=<tag>`, or the one-liner as is for the latest release) and `<cmd> --unreleased <path>`, and contains no `release.sh`; the clone path (`./setup.sh`, no `SPRINTBIAS_SETUP_CMD`) keeps naming `./release.sh`. `bash docs/tests/test-setup-guard-update.sh`
- [x] The setup guard suites stay green. `bash docs/tests/test-setup-guard.sh`, `bash docs/tests/test-release.sh`

## Signoff (human)

## Notes

- Consequence: the curl one-liner with no `SPRINT_REF` installs the latest GitHub release, was `main`, because users get released code only (#993) and `main` can carry unreleased `src/`.
- Consequence: the curl path's unreleased refusal names `SPRINT_REF=<tag>` and `--unreleased`, was "Release them with ./release.sh", because a curl user has no `release.sh` and development steps stay out of what users see (CLAUDE.md ## How we work).
- Decided: look up the tag with `curl -fsSL https://api.github.com/repos/${REPO}/releases/latest` and read `"tag_name"` with `sed`, because it needs no `gh`, `jq` or `python3` and is the release `./release.sh publish` creates.
- Decided: any lookup failure (network, rate limit, no release) falls back to `main` with one plain line, because an install that refuses at setup with a clear next step beats one that stops at the lookup.
- Decided: the clone path names a release tag to check out first (`git -C <clone> checkout <tag>`, then rerun), then `./release.sh`, then `--unreleased`, because GETSTARTED sends users to `./setup.sh` from a clone and a user's clone has tags, not a release to make; `./release.sh` stays for the maintainer. The branch keys on `SPRINTBIAS_SETUP_CMD`, which only install.sh sets. (Breaker re-decided: was "keeps naming `./release.sh`, because a clone holds it".)
- Decided: the one-liner URL in GETSTARTED stays at `main/install.sh`, because install.sh itself is the bootstrap and now picks the release; only its header comment changes.
- Hint: the fixture release at `$TMP/rel` (`lib-setup-guard.sh`, `sb_release_src`) carries a manifest; tar it as `sprintbias-<tag>/` so install.sh's archive `find` matches, and have the stub `curl` log each URL and write the tarball to its `-o` path. Run install.sh with `</dev/null` so it takes the non-tty branch.
- Hint: line 87 of the test pins the `SPRINTBIAS_SETUP_CMD` export text; keep it or update it in step.
- Live outcome rests on the person publishing a release that carries `src/.release-manifest`; until then the latest tag (v0.0.105) predates the manifest and setup refuses it as unreleased, naming `--unreleased`. That is the Signoff check.

## References

install.sh
setup.sh (unreleased refusal, near `sb_manifest_released`)
docs/tests/test-setup-guard-update.sh
docs/tests/lib-setup-guard.sh
docs/tests/lib-release-src.sh
release.sh (`run_publish`)
docs/tasks/review/993-setup-sh-into-another-project-installs-only-releas.md

## Grounding

**Touching:** install.sh, setup.sh, docs/tests/test-setup-guard-update.sh, CHANGELOG.md
**Uses:** docs/tests/lib-setup-guard.sh, docs/tests/lib-release-src.sh
**Sources:** `CONTRIBUTING.md` (repo map: `setup.sh`, `install.sh` are installer, not shipped under `src/`), `docs/guides/running-tests.md` (unit-script contract)
**Standards:** `CLAUDE.md` → ## How we work (development rules stay out of what users see); `src/docs/sprintbias/guides/doc-style.md` → ## Instructions (refusal copy names the step to take)
**Terms:**
- None.
**Conflicts:**
- `docs/project.md` **Deploy** says `./release.sh` tags, pushes and creates the GitHub Release; `release.sh` runs no git and `./release.sh publish` makes the release → the lookup targets what `publish` creates; the map line is #947's to fix.
- GETSTARTED's one-liner reads as "install from main" → install.sh's own default changes, the URL stays; no doc edit.

## Questions

**Status: READY**

### Already complete
- `install.sh` passes `--unreleased` through to setup.sh and exports `SPRINTBIAS_SETUP_CMD` with its ref (test line 87).
- `setup.sh` refuses an unreleased `src/` and already uses `SPRINTBIAS_SETUP_CMD` in its `--unreleased` hint.
- Not yet: `install.sh` defaults `REF` to `main` with no release lookup; the refusal still says "Release them with ./release.sh" on every path; no test runs install.sh.

### Remaining work
- install.sh: with no `SPRINT_REF`, look up the latest release tag; fall back to `main` with one line on failure; update the header comment.
- setup.sh: on the curl path (`SPRINTBIAS_SETUP_CMD` set), the refusal names a release ref and `--unreleased`, no `release.sh`.
- test-setup-guard-update.sh: stubbed-curl cases for lookup, fallback, pinned ref, and both refusal paths.
- CHANGELOG.md: one `### Changed` bullet under `## Unreleased`.

### Questions for the developer
None — task is fully defined.


## Test log

- 2026-12-16 · proof failed: bash docs/tests/test-setup-guard-update.sh, bash docs/tests/test-setup-guard.sh, bash docs/tests/test-release.sh · exit 127 · deterministic: the same failure in 2 runs

      bash: docs/tests/test-setup-guard-update.sh,: No such file or directory

  The breaker's own invocation (commands joined by commas, not `;`), not a code failure; the rerun with `;` passed and wrote **Proof**.

## Completed

**Summary**: install.sh with no `SPRINT_REF` now installs the latest GitHub release (falling back to `main` with one line), and a curl install's unreleased refusal names `SPRINT_REF=<tag>` or `--unreleased` instead of `./release.sh`.

Checks run: `bash docs/tests/test-setup-guard-update.sh` (53 passed), `bash docs/tests/test-setup-guard.sh` (72 passed), `bash docs/tests/test-release.sh` (117 passed).

New tests (test-setup-guard-update.sh section 11) guard: the release lookup and tag download, the fallback to `main` on a failed, tagless or unsafe-tag lookup, no lookup under `SPRINT_REF`, and both refusal paths' copy (curl: no `release.sh`; clone: `./release.sh`).

### Decided
- Consequence: the curl one-liner with no `SPRINT_REF` installs the latest GitHub release, was `main`, because users get released code only (#993) and `main` can carry unreleased `src/`.
- Consequence: the curl path's unreleased refusal names the one-liner as is (latest release), a pinned command `curl … | SPRINT_REF=<tag> bash -s -- <path>`, and `<cmd> --unreleased <path>`, was "Release them with ./release.sh", because a curl user has no `release.sh`.
- Decided: a tag holding anything but letters, digits, `.`, `_` or `-` is treated as no tag (falls back to `main`), because the tag lands in URLs and in the command setup.sh prints.
- Decided: the pinned command puts `SPRINT_REF=<tag>` before `bash`, not before `curl`, because a prefix on `curl` never reaches the `bash` that runs install.sh; install.sh's header example had that bug and now shows the working form.
- Decided: the pinned command is built from `SPRINTBIAS_SETUP_CMD` (`| bash` → `| SPRINT_REF=<tag> bash`), because setup.sh knows the repo only through it and it pastes as is.

### Edges found
- shell: `SPRINT_REF=v1 curl … | bash` sets the ref for curl only; install.sh's own header showed that form.
- input: a release tag with shell characters (`v1;touch x`) from the API now falls back to `main`.
- round trip: a user who clones SprintBias and runs `./setup.sh` (GETSTARTED's first form) on a main ahead of its release was told to run `./release.sh`, a maintainer's tool that bumps the version; the refusal now names `git -C <clone> checkout <tag>` first (fixed, setup.sh:1468, test-setup-guard-update.sh:170).
- again: `./release.sh publish` tags main's tip with no check that its src/ matches `src/.release-manifest`, so a tag can carry unreleased src/ and the one-liner's "rerun as is for the latest" repeats the same refusal (filed).

### Files changed
- install.sh
- setup.sh
- docs/tests/test-setup-guard-update.sh
- CHANGELOG.md
- docs/tests/test-release.sh (breaker: the clone refusal text)

**Proof**: 2026-12-16 · bash docs/tests/test-setup-guard-update.sh; bash docs/tests/test-setup-guard.sh; bash docs/tests/test-release.sh · pass

### Outside failures
- `bash docs/tests/test-release-tag.sh` — expected: `./release.sh publish` refuses to tag main's tip when that commit's src/ does not match its `src/.release-manifest` (main moved past the release commit with src/ edits), naming the step; actual: it creates tag and Release `v<VERSION>` on that commit, so the curl one-liner installs a tag setup.sh refuses as unreleased and its "rerun the one-liner as is" advice repeats the same refusal. → #1008
```bash
# docs/tmp/scratch/break-1006/publish-probe.sh: a gh stub whose main holds
# VERSION 9.9.9 (untagged) and a .release-manifest that no longer matches src/.
cd "$T/repo" && PATH="$T/bin:$PATH" ./release.sh publish </dev/null
# → ✓ Published v9.9.9: tag and GitHub Release on main at sha-aft
```

### Rules checked
- Done when met and **Proof** passed — pass (docs/tests/test-setup-guard-update.sh:102-171)
- Each Decided line holds up against the goals — fail, fixed: the clone refusal sent a GETSTARTED clone user to `./release.sh` (setup.sh:1468)
- Each test sets up what it needs, no network — pass (stub curl first on PATH, docs/tests/test-setup-guard-update.sh:110)
- Each check fails when the behavior breaks — pass (exact refusal text and URL log, docs/tests/test-setup-guard-update.sh:139-170)
- Each test case names the scenario it guards — pass (docs/tests/test-setup-guard-update.sh:9-12, 167)
- Existing users: what changes is written in plain words — pass (CHANGELOG.md:14)
- Trial runs and probes stay in scratch — pass (docs/tmp/scratch/break-1006/)

**Breaker**: 11 cases tried · 1 fixed · 1 filed · $1.59
