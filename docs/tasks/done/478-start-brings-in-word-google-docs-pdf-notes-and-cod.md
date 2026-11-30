# Task 478: start brings in Word, Google Docs, PDF, notes and code as project files

**Feature**: none
**Created**: 2026-10-22
**Docs**: docs/ideas/super-newb-get-started.md
**Plan**: 36
**From plan**: none
**Depends on**: 477, 620
**Dependents**: 479
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-start.sh
**Refined**: 0
**Reworked**: 0
**Touching:** sprint.sh, docs/sprintbias/scripts/start.sh, docs/sprintbias/ai/start.md, docs/sprintbias/help/start.md, docs/tests/test-start.sh, docs/sprintbias/help/_registry, docs/guides/command-matrix.md, CHANGELOG.md


## Problem

Newcomers arrive with material: Word docs, Google Docs, PDF briefs, a scratchpad
of notes, photos of a whiteboard, sample code. `start` has to take it in,
whether named on the command line or dropped in mid-session, through the
converter from task 620, and tell the AI where it landed. A machine without
`python3` must cost one line, never the session.

## Done when (automated)

- [x] `./sprint.sh start <file|folder>…` runs `import-doc.py` on every path
  before the session opens, and the session prompt names the folder it printed
  as its last line (`bash docs/tests/test-start.sh`, stub CLI logs the
  prompt; cases: one file, several files plus a folder, a name with spaces and
  parentheses such as `My Brief (final).docx`).
- [x] `./sprint.sh start` with no paths runs no intake, makes no folder, and
  opens the session as task 477 built it (`test-start.sh`).
- [x] `ai/start.md` tells the agent, when the person drops in a path
  mid-session, to run `import-doc.py --into <that folder>` (or without `--into`
  when no folder exists yet, then use the path it prints), to save pasted text
  as a `.md` file in the same folder, and to read PDF, image and folder items
  itself (`test-start.sh` greps the protocol for each).
- [x] With no working `python3` (absent from `PATH`, or a stub that exits
  non-zero), `start` copies the originals into a new
  `docs/ideas/sources/<YYYY-MM-DD-HHMM>/` folder (`-2` on a clash, as
  `import-doc.py` does), prints one line saying they were kept as-is, and the
  session opens naming that folder (`test-start.sh`, `python3` hidden
  from `PATH`, and again with a failing `python3` stub).
- [x] When intake brings in nothing (every path missing or unreadable),
  `start` prints the converter's lines, names no folder in the prompt, and
  still opens the session (`test-start.sh`).
- [x] Again and after: two `start <file>` runs in the same minute make two
  folders and the first stays byte-identical (`test-start.sh`).
- [x] `help/start.md` shows `start [file|folder…]`, the registry row's
  usage-suffix matches, and one line tells a Google Docs user how to export:
  File, Download, then Microsoft Word or Markdown (`test-start.sh`
  greps the line; `./sprint.sh validate --commands` and
  `./sprint.sh validate --docs` pass).
- [x] `bash docs/tests/run-all.sh` is green.

## Signoff (human)

- [ ] Run `./sprint.sh start` with a real Word doc and a Google Docs export,
  then drop a PDF in mid-session: the AI names what came in and uses all three
  in its first draft.

## Notes

- Decided: #478 split, the converter moved to #620 and this task keeps the
  wiring into `start`, because nine Done when items do not fit one worker
  session and the converter needs nothing from `start.sh`, so it runs beside
  #477.
- Decided: the no-`python3` fallback is a plain `mkdir` and `cp -R` in
  `start.sh` using the same folder pattern and `-2` clash rule, because a
  newcomer's files must never be lost to a missing tool, and the test pins
  the pattern to `import-doc.py`'s.
- Decided: "working `python3`" means `python3 -c 'import sys'` succeeds, not
  `command -v python3`, because a stock Mac without the developer tools has a
  `/usr/bin/python3` stub that opens an install dialog and exits non-zero.
- Decided: documents inside a folder argument stay as-is copies (as #620
  ships them) and `ai/start.md` tells the agent to read inside the folder
  itself, because a folder is most often sample code and the agent reads
  `.md`, text and code directly; converting inside folders waits for a real
  need.
- Decided: `start.sh` takes the folder from `import-doc.py`'s last line only
  when that line is an existing directory, because on exit 1 (nothing came
  in) the last line may be an error, and the prompt then says no files came in.
- Decided: the Google Docs export line lives in `help/start.md` only, not the
  manual, because `DOCUMENTATION.md` sits at its 3,900-word cap and the help
  page is where a newcomer running `start` looks.
- Decided: `validate --docs` checks help flags, not prose, so the Google Docs
  line is proved by a grep in `test-start.sh`.

## References

docs/ideas/super-newb-get-started.md
docs/tasks/review/620-import-doc-py-turns-word-odt-html-rtf-and-text-fil.md (converter interface: `--into`, last-line folder, exit 0/1, `-2` clash)
docs/tasks/review/477-start-one-front-door-from-what-you-want-to-a-first.md (start.sh, ai/start.md, help/start.md, registry row)
docs/sprintbias/scripts/import-doc.py (lands with #620)
docs/sprintbias/lib.sh (`sprintbias_run_interactive` at 7369)
docs/guides/running-tests.md (## Unit Script Contract)

## Grounding

**Sources:** `sprint.sh` (launcher: runs every command from the project root), `docs/sprintbias/help/_registry` (command catalog: `start` usage-suffix), `docs/guides/command-matrix.md` (surfaces cross-checked by `validate --commands`), `DOCUMENTATION.md` (manual; unchanged here, at its word cap), `docs/guides/running-tests.md` (unit-script contract for `test-start.sh`), `CONTRIBUTING.md` (repo map: `docs/sprintbias/` ships via ship.sh), `CLAUDE.md` (shipped files carry no dev rules)
**Standards:** `docs/sprintbias/guides/test.md` → ## Edge cases (empty, one, many, malformed; again and after; round trips for names with spaces), `docs/guides/running-tests.md` → ## Unit Script Contract (sandbox project, stub CLI, `Results:` line), `docs/sprintbias/guides/doc-style.md` (the `help/start.md` and `ai/start.md` lines), with `docs/tests/test-start.sh` (#477) the closest example for the test's stub CLI
**Terms:**
- **project map** — `docs/project.md`, pointers to where the project's knowledge lives.
**Conflicts:**
- The Done when proof `./sprint.sh validate --docs` checks help flags, not the Google Docs line → the line is proved by a grep in `test-start.sh`; `validate --docs` stays for the usage change.
- #620 leaves converting documents inside a folder to this task → decided in ## Notes: folder contents stay as-is and the agent reads them.
- `start.sh`, `ai/start.md`, `help/start.md`, the registry row and `import-doc.py` do not exist yet → built by #477 and #620, recorded in **Depends on**.
- Done when names the usage `start [file|folder…]`, but `help/_registry` is pipe-delimited, so a `|` in the usage-suffix splits the row → every surface reads `start [file or folder…]`; recorded in ### Decided.
- `sprint.sh` changes to the project root before every command, so a relative path the person typed no longer resolves → `sprint.sh` exports the caller's folder as `SPRINTBIAS_CALLER_DIR` and `start.sh` resolves paths from it.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found. Checked:
- `docs/sprintbias/scripts/start.sh`, `import-doc.py`, `ai/start.md`, `help/start.md` and `docs/tests/test-start.sh` do not exist; `help/_registry` has no `start` row.
- Prerequisites #477 (start command) and #620 (converter) sit in `next/`, READY, with the interfaces this task wires: `import-doc.py [--into DIR] <paths>…`, folder path as the last line, exit 0/1, `-2` clash suffix, folders copied as-is.
- `sprintbias_run_interactive` (`lib.sh:7369`) already routes emit, TTY and no-TTY modes, so intake runs before it in every mode.

### Remaining work
- `start.sh`: accept file and folder paths, run `import-doc.py` when `python3` works, else `mkdir` + `cp -R` into the same folder pattern with one kept-as-is line; name the folder in the prompt only when one came in.
- `ai/start.md`: mid-session drop-in (`--into`, or a fresh folder), pasted text saved as `.md`, PDF/image/folder items read directly.
- `help/start.md` usage `start [file|folder…]`, the Google Docs export line, matching registry usage-suffix.
- `docs/tests/test-start.sh` covering each Done when line, including no `python3`, a failing `python3` stub, all paths unreadable, names with spaces, and two runs in one minute.
- A CHANGELOG `### Added` bullet under `## Unreleased`.

### Questions for the developer
None — task is fully defined.

## Test log

- 2026-11-28 · re-check: prerequisite #620 was sent back (fix #697); re-run this task's tests once #697 lands

## Completed

**Summary**: `./sprint.sh start` now takes file and folder paths beside the person's words, brings them in through `import-doc.py` (or as-is copies when `python3` does not work) and names the folder in the session prompt; `ai/start.md` says how to bring in files dropped in mid-session.

Tests run: `bash docs/tests/test-start.sh` (56 passed), `bash docs/tests/test-start.sh` (37 passed), `bash docs/tests/test-import-doc.sh` (92 passed), `./sprint.sh validate --commands`, `./sprint.sh validate --docs`, `bash docs/tests/run-all.sh`. Mutation check: replacing the `python3 -c 'import sys'` probe with `command -v python3` fails 3 badpy cases.

### Decided
- Decided: fixed the no-python3 fallback no longer copies a folder that holds the sources folder (`start .`, the project itself, .git included) into itself as a hidden `.-2` folder; it skips it with the converter's own line, because both intake paths must give the same result and import-doc.py already refuses it
- Decided: an argument is a path when it exists from the caller's folder, starts with `/`, `./`, `../` or `~/`, or ends in a document or image extension (`.docx`, `.pdf`, `.png`…); every other argument stays in the person's words, because `start "a booking page for my salon"` (#477) must keep working and a mistyped `brief.docx` should be reported as missing rather than read as words.
- Consequence: the `start` usage reads `start [file or folder…]` in the help index, the help page and the command matrix, was `start [what you want]`, because `help/_registry` is pipe-delimited and `[file|folder…]` would split the row; the plain words also read the same to people and agents. The words-first form still shows in the help page's usage lines.
- Decided: `sprint.sh` exports `SPRINTBIAS_CALLER_DIR` (the folder it was run from) before changing to the project root, and `start.sh` runs `import-doc.py` and the fallback from that folder with the paths as typed, because relative paths must resolve where the person typed them and each skipped line should name the path the way they wrote it.
- Decided: the prompt names the folder in a `THEIR FILES:` line in the system prompt and, with no words given, in the opening message ("The person brought files to <folder>/"), because the system line holds for the whole session and the opening gets the AI to say what came in first.
- Decided: when every path is missing, the prompt carries `THEIR FILES: none came in` so the AI asks for the files again, because silence would leave the person thinking they had been read.
- Decided: the fallback prints one `Kept N of M as-is (no working python3 …) in <folder>` line plus one `skipped` line per missing path, because a missing path is still worth naming and the kept-as-is fact is said once.
- Decided: fixed the no-`python3` fallback copying a folder that holds the sources folder (`start .`) into itself, `.git` and all, as a hidden `.-2` folder; it now skips it with the converter's own line "it holds the folder files are copied into", because both intake paths must give the same result and a person typing `start .` to mean "my project" would otherwise get a full copy of the project inside it (`bash docs/tests/test-start.sh`, "start . skips the folder").

### Assumptions
- A real Google Docs export (`.docx` from File, Download) converts like the minimal `.docx` the test builds; the human signoff checks a real one.

### Edges found
- Paths: a name with spaces and parentheses, given relative to the caller's folder (`My Brief (final).docx` from the inbox folder).
- Paths: the launcher's `cd` to the project root broke relative paths; fixed with `SPRINTBIAS_CALLER_DIR`.
- Empty: every path missing; no folder is left behind and the session still opens.
- Again and after: two runs in one minute give `<stamp>` and `<stamp>-2`, and the first folder stays byte-identical.
- Tools: `python3` absent from `PATH`, and a `python3` stub that exits 1 (stock macOS without developer tools).
- Words: a word that happens to name an existing file in the caller's folder is taken as a path; accepted, because a person who types a file's name most likely means it.

### Files changed
- sprint.sh
- docs/sprintbias/scripts/start.sh
- docs/sprintbias/ai/start.md
- docs/sprintbias/help/start.md
- docs/sprintbias/help/_registry
- docs/guides/command-matrix.md
- docs/tests/test-start.sh
- CHANGELOG.md

**Proof**: 2026-11-18 · bash docs/tests/test-start.sh · pass

## Outcome
**Result**: review
**Reason**: built and written up; the worker session then hung waiting on a stuck suite run (exit 124). Re-checked by hand: test-start.sh 56/56, test-start.sh 37/37, validate --commands and --docs clean, run-all.sh 70/70 scripts.
**At**: 2026-11-18

**Breaker**: 9 cases tried · polish

**Polished**: 2026-11-28 · 8 fixed · 3 filed
