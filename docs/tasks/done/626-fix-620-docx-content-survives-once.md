# Task 626: Fix #620: `.docx` content survives once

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

A Word text box is stored twice in `word/document.xml`: once in
`mc:AlternateContent/mc:Choice` (the modern drawing) and once in
`mc:Fallback` (a VML copy for old readers). `docx_text` in
`docs/sprintbias/scripts/import-doc.py` walks every descendant, so it reads
both copies and a box holding "Box text" imports as `Box textBox text`.
Imported briefs then carry doubled sentences into the project's .md files.
This is the review send-back on #620; #620 stays in review/ (Held) and
releases its dependents once this lands.

## Done when (automated)

- [x] A `.docx` fixture with a text box in `mc:Choice` plus its `mc:Fallback` copy imports the box text exactly once (`bash docs/tests/test-import-doc.sh`)
- [x] Two text boxes in one paragraph each appear once, in document order (`bash docs/tests/test-import-doc.sh`)
- [x] An `mc:AlternateContent` with only an `mc:Fallback` (no `mc:Choice`) still imports its text once (`bash docs/tests/test-import-doc.sh`)
- [x] A text box inside a content control (`w:sdt`) and inside a table cell imports once (`bash docs/tests/test-import-doc.sh`)
- [x] The original's tests still pass: headings, lists, paragraphs, tables, empty and broken files, and the textutil round trip (`bash docs/tests/test-import-doc.sh`)

## Signoff (human)

- Import a real Word file that has a text box (made in Word or Pages) and confirm its text shows once in the .md.

## Notes

- Decided: read one branch per `mc:AlternateContent` (the first `mc:Choice`, else `mc:Fallback`), because that is how Office readers resolve markup compatibility and it keeps the newer, richer copy.
- Decided: the fix covers every docx path that walks descendants (`docx_text` and the `w:sdt` branch, which uses `el.iter(W + "p")` and would also pick up Fallback paragraphs), because the same class of duplicate lives in both.
- Decided: text-box text stays inline with the paragraph that anchors it, because that is the current behavior and moving it out is a separate design call.
- Tasks 624 and 625 also edit `import-doc.py` and `test-import-doc.sh` (HTML fixes); keep the docx change local to the docx helpers.

## References

- `docs/tasks/review/620-import-doc-py-turns-word-odt-html-rtf-and-text-fil.md`
- `docs/sprintbias/scripts/import-doc.py:112-122` (`docx_text`), `:206-229` (`convert_docx`, `w:sdt` branch)
- `docs/tests/test-import-doc.sh:55-90` (docx fixtures built with zipfile)

## Grounding

**Sources:** `docs/project.md` (stack: Python 3 stdlib helpers, tests in `docs/tests/`), `docs/guides/running-tests.md` (unit-script contract), `CONTRIBUTING.md` (change steps; `docs/sprintbias/` ships via the mirror)
**Standards:** None — no design calls.
**Terms:**
- None.
**Conflicts:**
- None found.
**Touching:** docs/sprintbias/scripts/import-doc.py (docx helpers only), docs/tests/test-import-doc.sh (text-box section), CHANGELOG.md

## Test log

- 2026-11-18 · sent back from review (#620):

```
`.docx` content survives once — fail (`import-doc.py:112-122`): `docx_text` walks `el.iter()`, which reads both `mc:Choice` and `mc:Fallback` of a Word text box. A text box holding "Box text" comes out as `Box textBox text`. I reproduced it.
```

## Completed

**Summary**: The `.docx` reader now takes one branch of each `mc:AlternateContent` (first `mc:Choice`, else `mc:Fallback`) and reads only the outermost paragraphs inside a content control, so a text box's text imports once. Tests run: `bash docs/tests/test-import-doc.sh` (120 passed); the new fixture run against the old `import-doc.py` showed the doubling (and tripling in `w:sdt`).

### Decided
- Decided: fixed multi-paragraph text boxes no longer fuse (Line oneLine two), a body-level mc:AlternateContent is no longer dropped whole, and a table inside a content control stays a table, because the body walk now reads every wrapper through docx_children and each nested paragraph starts a new word
- Decided: fixed a text box with several paragraphs (fused as `Line oneLine two`), a body-level `mc:AlternateContent` (dropped whole) and a table inside a content control (flattened to paragraphs), because the body walk now reads every wrapper through `docx_children` and each nested paragraph starts a new word.
- Decided: the `w:sdt` branch reads only the outermost `w:p` (`docx_paras`), because the old `el.iter(W + "p")` also picked up the text box's own inner paragraphs, which printed the box a third time even with only one branch read.
- Decided: the first `mc:Choice` is taken without checking its `Requires` namespaces, because every Office namespace a Choice names here holds the same text as the Fallback.

### Edges found
- docx: a text box in a content control came out three times (Choice, Fallback, and the box's inner paragraph read as its own block).

### Assumptions
- Real Word and Pages files store text boxes the way the fixture does (`w:txbxContent` under `mc:Choice` and `mc:Fallback`); the Signoff checks one.

### Overlap
- Tasks 624/625 edit the HTML parts of the same two files; this change stays in the docx helpers and adds its own test section.

### Files changed
- docs/sprintbias/scripts/import-doc.py
- docs/tests/test-import-doc.sh
- CHANGELOG.md

### Rules checked
- Done when 1: a Choice + Fallback text box imports once — pass (`docs/sprintbias/scripts/import-doc.py:115-125`, `docs/tests/test-import-doc.sh` "Choice+Fallback box reads once"). `docx_children` reads only the first `mc:Choice`, so "Box text" appears once and stays inline as "Before Box text after".
- Done when 2: two boxes in one paragraph appear once each, in order — pass (`import-doc.py:128-131`). `docx_walk` keeps document order, and the test checks for "First box and Second box".
- Done when 3: an AlternateContent with only a Fallback still imports once — pass (`import-doc.py:121-122`). The code falls back to `mc:Fallback`, and the "Old box" check passes.
- Done when 4: a box inside a content control (`w:sdt`) and inside a table cell imports once — pass (`import-doc.py:134-140`, `:257-259`, `:254`). `docx_paras` yields only the outermost `w:p`, which stops the third copy the old `el.iter(W+"p")` produced. Table cells go through `docx_text` and so through `docx_walk`.
- Done when 5: the original tests still pass — pass (`bash docs/tests/test-import-doc.sh`: 120 passed, 0 failed, rerun in this audit).
- Proof line passed — pass. My own run of the test script matches the Proof line in `## Completed`.
- Decided: the first `mc:Choice` is taken without checking `Requires` — pass (`import-doc.py:120`). This matches how Office resolves the pair for the namespaces Word writes (wps/wpg/w14). Both branches hold the same `w:txbxContent` text, so either one gives the right import.
- Decided: `w:sdt` reads only the outermost paragraphs — pass (`import-doc.py:134-140`). A text box's paragraphs are still read inline through their anchor paragraph's `docx_text`. A `w:tbl` nested in `w:sdtContent` still has its cell paragraphs read, as they were before, so nothing is lost.
- Scope: the docx change stays inside the docx helpers — pass (`import-doc.py:112-140`, `:146`, `:258`). The HTML hunks in the same diff belong to tasks 624 and 625, not this task.
- Shipped file carries no development rules — pass (`import-doc.py`). A grep for `ship.sh`, `src/`, `CONTRIBUTING` and "this repo" found nothing.
- Stdlib only, Python 3.9+ — pass (`import-doc.py:115-140`). The change uses only generators and ElementTree, with no new imports.
- CHANGELOG has a plain-language bullet under Unreleased/Fixed — pass (`CHANGELOG.md:21`).
- Inline text-box placement unchanged (Decided) — pass (`test-import-doc.sh` "box stays inline with its paragraph").

**Proof**: 2026-11-24 · bash docs/tests/test-import-doc.sh · pass

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `docx_text` (`import-doc.py:112-122`) iterates `el.iter()` with no check for `mc:AlternateContent`, `mc:Choice` or `mc:Fallback`; the module has no `mc` namespace at all.
- `convert_docx` `w:sdt` branch (`import-doc.py:226-228`) uses `el.iter(W + "p")`, so nested Fallback paragraphs would also be read.
- `test-import-doc.sh` has no text-box fixture.

### Remaining work
- Skip the unused `mc:AlternateContent` branch in the docx text walk and the `w:sdt` paragraph walk.
- Add the text-box fixtures and checks named under Done when to `test-import-doc.sh`.

### Questions for the developer
None — task is fully defined.


**Breaker**: 23 cases tried · polish

**Polished**: 2026-11-28 · 8 fixed · 3 filed
