#!/usr/bin/env bash
# test-lib-unused.sh — dead-weight guard for the shared library and settings.
#
# Covers: every function defined in docs/sprintbias/lib.sh has a caller in
# shipped code (docs/sprintbias/ and sprint.sh; comment lines and tests do not
# count; recursion and calls from other unused functions do not count), and
# every docs/sprintbias/config key is read by shipped code. A name built from
# a literal and a variable (MODEL_${suffix}, "_cmd_$kind") counts as a call or
# read of every name it can form. The check's own cases run in a sandbox
# first, then the check runs on this repo.
#
# Usage: bash docs/tests/test-lib-unused.sh
#        bash docs/tests/test-lib-unused.sh --scan ROOT   (just the check)

set -u
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

# scan ROOT -> prints "unused function: NAME" / "unused config key: KEY" per
# finding and "Findings: N"; exits 1 when N > 0.
scan() {
    python3 -I - "$1" <<'PY'
import os, re, sys

root = sys.argv[1]
fw = os.path.join(root, "docs", "sprintbias")
lib = os.path.join(fw, "lib.sh")
cfg = os.path.join(fw, "config")
SKIP_DIRS = {"tmp", "__pycache__"}
SKIP_FILES = {"config.local"}

def is_shell(path):
    if path.endswith((".sh", ".bash", ".zsh", ".py")):
        return True
    if "." in os.path.basename(path):
        return False
    try:
        with open(path, errors="replace") as f:
            first = f.readline()
    except OSError:
        return False
    return first.startswith("#!") or os.path.basename(path) == "config"

def strip_comment(line):
    """Drop a full comment line, or a trailing ' # ...' outside quotes."""
    s = line.lstrip()
    if s.startswith("#"):
        return ""
    m = re.search(r"\s#\s", line)
    if m:
        head = line[:m.start()]
        if head.count('"') % 2 == 0 and head.count("'") % 2 == 0:
            return head
    return line

def code_lines(path):
    with open(path, errors="replace") as f:
        lines = f.read().split("\n")
    if is_shell(path):
        return [strip_comment(l) for l in lines]
    return lines

files = []
for d, dirs, names in os.walk(fw):
    dirs[:] = [x for x in dirs if x not in SKIP_DIRS]
    for n in names:
        if n not in SKIP_FILES:
            files.append(os.path.join(d, n))
launcher = os.path.join(root, "sprint.sh")
if os.path.isfile(launcher):
    files.append(launcher)

# --- functions defined in lib.sh, with the extent of each top-level body ---
DEF = re.compile(r"^(\s*)(?:function\s+)?([A-Za-z_][A-Za-z0-9_]*)\s*\(\)\s*(\{.*)?$")
lib_lines = code_lines(lib) if os.path.isfile(lib) else []
defs = {}        # name -> owner of its definition (None at top level)
owner_of = []    # per lib line: the top-level function it sits in, or None
cur = None
for line in lib_lines:
    m = DEF.match(line)
    if cur is None and m and m.group(1) == "":
        name = m.group(2)
        defs[name] = None
        body = m.group(3) or ""
        one_line = body.count("{") > 0 and body.count("{") == body.count("}")
        owner_of.append(name)
        cur = None if one_line else name
        continue
    if cur is not None and m and m.group(1) != "":
        defs.setdefault(m.group(2), cur)   # nested helper inside cur
    owner_of.append(cur)
    if cur is not None and line.startswith("}"):
        cur = None

# A call is the bare word: not $name / ${name, not name= or name[.
CALL = r"(?<![\w$\{#!])%s(?![\w=\[])"
# A built name: a literal joined to a variable, e.g. MODEL_${suffix}, _x_$k.
BUILT = re.compile(r"([A-Za-z_][A-Za-z0-9_]*_)\$\{?[A-Za-z_]")

def scan_text(lines, owners):
    """Yield (owner, line) for every code line; owner None = a root."""
    for i, l in enumerate(lines):
        if l.strip():
            yield (owners[i] if owners else None), l

sources = []     # (owner, line)
for p in files:
    if os.path.abspath(p) == os.path.abspath(lib):
        sources.extend(scan_text(lib_lines, owner_of))
    else:
        sources.extend(scan_text(code_lines(p), None))

names = sorted(defs, key=len, reverse=True)
pat = {n: re.compile(CALL % re.escape(n)) for n in names}
word = re.compile(r"[A-Za-z_][A-Za-z0-9_]*")
edges = {}       # caller owner -> set of callees
roots = set()
for owner, l in sources:
    hit = set()
    for w in set(word.findall(l)):
        if w in pat and pat[w].search(l):
            hit.add(w)
    for pre in BUILT.findall(l):
        hit.update(n for n in names if n.startswith(pre) and n != pre)
    for n in hit:
        if owner is None:
            roots.add(n)
        elif n != owner:
            edges.setdefault(owner, set()).add(n)

# nested helpers live while their outer function lives
for n, outer in defs.items():
    if outer:
        edges.setdefault(outer, set()).add(n)

live, todo = set(), list(roots)
while todo:
    n = todo.pop()
    if n in live:
        continue
    live.add(n)
    todo.extend(edges.get(n, ()))

findings = ["unused function: %s" % n for n in sorted(defs) if n not in live]

# --- config keys: read by shipped code other than the config file itself ---
keys = []
if os.path.isfile(cfg):
    for l in code_lines(cfg):
        m = re.match(r"^([A-Z][A-Z0-9_]*)=", l)
        if m:
            keys.append(m.group(1))
code = []
for p in files:
    if os.path.abspath(p) != os.path.abspath(cfg) and is_shell(p):
        code.extend(code_lines(p))
text = "\n".join(code)
prefixes = set(BUILT.findall(text))
for k in keys:
    if re.search(r"(?<![\w])%s(?!\w)" % re.escape(k), text):
        continue
    if any(k.startswith(pre) for pre in prefixes):
        continue
    findings.append("unused config key: %s" % k)

for f in findings:
    print(f)
print("Findings: %d" % len(findings))
sys.exit(1 if findings else 0)
PY
}

if [ "${1:-}" = "--scan" ]; then
    scan "${2:-$REPO}"
    exit $?
fi

PASS=0 FAIL=0
pass() { PASS=$((PASS + 1)); echo "  PASS: $1"; }
fail() { FAIL=$((FAIL + 1)); echo "  FAIL: $1"; }

SANDBOX="$(mktemp -d "${TMPDIR:-/tmp}/sb-lib-unused.XXXXXX")"
trap 'rm -rf "$SANDBOX"' EXIT

# fixture ROOT: a minimal project tree with lib.sh, config, a script, a test
fixture() {
    local r="$1"
    mkdir -p "$r/docs/sprintbias/scripts" "$r/docs/tests"
    cat >"$r/docs/sprintbias/lib.sh" <<'SH'
#!/usr/bin/env bash
live_entry() {
    local fn="via_variable"
    "$fn"
    "_dispatch_$kind"
    val=$(cfg "MODEL_${suffix}")
}
via_variable() { echo ok; }
_dispatch_alpha() { echo a; }
_dispatch_beta() { echo b; }
comment_only() { echo c; }
test_only() { echo t; }
recursive_only() {
    recursive_only
}
dead_caller() {
    dead_callee
}
dead_callee() { echo d; }
outer_live() {
    _inner() { echo i; }
    _inner
}
SH
    cat >"$r/docs/sprintbias/scripts/run.sh" <<'SH'
#!/usr/bin/env bash
# comment_only is named here only in a comment
live_entry
outer_live
echo "$READ_KEY"
SH
    cat >"$r/docs/tests/test-fixture.sh" <<'SH'
test_only
SH
    printf 'READ_KEY=1\nMODEL_WORK=x\nMODEL_CHAT=y\n' >"$r/docs/sprintbias/config"
    : >"$r/sprint.sh"
}

echo "=== check cases (sandbox) ==="
F="$SANDBOX/many"; fixture "$F"
out="$(scan "$F")"; rc=$?
has()  { printf '%s\n' "$out" | grep -qx "$1"; }
for n in comment_only test_only recursive_only dead_caller dead_callee; do
    if has "unused function: $n"; then pass "$n counts as unused"
    else fail "$n counts as unused"; fi
done
for n in live_entry via_variable _dispatch_alpha _dispatch_beta outer_live _inner; do
    if has "unused function: $n"; then fail "$n counts as used"
    else pass "$n counts as used"; fi
done
for k in READ_KEY MODEL_WORK MODEL_CHAT; do
    if has "unused config key: $k"; then fail "$k counts as read"
    else pass "$k counts as read"; fi
done
if has "Findings: 5" && [ "$rc" -eq 1 ]; then pass "many findings print and exit 1"
else fail "many findings print and exit 1 (rc=$rc): $out"; fi

F="$SANDBOX/one"; fixture "$F"
printf 'UNREAD_KEY=1\n' >"$F/docs/sprintbias/config"
cat >"$F/docs/sprintbias/lib.sh" <<'SH'
used() { echo u; }
SH
printf 'used\n' >"$F/docs/sprintbias/scripts/run.sh"
out="$(scan "$F")"; rc=$?
if has "unused config key: UNREAD_KEY" && has "Findings: 1" && [ "$rc" -eq 1 ]; then
    pass "one finding (unread key) prints and exits 1"
else fail "one finding prints and exits 1 (rc=$rc): $out"; fi

printf 'KEY=1\n' >"$F/docs/sprintbias/config"
printf 'used\necho "$KEY"\n' >"$F/docs/sprintbias/scripts/run.sh"
out="$(scan "$F")"; rc=$?
if has "Findings: 0" && [ "$rc" -eq 0 ]; then pass "zero findings print and exit 0"
else fail "zero findings print and exit 0 (rc=$rc): $out"; fi

echo "=== this repo ==="
out="$(scan "$REPO")"; rc=$?
if [ "$rc" -eq 0 ]; then
    pass "lib.sh functions and config keys all have a shipped reader"
else
    printf '%s\n' "$out" | sed 's/^/    /'
    fail "lib.sh functions and config keys all have a shipped reader"
fi

# Guards: task ids read through sprintbias_id, so $((10#...)) never wraps a long id onto
# another task. Exempt: counting up (alloc_id) and the date math.
echo "=== task ids read as text ==="
out="$(cd "$REPO" && awk '
    FNR == 1 { fn = "" }
    /^[A-Za-z_][A-Za-z0-9_]*\(\) *\{/ { fn = $1; sub(/\(\).*/, "", fn) }
    /10#/ && !/^[[:space:]]*#/ && fn !~ /^(alloc_id|_sprintbias_pid_started_after)$/ {
        print FILENAME ":" FNR ": " $0 }' \
    docs/sprintbias/lib.sh docs/sprintbias/scripts/work.sh docs/sprintbias/scripts/pipeline.sh)"
if [ -z "$out" ]; then
    pass "no 10# on a task id in lib.sh, work.sh or pipeline.sh"
else
    printf '%s\n' "$out" | sed 's/^/    /'
    fail "no 10# on a task id in lib.sh, work.sh or pipeline.sh (use sprintbias_id)"
fi

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
