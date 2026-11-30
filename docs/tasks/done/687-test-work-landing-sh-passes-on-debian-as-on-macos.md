# Task 687: test-work-landing.sh passes on Debian as on macOS

**Feature**: none
**Created**: 2026-11-27
**Docs**: none
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-work-landing.sh
**Refined**: 0
**Reworked**: 0

## Problem

In a Debian container, the landing-steps test fails four checks: `work` prints
no landing step lines (Proof, Checks, Breaker, Audit, Excellence), sequential
or parallel, and the "nothing to audit" line is missing. The same script
passes on macOS. Linux is where most users' servers and CI run, so a landing
report that only shows on macOS hides what `work` did.

## Done when (automated)

- [x] `bash docs/tests/test-work-landing.sh` reports 0 failed on macOS
  (`bash docs/tests/test-work-landing.sh`).
- [x] The same script reports 0 failed in the C locale on macOS, the byte-wise
  matching Debian's default POSIX locale gives
  (`LC_ALL=C bash docs/tests/test-work-landing.sh`).
- [x] The same script reports 0 failed in `debian:bookworm-slim`, run by the
  Linux recipe in `docs/guides/running-tests.md` with this script in place of
  `run-all.sh` (`bash docs/tests/test-work-landing.sh`).
- [x] In the C locale, a polish line that starts with a mark (`✗ Can't scope
  this task's changes — nothing to audit.`) reaches the Audit step line without
  its mark, and a `✓ Code audit passed` or `⚠ Code audit completed with
  warnings` line still reads pass or findings, as in a UTF-8 locale
  (`LC_ALL=C bash docs/tests/test-work-landing.sh`).

## Signoff (human)

None — a machine proves everything.

## Notes

- Failing checks (2026-11-25, `debian:bookworm-slim`, then in
  `test-work-resume.sh` before #656 moved Test 8 out): order got '';
  format expected 5 step lines, got 0; parallel order got ''; missing
  `· Audit: skipped — Can't scope this task's changes`.
- Cause, reproduced 2026-11-27 in `debian:bookworm-slim` (156 passed, 4
  failed) and on macOS with `LC_ALL=C`: the container runs the POSIX locale, so
  bash and grep match byte by byte, and a bracket of multibyte marks
  (`[✓⚠·]`, `[✗⚠?]`) matches one byte, never a whole 3-byte mark. Two places:
  - `docs/tests/test-work-landing.sh:625` — `STEPRE='^  [✓⚠·] …'` finds no
    step line, so order, format and parallel read empty (a test bug; the
    lines are printed, the `has` checks on them pass).
  - `docs/sprintbias/scripts/work.sh:1735` and `:1743` (`_step_audit`) — the
    grep bracket `[✓⚠?] (Code|Read-only) audit` and the strip
    `${end#[✗⚠?] }` miss in the C locale, so the Audit line reads
    `skipped — ✗ Can't scope …` and a `✓`/`⚠` audit verdict line is not found
    (a product bug: users' servers and CI often run a C locale).
- Decided: write each mark match as an alternation or one strip per mark
  (`(✓|⚠|·)`, `${end#✗ }`), not a multibyte bracket, and never force a UTF-8
  locale, because a C or POSIX locale is common on Linux servers and CI and a
  UTF-8 locale may not be installed there.
- Decided: fix the product code when the cause is there, and the test only when
  the test itself is locale-bound, because users run `work` on Linux.
- Decided: change only where it breaks under `LC_ALL=C`, because the
  2026-11-25 Debian run flagged only this script. A scan finds no live
  multibyte mark bracket left in other suite scripts or in `docs/sprintbias/`
  product code (comments may still name the bad form).

## References

docs/tests/test-work-landing.sh
docs/sprintbias/scripts/work.sh
docs/guides/running-tests.md
docs/sprintbias/scripts/polish.sh

## Grounding

**Sources:** `docs/guides/running-tests.md` (test ladder, ## Linux Before a Release recipe), `CLAUDE.md` (agent instructions, ## Human-owned actions)
**Standards:** `docs/guides/running-tests.md` → ## Linux Before a Release, the suite passes in the Debian container as on macOS; `docs/project.md` → **Language**, Bash runs on macOS and Linux
**Terms:**
- None.
**Conflicts:**
- None found.
**Touching:** docs/sprintbias/scripts/work.sh, docs/tests/test-work-landing.sh

## Questions

**Status: READY**

### Already complete
- None — no matching implementation found. Checked: the step lines are printed
  (the `has` checks on `✓ Checks: pass — 1 passed` and the Breaker line pass in
  Debian); only the bracket matches fail.

### Remaining work
- `work.sh` `_step_audit` (lines 1735, 1743): find and strip the `✓`/`✗`/`⚠`/`?`
  marks with no multibyte bracket, so the C locale reads the same as UTF-8.
- `test-work-landing.sh` `STEPRE` (line 625): match the step marks without a
  multibyte bracket.
- Run the script plain, under `LC_ALL=C`, and in the Debian recipe; each reports
  0 failed.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: Landing step mark matches in `work.sh` `_step_audit` and the landing test's `STEPRE` use alternation / one strip per mark, so a C or POSIX locale finds the same Audit and step lines as UTF-8.

### Decided
- Decided: fixed proof and history one-line error paths by holding the EXIT help hint to a terminal (stderr is a TTY), because a script reading the error expects one line; a person at a terminal still gets the hint on every failed command.
- Decided: fixed Linux guide and Known edges now name the C/POSIX locale mark-bracket trap, and the Decided that claimed other suite scripts still held those brackets was corrected,, because the guide only mentioned set -u and a scan finds no live mark bracket left in those scripts
- Decided: write each mark match as an alternation or one strip per mark (`(✓|⚠|·)`, `${end#"✗ "}`), not a multibyte bracket, and never force a UTF-8 locale, because a C or POSIX locale is common on Linux servers and CI and a UTF-8 locale may not be installed there.
- Decided: fix the product code when the cause is there, and the test only when the test itself is locale-bound, because users run `work` on Linux.
- Decided: leave other suite scripts alone this task, because the 2026-11-25 Debian run flagged only this script and a scan finds no live multibyte mark bracket left in them.
- Decided: fixed the Linux test guide and the project Known edges so they name the C/POSIX locale class, because the guide only mentioned `set -u` and a Decided that claimed other suite scripts still held multibyte brackets was wrong.

### Files changed
- docs/sprintbias/scripts/work.sh
- docs/tests/test-work-landing.sh
- CHANGELOG.md
- docs/guides/running-tests.md
- docs/project.md
- sprint.sh

### Tests
- `bash docs/tests/test-work-landing.sh` → Results: 195 passed, 0 failed
- `LC_ALL=C bash docs/tests/test-work-landing.sh` → Results: 195 passed, 0 failed
- `debian:bookworm-slim` (Linux Before a Release recipe, this script) → Results: 160 passed, 0 failed (macOS-only `ps -E` cases skip)

### Edges found
none — the alternation / one-strip-per-mark fix held for every polish audit mark under `LC_ALL=C` (✗ skip, ✓ pass, ⚠ findings, ? unclear, aborted), for STEPRE's three step marks, and for empty / mark-without-space.

### Rules checked
- Round trips (locales / platforms): C and UTF-8 find the same Audit and step lines — pass (docs/sprintbias/scripts/work.sh:1737, docs/tests/test-work-landing.sh:644, :814)
- Empty, one, many, malformed: empty log and mark-without-space miss; each real polish line classifies — pass (docs/tests/test-work-landing.sh:814)
- Neighbors: STEPRE still counts pass and findings Audit lines; plan-member and no-audit paths untouched — pass (docs/tests/test-work-landing.sh:707, :880, :886)
- Linux Before a Release: the script passes under `LC_ALL=C` as on a UTF-8 macOS locale; the guide names the C/POSIX locale class — pass (docs/guides/running-tests.md:93-99, Done when)
- Each Decided holds up: alternation not bracket, fix product then test, leave other suite scripts alone (none still hold a live mark bracket) — pass (work.sh:1735-1747, test-work-landing.sh:642-644, :896)
- Prove each Done when without a person — pass (docs/tests/test-work-landing.sh, including pass/findings under C that Done when named)

**Breaker**: 20 cases tried · 0 fixed · 0 filed · $0.42

**Proof**: 2026-11-27 · bash docs/tests/test-work-landing.sh · pass

**Polished**: 2026-11-27 · 2 fixed · 0 filed
