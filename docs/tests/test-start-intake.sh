#!/usr/bin/env bash
# Test: ./sprint.sh start <file|folder>… — the person's files come in before the
# session opens (split from test-start.sh). A stub CLI logs the prompt start.sh
# hands it, so the log shows which folder the AI is told about. Covers one
# file, several files plus a folder, a name with spaces and parentheses (given
# relative to the caller's folder), no paths, every path missing, no python3 on
# PATH, a failing python3 stub, two runs in one minute, `start .`, the
# protocol's drop-in rules, and the help line.

set -uo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
PASS=0; FAIL=0
ok()  { PASS=$((PASS + 1)); echo "  PASS: $1"; }
bad() { FAIL=$((FAIL + 1)); echo "  FAIL: $1"; }
has()   { if grep -qF -- "$3" <<<"$2"; then ok "$1"; else bad "$1 (missing: $3)"; fi; }
lacks() { if grep -qF -- "$3" <<<"$2"; then bad "$1 (found: $3)"; else ok "$1"; fi; }

SB="$SB_SRC/docs/sprintbias"
PASS=0; FAIL=0

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
export NO_COLOR=1

echo "=== start <file|folder> ==="

B="$TMP/proj"
mkdir -p "$B/docs/tasks"/{backlog,next,doing,review,done,blocked} "$B/docs/ideas" "$B/docs/features" "$B/docs/plans" "$B/docs/tmp"
cp -R "$SB" "$B/docs/sprintbias"
cp "$SB_SRC/sprint.sh" "$B/sprint.sh"
rm -f "$B/docs/sprintbias.local.conf"
git -C "$B" init -q

# The person's material lives outside the project, as on a real machine.
IN="$TMP/inbox"
mkdir -p "$IN/sample code"
printf 'Salon booking\n\nClients pick a time.\n' > "$IN/notes.txt"
printf '%%PDF-1.4 brief\n' > "$IN/brief.pdf"
printf 'print("hi")\n' > "$IN/sample code/app.py"
python3 - "$IN/My Brief (final).docx" <<'PY'
import sys, zipfile
body = ('<?xml version="1.0"?><w:document xmlns:w="http://schemas.openxmlformats.org/'
        'wordprocessingml/2006/main"><w:body><w:p><w:r><w:t>Book a haircut online</w:t>'
        '</w:r></w:p></w:body></w:document>')
with zipfile.ZipFile(sys.argv[1], "w") as z:
    z.writestr("[Content_Types].xml", '<?xml version="1.0"?><Types/>')
    z.writestr("word/document.xml", body)
PY

# Stub CLI named claude: appends every argument it was handed to docs/tmp/start-log.
mkdir -p "$TMP/bin"
cat > "$TMP/bin/claude" <<'STUB'
#!/usr/bin/env bash
{ printf '%s\n' "$@"; echo "=== end of run ==="; } >> docs/tmp/start-log
exit 0
STUB
chmod +x "$TMP/bin/claude"

# A PATH with every tool but python3 (each PATH folder that holds a python is
# copied as links without it), and one whose python3 exits non-zero (a stock
# Mac's /usr/bin/python3 stub without the developer tools).
mkdir -p "$TMP/badpy"
NOPY=""; i=0
IFS=: read -r -a _dirs <<<"$PATH"
for d in "${_dirs[@]}"; do
    [ -d "$d" ] || continue
    if compgen -G "$d/python3*" >/dev/null || [ -e "$d/python" ]; then
        i=$((i + 1)); mkdir -p "$TMP/nopy$i"
        ln -s "$d"/* "$TMP/nopy$i"/ 2>/dev/null || true
        rm -f "$TMP/nopy$i"/python3* "$TMP/nopy$i/python"
        d="$TMP/nopy$i"
    fi
    NOPY="${NOPY:+$NOPY:}$d"
done
printf '#!/bin/sh\necho "xcode-select: note: no developer tools were found" >&2\nexit 1\n' > "$TMP/badpy/python3"
chmod +x "$TMP/badpy/python3"

SRC="$B/docs/ideas/sources"
run() {  # run PATH CALLER_DIR ARGS… → output; rc in $RC; the stub's log in $LOG
    local path="$1" dir="$2"; shift 2
    rm -f "$B/docs/tmp/start-log"
    RC=0
    OUT="$(cd "$dir" && env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT -u SPRINTBIAS_IN_AGENT \
        -u SPRINTBIAS_MODEL_DEFAULT -u SPRINTBIAS_CALLER_DIR PATH="$TMP/bin:$path" SPRINTBIAS_CLI=claude \
        SPRINTBIAS_MODE=exec bash "$B/sprint.sh" start "$@" </dev/null 2>&1)" || RC=$?
    LOG="$(cat "$B/docs/tmp/start-log" 2>/dev/null || true)"
}
folders() { find "$SRC" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort; }
newest()  { folders | tail -n 1; }
pattern='^[0-9]{4}-[0-9]{2}-[0-9]{2}-[0-9]{4}(-[0-9]+)?$'

echo "Test: no paths runs no intake and opens the session as before"
run "$PATH" "$B"
[ "$RC" -eq 0 ] && ok "exits 0" || bad "exits 0 (got $RC)"
[ ! -e "$SRC" ] && ok "makes no sources folder" || bad "makes no sources folder"
lacks "no intake line" "$OUT" "Bringing in your files"
lacks "prompt names no files" "$LOG" "THEIR FILES"
has "greets and asks" "$LOG" "ask what they want"

echo "Test: one file comes in and the prompt names its folder"
run "$PATH" "$B" "$IN/notes.txt"
[ "$RC" -eq 0 ] && ok "exits 0" || bad "exits 0 (got $RC)"
F1="$(newest)"; rel1="docs/ideas/sources/$(basename "$F1")"
[[ "$(basename "$F1")" =~ $pattern ]] && ok "folder is YYYY-MM-DD-HHMM" || bad "folder is YYYY-MM-DD-HHMM (got $F1)"
[ -f "$F1/notes.txt.md" ] && ok "readable .md beside the copy" || bad "readable .md beside the copy"
has "converter lines shown" "$OUT" "1 of 1 came in."
has "prompt names the folder" "$LOG" "came in to $rel1/"
has "opening names the folder" "$LOG" "The person brought files to $rel1/"
cp -R "$F1" "$TMP/first-snapshot"

echo "Test: again and after — a second run in the same minute makes a new folder"
run "$PATH" "$B" "$IN/notes.txt"
n="$(folders | wc -l | tr -d ' ')"
[ "$n" = 2 ] && ok "two folders" || bad "two folders (got $n)"
F2="$(newest)"
[ "$F2" != "$F1" ] && ok "second run names its own folder" || bad "second run names its own folder"
has "prompt names the second folder" "$LOG" "came in to docs/ideas/sources/$(basename "$F2")/"
diff -r "$TMP/first-snapshot" "$F1" >/dev/null && ok "first folder byte-identical" || bad "first folder byte-identical"

echo "Test: several files plus a folder, mixed with words"
run "$PATH" "$B" "a salon site" "$IN/notes.txt" "$IN/brief.pdf" "$IN/sample code"
F="$(newest)"
[ -f "$F/notes.txt.md" ] && [ -f "$F/brief.pdf" ] && [ -f "$F/sample code/app.py" ] \
    && ok "files and folder came in" || bad "files and folder came in ($(ls "$F" 2>&1))"
has "3 of 3 came in" "$OUT" "3 of 3 came in."
has "words still open the run" "$LOG" "The person said: a salon site"
has "prompt names the folder" "$LOG" "came in to docs/ideas/sources/$(basename "$F")/"

echo "Test: a name with spaces and parentheses, relative to the caller's folder"
run "$PATH" "$IN" "My Brief (final).docx"
F="$(newest)"
[ -f "$F/My Brief (final).docx" ] && ok "original kept under its name" || bad "original kept under its name ($(ls "$F" 2>&1))"
grep -qF "Book a haircut online" "$F/My Brief (final).docx.md" 2>/dev/null \
    && ok "converted to .md" || bad "converted to .md"
has "prompt names the folder" "$LOG" "came in to docs/ideas/sources/$(basename "$F")/"
lacks "the name is not read as words" "$LOG" "The person said:"

echo "Test: every path missing — converter lines, no folder named, session opens"
before="$(folders | wc -l | tr -d ' ')"
run "$PATH" "$IN" "gone.docx" "also gone.pdf"
[ "$RC" -eq 0 ] && ok "exits 0" || bad "exits 0 (got $RC)"
has "skipped line names the path as typed" "$OUT" "skipped    gone.docx: no such file or folder"
has "converter count" "$OUT" "0 of 2 came in."
has "says none came in" "$OUT" "No files came in"
after="$(folders | wc -l | tr -d ' ')"
[ "$before" = "$after" ] && ok "no new folder" || bad "no new folder ($before → $after)"
lacks "prompt names no folder" "$LOG" "came in to docs/ideas/sources/"
has "prompt says none came in" "$LOG" "THEIR FILES: none came in"
has "session still opened" "$LOG" "=== end of run ==="

for mode in nopy badpy; do
    if [ "$mode" = nopy ]; then
        echo "Test: python3 absent from PATH — originals kept as-is"; P="$NOPY"
    else
        echo "Test: a failing python3 stub — originals kept as-is"; P="$TMP/badpy:$PATH"
    fi
    before="$(folders | wc -l | tr -d ' ')"
    run "$P" "$B" "$IN/My Brief (final).docx" "$IN/sample code" "$IN/gone.txt"
    [ "$RC" -eq 0 ] && ok "$mode: exits 0" || bad "$mode: exits 0 (got $RC; $OUT)"
    F="$(newest)"
    after="$(folders | wc -l | tr -d ' ')"
    [ "$after" = $((before + 1)) ] && ok "$mode: one new folder" || bad "$mode: one new folder ($before → $after)"
    [[ "$(basename "$F")" =~ $pattern ]] && ok "$mode: same folder pattern" || bad "$mode: same folder pattern (got $F)"
    cmp -s "$IN/My Brief (final).docx" "$F/My Brief (final).docx" && ok "$mode: original byte-identical" || bad "$mode: original byte-identical"
    [ -f "$F/sample code/app.py" ] && ok "$mode: folder copied" || bad "$mode: folder copied"
    [ "$(grep -c 'kept as-is\|Kept .* as-is' <<<"$OUT")" = 1 ] && ok "$mode: one kept-as-is line" || bad "$mode: one kept-as-is line ($OUT)"
    has "$mode: prompt names the folder" "$LOG" "came in to docs/ideas/sources/$(basename "$F")/"
done

# Polish (plan 36): `start .` hands over the project folder itself, which holds the
# sources folder. The converter skips it; the copy fallback skips it the same way
# instead of copying the whole project, .git included, into itself.
for mode in converter badpy; do
    echo "Test ($mode): start . skips the folder that holds the sources folder"
    if [ "$mode" = converter ]; then P="$PATH"; else P="$TMP/badpy:$PATH"; fi
    before="$(folders | wc -l | tr -d ' ')"
    run "$P" "$B" .
    [ "$RC" -eq 0 ] && ok "$mode dot: exits 0" || bad "$mode dot: exits 0 (got $RC)"
    has "$mode dot: names why" "$OUT" "it holds the folder files are copied into"
    has "$mode dot: says none came in" "$OUT" "No files came in"
    [ "$(folders | wc -l | tr -d ' ')" = "$before" ] && ok "$mode dot: no new folder" || bad "$mode dot: no new folder"
    [ -z "$(find "$SRC" -name .git 2>/dev/null)" ] && ok "$mode dot: project not copied into itself" || bad "$mode dot: project not copied into itself"
done

echo "Test: the fallback's clash rule matches import-doc.py's (-2 suffix)"
grep -qF '"%s-%d" % (stamp, n)' "$SB/scripts/import-doc.py" && ok "converter uses <stamp>-N" || bad "converter uses <stamp>-N"
grep -qF 'dest="$base/$stamp-$n"' "$SB/scripts/start.sh" && ok "start.sh uses <stamp>-N" || bad "start.sh uses <stamp>-N"
grep -qF 'strftime("%Y-%m-%d-%H%M")' "$SB/scripts/import-doc.py" && grep -qF 'date +%Y-%m-%d-%H%M' "$SB/scripts/start.sh" \
    && ok "same stamp format" || bad "same stamp format"

echo "Test: ai/start.md covers files dropped in mid-session"
P="$(cat "$SB/ai/start.md")"
has "runs import-doc --into the folder" "$P" "import-doc.py --into <that folder>"
has "without --into when no folder yet" "$P" "With no folder yet, run it without \`--into\`"
has "uses the printed folder" "$P" "use the folder it prints"
has "saves pasted text as .md" "$P" "save it as a \`.md\` file in the"
has "reads PDF, image and folder itself" "$P" "**PDF, image and folder items** come in as copies: read them yourself"

echo "Test: help and registry show the usage and the Google Docs export line"
H="$(cat "$SB/help/start.md")"
has "help usage" "$H" "./sprint.sh start [file or folder…]"
has "Google Docs export line" "$H" "From Google Docs, export first: File, Download, then Microsoft Word (.docx) or Markdown (.md)."
suffix="$(awk -F'|' '{c=$1; gsub(/ /,"",c); if (c=="start") {s=$3; gsub(/^ +| +$/,"",s); print s; exit}}' "$SB/help/_registry")"
[ "$suffix" = "[file or folder…]" ] && ok "registry usage-suffix matches" || bad "registry usage-suffix matches (got $suffix)"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
