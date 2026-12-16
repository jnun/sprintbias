#!/usr/bin/env bash
# test-tests-use-src.sh — the suite tests src/, the code being built (#991).
# docs/sprintbias/, the root sprint.sh, DOCUMENTATION.md, GETSTARTED.md and
# docs/*/.TEMPLATE-* are the installed copy that runs this repo; a test that
# loads them through a repo-root path checks the last release, not the change.
# This guard fails on any such line in docs/tests/, naming file and line, and
# proves itself on probe files; it also proves lib-src.sh stops, in one line,
# on a src/ missing a piece. A test of the installed copy itself carries
# `# sb:tests-installed-copy <why>` and is skipped.
# Alone: bash docs/tests/test-tests-use-src.sh

set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
PASS=0
FAIL=0
ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }

# scan FILE... → one "file:line: text" per line that loads the installed copy.
scan() {
    python3 - "$@" <<'PY'
import os, re, sys

SHIPPED = r'(?:docs/sprintbias(?![\w.-])|sprint\.sh(?![\w.-])|DOCUMENTATION\.md|GETSTARTED\.md|docs/(?:\*|[\w.-]+)/\.TEMPLATE)'
REL = re.compile(r'(?<![\w/$.}-])(?:\./)?' + SHIPPED)
FIXED_ROOTS = {'ROOT', 'REPO', 'PROJECT_ROOT', '_PTY_ROOT', '_REPO'}
MARK = re.compile(r'^\s*#\s*sb:tests-installed-copy\s+\S')
ASSIGN = re.compile(r'^\s*(?:export\s+|local\s+)?([A-Za-z_]\w*)=(.*)$')
# A repo-root path: two levels up from the tests folder, or git's top level.
TESTS_DIR = r'\$\{?(?:HERE|SCRIPT_DIR|TESTS)\}?"?'
ROOT_RHS = re.compile(r'(?:dirname|' + TESTS_DIR + r')[^;]*/\.\./\.\.["/)}]|--show-toplevel|%/docs/tests\}')
# docs/ itself, one level up from the tests folder.
DOCS_RHS = re.compile(r'dirname[^;]*\)/\.\.["/)]')
# The repo root named inline: two levels up from the tests folder, or git's top level.
DIRNAME_UP = re.compile(r'(?:dirname[^;]*\)"?|' + TESTS_DIR + r')/\.\./(?:sprintbias\b|\.\./' + SHIPPED + r')'
                        r'|--show-toplevel\)"?/' + SHIPPED)

def unlabel(line):
    """Blank each quoted phrase with a space and no expansion or command
    (a label, a message, an expected line), so prose that names a file is
    not read as a path."""
    out, i = [], 0
    while i < len(line):
        q = line[i]
        if q not in '"\'' or (i and line[i - 1] == '\\'):
            out.append(q); i += 1; continue
        j = i + 1
        while j < len(line) and line[j] != q:
            j += 2 if (q == '"' and line[j] == '\\') else 1
        if j >= len(line):  # runs on past this line
            out.append(q + (unlabel(line[i + 1:]) if q == '"' else line[i + 1:])); break
        body = line[i + 1:j]
        code = r'[$`]|\bsource\b|\bbash\b' + ('' if q == '"' else '|;')
        if ' ' in body and not re.search(code, body):
            out.append(q + q)
        else:
            out.append(q + (unlabel(body) if q == '"' else body) + q)
        i = j + 1
    return ''.join(out)

def hits(path):
    try:
        lines = open(path, encoding='utf-8', errors='replace').read().split('\n')
    except OSError:
        return []
    if any(MARK.match(l) for l in lines):
        return []
    roots, docs = set(FIXED_ROOTS), set()
    for l in lines:
        m = ASSIGN.match(l)
        if not m or 'SB_SRC' in m.group(2):
            continue
        if ROOT_RHS.search(m.group(2)):
            roots.add(m.group(1))
        elif m.group(1) in FIXED_ROOTS and not re.match(r'"?\$\{?(?:' + '|'.join(FIXED_ROOTS) + r')\}?"?\s*$', m.group(2)):
            roots.discard(m.group(1))  # the name holds a sandbox here
        elif DOCS_RHS.search(m.group(2)) and '../sprintbias' not in m.group(2):
            docs.add(m.group(1))
    rv = '|'.join(sorted(roots))
    root_path = re.compile(r'\$\{?(?:' + rv + r')\}?"?/' + SHIPPED)
    cd_root = re.compile(r'\b(?:cd|pushd)\s+(?:--\s+)?"?\$\{?(?:' + rv + r')\}?/?"?(?=\s|;|\)|&|\|\||$)')
    top_cd = re.compile(r'^(?:cd|pushd|popd)\b')
    ANY_CD = re.compile(r'\b(?:cd|pushd|popd)\b')
    docs_path = (re.compile(r'\$\{?(?:' + '|'.join(sorted(docs)) + r')\}?/(?:sprintbias\b|[\w.-]+/\.TEMPLATE|\.\./' + SHIPPED + ')')
                 if docs else None)
    # at_root: after a top-level cd to the repo root; away: a command that
    # cd's elsewhere and runs on over continuation lines.
    out, at_root, away = [], False, False
    for n, l in enumerate(lines, 1):
        code = l.strip()
        if code.startswith('#'):
            continue
        bad = bool(root_path.search(l) or DIRNAME_UP.search(l) or (docs_path and docs_path.search(l)))
        m = cd_root.search(l)
        if not bad and ((at_root and not away) or m):
            tail = l if not m else l[m.end():]
            other = ANY_CD.search(tail)
            bad = bool(REL.search(unlabel(tail[:other.start()] if other and not m else tail)))
        if at_root and not m and ANY_CD.search(l):
            away = l.endswith('\\')
        elif away:
            away = l.endswith('\\')
        if top_cd.match(l):
            at_root = bool(m)
        if bad:
            out.append('%s:%d: %s' % (path, n, code))
    return out

for p in sys.argv[1:]:
    for h in hits(p):
        print(h)
PY
}

echo "=== the guard names each form of loading the installed copy (probe files) ==="
# - fail: a test that copies the repo's docs/sprintbias/ into its board checks the last release.
P="$TMP/probe"; mkdir -p "$P"
cat > "$P/test-bad.sh" <<'EOF'
#!/usr/bin/env bash
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TOP="$(git rev-parse --show-toplevel)"
DOCS_SRC="$(cd "$(dirname "$0")/.." && pwd)"
cp -R "$ROOT/docs/sprintbias/." "$B/docs/sprintbias/"
source "$REPO/docs/sprintbias/lib.sh"
cp "$ROOT/sprint.sh" "$B/"
grep -q x "$PROJECT_ROOT/DOCUMENTATION.md"
cp "${ROOT}/docs/tasks/.TEMPLATE-task.md" "$B/docs/tasks/"
SB="$(cd "$(dirname "$0")/../sprintbias" && pwd)"
out="$(cd "$ROOT" && bash -c 'source docs/sprintbias/lib.sh; f')"
cat "$TOP/GETSTARTED.md"
cp "$DOCS_SRC/crew/.TEMPLATE-crew.md" "$B/"
cd "$ROOT"
PATH=/x ./sprint.sh status
cd "$B"
bash "$ROOT"/sprint.sh status
cp -R "$HERE/../../docs/sprintbias" "$B/docs/"
source "$(git rev-parse --show-toplevel)/docs/sprintbias/lib.sh"
pushd "$ROOT" >/dev/null; ./sprint.sh status; popd
(cd "$ROOT/" && ./sprint.sh status)
TOPDIR="${HERE%/docs/tests}"
cp -R "$TOPDIR/docs/sprintbias" "$B/"
cd -- "$ROOT"
bash sprint.sh status
EOF
cat > "$P/test-good.sh" <<'EOF'
#!/usr/bin/env bash
REPO="$TMP/sprintbias-copy"
mkdir -p "$REPO/docs/sprintbias/scripts"
# cp -R "$ROOT/docs/sprintbias/." is how this used to read
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cp -R "$SB_SRC/docs/sprintbias/." "$B/docs/sprintbias/"
cp "$SB_SRC/sprint.sh" "$B/"; (cd "$B" && bash docs/sprintbias/scripts/plan-check.sh 1)
grep -q x "$B/docs/sprintbias/lib.sh" "$ROOT/docs/guides/running-tests.md" "$ROOT/setup.sh" "$ROOT/docs/sprintbias.conf"
ok "the manual points at GETSTARTED.md"
cd "$ROOT"
bash docs/tests/test-x.sh
check "the step is named" "$(grep -c 'sprint.sh status failed in the install' <<<"$OUT")" "1"
out="$(cd "$B" && NO_COLOR=1 \
    ./sprint.sh work 2>&1)"
cd "$B"
bash sprint.sh status
EOF
cat > "$P/test-marked.sh" <<'EOF'
#!/usr/bin/env bash
# sb:tests-installed-copy it compares the installed copy with src/
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
diff -r "$ROOT/docs/sprintbias" "$SB_SRC/docs/sprintbias"
EOF
out="$(scan "$P/test-bad.sh" "$P/test-good.sh" "$P/test-marked.sh")"
# - fail (breaker): a quote before the slash, a path up from the tests folder,
#   git's top level inline, pushd, cd "$ROOT/", ${HERE%/docs/tests} and cd -- slipped past.
for n in 5 6 7 8 9 10 11 12 13 15 17 18 19 20 21 23 25; do
    if grep -q "^$P/test-bad.sh:$n: " <<<"$out"; then ok "names test-bad.sh line $n: $(sed -n "${n}p" "$P/test-bad.sh")"
    else bad "misses test-bad.sh line $n: $(sed -n "${n}p" "$P/test-bad.sh")"; fi
done
# - fail: the guard flags a test's own sandbox, a dev file or a comment, so people learn to ignore it.
if grep -q 'test-good.sh' <<<"$out"; then bad "flags the sandbox, dev-file and comment forms:"; grep 'test-good.sh' <<<"$out" | sed 's/^/      /'
else ok "leaves sandbox paths, dev files, labels and comments alone"; fi
# - fail: a test of the installed copy itself cannot be written at all.
if grep -q 'test-marked.sh' <<<"$out"; then bad "flags a file marked sb:tests-installed-copy"
else ok "skips a file marked sb:tests-installed-copy"; fi
if grep -q 'test-bad.sh:[1-4]: ' <<<"$out"; then bad "flags a root assignment itself"; else ok "the root assignments alone are not hits"; fi

echo "=== every test in docs/tests/ (and its fixtures) exercises src/ ==="
# - fail: a test edited after this task copies the installed copy again and proves the old code.
files=()
for f in "$HERE"/*.sh "$HERE"/fixtures/*/*.sh; do
    case "${f##*/}" in test-tests-use-src.sh|lib-src.sh) continue ;; esac
    files+=("$f")
done
real="$(scan "${files[@]}")"
if [ -z "$real" ]; then ok "no test in docs/tests/ loads the installed copy (${#files[@]} scripts)"
else
    bad "these test lines load the installed copy; use \$SB_SRC (lib-src.sh) or mark a test of the installed copy:"
    sed "s|^$HERE/|      docs/tests/|" <<<"$real"
fi
# - fail: a script names $SB_SRC without sourcing lib-src.sh, so the path reads /docs/sprintbias.
srcd=" lib-src.sh "
for _ in 1 2 3; do
    for f in "$HERE"/lib-*.sh; do
        b="${f##*/}"; case "$srcd" in *" $b "*) continue ;; esac
        for l in $srcd; do grep -qE "^[^#]*(\.|source) .*$l" "$f" && { srcd="$srcd$b "; break; }; done
    done
done
orphans=""
for f in "${files[@]}"; do
    grep -q 'SB_SRC' "$f" || continue
    found=0
    for l in $srcd; do grep -qE "^[^#]*(\.|source) .*$l" "$f" && { found=1; break; }; done
    [ "$found" = 1 ] || orphans="$orphans ${f##*/}"
done
if [ -z "$orphans" ]; then ok "every script that names \$SB_SRC sources lib-src.sh (directly or through a lib)"
else bad "names \$SB_SRC without sourcing lib-src.sh:$orphans"; fi

# - fail: a sandbox name swapped for $SB_SRC writes the test's fixture into src/, the release tree.
writes_src() { grep -nE '(>>?|tee( -a)?)[[:space:]]*"?\$\{?SB_SRC|(^|[;&|({[:space:]])(rm|mkdir|touch|chmod|mv|ln|sed -i)[[:space:]][^;|]*\$\{?SB_SRC|(^|[;&|({[:space:]])cp[[:space:]].*[[:space:]]"?\$\{?SB_SRC[^[:space:]]*"?[[:space:]]*($|;|\))' "$@" 2>/dev/null || true; }
printf 'printf x > "$SB_SRC/docs/sprintbias/lib.sh"\nmkdir -p "$SB_SRC/docs/x"\ncp a "$SB_SRC/sprint.sh"\ncp -R "$SB_SRC/docs/sprintbias" "$B/docs/"\n' > "$P/test-writes.sh"
w="$(writes_src "$P/test-writes.sh" | cut -d: -f1 | tr '\n' ' ')"
if [ "$w" = "1 2 3 " ]; then ok "the write check names a redirect, a mkdir and a cp into src/, and passes a copy out of it"
else bad "the write check named lines: $w (want 1 2 3)"; fi
w="$(writes_src "${files[@]}")"
if [ -z "$w" ]; then ok "no test writes into src/"
else bad "these test lines write into src/, the release tree; write to the sandbox:"; sed "s|^$HERE/|      docs/tests/|" <<<"$w"; fi

echo "=== lib-src.sh stops on a src/ missing a piece ==="
mk() { rm -rf "$TMP/r"; mkdir -p "$TMP/r/docs/tests" "$TMP/r/src/docs/sprintbias"
       cp "$HERE/lib-src.sh" "$TMP/r/docs/tests/"; : > "$TMP/r/src/sprint.sh"
       : > "$TMP/r/src/docs/sprintbias/lib.sh"; }
load() { bash -c '. "$1/docs/tests/lib-src.sh"; echo "reached $SB_SRC"' _ "$TMP/r" 2>&1; }
# - fail: a clone without src/docs/sprintbias/ silently tests the installed copy and passes.
mk; rm -rf "$TMP/r/src/docs/sprintbias"
rc=0; o="$(load)" || rc=$?
if [ "$rc" != 0 ] && [ "$(wc -l <<<"$o" | tr -d ' ')" = 1 ] && grep -qF 'missing src/docs/sprintbias/' <<<"$o"; then
    ok "no src/docs/sprintbias/: stops in one line naming it"
else bad "no src/docs/sprintbias/: rc=$rc, said: $o"; fi
mk; rm -f "$TMP/r/src/sprint.sh"
rc=0; o="$(load)" || rc=$?
if [ "$rc" != 0 ] && [ "$(wc -l <<<"$o" | tr -d ' ')" = 1 ] && grep -qF 'missing src/sprint.sh' <<<"$o"; then
    ok "no src/sprint.sh: stops in one line naming it"
else bad "no src/sprint.sh: rc=$rc, said: $o"; fi
mk; mkdir -p "$TMP/r/docs/sprintbias"
rc=0; o="$(load)" || rc=$?
if [ "$rc" = 0 ] && [ "$o" = "reached $TMP/r/src" ]; then ok "a whole src/: SB_SRC is src/, never docs/"
else bad "a whole src/: rc=$rc, said: $o"; fi

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
