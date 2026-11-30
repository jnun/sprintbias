# Task 625: Fix #620: Done when: `.html` keeps headings and paragraphs; an unreadable file c

**Feature**: none
**Created**: 2026-11-18
**Docs**: none
**Plan**: 36
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: #620
**Crew**: none
**Tests**: docs/tests/test-import-doc.sh
**Refined**: 0
**Reworked**: 0

## Problem

Task #620 (import-doc.py turns Word, ODT, HTML, RTF and text files into project .md files, keeping the originals) was sent back from review on 2026-11-18; the report is under ## Test log.
HTML lets a page leave out `</head>`, and real exports do. `HtmlToMd` counts `head` as a skipped tag that only `</head>` ends, so a page with no `</head>` loses its whole body: the `.md` holds only the header line, yet the run prints `converted` and counts it as came in. A person loses content and is told nothing. #620 stays in review/ (Held) and releases its dependents once this lands.

## Done when (automated)

- [x] A page with no `</head>` keeps its body: `<html><head><meta charset="utf-8"><body><h1>No head close</h1><p>Body text</p>` converts to a `.md` holding `# No head close` and `Body text` (`bash docs/tests/test-import-doc.sh`; the check fails on the current code first).
- [x] The head also ends without `<body>`: `<head><title>T</title><h1>Bare</h1><p>Text</p>` keeps `# Bare` and `Text` and drops `T` (`bash docs/tests/test-import-doc.sh`).
- [x] A page with no `<head>` or `<html>` at all (`<h1>Only</h1><p>Para</p>`) keeps both (`bash docs/tests/test-import-doc.sh`).
- [x] The well-formed page still drops its `<title>`, `<style>` and `<script>` text, including a `<script>` or `<style>` inside a head that is never closed (`bash docs/tests/test-import-doc.sh`).
- [x] The original's tests still pass: `bash docs/tests/test-import-doc.sh`

## Signoff (human)

None beyond #620's signoff (a real Google Docs export reads whole).

## Notes

- Decided: the head ends at `<body>`, at `</head>`, or at the first start tag that HTML does not allow in a head (anything but `meta`, `link`, `base`, `title`, `style`, `script`, `noscript`, `template`), which is how browsers parse it, because that matches what the exports people bring in actually emit.
- Decided: `title`, `style`, `script`, `template`, `noscript` and `svg` stay skipped wherever they sit; only `head` stops being a skip that needs its own close, because those elements hold no readable body text.
- Decided: no extra "converted to nothing" warning for a non-empty source, because fixing the parse removes the reported loss and an empty `.md` from an empty page is already the tested behavior; a broader empty-output warning would be its own task.
- #624 edits the same `HtmlToMd` class (list kind lost on a nested block tag); it is a separate fix, not a prerequisite, but the two land in the same file, so keep each change small and run the whole test script after either.

## References

- docs/tasks/review/620-import-doc-py-turns-word-odt-html-rtf-and-text-fil.md
- docs/sprintbias/scripts/import-doc.py (`HtmlToMd`, `SKIP` at :297, `handle_endtag` at :340)
- docs/tests/test-import-doc.sh (HTML fixture at :90, checks at :154-161)
- docs/tasks/backlog/624-fix-620-done-when-html-keeps-lists.md

## Grounding

**Sources:** `docs/guides/running-tests.md` (test ladder and unit-script contract), `CLAUDE.md` (agent instructions; human-owned actions).
**Standards:** None — no design calls; parsing follows the HTML head-insertion rules browsers use.
**Terms:**
- None.
**Conflicts:**
- None found.
**Touching:** docs/sprintbias/scripts/import-doc.py (`HtmlToMd` head handling), docs/tests/test-import-doc.sh (new "html head" section), CHANGELOG.md

## Test log

- 2026-11-18 · sent back from review (#620):

```
Done when: `.html` keeps headings and paragraphs; an unreadable file costs one line — fail (`import-doc.py:297`, `:312-316`): `head` is in `SKIP`, and only `</head>` ends the skip. HTML lets you leave out `</head>`, so `<html><head><meta charset="utf-8"><body><h1>No head close</h1><p>Body text</p>` drops the whole body. The output is header-only, yet it prints `converted` and counts as came in: silent content loss. I reproduced it.
```

## Questions

**Status: READY**

### Already complete
- `HtmlToMd` in `docs/sprintbias/scripts/import-doc.py` converts well-formed HTML (headings, paragraphs, lists, entities; drops title/style/script), covered by `test-import-doc.sh:154-161`.
- Reproduced the defect on 2026-11-24: the reported page converts to a header-only `.md` and prints `converted`, `1 of 1 came in`.

### Remaining work
- End the head implicitly (at `<body>` or a non-head start tag) instead of treating `head` as a skip that only `</head>` closes.
- Add the four HTML fixtures and checks above to `docs/tests/test-import-doc.sh`, seeing the first one fail before the fix.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: `HtmlToMd` now ends the head at `</head>`, `<body>`, a tag a head cannot hold, or stray text, so a page without `</head>` keeps its body. Tests run: `bash docs/tests/test-import-doc.sh` (5 new checks failed before the fix; 104 passed, 0 failed after).

### Decided
- Decided: fixed <h1><div>Wrapped</div></h1> stays a heading, because a nested block tag reset the heading kind to a paragraph, the same class #624 fixed for list items
- Decided: fixed a block tag inside a heading (`<h1><div>Wrapped</div></h1>`), which turned the heading into a plain paragraph, because a heading kind now holds across nested blocks the way a list item does (#624).
- Decided: the head ends at `<body>`, `</head>`, or the first start tag outside `meta`, `link`, `base`, `title`, `style`, `script`, `noscript`, `template`, because that is how browsers parse it.
- Decided: non-whitespace text inside an open head also ends it, because browsers treat that text as body content, so no readable text is lost.
- Decided: `title`, `style`, `script`, `template`, `noscript`, `svg` stay skipped wherever they sit; only `head` left `SKIP`.

### Edges found
- Implied close: `<head><meta>` then `<body>` with no `</head>` dropped the whole body (fixed, tested).
- Implied close: head ended by `<h1>` with no `<body>` (tested).
- Missing elements: no `<html>`/`<head>` at all (tested).
- Skips in an open head: `<title>`, `<style>`, `<script>` inside a never-closed head stay dropped (tested).

### Overlap
- #624 edits the same `HtmlToMd` class; this change touches only the head handling (`SKIP`, `HEAD`, `self.head`) and leaves list handling to #624.

### Files changed
- docs/sprintbias/scripts/import-doc.py
- docs/tests/test-import-doc.sh
- CHANGELOG.md

### Rules checked
- Done when 1: a page with no `</head>` keeps its body — pass (`docs/sprintbias/scripts/import-doc.py:347-351`, `docs/tests/test-import-doc.sh:241,248-249`). The old code at HEAD converts this fixture to `''` and the new code to `# No head close\n\nBody text`, so the check does fail before the fix.
- Done when 2: the head ends without `<body>` and drops `T` — pass (`import-doc.py:350-351`, `test-import-doc.sh:250-253`). Output is `# Bare\n\nText`.
- Done when 3: a page with no `<head>` or `<html>` keeps both — pass (`test-import-doc.sh:254-256`).
- Done when 4: title, style and script are still dropped, in both a closed and a never-closed head — pass (`import-doc.py:329,389-391`, `test-import-doc.sh:160-161,257-261`). I also checked a well-formed page with a body `<script>` (output `ok`).
- Done when 5: the original's tests still pass — pass. `bash docs/tests/test-import-doc.sh` gives 120 passed, 0 failed.
- Decided: the head ends at `<body>`, at `</head>`, or at a start tag a head can't hold — pass (`import-doc.py:330-332,347-351`). This matches how browsers handle a head. Self-closing `<meta/>` and `<link/>`, and uppercase `<HEAD><META><BODY>`, also convert correctly.
- Decided: text in an open head ends the head — pass (`import-doc.py:408-410`). `<head>Stray<body><p>b</p>` keeps `Stray`, as a browser would, so no readable text is lost.
- Decided: only `head` leaves `SKIP` and the other skipped elements stay skipped — pass (`import-doc.py:329`). A `<template><p>tpl</p></template>` inside a head stays dropped, and so does `<noscript>`.
- Keep the change small next to #624 in `HtmlToMd` — pass (`import-doc.py:330-336,347-351,389-391,408-410`). The head logic is separate from the `block()` list change. The diff also carries the #624 list change and a docx text-box change, which I left to their own tasks.
- CHANGELOG: one plain-language Fixed bullet — pass (`CHANGELOG.md:20`).
- Shipped file has no development references (`ship.sh`, `src/`, `CONTRIBUTING`, "this repo") — pass (`import-doc.py`, grep found none).

**Proof**: 2026-11-24 · bash docs/tests/test-import-doc.sh · pass

**Breaker**: 23 cases tried · polish

**Polished**: 2026-11-28 · 8 fixed · 3 filed
