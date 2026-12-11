# Task 830: Profile check flags an adopted guide older than its standard

**Feature**: none
**Created**: 2026-12-10
**Plan**: 59
**From plan**: none
**Depends on**: 829
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-profile.sh
**Refined**: 0
**Reworked**: 0

## Problem

A project that adopted a standard owns a copy, and each SprintBias update can bring a newer version of that standard. The developer should hear when the standard behind their guide has moved on, so they can review the change and keep or merge it.

## Done when (automated)

- [x] `./sprint.sh profile check` prints one line for each `From:` line in `docs/guides/*.md` whose standard carries a later `Updated:` date, naming the guide and the standard; `bash docs/tests/test-profile.sh` covers a newer, an equal, and a missing standard, a guide without a `From:` line, a malformed date, and CRLF line endings.
- [x] The note leaves the check's exit status as it was, so a map that is current still exits 0; `bash docs/tests/test-profile.sh`.
- [x] A profile refresh receives the same lines in its drift block, so the session offers to review the changed rules; `bash docs/tests/test-profile.sh` checks the rendered update prompt.
- [x] `help/profile.md` adds the stale-standard note to its profile check list; `bash docs/tests/test-docs.sh`.

## Signoff (human)

## Notes

- No AI: a date compare of two lines. A guide without a From: line is the team's own and is left alone.
- Decided: one helper in profile.sh, beside sprintbias_rule_coverage, finds stale standards, and both profile check and the profile refresh prompt call it, because one rule feeds both readers and both live in profile.sh (work and plan start never call it, so lib.sh stays as is).
- Decided: profile check prints the stale-standard lines whether or not the map check passes, after the map lines and beside the rule coverage line, because they are information about the guides, not the map.
- Decided: the helper reads `From: <path>, Updated <YYYY-MM-DD>` (the form #829's Adopt routine writes, with or without a list bullet) and the standard's `Updated: <YYYY-MM-DD>` header line, strips a trailing CR from both, and compares the ISO dates as strings, because ISO dates sort as text and no date tool is needed.
- Decided: work and plan start stay silent about stale standards, because their map check is silent when current and a standard update is a review the person schedules, not a blocker.
- Decided: a From: line naming a standard that no longer ships prints one line saying so, and an unreadable date is skipped, because the check must never crash on a hand-edited guide.

## References

docs/sprintbias/scripts/profile.sh
docs/sprintbias/help/profile.md
docs/sprintbias/standards/_index.md

## Grounding

**Touching:** docs/sprintbias/scripts/profile.sh, docs/sprintbias/help/profile.md, docs/tests/test-profile.sh, CHANGELOG.md
**Uses:** docs/sprintbias/lib.sh, docs/sprintbias/standards/_index.md
**Sources:** `DOCUMENTATION.md` (product manual; profile check behavior), `docs/sprintbias/help/_registry` (command catalog; profile check keeps its entry, no new flag), `docs/guides/running-tests.md` (how the change is proved), `CLAUDE.md` (shipped files carry general best practice only)
**Standards:** `docs/sprintbias/standards/_index.md` → ## Shape (the Header's `Updated:` line) and ## Use Refresh row (compare each copied rule with the standard's Updated date); `docs/sprintbias/guides/doc-style.md`, the help wording; `docs/sprintbias/guides/build.md` → ## Docs in step
**Terms:**
- None.
**Conflicts:**
- The task's first Decided named a lib.sh helper "like sprintbias_rule_coverage", but sprintbias_rule_coverage lives in profile.sh, and both readers are in profile.sh → the helper goes in profile.sh beside it (Decided in ## Notes).
- `docs/tests/test-profile.sh` setup copies only lib.sh and cli/ → the test writes its own fixture standards and guides in the temp project, so it never depends on the shipped standards' dates.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `docs/sprintbias/scripts/profile.sh` `check` branch prints the map check and `sprintbias_rule_coverage`; nothing reads `From:` lines in `docs/guides/`.
- The update-mode `_drift_block` in profile.sh carries only `sprintbias_profile_check` output.
- `help/profile.md` lists four profile check flags; no stale-standard line.
- Standards carry `Updated: YYYY-MM-DD` on line 5 (for example `docs/sprintbias/standards/auth/README.md`); the `From:` line form comes from #829, still in next/.

### Remaining work
- Add the stale-standard helper to profile.sh and call it from the `check` branch on both exit paths, leaving the exit code to the map check.
- Append its lines to the update-mode drift block so the refresh offers to review the changed rules.
- Extend `docs/tests/test-profile.sh` with fixture guides and standards: newer, equal, missing standard, no `From:` line, malformed date, CRLF; exit 0 on a current map with a stale guide; the rendered update prompt.
- Add the line to `help/profile.md`'s profile check list and one `### Added` bullet to `CHANGELOG.md`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `profile check` and the profile refresh prompt now name each adopted guide whose standard carries a later Updated: date, through one helper in profile.sh. Tests run: `bash docs/tests/test-profile.sh` (268 passed), `bash docs/tests/test-docs.sh`, `bash docs/tests/test-commands.sh`, and `./sprint.sh profile check` on this repo.

### Decided
- Decided: fixed sprintbias_stale_standards reads a From: line dressed as markdown (whole line in backticks, > quote, emphasis, + bullet, lower-case updated, closing period), because ## Adopt shows the line in backticks and a guide that copied it as written never got its stale line
- Decided: `sprintbias_stale_standards` sits in profile.sh beside `sprintbias_rule_coverage`; profile check calls it on both exit paths after the coverage line, and the exit code stays the map check's, because the lines are information about the guides.
- Decided: the From: parse accepts an optional list bullet, an optional backticked path and an optional colon after Updated, and requires an ISO date; any other date on either side is skipped, because a hand-edited guide must never crash the check.
- Decided: the line reads `▸ Standard updated: <guide> copied <standard> from <date>; it is now <date> — review the changed rules`, and a missing standard reads `▸ Standard gone: <guide> names <standard>, which no longer ships`, matching the ▸ form of the other check lines.
- Decided: a refresh with a "Standard updated" line adds one instruction (show what changed, offer merge or keep, set the From: date to the standard's either way) and widens the write rule to the guide that line names, because the session cannot offer a merge it is not allowed to write; with nothing stale the prompt stays as it was.
- Decided: the From: parse also reads a line dressed as markdown (whole line in backticks, a `>` quote, emphasis, a `+` bullet, lower-case updated, a closing period), because ## Adopt shows the line in backticks and an agent that copied it as written got no stale line, silently.

### Edges found
- format: CRLF in both the guide and the standard reads the same dates as LF.
- input: malformed date in the guide ("last week") or in the standard ("someday") is skipped silently.
- state: a From: line naming a standard folder that no longer ships prints one "Standard gone" line.

### New tests guard
- Test 21 guards the check: newer, equal, missing, no From:, malformed (both sides), CRLF; one line per stale/gone From:; exit 0 on a current map and exit 1 on a failing map, with the lines in both. Removing the call from profile check fails 4 assertions.
- Test 21 (polish) guards the dressed From: forms (backticks, quote, emphasis, lower case with a period) and that prose mentioning From: is no From: line; the old parser fails 4 of them.
- Test 22 guards the refresh prompt: stale and gone lines in the drift block, the merge-or-keep offer and the widened write rule, and neither when nothing is stale.

### Files changed
- docs/sprintbias/scripts/profile.sh
- docs/sprintbias/help/profile.md
- docs/tests/test-profile.sh
- CHANGELOG.md

**Proof**: 2026-12-10 · bash docs/tests/test-profile.sh · pass

**Breaker**: 17 cases tried · polish

**Polished**: 2026-12-10 · 11 fixed · 0 filed
