# Task 703: setup.sh never overwrites the SprintBias source repo, and sourcing it installs nothing

**Feature**: none
**Created**: 2026-11-28
**Docs**: none
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: bash docs/tests/test-setup-guard.sh
**Refined**: 0
**Reworked**: 0

## Problem

An agent ran `source setup.sh; pointer_block` to print one function. setup.sh is a script, so sourcing it ran the whole installer; the target prompt got no answer, defaulted to `.`, and installed the shipped `src/` over the SprintBias source repo, wiping unshipped work. The installer has to protect the source repo, be safe to source, keep DOC_STATE.md's counters on update, and install nothing when nobody names a target.

## Done when (automated)

- [x] A target shaped like the SprintBias source repo (`ship.sh`, `src/VERSION`, `src/docs/sprintbias/`), or the folder setup.sh lives in, is refused with a warning naming the folder, exit 1, and the folder is byte-for-byte unchanged (`bash docs/tests/test-setup-guard.sh`, "source repo is never an install target").
- [x] `source setup.sh` in an empty folder defines the functions, writes nothing, prints no banner, and `pointer_block` prints the versioned pointer (`bash docs/tests/test-setup-guard.sh`, "source setup.sh defines functions and installs nothing").
- [x] An update keeps DOC_STATE.md and every counter: a counter above disk stays, one below disk rises to the highest ID on disk, only the sprint_VERSION and Last Updated lines (and a raised counter) change, and a hand-written line stays (`bash docs/tests/test-setup-guard.sh`, "DOC_STATE.md keeps its counters on update").
- [x] With no argument and empty stdin or a blank answer, setup.sh asks for a path, exits 1 and writes nothing; an explicit `.` still installs (`bash docs/tests/test-setup-guard.sh`, "no answer at the target prompt installs nothing").
- [x] The fenced helper blocks still extract and pass (`bash docs/tests/test-setup-detection.sh`).

## Signoff (human)

## Notes

- Decided: every function definition moves above one sourced guard (`(return 0 2>/dev/null) && return 0`; the breaker replaced the `BASH_SOURCE` vs `$0` compare, which printed a `return` error when the script was piped to bash), because the first side effect (the stdin rebind to /dev/tty) came before most functions were defined; the fenced blocks move whole with their sentinels, so the test extraction is unchanged.
- Decided: the source-repo check runs right after the target path resolves and before anything is written, compares physical paths (`pwd -P`), and walks up from the target, so a symlinked path to the repo and any folder inside it (`./setup.sh src` rewrote the ship mirror) are caught too (breaker widened it from the repo root only).
- Decided: the refusal exits 1, because a refused install is a failure a script calling setup.sh should see.
- Decided: an empty answer at an interactive prompt also installs nothing, because "no answer" reads the same at a terminal; `./setup.sh .` is the way to install here.

## References

setup.sh
docs/tests/test-setup-guard.sh
docs/tests/test-setup-detection.sh

## Completed

**Summary**: setup.sh refuses to install into the SprintBias source repo, can be sourced safely for its functions, updates DOC_STATE.md in place without lowering a counter, and installs nothing when no target is given.

### Decided
- Decided: DOC_STATE.md is updated by `update_doc_state` (awk, temp file + mv) instead of rewriting the whole file, because the rewrite dropped any hand edits to the file's header; a missing field line is appended.
- Decided: the VERSION-missing warning prints below the guard, so sourcing prints nothing.

### Files changed
setup.sh
docs/tests/test-setup-guard.sh
CHANGELOG.md

### Edges found
- Round trips: `source setup.sh` from zsh (macOS's login shell) hit the bash check's `exit 1` and closed the caller's shell; it now returns 1 and the shell keeps running.
- Neighbors: a target inside the source repo (`./setup.sh src`, `./setup.sh docs`, or a symlink to one) passed the guard; `src` rewrote the mirror's pointer files and DOCUMENTATION.md and deleted `src/.github` workflows. The guard now walks up from the target.
- Malformed: piped to bash (`bash -s < setup.sh`), the sourced guard printed `return: can only return from a function or sourced script`; the `(return 0)` form is silent.

### Rules checked
- Each Done when case proven by a test that runs without a person — pass (docs/tests/test-setup-guard.sh:1)
- Tests set up their own data, folders and stubs; no .env, network or clock — pass (docs/tests/test-setup-guard.sh:31, HOME and AI homes sandboxed in mktemp)
- New tests come from real failures, named in the test — pass (docs/tests/test-setup-guard.sh, `# Breaker:` comments)
- Fix each known bug the change reaches — fail, fixed (setup.sh:21 zsh exit; setup.sh:153 folder inside repo)
- Edge cases: round trips, again and after, empty/one/many/malformed, neighbors — pass (test-setup-guard.sh: second update, CRLF DOC_STATE tried by hand, sourced with an argument and inside a function, zsh, symlink)
- Done when met by the landed change and **Proof** passed — pass (docs/tests/test-setup-guard.sh, test-setup-detection.sh)
- Each Decided: line holds up — fail, fixed (two Decided lines re-decided above)

**Breaker**: 14 cases tried · 3 fixed · 0 filed · $1.03

**Proof**: 2026-11-28 · bash docs/tests/test-setup-guard.sh · pass
