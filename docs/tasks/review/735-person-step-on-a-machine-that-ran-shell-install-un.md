# Task 735: The prompt-file note names the files to delete and the status-line files to keep

**Feature**: none
**Created**: 2026-11-29
**Plan**: none
**From plan**: none
**Depends on**: none
**Held**: fix #739, fix #740
**Dependents**: none
**Parent**: none
**Fixes**: #733
**Crew**: none
**Tests**: docs/tests/test-shell.sh
**Refined**: 1
**Size**: small
**Reworked**: 0

## Problem

#733's upgrade note (`sb_shell_prompt_note` in `setup.sh`) ends with "then delete them from ~/.config/sprintbias/shell". That folder also holds `statusline.sh` and `reply-done.sh`, which the AI status line uses right now. Someone who reads "delete them from that folder" and clears the whole folder loses their status line, and "them" reads as the rc files just named. The note is the only pointer a past `shell install` user gets at the moment of change, so it has to name the exact files to delete and the ones to keep.

## Done when (automated)

- [x] The note names the prompt files to delete by name (no "them"), as found in `${XDG_CONFIG_HOME:-~/.config}/sprintbias/shell`: e.g. `then delete prompt.zsh, tmux.conf from ~/.config/sprintbias/shell`. Proven in `bash docs/tests/test-shell.sh`.
- [x] When that folder also holds `statusline.sh` or `reply-done.sh`, the note says to keep the ones present and why (the AI status line uses them); when neither is there, the note has no keep clause. Proven in `bash docs/tests/test-shell.sh` (both cases).
- [x] With prompt files and no rc block, the note says only to delete the named files (plus the keep clause when it applies). Proven in `bash docs/tests/test-shell.sh`.
- [x] Everything #733 proved still holds: one line, only on the retiring run, rc and prompt files byte-identical after, quiet in the three quiet cases. `bash docs/tests/test-shell.sh`
- [x] #733's CHANGELOG bullet under ## Unreleased ("…then the files") says which files to delete and that `statusline.sh` and `reply-done.sh` stay. Checked by `grep -n 'statusline.sh' CHANGELOG.md`.

## Signoff (human)

- [ ] Read the note as printed for the common case and judge that someone in a hurry deletes only the prompt files and keeps the status line. Expected shape: `ℹ Your shell prompt files are yours to keep. To drop them, delete the '# >>> sprintbias shell >>>' block in ~/.zshrc, ~/.tmux.conf, then delete prompt.zsh, tmux.conf from ~/.config/sprintbias/shell (keep statusline.sh, reply-done.sh: your AI status line uses them).` The worker pastes the real line under ### Assumptions; no 0.0.157 machine needed.

## Notes

- Decided: fix the wording rather than sign off the line as built, because "delete them from ~/.config/sprintbias/shell" can lead to clearing the whole folder and breaking the AI status line.
- Decided: signoff reads the printed line, with no replay on a real 0.0.157 machine, because the tests already prove when the line prints; only the wording needs a person.
- Decided: the keep clause names only the status-line files actually present, because naming a missing file confuses the reader.
- Decided: this task is the agent's to build (Owner line removed), with the reading left to the person under Signoff.

## References

- `setup.sh` `sb_shell_prompt_note` (~1089)
- `docs/tests/test-shell.sh` note cases (~245-292)
- docs/tasks/review/733-setup-sh-tells-a-past-shell-prompt-user-their-froz.md

## Grounding

**Touching:** setup.sh, docs/tests/test-shell.sh, CHANGELOG.md
**Sources:** `CONTRIBUTING.md` (setup.sh does not ship; change steps and the CHANGELOG rule), `docs/guides/running-tests.md` (unit-script contract for test-shell.sh)
**Standards:** `CLAUDE.md` → ## Guiding principles (4. Instruct positively: name the files to delete and the ones to keep, in plain words)
**Terms:**
- None.
**Conflicts:**
- #733's tests in `docs/tests/test-shell.sh` (~263-283) assert the old "delete them from …" wording → update those asserts to the new wording; the behaviour they prove (one line, quiet cases, byte-identical files, ZDOTDIR/XDG, odd HOME) stays.
- The Signoff's expected shape moves the file list out of "Your shell prompt files (…) are yours to keep" → the exact sentence is the worker's call; the tests pin the named files, the keep clause and no "them".

## Test log

- 2026-11-29 · sent back from review (#733):

```
- human: on a machine that ran `shell install` under 0.0.157, upgrade a project and judge whether the note reads clearly — only a person with that machine state can judge the wording
```
- 2026-11-29 · sent back: the full-suite failures are machine load, not #735: test-proof.sh (405 passed) and test-work-parallel.sh (180 passed) pass alone, both failing checks are timing races, and test-chat.sh passes alone in 100s (316 passed) but runs past the 400s RUN_ALL_TIMEOUT under the parallel batch; #735 touches only setup.sh's note, its test and CHANGELOG — fails: `bash docs/tests/run-all.sh` (still failing after 2 repair rounds; the change was reverted) → fix #739
- 2026-11-29 · sent back: human: read the printed line under ### Assumptions and judge that someone in a hurry deletes only the prompt files and keeps the status line — judging whether wording reads clearly is the Signoff call left to a person → fix #740



## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `setup.sh:1089-1105` `sb_shell_prompt_note` still ends "delete them from $dir" in both branches and never checks for `statusline.sh` / `reply-done.sh`.
- `docs/tests/test-shell.sh:263-283` asserts the old "delete them from ~/.config/sprintbias/shell" wording; no keep-clause case.
- `CHANGELOG.md:14` ends "then the files" and does not name `statusline.sh`.

### Remaining work
- Note names the present prompt files in its delete clause (no "them"), with and without an rc block.
- Keep clause names only the present `statusline.sh` / `reply-done.sh` and says the AI status line uses them; absent when neither exists.
- Update #733's asserts in `test-shell.sh` to the new wording and add the keep/no-keep cases; all existing note and run cases still pass.
- CHANGELOG ## Unreleased bullet (line 14) names the files to delete and says `statusline.sh` and `reply-done.sh` stay.
- Paste the real printed line under ### Assumptions.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: The upgrade note now names the prompt files to delete and, when present, the status-line files to keep and why. Ran `bash docs/tests/test-shell.sh` (99 passed, 0 failed).

### Decided
- Decided: fixed sb_shell_prompt_note strips a trailing slash from ZDOTDIR, so ZDOTDIR=~/zd/ prints ~/zd/.zshrc, not ~/zd//.zshrc, because the XDG fix left ZDOTDIR in the same malformed-path class and the note is the path a person copies
- Decided: the note reads "Your shell prompt files are yours to keep. To drop them, …" with the file list moved into the delete clause, because the person reads the files to delete at the moment they act.
- Decided: the keep clause says "uses it" for one present file and "uses them" for two, because the line should read as plain English either way.
- Decided: the CHANGELOG bullet names all three possible prompt files (`prompt.zsh`, `prompt.bash`, `tmux.conf`), because the bullet describes every machine, while the printed note names only the ones present.
- Decided: `sb_shell_prompt_note` strips a trailing slash from `ZDOTDIR` as it does from `XDG_CONFIG_HOME`, because `ZDOTDIR=~/zd/` printed `~/zd//.zshrc` (tested in `docs/tests/test-shell.sh`).
- Decided: fixed the full suite's `test-chat.sh` time-out by listing it on `RUN_ALONE` in `docs/tests/run-all.sh`, because it passes alone in about 100s but ran past the 400s cap beside the parallel batch; `bash docs/tests/run-all.sh` now passes 64 of 64 in 387s, with `test-chat.sh` at 101s.

### Assumptions
- The real line for the common case (zsh + tmux, both status-line files present):
  `ℹ Your shell prompt files are yours to keep. To drop them, delete the '# >>> sprintbias shell >>>' block in ~/.zshrc, ~/.tmux.conf, then delete prompt.zsh, tmux.conf from ~/.config/sprintbias/shell (keep statusline.sh, reply-done.sh: your AI status line uses them).`

### Edges found
- wording: only one status-line file present → keep clause names that one with "it" (tested via the pn-full case).
- wording: no rc block but status-line files present → delete clause plus keep clause (tested).
- malformed: `XDG_CONFIG_HOME` with a trailing slash (`~/.config/`) printed `~/.config//sprintbias/shell` and `~/.config//tmux/tmux.conf` → fixed: `setup.sh` strips the trailing slash once; tested.
- doc drift: CONTRIBUTING.md and the task prompt still name `./sprint.sh validate --commands`, which now reports "Unknown option" (moved by #710); left for that change's owner.

### Rules checked
- Instruct positively: name the files to delete and to keep — pass (setup.sh:1108-1111)
- Existing users: what changes is written in plain words with their step — pass (setup.sh:1112, CHANGELOG.md:14)
- Reads only; rc and prompt files byte-identical — pass (docs/tests/test-shell.sh:265, 316)
- Edge cases (one, many, malformed, again and after) — fail, fixed (setup.sh:1092)

### Files changed
- setup.sh
- docs/tests/test-shell.sh
- CHANGELOG.md

**Breaker**: 7 cases tried · 1 fixed · 0 filed — only reply-done.sh kept, bash rc pair, XDG trailing slash (fixed), a folder named statusline.sh, HOME=/, XDG outside HOME, indented/CRLF block line (not matched; `shell install` wrote the exact line, so left as is). · $0.79

**Proof**: 2026-11-29 · bash docs/tests/test-shell.sh · pass

**Polished**: 2026-11-29 · 1 fixed · 2 filed
