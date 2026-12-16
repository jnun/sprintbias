#!/usr/bin/env bash
# Test: the fallback CLI profile carries the system prompt (task 730)
#
# docs/sprintbias/cli/default.sh runs any CLI with no profile of its own. A
# generic CLI has no portable system-prompt flag, so --append-system-prompt
# rides in the -p turn: the system prompt, a blank line, then the turn. A stub
# CLI logs each argument on its own line (printf %q, so a multi-line value
# stays one line) and writes each value to its own file for exact compares.
# Covers: no system prompt (turn unchanged), an empty one (unchanged), one with
# no -p (it becomes the turn), a multi-line one with quotes and $ (verbatim),
# extra args kept, and the flag never reaching the CLI as a literal argument.

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

PASS=0
FAIL=0
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SPRINTBIAS="$SB_SRC/docs/sprintbias"

assert_eq() {
  local desc="$1" expected="$2" actual="$3"
  if [ "$expected" = "$actual" ]; then
    echo "  PASS: $desc"
    PASS=$((PASS + 1))
  else
    echo "  FAIL: $desc"
    printf '    expected: %q\n' "$expected"
    printf '    actual:   %q\n' "$actual"
    FAIL=$((FAIL + 1))
  fi
}

echo "=== test-default-profile.sh ==="

TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT

STUB="$TMPDIR/stub-cli"
cat > "$STUB" <<'EOF'
#!/usr/bin/env bash
# Log each argument on its own line, and each value to its own file.
out="$STUB_OUT"
rm -rf "$out"; mkdir -p "$out"
: > "$out/args"
n=0
for a in "$@"; do
  n=$((n + 1))
  printf '%q\n' "$a" >> "$out/args"
  printf '%s' "$a" > "$out/arg.$n"
done
printf '%s' "$n" > "$out/argc"
EOF
chmod +x "$STUB"

OUT="$TMPDIR/out"

# run ARGS... — call sprintbias_provider_exec under the default profile.
run() {
  STUB_OUT="$OUT" SPRINTBIAS_CLI="$STUB" bash -c '
    source "'"$SPRINTBIAS"'/cli/default.sh"
    sprintbias_provider_exec "$@"
  ' _ "$@"
}

argc() { cat "$OUT/argc"; }
arg()  { cat "$OUT/arg.$1"; }

TURN="Read the task file at docs/tasks/doing/1-x.md"

# --- No system prompt: the -p value is unchanged ---
run -p "$TURN"
assert_eq "no system prompt: two args" "2" "$(argc)"
assert_eq "no system prompt: -p first" "-p" "$(arg 1)"
assert_eq "no system prompt: turn unchanged" "$TURN" "$(arg 2)"

# --- Empty system prompt: the -p value is unchanged ---
run --append-system-prompt "" -p "$TURN"
assert_eq "empty system prompt: two args" "2" "$(argc)"
assert_eq "empty system prompt: turn unchanged" "$TURN" "$(arg 2)"

# --- System prompt and turn: system prompt, blank line, turn ---
run --append-system-prompt "You are the chat agent." -p "$TURN"
assert_eq "system prompt + turn: two args" "2" "$(argc)"
assert_eq "system prompt + turn: one -p value, prompt first" \
  "You are the chat agent.

$TURN" "$(arg 2)"
assert_eq "system prompt + turn: turn starts its own line" "1" \
  "$(grep -c '^Read the task file at' "$OUT/arg.2")"

# --- Flag after -p: same result, order of flags does not matter ---
run -p "$TURN" --append-system-prompt "Rules."
assert_eq "flag after -p: same order in the value" "Rules.

$TURN" "$(arg 2)"

# --- System prompt with no -p: it becomes the -p value ---
run --append-system-prompt "Only rules."
assert_eq "no -p: two args" "2" "$(argc)"
assert_eq "no -p: -p added" "-p" "$(arg 1)"
assert_eq "no -p: system prompt is the turn" "Only rules." "$(arg 2)"

# --- Multi-line system prompt with quotes and $: passed verbatim ---
SYS='# Mode: chat
Say "hello" and it'"'"'s fine.
Cost is $5 and $HOME stays literal; `date` too.'
run --append-system-prompt "$SYS" -p "$TURN"
assert_eq "multi-line: verbatim" "$SYS

$TURN" "$(arg 2)"
assert_eq "multi-line: logged as one line" "2" "$(wc -l < "$OUT/args" | tr -d ' ')"

# --- Extra args survive; the flag never reaches the CLI ---
run --append-system-prompt "Rules." --name chat -p "$TURN" --model "" -- --extra one
assert_eq "extra args kept after the turn" "-p|--extra|one" \
  "$(printf '%s|%s|%s' "$(arg 1)" "$(arg 3)" "$(arg 4)")"
for f in "$OUT"/arg.*; do
  case "$(cat "$f")" in
    --append-system-prompt|--name) echo "  FAIL: literal flag reached the CLI: $(cat "$f")"; FAIL=$((FAIL + 1)) ;;
  esac
done
assert_eq "--append-system-prompt never a literal arg" "0" \
  "$(grep -cx -- '--append-system-prompt' "$OUT/args" || true)"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
