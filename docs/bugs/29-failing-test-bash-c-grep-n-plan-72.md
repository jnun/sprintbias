# Bug 29: Failing test: bash -c 'grep -n "\ (plan 72)

**Severity:** MEDIUM
**Created**: 2026-12-13
**Fix task**: #943

## Problem

`bash -c 'grep -n "\` failed: expected no output (polish is retired, #911), got CLAUDE.md:20 lists `polish` among the interface words in Guiding principles 3 (CLAUDE.md is gitignored, so test-no-stale-refs.sh never scans it). at plan 72's fix pass, and no member of the plan owns it. Fix task #943 fixes it; this report stays open until that fix lands.

Its failure lines:

      expected: no output (polish is retired, #911)
      actual: CLAUDE.md:20 lists `polish` among the interface words in Guiding principles 3 (CLAUDE.md is gitignored, so test-no-stale-refs.sh never scans it).
      found by the breaker on #928

## Steps to reproduce

1. From the project root, run `bash -c 'grep -n "\`.
2. Read the failure lines it prints.

## Success criteria

- [ ] `bash -c 'grep -n "\` passes on every run.

## Notes

