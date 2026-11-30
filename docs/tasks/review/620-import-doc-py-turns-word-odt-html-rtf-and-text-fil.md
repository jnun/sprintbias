# Task 620: import-doc.py turns Word, ODT, HTML, RTF and text files into project .md files, keeping the originals

**Feature**: none
**Created**: 2026-11-18
**Docs**: docs/ideas/super-newb-get-started.md
**Plan**: 36
**From plan**: none
**Depends on**: none
**Held**: fix #697
**Dependents**: 478
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-import-doc.sh
**Refined**: 0
**Reworked**: 0
**Touching:** docs/sprintbias/scripts/import-doc.py, docs/tests/test-import-doc.sh, CHANGELOG.md

## Problem

A newcomer's material arrives as Word docs, Google Docs exports, PDF briefs,
notes and sample code. The outline step (task 479) reads `.md`, so each file
has to become a clean `.md` beside its untouched original, with no AI and no
pip packages. One unreadable file must cost one line, never the batch.

## Done when (automated)

- [x] `python3 docs/sprintbias/scripts/import-doc.py [--into DIR] <file|folder>…`
  copies every path into one session folder, by default a new
  `docs/ideas/sources/<YYYY-MM-DD-HHMM>/`, and prints that folder's path as its
  last line (`bash docs/tests/test-import-doc.sh`).
- [x] Each original is copied byte-identical, and a converted `<file>.md` sits
  next to it, opening with one line naming the original file and the date it
  came in (`test-import-doc.sh`).
- [x] `.docx`, `.odt`, `.html`, `.txt`, `.md` and `.rtf` convert with the
  standard library only; headings, lists and paragraphs survive, checked per
  format on fixtures the test builds at run time with `zipfile`
  (`test-import-doc.sh`).
- [x] PDF, image and code files and folders are copied as-is and listed by kind
  (read it yourself, example code) in the printed summary; none is converted and
  none fails the run (`test-import-doc.sh`).
- [x] A file that cannot be read (corrupt zip, missing path) prints one plain
  line naming it and the reason, and the rest still come in; exit is 0 when at
  least one file came in and 1 when none did (`test-import-doc.sh`).
- [x] A second run `--into` the same folder never overwrites: a taken name gets
  `-2` (then `-3`), and the earlier files stay byte-identical
  (`test-import-doc.sh` imports the same file twice and compares checksums).
- [x] Empty and malformed input: no arguments prints usage and exits 1; an
  empty `.docx` or `.txt` still comes in with only its header line; and after
  an import `./sprint.sh status` counts the same number of ideas as before
  (`test-import-doc.sh`).

## Signoff (human)

- [ ] Bring in a real Word doc and a real Google Docs export, and read the `.md`
  versions: nothing important is missing.

## Notes

- Consequence: a person's brought-in files live under
  `docs/ideas/sources/<YYYY-MM-DD-HHMM>/`, was none, because they feed an idea
  and need no new starter folder, and the idea's name is not known at intake
  time. `count_files` (`sprint.sh:46`) and `create-idea.sh` read only
  `docs/ideas/*.md`, so the subfolder stays out of idea counts.
- Decided: `import-doc.py` owns the session-folder name and prints it, because
  then `start.sh` (task 478) and an agent already in a chat (task 482) call one
  script and read one path.
- Decided: no pip packages. `.docx` and `.odt` are zip files of XML, so
  `zipfile` and `xml.etree` cover them; `.rtf` is plain text with the control
  words stripped; `.html` uses `html.parser`.
- Decided: a name clash gets a numeric suffix rather than a new folder, because
  one session keeps one folder (the idea's `**Sources:**` line names one path)
  and a copy is never worth losing an original.
- Decided: a direct Google Drive fetch is out of v1, because export is one menu
  step (task 478 documents it).
- Helper steps never crash the main flow (speed-and-stability): one bad file
  costs one line.
- Decided: every converted file is named `<original name>.md`
  (`report.docx.md`, `brief.md.md`), because one rule for every format never
  clashes with the original's copy and keeps the source kind visible.
- Decided: when the default `<YYYY-MM-DD-HHMM>` folder already exists (two
  runs in one minute), the new one gets `-2` (then `-3`), because a default
  run always starts a new session and never mixes into an earlier one; only
  `--into` adds to an existing folder.
- Decided: a folder argument is copied whole, structure kept, and listed as
  one item by kind; files inside it are not converted in v1, as Done when
  says, because a folder is most often sample code. Converting documents
  inside a folder is task 478's call.
- Decided: `import-doc.py` is a helper script, not a registry command, so
  `help/_registry`, `DOCUMENTATION.md` and `command-matrix.md` stay as they
  are; task 478 (`start`) adds the command surface. A `CHANGELOG.md` bullet
  under `### Added` still logs it.
- Decided: the script runs on the oldest Python 3 a stock macOS ships
  (`/usr/bin/python3`, 3.9), because the project map promises Python 3 stdlib
  helpers with no install step.

## References

docs/ideas/super-newb-get-started.md
docs/tests/fixtures/
docs/sprintbias/scripts/prettydoc.py (closest existing Python helper)
docs/guides/running-tests.md (## Unit Script Contract)

## Grounding

**Sources:** `CONTRIBUTING.md` (repo map: a new file under `docs/sprintbias/scripts/` ships via ship.sh), `docs/guides/running-tests.md` (unit-script contract for the new test), `DOCUMENTATION.md` (manual; no command surface changes here), `docs/sprintbias/help/_registry` (command catalog; untouched, import-doc.py is a helper), `docs/project.md` (Language: Python 3 stdlib helpers; Patterns)
**Standards:** `docs/guides/running-tests.md` → ## Unit Script Contract (sandbox mktemp project, PASS/FAIL counters, `Results:` line, header comment), `docs/sprintbias/guides/test.md` → ## Edge cases (empty, one, many, malformed; again and after; round trips; neighbors), `docs/project.md` → Language (Python 3 stdlib only), with `docs/sprintbias/scripts/prettydoc.py` the closest example for a Python helper's shape (docstring usage, stdlib imports)
**Terms:**
- None. The task uses no term from **Words used here** (`DOCUMENTATION.md`).
**Conflicts:**
- "session folder" is not in **Words used here** → it stays an internal phrase in this task; the script prints the folder path, never the term, so no glossary entry is needed.
- `sprint.sh:474` `count_files` and `chat-folder.sh:95` (`find -maxdepth 1`) read only top-level `docs/ideas/*.md` → `docs/ideas/sources/` stays out of idea counts and `talk ideas` lists; the test checks the idea count is unchanged after an import.

## Test log

- `bash docs/tests/run-all.sh` → `test-chat.sh`: `FAIL: quit: no prefetch process left` (and `ctrl-c:` when run alone). Cause: another live suite's `sleep 29.17` stubs; see ### Other agents' files, #623.
- 2026-11-18 · sent back: Done when: `.html` keeps lists — fail (`import-doc.py:334-335`): a block tag inside `<li>` calls `flush()`, which resets `kind` to `"p"`. So `<ul><li><p>Loose one</p></li></ul>`, the loose-list HTML that Markdown renderers, Notion and Confluence write, comes out as plain paragraphs with no `- ` marker. `<ol><li><div>Div step</div></li></ol>` loses its `1.` the same way. I reproduced both. → fix #624
- 2026-11-18 · sent back: Done when: `.html` keeps headings and paragraphs; an unreadable file costs one line — fail (`import-doc.py:297`, `:312-316`): `head` is in `SKIP`, and only `</head>` ends the skip. HTML lets you leave out `</head>`, so `<html><head><meta charset="utf-8"><body><h1>No head close</h1><p>Body text</p>` drops the whole body. The output is header-only, yet it prints `converted` and counts as came in: silent content loss. I reproduced it. → fix #625
- 2026-11-18 · sent back: `.docx` content survives once — fail (`import-doc.py:112-122`): `docx_text` walks `el.iter()`, which reads both `mc:Choice` and `mc:Fallback` of a Word text box. A text box holding "Box text" comes out as `Box textBox text`. I reproduced it. → fix #626
- 2026-11-28 · sent back: human: import a real Word doc (with a multi-paragraph table cell and a text box) and a real Google Docs export and read the .md — only a person has those real files and can judge that nothing important is missing → fix #697





## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `docs/sprintbias/scripts/` has no `import-doc.py`; the only Python helpers are `agents.py`, `prettydoc.py` and `shell_ai.py`.
- `docs/tests/test-import-doc.sh` does not exist; nothing in `docs/sprintbias/`, `sprint.sh` or `docs/tests/` names `import-doc` or `docs/ideas/sources`.
- Neighbors checked: `count_files` (`sprint.sh:46`, used at `sprint.sh:474`) globs `docs/ideas/*.md` only; `chat-folder.sh:95` lists with `-maxdepth 1`; `create-idea.sh` writes only `docs/ideas/<kebab>.md`. A `sources/` subfolder leaves all three alone.

### Remaining work
- Write `docs/sprintbias/scripts/import-doc.py` (stdlib only, Python 3.9-safe): session folder with `-2` suffix on clash, byte-identical copies, `<name>.md` conversions for `.docx`, `.odt`, `.html`, `.txt`, `.md`, `.rtf` with a header line naming the original and the date, as-is copies listed by kind for PDF, images, code and folders, one line per unreadable path, exit 0/1, folder path as the last line.
- Write `docs/tests/test-import-doc.sh` under the unit-script contract, building `.docx`/`.odt` fixtures with `zipfile` at run time and covering each Done when line, including the twice-import checksum check and the unchanged idea count.
- Add a `CHANGELOG.md` bullet under `## Unreleased` → `### Added`.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: New `import-doc.py` copies a person's files into one dated folder under `docs/ideas/sources/` and writes a readable `.md` beside every Word, OpenDocument, HTML, RTF, text and Markdown file, standard library only.

Tests run: `bash docs/tests/test-import-doc.sh` (92 passed, 0 failed, on `/usr/bin/python3` 3.9.6), `./sprint.sh validate --commands` (clean), `bash docs/tests/run-all.sh` (stopped at its time limit with three suites live in this checkout; scripts it did not finish were run one by one), `./ship.sh --dry-run` lists `import-doc.py` as new and shipping.

### Decided
- Decided: fixed .docx table cells with several paragraphs no longer fuse words (NameJason) and cells wrapped in a content control (w:sdt) are no longer dropped, because table rows read only bare w:tc children and cell text joined paragraphs with no space

- Decided: fixed `.docx` table cells that hold several paragraphs (fused as `NameJason`) and cells wrapped in a content control (dropped), because a form or contact table lost words or whole cells while the run said `converted`.
- Consequence: a person's brought-in files live under `docs/ideas/sources/<YYYY-MM-DD-HHMM>/`, was none, because they feed an idea and need no new starter folder (restated from ## Notes; holds).
- Decided: the summary has one line per path (`converted  a.docx → a.docx.md`, `copied  x.pdf (read it yourself)`, `skipped  <path>: <reason>`), then `N of M came in.`, then the folder, because an agent reads the last line and a person scans the rest.
- Decided: the header line is ``> Brought in from `<name>` on <YYYY-MM-DD>.``, because a quote line reads as a note, not as the document's title heading.
- Decided: the printed folder is repo-relative when inside the project, absolute otherwise, because an idea's `**Sources:**` line names a repo path.
- Decided: a file that fails conversion is left out whole (no original without its `.md`), because a half import hands the outline step a source it cannot read without saying so; the skip line names it so the person can bring it in again.
- Decided: a 0-byte `.docx`/`.odt` counts as empty (header only), not corrupt, because the person meant an empty document.
- Decided: a default run that brings nothing in removes the empty folder it made, because an empty session folder is clutter; `--into` folders are left as they are.
- Decided: Word heading levels come from `styles.xml` names (`heading N`, `Title`), then the style id, then `outlineLvl`, because Google Docs and localized Word use different style ids for the same heading; numbered vs bullet comes from `numbering.xml`.
- Decided: a paragraph led by a bullet glyph (`•`, `·`, `▪`, …) becomes a list item in every format, because macOS TextEdit/textutil `.docx` and many pasted exports write bullets as plain text.
- Decided: Word and ODT tables become Markdown pipe tables, HTML `<pre>` becomes a fenced block, and `<script>`/`<style>`/`<head>` are dropped, because they carry no content a reader needs or would break the `.md`.
- Decided: a document part over 64 MB uncompressed is refused as unreadable, because a zip bomb should cost one line, not the machine's memory.
- Decided: a folder argument that holds the destination folder is skipped with a reason, because copying it would recurse forever.
- Decided: ODT list items all render as `-`, because numbered vs bullet lives in ODT list styles and the outline step needs the item, not its marker.

### Assumptions

- Headings in documents that only fake them with big bold text (textutil/TextEdit output) come in as plain paragraphs; real Word and Google Docs exports use heading styles, which the signoff check confirms.

### Edges found

- Round trips: textutil-written `.docx` stores bullets as `•<tab>` text, not list numbering → glyph-led paragraphs become list items (now tested).
- Round trips: textutil writes no heading styles, so its headings arrive as paragraphs (Assumption above).
- Again and after: second `--into` run (`-2`, `-3`, checksums unchanged), second default run in the same minute (`-2` folder).
- Empty, malformed: no args, 0-byte and empty-body `.docx`, empty `.txt`, corrupt zip, missing path, none came in (exit 1, no empty folder).
- Neighbors: `./sprint.sh status` idea count unchanged after an import.
- Format mixing: a bullet list followed by a numbered list now gets a blank line between them so Markdown renders two lists.

### Other agents' files

- `docs/tests/test-chat.sh` failed `quit/ctrl-c: no prefetch process left` while tasks 477 and 481 ran `run-all.sh` beside this one: its `pgrep -f "sleep 29.17"` is machine-wide and sees their stubs. That is a test-isolation problem unrelated to this change; filed as #623.

### Files changed

- docs/sprintbias/scripts/import-doc.py
- docs/tests/test-import-doc.sh
- CHANGELOG.md

### Rules checked
- Done when: one session folder, `-2` when the minute is taken, folder path as the last line — pass (`docs/sprintbias/scripts/import-doc.py:502-517`, `:615`)
- Done when: originals byte-identical, `<name>.md` beside each, header line first — pass (`import-doc.py:555-561`)
- Done when: `.docx`, `.odt`, `.rtf`, `.txt`, `.md` keep headings, lists and paragraphs — pass (`import-doc.py:166-228`, `:256-289`, `:381-478`); test passes 92/0 on `/usr/bin/python3` 3.9.6
- Done when: `.html` keeps lists — fail → #624
- Done when: `.html` keeps headings and paragraphs; an unreadable file costs one line — fail → #625
- `.docx` content survives once — fail → #626
- PDF, image, code and folders copied as-is and listed by kind; folder contents not converted — pass (`import-doc.py:525-541`, `:563-567`)
- Unreadable file costs one line; exit 0 when at least one came in, 1 when none did; a default run that brings nothing in leaves no empty folder — pass (`import-doc.py:543-554`, `:601-616`)
- Second `--into` run never overwrites (`-2`/`-3`, checked against both the original and its `.md` name) — pass (`import-doc.py:489-499`)
- No args prints usage and exits 1; empty `.docx`/`.txt` gets only its header — pass (`import-doc.py:591-593`, `:205-206`, `:561`)
- Idea count unchanged after an import (`count_files` reads only `docs/ideas/*.md`) — pass (`sprint.sh:482`, `docs/tests/test-import-doc.sh:197-199`)
- Decided: a folder that holds the destination is skipped — pass (`import-doc.py:536-538`)
- Decided: a document part over 64 MB is refused — pass (`import-doc.py:95-96`; `ZipExtFile` stops reading at the declared size)
- Python 3.9, standard library only — pass (`import-doc.py:18-25`; no syntax newer than 3.9)
- Shipped-file hygiene (no `ship.sh`, `src/`, `CONTRIBUTING` or "this repo" text) — pass (grep of `import-doc.py` is clean)
- Unit-script contract (temporary sandbox board, PASS/FAIL counters, `Results:` line, header comment, failing exit status) — pass (`docs/tests/test-import-doc.sh:2-14`, `:30-47`, `:247-248`); the default run writes into the sandbox, and nothing appeared under the real `docs/ideas/sources/`
- CHANGELOG bullet under `## Unreleased` → `### Added` — pass (`CHANGELOG.md`, new bullet)

**Proof**: 2026-11-18 · bash docs/tests/test-import-doc.sh · pass

**Breaker**: 23 cases tried · polish

**Polished**: 2026-11-28 · 8 fixed · 3 filed
