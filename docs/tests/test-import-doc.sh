#!/usr/bin/env bash
# Test: import-doc.py (task 620) brings a person's files in as .md.
#
#   - one session folder per run, by default docs/ideas/sources/<stamp>/ (a
#     taken minute gets -2), --into DIR adds to DIR; its path is the last line
#   - originals copied byte-identical; <name>.md beside each, header line first
#   - .docx, .odt, .html, .txt, .md, .rtf keep headings, lists, paragraphs
#     (docx/odt fixtures built at run time with zipfile)
#   - PDF, image, code and folders copied as-is and listed by kind
#   - corrupt zip and missing path cost one line each; exit 0/1
#   - a second --into run never overwrites (-2, -3; checksums unchanged)
#   - no args, empty .docx/.txt, idea count in status unchanged
#
# Sandboxed board, no AI. Discovered by run-all.sh.

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

PASS=0
FAIL=0
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
export NO_COLOR=1

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
has()   { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (missing: $3)"; fi; }
lacks() { if grep -qF -- "$3" <<<"$2"; then bad "$1 (found: $3)"; else ok "$1"; fi; }
same()  { if cmp -s "$2" "$3"; then ok "$1"; else bad "$1 ($2 differs from $3)"; fi; }
is()    { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (got '$2', want '$3')"; fi; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

B="$TMP/board"
mkdir -p "$B/docs/tasks"/{backlog,next,doing,review,done,blocked} "$B/docs/plans" "$B/docs/ideas"
cp -R "$SB_SRC/docs/sprintbias" "$B/docs/sprintbias"
rm -f "$B/docs/sprintbias.local.conf"
cp "$SB_SRC/sprint.sh" "$B/sprint.sh"
printf '# Idea: one\n' > "$B/docs/ideas/one.md"
git -C "$B" init -q

F="$TMP/in"   # the person's files, outside the board
mkdir -p "$F/sample/src"
IMPORT="$B/docs/sprintbias/scripts/import-doc.py"
# The oldest Python 3 a stock macOS ships (3.9) when present, else python3.
PY=python3; [ -x /usr/bin/python3 ] && PY=/usr/bin/python3
run() { (cd "$B" && "$PY" "$IMPORT" "$@" 2>&1); }

# ── fixtures ─────────────────────────────────────────────────────────
python3 - "$F" <<'PY'
import sys, zipfile, os
d = sys.argv[1]
W = 'xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"'
def p(text, style=None, num=None):
    ppr = ""
    if style: ppr += '<w:pStyle w:val="%s"/>' % style
    if num: ppr += '<w:numPr><w:ilvl w:val="0"/><w:numId w:val="%s"/></w:numPr>' % num
    return '<w:p><w:pPr>%s</w:pPr><w:r><w:t>%s</w:t></w:r></w:p>' % (ppr, text)
body = (p("Project Brief", "Heading1") + p("Goals", "Heading2") + p("Ship a shop in a month.")
        + p("Take payments", None, "1") + p("Send receipts", None, "1")
        + p("Pick a host", None, "2") + p("Closing paragraph."))
doc = '<?xml version="1.0"?><w:document %s><w:body>%s</w:body></w:document>' % (W, body)
styles = ('<w:styles %s><w:style w:styleId="Heading1"><w:name w:val="heading 1"/></w:style>'
          '<w:style w:styleId="Heading2"><w:name w:val="heading 2"/></w:style></w:styles>') % W
numbering = ('<w:numbering %s><w:abstractNum w:abstractNumId="0"><w:lvl w:ilvl="0"><w:numFmt w:val="bullet"/></w:lvl></w:abstractNum>'
             '<w:abstractNum w:abstractNumId="1"><w:lvl w:ilvl="0"><w:numFmt w:val="decimal"/></w:lvl></w:abstractNum>'
             '<w:num w:numId="1"><w:abstractNumId w:val="0"/></w:num><w:num w:numId="2"><w:abstractNumId w:val="1"/></w:num></w:numbering>') % W
with zipfile.ZipFile(os.path.join(d, "brief.docx"), "w") as z:
    z.writestr("[Content_Types].xml", "<Types/>")
    z.writestr("word/document.xml", doc)
    z.writestr("word/styles.xml", styles)
    z.writestr("word/numbering.xml", numbering)
with zipfile.ZipFile(os.path.join(d, "empty.docx"), "w") as z:
    z.writestr("word/document.xml", '<w:document %s><w:body/></w:document>' % W)
T = ('xmlns:office="urn:oasis:names:tc:opendocument:xmlns:office:1.0" '
     'xmlns:text="urn:oasis:names:tc:opendocument:xmlns:text:1.0"')
content = ('<office:document-content %s><office:body><office:text>'
           '<text:h text:outline-level="1">Shop Notes</text:h>'
           '<text:p>Customers want <text:span>fast</text:span> checkout.</text:p>'
           '<text:list><text:list-item><text:p>Card</text:p></text:list-item>'
           '<text:list-item><text:p>Wallet</text:p></text:list-item></text:list>'
           '<text:h text:outline-level="2">Later</text:h><text:p>Gift cards.</text:p>'
           '</office:text></office:body></office:document-content>') % T
with zipfile.ZipFile(os.path.join(d, "notes.odt"), "w") as z:
    z.writestr("mimetype", "application/vnd.oasis.opendocument.text")
    z.writestr("content.xml", content)
open(os.path.join(d, "broken.docx"), "wb").write(b"PK\x03\x04 this is not really a zip")
open(os.path.join(d, "brief.pdf"), "wb").write(b"%PDF-1.4\n%binary\x00\xff\n")
open(os.path.join(d, "logo.png"), "wb").write(b"\x89PNG\r\n\x1a\n\x00\x00")
PY
cat > "$F/page.html" <<'EOF'
<html><head><title>Ignore me</title><style>p{}</style></head><body>
<h1>Export Title</h1><p>First   paragraph
of the export.</p><ul><li>Apples</li><li>Pears</li></ul>
<ol><li>Step one</li></ol><h2>Section &amp; more</h2><p>Last.</p>
<script>alert(1)</script></body></html>
EOF
printf '{\\rtf1\\ansi{\\fonttbl{\\f0 Helvetica;}}{\\*\\generator Test;}\n\\pard\\outlinelevel0 Big Heading\\par\n\\pard Plain paragraph with caf\\'"'"'e9.\\par\n\\pard\\ls1{\\listtext \\u8226 \\tab}First item\\par\n\\pard\\ls1{\\listtext \\u8226 \\tab}Second item\\par\n}' > "$F/memo.rtf"
printf 'TODO\n\n- buy milk\n- call Sam\n\nNotes here.\n' > "$F/todo.txt"
printf '# Already markdown\n\n- kept\n' > "$F/brief.md"
: > "$F/empty.txt"
printf 'print("hi")\n' > "$F/sample/src/app.py"
printf 'def f(): pass\n' > "$F/helper.py"

# ── no arguments ─────────────────────────────────────────────────────
echo "usage: no arguments"
set +e; out="$(run)"; rc=$?; set -e
is  "no args exits 1" "$rc" "1"
has "no args prints usage" "$out" "usage: import-doc.py"
lacks "no args makes no folder" "$(ls "$B/docs/ideas")" "sources"

# ── one default run with every kind ──────────────────────────────────
echo "default run: one session folder, every kind"
before="$(cd "$B" && bash sprint.sh status </dev/null 2>&1 | grep 'Ideas:' || true)"
set +e
out="$(run "$F/brief.docx" "$F/notes.odt" "$F/page.html" "$F/memo.rtf" "$F/todo.txt" \
    "$F/brief.md" "$F/empty.docx" "$F/empty.txt" "$F/brief.pdf" "$F/logo.png" \
    "$F/helper.py" "$F/sample" "$F/broken.docx" "$F/nope.docx")"
rc=$?; set -e
echo "$out" | sed 's/^/    | /'
is "exit 0 when some came in" "$rc" "0"
last="$(printf '%s\n' "$out" | tail -1)"
case "$last" in
    docs/ideas/sources/[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]-[0-9][0-9][0-9][0-9]) ok "last line is the session folder" ;;
    *) bad "last line is the session folder (got: $last)" ;;
esac
S="$B/$last"
today="$(date +%Y-%m-%d)"

for f in brief.docx notes.odt page.html memo.rtf todo.txt brief.md empty.docx empty.txt brief.pdf logo.png helper.py; do
    same "$f copied byte-identical" "$F/$f" "$S/$f"
done
same "folder copied whole" "$F/sample/src/app.py" "$S/sample/src/app.py"
for f in brief.docx notes.odt page.html memo.rtf todo.txt brief.md; do
    is "$f.md opens with its header" "$(head -1 "$S/$f.md")" "> Brought in from \`$f\` on $today."
done

d="$(cat "$S/brief.docx.md")"
has ".docx heading 1"  "$d" "# Project Brief"
has ".docx heading 2"  "$d" "## Goals"
has ".docx paragraph"  "$d" "Ship a shop in a month."
has ".docx bullet"     "$d" "- Take payments"
has ".docx bullet 2"   "$d" "- Send receipts"
has ".docx numbered"   "$d" "1. Pick a host"
has ".docx list kinds split" "$d" "$(printf -- '- Send receipts\n\n1. Pick a host')"
has ".docx last para"  "$d" "Closing paragraph."

o="$(cat "$S/notes.odt.md")"
has ".odt heading 1" "$o" "# Shop Notes"
has ".odt span text" "$o" "Customers want fast checkout."
has ".odt list"      "$o" "- Card"
has ".odt list 2"    "$o" "- Wallet"
has ".odt heading 2" "$o" "## Later"

h="$(cat "$S/page.html.md")"
has ".html heading"     "$h" "# Export Title"
has ".html paragraph"   "$h" "First paragraph of the export."
has ".html bullet"      "$h" "- Pears"
has ".html numbered"    "$h" "1. Step one"
has ".html entity"      "$h" "## Section & more"
lacks ".html no script" "$h" "alert"
lacks ".html no title"  "$h" "Ignore me"

# loose lists (task 624): Markdown renderers, Notion and Confluence put blocks in <li>
html_md() {
    python3 - "$SB_SRC/docs/sprintbias/scripts/import-doc.py" "$1" <<'PY'
import importlib.util, sys
spec = importlib.util.spec_from_file_location("import_doc", sys.argv[1])
m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
print(m.convert_html("x.html", sys.argv[2].encode()))
PY
}
is ".html loose bullets one list" "$(html_md '<ul><li><p>Loose one</p></li><li><p>Loose two</p></li></ul>')" \
    "$(printf -- '- Loose one\n- Loose two')"
is ".html div in numbered item" "$(html_md '<ol><li><div>Div step</div></li></ol>')" "1. Div step"
is ".html two blocks one item" "$(html_md '<ul><li><p>A</p><p>B</p></li></ul>')" "- A B"
is ".html nested loose list" "$(html_md '<ul><li><p>Top</p><ul><li><p>Child</p></li></ul></li></ul>')" \
    "$(printf -- '- Top\n  - Child')"
is ".html empty loose item, paragraph after list" \
    "$(html_md '<ul><li><p>Kept</p></li><li><p></p></li></ul><p>After.</p>')" \
    "$(printf -- '- Kept\n\nAfter.')"
is ".html tight list unchanged" "$(html_md '<ul><li>Apples</li><li>Pears</li></ul>')" \
    "$(printf -- '- Apples\n- Pears')"
is ".html block inside a heading keeps it" "$(html_md '<h1><div>Wrapped</div></h1><p>Next.</p>')" \
    "$(printf -- '# Wrapped\n\nNext.')"

r="$(cat "$S/memo.rtf.md")"
has ".rtf heading"     "$r" "# Big Heading"
has ".rtf paragraph"   "$r" "Plain paragraph with café."
has ".rtf list"        "$r" "- First item"
has ".rtf list 2"      "$r" "- Second item"
lacks ".rtf no fonts"  "$r" "Helvetica"
lacks ".rtf no control words" "$r" "\\"

t="$(cat "$S/todo.txt.md")"
has ".txt heading line" "$t" "TODO"
has ".txt list"         "$t" "- call Sam"
has ".txt paragraph"    "$t" "Notes here."
m="$(cat "$S/brief.md.md")"
has ".md heading" "$m" "# Already markdown"
has ".md list"    "$m" "- kept"

is "empty .docx: header only" "$(wc -l < "$S/empty.docx.md" | tr -d ' ')" "1"
is "empty .txt: header only"  "$(wc -l < "$S/empty.txt.md" | tr -d ' ')" "1"

has "pdf listed by kind"    "$out" "brief.pdf (read it yourself)"
has "image listed by kind"  "$out" "logo.png (read it yourself)"
has "code listed by kind"   "$out" "helper.py (example code)"
has "folder listed by kind" "$out" "sample/ (example code)"
for f in brief.pdf logo.png helper.py; do
    if [ -e "$S/$f.md" ]; then bad "$f not converted"; else ok "$f not converted"; fi
done
if [ -e "$S/sample/src/app.py.md" ]; then bad "folder contents not converted"; else ok "folder contents not converted"; fi

has "corrupt zip: one line" "$out" "skipped    $F/broken.docx: not a readable .docx file"
has "missing path: one line" "$out" "skipped    $F/nope.docx: no such file or folder"
is  "corrupt and missing named once each" "$(grep -c 'skipped' <<<"$out")" "2"
if [ -e "$S/broken.docx" ]; then bad "unreadable file left out"; else ok "unreadable file left out"; fi
has "count line" "$out" "12 of 14 came in."

has "status counts ideas before" "$before" "Ideas:"
after="$(cd "$B" && bash sprint.sh status </dev/null 2>&1 | grep 'Ideas:' || true)"
is "status idea count unchanged" "$after" "$before"

# ── round trip: files a real word processor wrote ────────────────────
if command -v textutil >/dev/null 2>&1; then
    echo "round trip: textutil-written .docx, .odt, .rtf"
    printf '<h1>Real Heading</h1><p>Real paragraph.</p><ul><li>Real item</li></ul>' > "$F/real.html"
    for k in docx odt rtf; do textutil -convert "$k" -output "$F/real.$k" "$F/real.html" >/dev/null 2>&1; done
    out_rt="$(run --into "$TMP/rt" "$F/real.docx" "$F/real.odt" "$F/real.rtf")"
    has "real files all came in" "$out_rt" "3 of 3 came in."
    for k in docx odt rtf; do
        c="$(cat "$TMP/rt/real.$k.md" 2>/dev/null || true)"
        has "real .$k paragraph" "$c" "Real paragraph."
        has "real .$k list item" "$c" "- Real item"
        lacks "real .$k no markup" "$c" "<"
    done
else
    echo "round trip: textutil not found, skipped (macOS only)"
fi

# ── .html: the head ends without </head> ────────────────────────────
echo "html head: implied close"
printf '<html><head><meta charset="utf-8"><body><h1>No head close</h1><p>Body text</p>' > "$F/nohead-close.html"
printf '<head><title>T</title><h1>Bare</h1><p>Text</p>' > "$F/nobody.html"
printf '<h1>Only</h1><p>Para</p>' > "$F/bare.html"
printf '<html><head><title>Hidden title</title><style>p{color:red}</style><script>secret()</script><body><p>Shown.</p>' > "$F/open-head.html"
out_h="$(run --into "$TMP/hh" "$F/nohead-close.html" "$F/nobody.html" "$F/bare.html" "$F/open-head.html")"
has "head pages all came in" "$out_h" "4 of 4 came in."
c="$(cat "$TMP/hh/nohead-close.html.md")"
has "no </head>: heading kept"   "$c" "# No head close"
has "no </head>: body kept"      "$c" "Body text"
c="$(cat "$TMP/hh/nobody.html.md")"
has "no <body>: heading kept"    "$c" "# Bare"
has "no <body>: text kept"       "$c" "Text"
is  "no <body>: title dropped"   "$(grep -cx 'T' <<<"$c" || true)" "0"
c="$(cat "$TMP/hh/bare.html.md")"
has "no <head>: heading kept"    "$c" "# Only"
has "no <head>: para kept"       "$c" "Para"
c="$(cat "$TMP/hh/open-head.html.md")"
has "open head: body kept"       "$c" "Shown."
lacks "open head: no title"      "$c" "Hidden title"
lacks "open head: no style"      "$c" "color:red"
lacks "open head: no script"     "$c" "secret"

# ── .docx: a text box (mc:Choice + mc:Fallback copy) reads once ─────
echo "docx text boxes: one copy each"
python3 - "$F" <<'PY'
import sys, zipfile, os
NS = ('xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" '
      'xmlns:mc="http://schemas.openxmlformats.org/markup-compatibility/2006" '
      'xmlns:wps="http://schemas.microsoft.com/office/word/2010/wordprocessingShape" '
      'xmlns:v="urn:schemas-microsoft-com:vml"')
def box(text):
    return '<w:txbxContent><w:p><w:r><w:t>%s</w:t></w:r></w:p></w:txbxContent>' % text
def alt(text, choice=True):
    c = '<mc:Choice Requires="wps"><w:drawing><wps:txbx>%s</wps:txbx></w:drawing></mc:Choice>' % box(text)
    f = '<mc:Fallback><w:pict><v:textbox>%s</v:textbox></w:pict></mc:Fallback>' % box(text)
    return '<w:r><mc:AlternateContent>%s%s</mc:AlternateContent></w:r>' % (c if choice else "", f)
def run(t): return '<w:r><w:t xml:space="preserve">%s</w:t></w:r>' % t
body = ('<w:p>' + run("Before ") + alt("Box text") + run(" after") + '</w:p>'
        '<w:p>' + alt("First box") + run(" and ") + alt("Second box") + '</w:p>'
        '<w:p>' + alt("Old box", choice=False) + '</w:p>'
        '<w:sdt><w:sdtContent><w:p>' + alt("Control box") + '</w:p></w:sdtContent></w:sdt>'
        '<w:tbl><w:tr><w:tc><w:p>' + alt("Cell box") + '</w:p></w:tc><w:tc><w:p>' + run("Plain cell") + '</w:p></w:tc></w:tr></w:tbl>')
# paragraphs a cell, a text box or a wrapper hold (forms, repeating rows, w14 markup)
def para(t): return '<w:p>' + run(t) + '</w:p>'
tb2 = ('<w:r><mc:AlternateContent><mc:Choice Requires="wps"><w:drawing><wps:txbx><w:txbxContent>'
       + para("Box line one") + para("Box line two") + '</w:txbxContent></wps:txbx></w:drawing></mc:Choice></mc:AlternateContent></w:r>')
body += ('<w:tbl><w:tr><w:tc>' + para("Name") + para("Jason") + '</w:tc>'
         '<w:sdt><w:sdtContent><w:tc>' + para("Form cell") + '</w:tc></w:sdtContent></w:sdt></w:tr></w:tbl>'
         '<w:p>' + tb2 + '</w:p>'
         '<mc:AlternateContent><mc:Choice Requires="w14">' + para("Body alt") + '</mc:Choice>'
         '<mc:Fallback>' + para("Body alt") + '</mc:Fallback></mc:AlternateContent>'
         '<w:sdt><w:sdtContent><w:tbl><w:tr><w:tc>' + para("Ctl A") + '</w:tc><w:tc>' + para("Ctl B")
         + '</w:tc></w:tr></w:tbl></w:sdtContent></w:sdt>')
with zipfile.ZipFile(os.path.join(sys.argv[1], "boxes.docx"), "w") as z:
    z.writestr("word/document.xml", '<w:document %s><w:body>%s</w:body></w:document>' % (NS, body))
PY
out_b="$(run --into "$TMP/bx" "$F/boxes.docx")"
has "text-box file came in" "$out_b" "1 of 1 came in."
c="$(cat "$TMP/bx/boxes.docx.md")"
once() { is "$1" "$(grep -oF -- "$2" <<<"$c" | wc -l | tr -d ' ')" "1"; }
once "Choice+Fallback box reads once" "Box text"
has  "box stays inline with its paragraph" "$c" "Before Box text after"
once "first of two boxes once"  "First box"
once "second of two boxes once" "Second box"
has  "two boxes in document order" "$c" "First box and Second box"
once "Fallback-only box reads once" "Old box"
once "box in a content control once" "Control box"
once "box in a table cell once" "Cell box"
has  "table cell keeps the row" "$c" "| Cell box | Plain cell |"
has  "cell paragraphs stay separate words" "$c" "| Name Jason | Form cell |"
has  "text-box paragraphs stay separate words" "$c" "Box line one Box line two"
once "body-level AlternateContent reads once" "Body alt"
has  "table in a content control stays a table" "$c" "| Ctl A | Ctl B |"

# ── again: --into the same folder never overwrites ──────────────────
echo "again: --into the same folder"
sum1="$(cd "$S" && shasum brief.docx brief.docx.md todo.txt todo.txt.md)"
out2="$(run --into "$S" "$F/brief.docx" "$F/todo.txt" "$F/sample")"
is "--into prints that folder last" "$(printf '%s\n' "$out2" | tail -1)" "$last"
has "taken name gets -2"      "$out2" "brief-2.docx → brief-2.docx.md"
has "folder name gets -2"     "$out2" "sample-2/ (example code)"
same "-2 copy byte-identical" "$F/brief.docx" "$S/brief-2.docx"
out3="$(run --into "$S" "$F/brief.docx")"
has "third run gets -3" "$out3" "brief-3.docx → brief-3.docx.md"
is "earlier files unchanged" "$(cd "$S" && shasum brief.docx brief.docx.md todo.txt todo.txt.md)" "$sum1"

# ── a second default run in the same minute starts a new folder ─────
echo "again: default run in a taken minute"
stamp="$(basename "$S")"
out4="$(run "$F/todo.txt")"
l4="$(printf '%s\n' "$out4" | tail -1)"
if [ "$l4" = "docs/ideas/sources/$stamp-2" ] || [ "$l4" != "$last" ]; then ok "new default run gets its own folder"; else bad "new default run gets its own folder (got $l4)"; fi
if [ "$l4" != "$last" ] && [ -f "$B/$l4/todo.txt.md" ]; then ok "new folder holds the import"; else bad "new folder holds the import"; fi

# ── none came in ─────────────────────────────────────────────────────
echo "none came in"
n_before="$(ls "$B/docs/ideas/sources" | wc -l | tr -d ' ')"
set +e; out5="$(run "$F/nope.docx" "$F/broken.docx")"; rc=$?; set -e
is  "exit 1 when none came in" "$rc" "1"
has "both named" "$out5" "0 of 2 came in."
is  "no empty folder left" "$(ls "$B/docs/ideas/sources" | wc -l | tr -d ' ')" "$n_before"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
