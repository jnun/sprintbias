# Task 624: Fix #620: Done when: `.html` keeps lists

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

`import-doc.py` drops list markers from loose-list HTML. A block tag inside
`<li>` (`<p>`, `<div>`) calls `flush()`, which resets the block kind to a
paragraph, so `<ul><li><p>Loose one</p></li></ul>` (what Markdown renderers,
Notion and Confluence export) comes out as `Loose one` with no `- `, and
`<ol><li><div>Div step</div></li></ol>` loses its `1.`. A person importing a
real export loses the list structure the outline step reads. This is the
#620 send-back; #620 stays in review/ (Held) until this lands.

## Done when (automated)

- [x] `<ul><li><p>Loose one</p></li><li><p>Loose two</p></li></ul>` converts to `- Loose one` and `- Loose two` in one list (`bash docs/tests/test-import-doc.sh`; the check fails on the current code first).
- [x] `<ol><li><div>Div step</div></li></ol>` converts to `1. Div step` (`bash docs/tests/test-import-doc.sh`).
- [x] One `<li>` holding two blocks (`<li><p>A</p><p>B</p></li>`) gives one item `- A B`, not two bullets or a stray paragraph (`bash docs/tests/test-import-doc.sh`).
- [x] A nested list inside a loose item keeps both levels: `<ul><li><p>Top</p><ul><li><p>Child</p></li></ul></li></ul>` gives `- Top` and `  - Child` (`bash docs/tests/test-import-doc.sh`).
- [x] An empty loose item (`<li><p></p></li>`) adds no line, and a `<p>` after `</ul>` is still a plain paragraph (`bash docs/tests/test-import-doc.sh`).
- [x] The original's tests still pass, tight lists (`<li>Apples</li>`) included: `bash docs/tests/test-import-doc.sh`

## Signoff (human)

None — the converter output is fully checked by the test.

## Notes

- The fix lives in `HtmlToMd` (`docs/sprintbias/scripts/import-doc.py:294-359`): while inside an `<li>`, a block tag keeps the item's kind and level instead of flushing to a paragraph.
- Decided: all blocks inside one `<li>` join into one list item, separated by a space, because the output is one Markdown line per item that the outline step reads, and a second bullet would invent an item that is not in the source.
- Decided: text that follows a nested list inside the same `<li>` (`<li>A<ul>…</ul> tail</li>`) may stay a paragraph; it is rare in exports and out of this fix's class.
- #625 (next/) edits the same class (`HtmlToMd` head handling) and the same test script; it is not a prerequisite, but the two should not run in parallel on one checkout.

## References

- `docs/sprintbias/scripts/import-doc.py` — `HtmlToMd` (:294-359) and `blocks_to_md` (:62-87)
- `docs/tests/test-import-doc.sh` — HTML fixture (:93-94) and checks (:155-161)
- `docs/tasks/review/620-import-doc-py-turns-word-odt-html-rtf-and-text-fil.md`
- `docs/tasks/next/625-fix-620-done-when-html-keeps-headings-and-paragrap.md`

## Grounding

**Sources:** `docs/guides/running-tests.md` (test ladder and unit-script contract), `CONTRIBUTING.md` (repo map: `docs/sprintbias/scripts/` ships via ship.sh)
**Standards:** `docs/sprintbias/guides/test.md` → ## Edge cases (empty, one, many, malformed; neighbors), for the list cases above.
**Touching:** docs/sprintbias/scripts/import-doc.py (`HtmlToMd` block tags), docs/tests/test-import-doc.sh (loose-list checks), CHANGELOG.md
**Terms:**
- None.
**Conflicts:**
- None found.

## Test log

- 2026-11-18 · sent back from review (#620):

```
Done when: `.html` keeps lists — fail (`import-doc.py:334-335`): a block tag inside `<li>` calls `flush()`, which resets `kind` to `"p"`. So `<ul><li><p>Loose one</p></li></ul>`, the loose-list HTML that Markdown renderers, Notion and Confluence write, comes out as plain paragraphs with no `- ` marker. `<ol><li><div>Div step</div></li></ol>` loses its `1.` the same way. I reproduced both.
```

## Questions

**Status: READY**

### Already complete
- Tight lists convert: `<ul><li>Apples</li>` → `- Apples`, `<ol><li>Step one</li>` → `1. Step one` (`import-doc.py:323-326`; tested at `test-import-doc.sh:157-158`).
- Nested list levels come from `self.lists` depth (`import-doc.py:325`), and `blocks_to_md` keeps one list block across levels (`:80-85`).
- Bug reproduced on current code: `<ul><li><p>Loose one</p></li></ul>` → `Loose one`; `<ol><li><div>Div step</div></li></ol>` → `Div step`; `<li><p>A</p><p>B</p></li>` → `A` / `B` as paragraphs. Cause: the `BLOCK` branch of `handle_starttag`/`handle_endtag` calls `flush()`, which resets `kind` to `"p"` (`:304-311`, `:334-335`, `:354-355`).

### Remaining work
- Keep the `<li>` kind and level across block tags inside an item, joining its blocks into one item.
- Add the loose-list fixture and checks above to `docs/tests/test-import-doc.sh`, failing first on current code.

### Questions for the developer
None — task is fully defined.

## Completed

**Summary**: A block tag (`<p>`, `<div>`, …) inside an HTML list item now joins that item instead of ending it, so loose lists keep their `- `/`1. ` markers and nesting.

Tests run: `bash docs/tests/test-import-doc.sh` (120 passed; the six new loose-list checks failed on HEAD's converter first, the tight-list check passed both ways), `./sprint.sh validate --commands`.

### Decided
- Decided: a new `HtmlToMd.block()` handles every `BLOCK` start and end tag: while the current kind is a list item it appends a space to the item's text, otherwise it flushes as before, because keying on the current kind (not a `<li>` depth counter) holds when exports leave out `</li>`, and a `</ul>` or `</li>` still resets the kind so a `<p>` after the list stays a paragraph.
- Decided: the loose-list checks call `convert_html` directly on inline HTML instead of growing the `page.html` fixture, because each case reads as one input → one exact output and the run's file counts stay untouched.

### Edges found
- empty: `<li><p></p></li>` adds no line (`blocks_to_md` drops empty text).
- many: two blocks in one `<li>` join as `- A B`.
- nested: `<li><p>Top</p><ul><li><p>Child</p></li></ul></li>` keeps both levels.
- neighbor: a `<p>` after `</ul>` stays a plain paragraph; tight lists unchanged.

### Overlap
- #625 (doing/, head handling) edits the same `HtmlToMd` class and test script at the same time. My edits are limited to the `BLOCK` branches and a new `block()` method, plus a "loose lists" section after the `.html` checks. #625's head changes were already in the working tree, and I left them as they were.

### Files changed
- docs/sprintbias/scripts/import-doc.py
- docs/tests/test-import-doc.sh

### Rules checked
- Done when: loose `<ul>` items keep `- ` in one list — pass (`docs/sprintbias/scripts/import-doc.py:376-381`, `docs/tests/test-import-doc.sh:172-173`). On HEAD's converter this gave `Loose one\n\nLoose two`. Now it gives `- Loose one\n- Loose two`.
- Done when: `<ol><li><div>` keeps `1. ` — pass (`import-doc.py:378`, `test-import-doc.sh:174`). HEAD gave `Div step`.
- Done when: two blocks in one `<li>` make one item `- A B` — pass (`import-doc.py:379`, `test-import-doc.sh:175`). HEAD gave `A\n\nB`.
- Done when: a nested loose list keeps both levels — pass (`import-doc.py:358-361` sets the level at `<li>`, and `block()` leaves kind and level alone; `test-import-doc.sh:176-177`).
- Done when: an empty loose item adds no line, and a `<p>` after `</ul>` stays a paragraph — pass (`import-doc.py:390-393` the `</ul>` flush resets kind to `p`; `blocks_to_md:65-66` drops empty text; `test-import-doc.sh:178-180`). I also checked `<div>` after a list (`- A\n\nAfter div`) and bare tail text after `</ul>`. Both stay paragraphs.
- Done when: the original tests and tight lists still pass — pass (`test-import-doc.sh:181-182`). `bash docs/tests/test-import-doc.sh` reports 120 passed, 0 failed.
- Proof line passed — pass. I re-ran it today and got the same result.
- Decided: key on the current kind, not a `<li>` depth counter, so it holds when `</li>` is missing — pass. I tested `<ul><li><p>One<li><p>Two</ul><p>P` and got `- One\n- Two\n\nP`.
- Decided: checks call `convert_html` on inline HTML — pass (`test-import-doc.sh:164-171`). Each case is one input with one exact output, and the run's file-count checks are untouched.
- Edge cases (empty, one, many, nested, malformed, neighbor) per `test.md` — pass. Everything above is covered. Blockquote and table inside an item also collapse into it (`- Q`, `- x`), and an `<ol>` followed by a `<ul>` still splits into two lists.
- Scope stays in the `BLOCK` branches — pass (`import-doc.py:374`, `:402-403`). The `<li>`/heading flush at `:404-405` is kept as it was. The head and docx text-box hunks in the same diff belong to #625 and a sibling task, so they are not judged here.
- CHANGELOG entry for a user-facing fix — pass (`CHANGELOG.md:18`).
- Shipped file carries no dev rules — pass. The new comment at `import-doc.py:377` is product-neutral.

**Proof**: 2026-11-24 · bash docs/tests/test-import-doc.sh · pass

**Breaker**: 23 cases tried · polish

**Polished**: 2026-11-28 · 8 fixed · 3 filed
