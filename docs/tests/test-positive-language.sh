#!/usr/bin/env bash
# Test: shipped agent-facing text instructs positively (task 700). One scanner
# fails on a prohibition list: two or more adjacent lines (bullets, numbered
# items or plain lines) that each open with a negation (never, don't, do not,
# avoid, must not). It scans the in-scope tree (ai/, guides/, help/, the
# manual, the onboarding guide, and the prompt heredocs in lib.sh and
# scripts/*.sh) and proves itself on fixtures in a temp folder. A lone
# negation passes: the standard is positive-first, not negation-banned. A
# second check counts negation lines in ai/, guides/ and the non-comment shell
# lines, and fails above a fixed ceiling (task 720).
#
# Pure text checks; no live AI. Discovered by run-all.sh.

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

PASS=0
FAIL=0
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SB="$SB_SRC/docs/sprintbias"

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# scan FILE... -> prints FILE:LINE: TEXT for each line in a prohibition list;
# exit 1 when any is found. A .sh file is read only inside heredoc bodies
# (prompt text); comments and printed messages outside one are skipped.
scan() {
    local f rc=0
    for f in "$@"; do
        LC_ALL=C awk -v file="$f" -v sh="$([ "${f%.sh}" != "$f" ] && echo 1 || echo 0)" '
            function negation(s,   t) {
                t = s
                sub(/^[ \t]*(>[ \t]*)*/, "", t)
                sub(/^([-*+]|[0-9]+[.)])[ \t]+/, "", t)
                sub(/^\[[ xX]\][ \t]+/, "", t)
                gsub(/[*_`]/, "", t)
                gsub(/[ \t]+/, " ", t)
                sub(/^ /, "", t)
                t = tolower(t)
                gsub(/\342\200\231/, "\047", t)
                return t ~ /^(never|don\047t|do not|avoid|must not)([^a-z\047]|$)/
            }
            function flush() {
                if (run >= 2) for (i = 1; i <= run; i++) { print file ":" ln[i] ": " tx[i]; found = 1 }
                run = 0
            }
            {
                line = $0
                if (sh == 1) {
                    if (term == "") {
                        flush()
                        # Open a heredoc: << or <<- then an optionally quoted or
                        # backslashed word. A full-line comment opens none, and a
                        # <<< here-string is dropped before the match.
                        o = line; gsub(/<<</, "", o)
                        if (o !~ /^[ \t]*#/ && match(o, /<<-?[ \t]*\\?[\047"]?[A-Za-z_][A-Za-z0-9_]*[\047"]?/)) {
                            w = substr(o, RSTART, RLENGTH)
                            strip = (w ~ /^<<-/)
                            sub(/^<<-?[ \t]*/, "", w); gsub(/[\047"\\]/, "", w)
                            term = w
                        }
                        next
                    }
                    t = line
                    if (strip) sub(/^\t+/, "", t)
                    if (t == term) { flush(); item = 0; term = ""; next }
                    line = t
                }
                # A wrapped list item: an indented line with no marker, under an
                # item, belongs to that item; it neither opens nor breaks a run.
                b = line; sub(/^[ \t]*(>[ \t]?)*/, "", b)
                q = line; if (q ~ /^[ \t]*>/) sub(/^[ \t]*(>[ \t]?)+/, "", q)
                if (b == "") { flush(); item = 0; next }
                if (b ~ /^([-*+]|[0-9]+[.)])[ \t]+/) item = 1
                else if (item && q ~ /^[ \t]/) next
                else item = 0
                if (negation(line)) { run++; ln[run] = NR; tx[run] = line }
                else flush()
            }
            END { flush(); exit found ? 1 : 0 }
        ' "$f" || rc=1
    done
    return "$rc"
}

# negcount FILE... -> prints how many lines hold a negation word (never, do
# not, don't, NOT, NEVER). In a .sh file a full-line # comment is skipped; every
# other line counts, prompt strings and printed messages alike (task 720).
negcount() {
    local f n total=0
    for f in "$@"; do
        if [ "${f%.sh}" != "$f" ]; then
            n="$(grep -E '\b(never|do not|don.t|NOT|NEVER)\b' "$f" | grep -cvE '^[[:space:]]*#' || true)"
        else
            n="$(grep -cE '\b(never|do not|don.t|NOT|NEVER)\b' "$f" || true)"
        fi
        total=$((total + n))
    done
    echo "$total"
}
# under_ceiling COUNT CEILING -> prints both; fails when COUNT is above CEILING.
under_ceiling() {
    echo "$1 negation lines (ceiling $2)"
    [ "$1" -le "$2" ]
}
CEILING=63

# fx NAME -> writes fixture $TMP/NAME from stdin and sets f to its path. Not
# inside $(...): bash 3.2 misparses an apostrophe in a heredoc there.
fx() { f="$TMP/$1"; cat > "$f"; }
fails() {   # fails NAME FILE [NEEDLE]: scan fails, and its output holds NEEDLE
    local out
    if out="$(scan "$2")"; then bad "$1 (passed)"; return; fi
    if [ -n "${3:-}" ] && ! grep -qF -- "$3" <<<"$out"; then bad "$1 (missing: $3 in $out)"; return; fi
    ok "$1"
}
passes() { local out; if out="$(scan "$2")"; then ok "$1"; else bad "$1 (flagged: $out)"; fi; }

echo "=== test-positive-language.sh ==="

# ── Fixtures: the scanner's shape ─────────────────────────────────────
echo "Fixtures"
fx bullets.md <<'EOF'
# Rules

- Keep it short.
- Never inline a build plan.
- Don't name release steps.
EOF
fails "two adjacent negation-led bullets fail, naming file:line" "$f" "$f:4:"
fails "  ... and the second line too" "$f" "$f:5:"

fx numbered.md <<'EOF'
1. Do not commit.
2. Avoid pushing.
EOF
fails "two adjacent numbered items fail" "$f" "$f:1:"

fx plain.md <<'EOF'
Must not touch the board.
Never print a secret.
EOF
fails "two adjacent plain lines fail" "$f" "$f:1:"

fx bold.md <<'EOF'
- **Never** store passwords in plain text.
DON'T log tokens.
EOF
fails "bold and capitalized openers count" "$f" "$f:2:"

fx curly.md <<'EOF'
- Don’t guess.
- don't stall.
EOF
fails "a curly apostrophe counts" "$f"

fx lone.md <<'EOF'
- Keep it short.
- Never store passwords in plain text.
- Link the guide.
EOF
passes "a lone never line passes" "$f"
fx blank.md <<'EOF'
- Never store passwords.

- Don't log tokens.
EOF
passes "two negation lines split by a blank line pass" "$f"
fx split.md <<'EOF'
- Never store passwords.
- Hash them with bcrypt.
- Don't log tokens.
EOF
passes "two negation lines split by a positive line pass" "$f"
fx empty.md </dev/null
passes "an empty file passes" "$f"
fx none.md <<'EOF'
- User can log in with email and password.
- Export completes and the CSV downloads.
- Nevertheless, a word that starts with never is not a negation.
- Avoidance of doubt reads as a noun.
EOF
passes "a file with no negation passes" "$f"

fx outside.sh <<'EOF'
#!/usr/bin/env bash
# Never run this twice.
# Don't pass a path.
echo "Never mind: nothing to do."
echo "Do not retry."
x="$(tr a b <<<"never")"
EOF
passes "in .sh, comments and printed messages outside a heredoc are skipped" "$f"
fx inside.sh <<'EOF'
#!/usr/bin/env bash
cat <<PROMPT
Read the task.
Never commit.
Do not push.
PROMPT
# Never here.
# Don't here.
EOF
fails "in .sh, negation-led lines inside a heredoc count" "$f" "$f:4:"
fx dash.sh <<'EOF'
	cat <<-'EOF2'
	- Avoid guessing.
	- Must not stall.
	EOF2
	echo "Never"
	echo "Don't"
EOF
fails "in .sh, a <<- quoted heredoc counts and ends at its tab-led terminator" "$f" "$f:2:"
out="$(scan "$f" || true)"
if grep -qF "$f:5:" <<<"$out"; then bad "  ... lines after the terminator are skipped"; else ok "  ... lines after the terminator are skipped"; fi

# ── Breaker cases (task 700 review) ───────────────────────────────────
echo "Breaker cases"
fx herestr.sh <<'EOF'
#!/usr/bin/env bash
x="$(tr a b <<<"word")"
echo "usage:
Never run this twice.
Don't pass a path."
EOF
passes "in .sh, a <<<\"word\" here-string opens no heredoc" "$f"
fx comment.sh <<'EOF'
#!/usr/bin/env bash
# Prompts are written as cat <<PROMPT blocks.
echo "usage:
Never run this twice.
Don't pass a path."
EOF
passes "in .sh, a heredoc named in a comment opens none" "$f"
fx backslash.sh <<'EOF'
cat <<\PROMPT
Never commit.
Do not push.
PROMPT
EOF
fails "in .sh, a <<\\WORD heredoc counts" "$f" "$f:2:"
fx checkbox.md <<'EOF'
- [ ] Never commit.
- [x] Don't push.
EOF
fails "checkbox bullets count" "$f" "$f:1:"
fx quote.md <<'EOF'
> - Never commit.
> - Do not push.
EOF
fails "quoted bullets count" "$f" "$f:2:"

fx wrapped.md <<'EOF'
- Never store passwords in plain
  text.
- Don't log tokens.
EOF
fails "wrapped negation-led bullets count" "$f" "$f:3:"
fx wrapcont.md <<'EOF'
- Keep each step short, and when it
  never fits, split it.
- Don't log tokens.
EOF
passes "a wrapped line that opens with never is no opener" "$f"
fx wrapsplit.md <<'EOF'
- Never store passwords.
  - Hash them with bcrypt.
- Don't log tokens.
EOF
passes "a positive nested bullet splits two negation lines" "$f"
fx emph.md <<'EOF'
- Do **not** commit.
- Do  not push.
EOF
fails "emphasis inside the opener and doubled spaces count" "$f" "$f:2:"
fx wrapped.sh <<'EOF'
cat <<PROMPT
- Never commit the work in
  progress.
- Do not push.
PROMPT
EOF
fails "in .sh, wrapped negation-led bullets inside a heredoc count" "$f" "$f:4:"

# ── Fixtures: the negation count ──────────────────────────────────
echo "Count fixtures"
mkdir -p "$TMP/count"
n="$(negcount)"
if [ "$n" = 0 ] && under_ceiling "$n" "$CEILING" >/dev/null; then ok "an empty scope counts 0 and passes"; else bad "empty scope counted $n"; fi
: > "$TMP/count/over.md"
for i in $(seq 1 $((CEILING + 1))); do echo "- never skip step $i." >> "$TMP/count/over.md"; done
n="$(negcount "$TMP/count/over.md")"
if out="$(under_ceiling "$n" "$CEILING")"; then bad "one line over the ceiling passed ($out)"
elif grep -qF "$((CEILING + 1)) negation lines (ceiling $CEILING)" <<<"$out"; then ok "one line over the ceiling fails, printing count and ceiling"
else bad "over-ceiling output: $out"; fi
printf '#!/usr/bin/env bash\n  # never run twice\n# NOT here\n' > "$TMP/count/comment.sh"
n="$(negcount "$TMP/count/comment.sh")"
if [ "$n" = 0 ]; then ok "a # comment line holding never is not counted"; else bad "comment counted $n"; fi
printf '#!/usr/bin/env bash\nP="Read the task; never commit."\n' > "$TMP/count/prompt.sh"
n="$(negcount "$TMP/count/prompt.sh")"
if [ "$n" = 1 ]; then ok "a prompt string line holding never is counted"; else bad "prompt string counted $n"; fi

# ── The tree ─────────────────────────────────────────────────────────
echo "Shipped agent-facing text"
files=()
while IFS= read -r p; do files+=("$p"); done < <(
    find "$SB/ai" "$SB/guides" "$SB/help" -type f -name '*.md' | sort
    find "$SB/scripts" -type f -name '*.sh' | sort
    printf '%s\n' "$SB/lib.sh" "$SB_SRC/DOCUMENTATION.md" "$SB_SRC/GETSTARTED.md"
)
if [ "${#files[@]}" -gt 20 ]; then ok "scope found ${#files[@]} files"; else bad "scope found ${#files[@]} files"; fi
if out="$(scan "${files[@]}")"; then
    ok "no prohibition lists in scope"
else
    bad "no prohibition lists in scope; rewrite each as the thing to do:"
    printf '%s\n' "$out" | sed "s|^$ROOT/|    |"
fi

counted=()
while IFS= read -r p; do counted+=("$p"); done < <(
    find "$SB/ai" "$SB/guides" -type f -name '*.md' | sort
    find "$SB/scripts" -type f -name '*.sh' | sort
    printf '%s\n' "$SB/lib.sh"
)
n="$(negcount "${counted[@]}")"
if out="$(under_ceiling "$n" "$CEILING")"; then ok "agent-facing text: $out"
else bad "agent-facing text: $out; rewrite a prohibition as the path to take"; fi

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
