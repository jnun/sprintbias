# Task 1008: Fix #990: bash docs/tests/test-release-tag.sh fails

**Feature**: none
**Created**: 2026-12-16
**Plan**: 78
**From plan**: none
**Depends on**: none
**Found by**: agent
**Dependents**: none
**Parent**: none
**Fixes**: #990
**Crew**: none
**Tests**: bash docs/tests/test-release-tag.sh
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

`bash docs/tests/test-release-tag.sh` failed: expected `./release.sh publish` refuses to tag main's tip when that commit's src/ does not match its `src/.release-manifest` (main moved past the release commit with src/ edits), naming the step, got it creates tag and Release `v<VERSION>` on that commit, so the curl one-liner installs a tag setup.sh refuses as unreleased and its "rerun the one-liner as is" advice repeats the same refusal.. Add a case for this failure to it, then fix what it reports: the code when the code is wrong, the test when the test is wrong. It is filed on #990 because its **Tests** runs it. Its failure lines:

      expected: `./release.sh publish` refuses to tag main's tip when that commit's src/ does not match its `src/.release-manifest` (main moved past the release commit with src/ edits), naming the step
      actual: it creates tag and Release `v<VERSION>` on that commit, so the curl one-liner installs a tag setup.sh refuses as unreleased and its "rerun the one-liner as is" advice repeats the same refusal.
      found by the breaker on #1006

The breaker's probe:

```
# docs/tmp/scratch/break-1006/publish-probe.sh: a gh stub whose main holds
# VERSION 9.9.9 (untagged) and a .release-manifest that no longer matches src/.
cd "$T/repo" && PATH="$T/bin:$PATH" ./release.sh publish </dev/null
# → ✓ Published v9.9.9: tag and GitHub Release on main at sha-aft
```

## Done when (automated)

- [x] `bash docs/tests/test-release-tag.sh` passes and holds a case for this failure.

## Signoff (human)

## Notes

<!-- sb:hint  Optional: constraints, edge cases, gotchas, answered-question
     guidance that shapes how. -->

## References

docs/tasks/review/990-release-sh-installs-src-into-this-repo-the-way-set.md

## Test log

- 2026-12-16 · fix pass round 3 of plan 78: `bash docs/tests/test-release-tag.sh` failed: expected `./release.sh publish` refuses to tag main's tip when that commit's src/ does not match its `src/.release-manifest` (main moved past the release commit with src/ edits), naming the step, got it creates tag and Release `v<VERSION>` on that commit, so the curl one-liner installs a tag setup.sh refuses as unreleased and its "rerun the one-liner as is" advice repeats the same refusal.:

````
      expected: `./release.sh publish` refuses to tag main's tip when that commit's src/ does not match its `src/.release-manifest` (main moved past the release commit with src/ edits), naming the step
      actual: it creates tag and Release `v<VERSION>` on that commit, so the curl one-liner installs a tag setup.sh refuses as unreleased and its "rerun the one-liner as is" advice repeats the same refusal.
      found by the breaker on #1006

The breaker's probe:

```
# docs/tmp/scratch/break-1006/publish-probe.sh: a gh stub whose main holds
# VERSION 9.9.9 (untagged) and a .release-manifest that no longer matches src/.
cd "$T/repo" && PATH="$T/bin:$PATH" ./release.sh publish </dev/null
# → ✓ Published v9.9.9: tag and GitHub Release on main at sha-aft
```
````

<!-- sb:hint  After work only: copy these headings to column 0 (indented so an
     unworked task reads unfinished), then run ./sprint.sh proof <id> "<test>".

       ## Completed

       **Summary**: <one plain sentence: what changed>

       ### Files changed
       <one repo-relative product path per line>

       ### Decided
       - Decided: X, because Y

       ### Assumptions
       ### Doc follow-ups
-->

## Completed

**Summary**: `./release.sh publish` downloads main's commit and tags it only when that commit's own setup.sh finds its src/ matching its src/.release-manifest; otherwise it names the differing files and the step to take.

### Files changed
release.sh
docs/tests/test-release-tag.sh
CONTRIBUTING.md
docs/guides/command-matrix.md

### Decided
- Decided: the check runs the commit's own setup.sh on a GitHub tarball of that commit, because that is exactly what the curl one-liner runs on the tag.
- Decided: a commit whose setup.sh has no manifest check reads as unreleased, because the release flow writes the manifest from plan 78 on.
- Decided: `publish --dry-run` runs the check too, so the dry run says whether a real publish would go through.

### Assumptions
- `gh api` follows GitHub's tarball redirect; checked against github.com/jnun/sprintbias with `./release.sh publish --dry-run`, which downloaded main and refused it (main predates the manifest).

**Proof**: 2026-12-16 · bash docs/tests/test-release-tag.sh · pass
