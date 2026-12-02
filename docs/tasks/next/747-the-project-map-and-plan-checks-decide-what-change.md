# Task 747: The project map and plan checks decide what changed from the files, not git

**Feature**: none
**Created**: 2026-12-01
**Plan**: 49
**From plan**: none
**Depends on**: none
**Dependents**: 750, 756
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-profile.sh, docs/tests/test-human-test.sh, docs/tests/test-docs.sh
**Refined**: 0
**Reworked**: 0

## Problem

Two checks decide state from git history. The project map's **Checked:** stamp carries a commit (`@ sha`), and the staleness check runs `git diff <sha>` to find what changed since. A plan's human test asks `git log -p` whether a reworded sign-off check once sat in a member's task file before it swaps the old line. Without commits, or with commits behind the files, both read wrong, and the map's prompt sends agents to `git diff` to see changed code. The file system is the source of truth; git is the person's record, kept by hand or automated. The framework keeps git informed of its own moves and deletes (`git mv SRC DEST || mv SRC DEST`, `git rm PATH || rm PATH`) and does nothing else in git: it never stages a new file, commits, stashes, restores from git, or decides state from git, so it never makes a mess of the person's work or trusts a narrator that can be behind the files.

## Done when (automated)

- [ ] `**Checked:**` carries a content fingerprint in place of the commit (`2026-12-01 @ <cksum>`), taken over what the staleness check watches: the manifest and CI files it names today, the paths the map lists outside ## Code, ## Commands and ## Known edges, and the names of top-level docs (the map itself left out). The check recomputes it and reads stale on a mismatch. It gives the same verdict with git, without git, and in a fresh copy of the folder; an old stamp carrying a commit reads stale once; a stamp with a date only stays silent, as today (`bash docs/tests/test-profile.sh`)
- [ ] The fingerprint in the stamp covers the paths the finished map lists: `profile` and crew setup write the stamp after the session writes the map, so a fresh `profile` run checks clean (`bash docs/tests/test-profile.sh`)
- [ ] The staleness cases in `docs/tests/test-profile.sh` (#450 `CLAUDE.md#invariants`, Test 11 "the map never flags itself", a new top-level doc flagged) run with no `git init` or commit and still pass; a case with a `.git` folder present gives the same verdict (`bash docs/tests/test-profile.sh`)
- [ ] `_sprintbias_was_member_check` is gone: in a plan's human test, a stale line tagged `#ID:` (or `#ID assumed:`) is the framework's copy and is swapped for its member's new wording; untagged lines are the person's and stay. The `git init` and `commit` steps leave sections 9 and 9b of `docs/tests/test-human-test.sh`; the person-rewords case (#85) writes the person's line untagged and keeps it; the #42 reworded-tag case and the no-git case (#86) now expect one swapped line (`bash docs/tests/test-human-test.sh`)
- [ ] The breaker prompt (`sprintbias_break_rule`, ~850) says "read them", not "git diff on those files", and `help/profile.md` describes the stamp as a date and a fingerprint of the files the map tracks (`bash docs/tests/test-profile.sh`, `bash docs/tests/test-docs.sh`)
- [ ] `grep -n "git " docs/sprintbias/lib.sh` shows no git call left in `sprintbias_map_checked_line`, the staleness check, or the human-test refresh

## Signoff (human)

## Notes

- Decided: the stamp holds a content fingerprint, not a time, because file times reset on every clone and checkout and would read every fresh copy as stale.
- Decided: the stale message reads "Project map may be out of date — files it tracks changed since <date> — refresh: ./sprint.sh profile" without naming files, because one fingerprint cannot say which file changed and the refresh re-scans them all anyway.
- Decided: a stamp with no fingerprint (date only) gets no staleness check, because hand-written and older maps carry one and every existing test map relies on it.
- Decided: manifests count at the project root and in the folders the map lists, and CI files at their fixed paths (`.github/workflows/`, `.gitlab-ci.yml`, `.circleci/`), because a whole-tree walk reaches `node_modules` and vendored code and makes the check slow; it stays a no-AI check run before every `work`.
- Decided: the fingerprint is `cksum` over a sorted list of path plus content (`LC_ALL=C`), because it is POSIX, fast, and gives the same value on every copy of the same files.
- Consequence: a line in a plan's human test tagged with a member id (`#12:`) is kept in step with that member and is replaced when the member rewords it, was kept when a person had reworded it, because the tag marks the framework's copy; a person's own check goes in untagged.

## References

- docs/sprintbias/lib.sh (`sprintbias_break_rule` ~850, `sprintbias_map_checked_line` ~1450, listed paths ~1625, staleness ~1655-1695, human-test swap ~4890, `_sprintbias_was_member_check` ~4917)
- docs/sprintbias/scripts/profile.sh (`_CHECKED_LINE` ~162, map format ~230), docs/sprintbias/scripts/crew.sh (~951)
- docs/sprintbias/help/profile.md (~26)
- docs/tests/test-profile.sh (#450 ~535-550, Test 11 ~560-590), docs/tests/test-human-test.sh (~220, sections 9 and 9b ~385-470)

## Grounding

**Touching:** docs/sprintbias/lib.sh, docs/sprintbias/scripts/profile.sh, docs/sprintbias/scripts/crew.sh, docs/sprintbias/help/profile.md, docs/tests/test-profile.sh, docs/tests/test-human-test.sh
**Sources:** `docs/project.md` (the project map and its **Checked:** stamp), `docs/sprintbias/lib.sh` (map method, staleness check, human-test refresh), `docs/sprintbias/help/profile.md` (profile command help), `docs/plans/49-the-files-are-the-source-of-truth.md` (the plan goal: the files are the source of truth)
**Standards:** `docs/plans/49-the-files-are-the-source-of-truth.md` → ## Goal (git use limited to moves and deletes; no state from git), `docs/sprintbias/guides/doc-style.md` (help text wording)
**Terms:**
- None.
**Conflicts:**
- `docs/tests/test-human-test.sh` ~220 asserts "a reworded check is added beside its tag, never in place of the old one" and the no-git case (#86) expects two lines; the tag rule replaces both → those cases are rewritten to expect one swapped line, as Done when says.
- `profile.sh` computes `_CHECKED_LINE` before the session writes the map, but the fingerprint covers the paths the map lists → the shell writes the stamp after the session, as Done when says.
- `help/profile.md` says "date @ commit stamp" → updated in this task.
- This repo's own `docs/project.md` stamp carries a commit (`@ 591fc0e`) and will read stale once after the change → expected; a `./sprint.sh profile` refresh restamps it.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `sprintbias_map_checked_line` (lib.sh ~1450) still stamps `@ <git HEAD>`; the staleness check (~1660) runs `git diff`/`git ls-files` against that commit.
- `_sprintbias_was_member_check` (~4917) still reads `git log -p`, called from the human-test swap (~4897).
- The breaker prompt (~850) still says "git diff on those files"; `help/profile.md` ~26 says "date @ commit stamp".
- The tests in `test-profile.sh` (#450, Test 11) and `test-human-test.sh` (9, 9b) still `git init` and commit.

### Remaining work
- Fingerprint stamp: compute it over the watched files, write it after the map exists (profile.sh, crew.sh), and recompute it in the check; drop the git calls.
- Delete `_sprintbias_was_member_check`; a tagged stale line swaps, untagged stays.
- Reword the breaker prompt and `help/profile.md`.
- Rewrite the affected test cases without git; add with-git, no-git, old-commit-stamp and date-only cases.

### Questions for the developer
None — task is fully defined.

