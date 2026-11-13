# Task 478: start brings in Word, Google Docs, PDF, notes and code as project files

**Feature**: none
**Created**: 2026-10-22
**Docs**: docs/ideas/super-newb-get-started.md
**Plan**: 36
**From plan**: none
**Depends on**: 477
**Dependents**: 479
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-start-intake.sh
**Refined**: 0
**Reworked**: 0


## Problem

Newcomers arrive with material: Word docs, Google Docs, PDF briefs, a scratchpad
of notes, photos of a whiteboard, sample code. `start` has to take all of it in
and turn it into clean `.md` files the outline step can read, keeping the
originals so nothing is lost. One bad file, or a machine without `python3`,
must cost one line, never the session.

## Done when (automated)

- [ ] `./sprint.sh start <file|folder>…` hands each path to
  `docs/sprintbias/scripts/import-doc.py`, which writes everything into one
  folder per session, `docs/ideas/sources/<YYYY-MM-DD-HHMM>/`, and prints that
  folder's path. `ai/start.md` tells an agent to run the same script when the
  person drops in a path mid-session, and to save pasted text as a `.md` file
  in the same folder (`bash docs/tests/test-start-intake.sh`).
- [ ] Each original is copied untouched into the session folder, and a
  converted `<file>.md` sits next to it. Each `.md` opens with one line naming
  the original file and the date it came in (`test-start-intake.sh`).
- [ ] `.docx`, `.odt`, `.html`, `.txt`, `.md` and `.rtf` convert with no AI and no
  pip packages. Headings, lists and paragraphs survive, checked on fixtures the
  test builds at run time with `zipfile` (`test-start-intake.sh`).
- [ ] PDF and image files are copied and listed for the AI to read itself (the
  protocol says so). The script never fails on them (`test-start-intake.sh`).
- [ ] Code files and folders are copied as-is and listed as examples, never
  converted (`test-start-intake.sh`).
- [ ] A file that cannot be read prints one plain line naming it and the reason,
  and intake carries on with the rest; the script exits 0 when at least one file
  came in (`test-start-intake.sh`).
- [ ] With no `python3`, `start` still copies the originals into the session
  folder, prints one line saying they were kept as-is, and the session goes on
  (`test-start-intake.sh`, `python3` hidden from `PATH`).
- [ ] `help/start.md` tells a Google Docs user, in one line, how to export:
  File, Download, then Microsoft Word or Markdown (`./sprint.sh validate --docs`).

## Signoff (human)

- [ ] Bring in a real Word doc and a real Google Docs export, and read the `.md`
  versions: nothing important is missing.

## Notes

- Decided: sources live under `docs/ideas/sources/`, because they feed an idea
  and need no new starter folder. Check that `create-idea.sh` and anything that
  globs `docs/ideas/*.md` ignores the subfolder.
- Decided: no pip packages. `.docx` and `.odt` are zip files of XML, so `zipfile`
  and `xml.etree` cover them. `.rtf` can be minimal, plain text with the control
  words stripped.
- Decided: a direct Google Drive fetch is out of v1. Export is one menu step,
  and a connector is a later idea.
- Helper steps never crash the main flow (speed-and-stability): one bad file
  costs one line, not the session.

## References

docs/ideas/super-newb-get-started.md
docs/sprintbias/scripts/create-idea.sh
docs/tests/fixtures/

## Plan Think

- Verdict: KEEP. There is no intake today: `docs/sprintbias/scripts/` has no
  importer, and `create-idea.sh:144` limits the idea session to writing under
  `docs/ideas/` with no way to read a `.docx`. The Notes' worry about globs is
  settled: `count_files` in `sprint.sh:43-51` is a flat `docs/ideas/*.md`
  glob, and `create-idea.sh` only writes `docs/ideas/<slug>.md`, so a
  `sources/` subfolder is ignored by both.
- Platform Architect: `<name>` in `sources/<name>/` was undefined, since the
  idea has no name at intake time. A dated session folder never collides and
  the idea file names it on its `**Sources:**` line (task 481). Fixtures built
  at test time keep binary files out of the repo.
- Experience Officer: `python3` is optional in `GETSTARTED.md`, so a newcomer
  may not have it. Keeping the originals and going on beats a stack trace.
- Tension and resolution: complete conversion versus never stopping. Resolved
  as convert what the standard library can, list the rest for the AI, and
  count a bad file as one line.
- Lens: antifragility (graceful degrade with no `python3`, exit 0 on partial
  intake) and elegant design (one script for both entry points).

