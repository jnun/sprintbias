# Task 737: AI passes on a large plan finish their job instead of stopping at the turn limit

**Feature**: none
**Created**: 2026-11-29
**Plan**: 52
**From plan**: none
**Depends on**: 738
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-session-handoff.sh
**Refined**: 0
**Reworked**: 0

## Problem

An AI pass can hit its turn limit mid-job. Its files stay half edited. A person then finishes the job by hand. Every AI pass should finish what it starts.

## Done when (automated)

- [ ] A pass that hits its turn limit resumes from its saved work and finishes. It resumes at most twice. This holds in every command that runs AI passes. `bash docs/tests/test-session-handoff.sh`
- [ ] A pass that still cannot finish prints one line naming the work left. The next run picks it up. `bash docs/tests/test-session-handoff.sh`
- [ ] The Cost line counts a resume as part of its pass, not as a rerun. `bash docs/tests/test-session-handoff.sh`

## Signoff (human)

## Notes

## References

docs/sprintbias/lib.sh
docs/guides/provider-reality.md

