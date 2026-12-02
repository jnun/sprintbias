# Plan 49: The file system is the source of truth

**Created**: 2026-12-01
**Crew**: none

## Goal

The file system is the source of truth; git is the person's record, kept by hand or automated. After this plan the framework's only git use is keeping git informed of its own moves and deletes (`git mv || mv`, `git rm || rm`): it stages no new file, never commits, stashes or restores from git, and decides no state from git, so polish, history, plan think, the map check and setup read the files, not git's records, and a guard test keeps it that way. 744-749 touch disjoint files, so `work --jobs` runs them side by side with no file shared; 750 runs last and proves the whole. Git may still serve as a read-only lister of the files on disk.

## Member tasks

<!-- One "- #ID — short title" line per task; [x] means the task is in done/.
     IDs are references — resolve each against docs/tasks/*/ for location. -->

- #744 — The manual names the file system as the source of truth
- #745 — Framework commands stage no new files
- #746 — Polish saves and restores its own copies, not git's
- #747 — The project map and plan checks decide what changed from the files, not git
- #748 — History and plan think count on files, not git history
- #749 — Setup stages no new files and keeps no git backup promises
- #750 — A guard test keeps the framework's git use to moves and deletes
- #751 — Human test for plan 49

## Signoff (human)


<!--
AI: Plan guidance is in DOCUMENTATION.md → The pipeline and ./sprint.sh help plan.
A plan lists task IDs; members stay in their own lifecycle folders, and the
plan's state reads from theirs. Keep it plain text — no emoji, color, or ASCII art.
See docs/sprintbias/guides/doc-style.md
-->
