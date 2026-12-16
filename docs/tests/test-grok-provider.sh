#!/usr/bin/env bash
# Test: Grok Build first-class provider (plan 5 / tasks 251–256)
#
# Covers tier inference, emit detection (GROK_AGENT), profile load, model
# default, orchestration helpers, and tool-mapping fail-open behavior.
# Does not launch a live Grok TUI or call the network.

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

assert_true() {
  local desc="$1"; shift
  if "$@"; then
    echo "  PASS: $desc"
    PASS=$((PASS + 1))
  else
    echo "  FAIL: $desc (expected success)"
    FAIL=$((FAIL + 1))
  fi
}

assert_false() {
  local desc="$1"; shift
  if "$@"; then
    echo "  FAIL: $desc (expected failure)"
    FAIL=$((FAIL + 1))
  else
    echo "  PASS: $desc"
    PASS=$((PASS + 1))
  fi
}

assert_contains() {
  local desc="$1" haystack="$2" needle="$3"
  if grep -qF -- "$needle" <<<"$haystack"; then
    echo "  PASS: $desc"
    PASS=$((PASS + 1))
  else
    echo "  FAIL: $desc (expected to contain '$needle')"
    FAIL=$((FAIL + 1))
  fi
}

assert_absent() {
  local desc="$1" haystack="$2" needle="$3"
  if grep -qF -- "$needle" <<<"$haystack"; then
    echo "  FAIL: $desc (found '$needle')"
    FAIL=$((FAIL + 1))
  else
    echo "  PASS: $desc"
    PASS=$((PASS + 1))
  fi
}

assert_not_contains() {
  local desc="$1" haystack="$2" needle="$3"
  if grep -qF -- "$needle" <<<"$haystack"; then
    echo "  FAIL: $desc (expected NOT to contain '$needle')"
    FAIL=$((FAIL + 1))
  else
    echo "  PASS: $desc"
    PASS=$((PASS + 1))
  fi
}

echo "=== test-grok-provider.sh ==="

# Isolate config so this repo's live CLI/PROVIDER don't leak into tests.
TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT
mkdir -p "$TMPDIR/docs/sprintbias/cli" "$TMPDIR/docs/sprintbias/ai" "$TMPDIR/docs/tmp"
cp "$SPRINTBIAS/lib.sh" "$TMPDIR/docs/sprintbias/lib.sh"
cp "$SPRINTBIAS/cli/"*.sh "$TMPDIR/docs/sprintbias/cli/"
# Minimal config: empty MODE, no PROVIDER (force inference from CLI).
cat > "$TMPDIR/docs/sprintbias.conf" << 'EOF'
CLI=grok
PROVIDER=
MODE=
MODEL_DEFAULT=
MODEL_CHAT=
EOF

cd "$TMPDIR"
# Clear agent env so mode tests start clean.
unset CLAUDECODE CLAUDE_CODE_SESSION_ID CURSOR_TRACE_ID CURSOR_SESSION_ID
unset GROK_AGENT AI_AGENT SPRINTBIAS_IN_AGENT SPRINTBIAS_MODE SPRINTBIAS_PROVIDER SPRINTBIAS_CLI
export SPRINTBIAS_CLI=grok
# This machine's config.local (FAST, model pins) must not reach the scripts
# the tests run from the repo; point it at a file that does not exist.
unset SPRINTBIAS_FAST
export SPRINTBIAS_CONFIG_LOCAL_FILE="$TMPDIR/docs/sprintbias.local.conf"
# shellcheck source=/dev/null
source docs/sprintbias/lib.sh
# shellcheck source=/dev/null
source "$SPRINTBIAS/scripts/gate-lib.sh"

echo "Test 1: tier inference CLI=grok → grok-build"
assert_eq "tier is grok-build" "grok-build" "$(sprintbias_ai_tier)"

echo "Test 2: profile defines interactive + exec"
assert_true "sprintbias_provider_exec is a function" declare -F sprintbias_provider_exec
assert_true "sprintbias_provider_interactive is a function" declare -F sprintbias_provider_interactive
assert_eq "SPRINTBIAS_PROVIDER_INTERACTIVE=1" "1" "${SPRINTBIAS_PROVIDER_INTERACTIVE:-}"

echo "Test 3: GROK_AGENT → emit mode"
_SPRINTBIAS_MODE_CACHE=""
export GROK_AGENT=1
assert_eq "mode emit with GROK_AGENT" "emit" "$(sprintbias_ai_mode)"
unset GROK_AGENT
_SPRINTBIAS_MODE_CACHE=""

echo "Test 4: no agent env + CLI on PATH → exec (or emit if grok missing)"
# Force CLI presence via a fake binary if needed for stable exec.
if ! command -v grok >/dev/null 2>&1; then
  mkdir -p "$TMPDIR/bin"
  printf '#!/bin/sh\nexit 0\n' > "$TMPDIR/bin/grok"
  chmod +x "$TMPDIR/bin/grok"
  export PATH="$TMPDIR/bin:$PATH"
fi
_SPRINTBIAS_MODE_CACHE=""
assert_eq "mode exec outside agent" "exec" "$(sprintbias_ai_mode)"

echo "Test 5: explicit MODE overrides auto-detect"
export SPRINTBIAS_MODE=emit
_SPRINTBIAS_MODE_CACHE=""
assert_eq "MODE=emit override" "emit" "$(sprintbias_ai_mode)"
export SPRINTBIAS_MODE=exec
_SPRINTBIAS_MODE_CACHE=""
assert_eq "MODE=exec override" "exec" "$(sprintbias_ai_mode)"
unset SPRINTBIAS_MODE
_SPRINTBIAS_MODE_CACHE=""

echo "Test 6: orchestration helpers"
assert_true "orchestration_capable on grok-build" sprintbias_orchestration_capable
_phrase="$(sprintbias_subagent_spawn_phrase "next-id")"
assert_contains "spawn phrase mentions spawn_subagent" "$_phrase" "spawn_subagent"
assert_contains "spawn phrase has general-purpose" "$_phrase" "general-purpose"
assert_contains "own fresh has spawn_subagent" "$(sprintbias_subagent_own_fresh)" "spawn_subagent"
assert_contains "parallel dispatch has spawn_subagent" "$(sprintbias_subagent_parallel_dispatch)" "spawn_subagent"
_nonest="$(sprintbias_subagent_no_nest)"
assert_contains "no-nest names spawn_subagent" "$_nonest" "spawn_subagent"
assert_contains "no-nest keeps the work in this session" "$_nonest" "do the work yourself, in this session"
assert_contains "no-nest cites nesting depth" "$_nonest" "nesting depth is one"

echo "Test 7: claude-code helpers still say Task tool"
export SPRINTBIAS_PROVIDER=claude-code
assert_true "orchestration_capable on claude-code" sprintbias_orchestration_capable
assert_contains "claude own fresh Task tool" "$(sprintbias_subagent_own_fresh)" "Task tool"
_cnonest="$(sprintbias_subagent_no_nest)"
assert_contains "claude no-nest says Task tool" "$_cnonest" "Task tool"
assert_not_contains "claude no-nest never says spawn_subagent" "$_cnonest" "spawn_subagent"
export SPRINTBIAS_PROVIDER=generic
assert_false "generic not orchestration_capable" sprintbias_orchestration_capable
unset SPRINTBIAS_PROVIDER
assert_eq "back to grok-build" "grok-build" "$(sprintbias_ai_tier)"

echo "Test 8: tier model default grok-4.5"
assert_eq "tier model CHAT is grok-4.5" "grok-4.5" "$(sprintbias_tier_model CHAT)"

echo "Test 8b: Claude model pins coerce to grok-4.5 on grok-build"
export SPRINTBIAS_PROVIDER=grok-build
export SPRINTBIAS_MODEL_GATE=opus
_SPRINTBIAS_MODEL_COERCE_WARNED=""
_coerced="$(sprintbias_resolve_model GATE 2>/dev/null)"
assert_eq "MODEL_GATE=opus → grok-4.5" "grok-4.5" "$_coerced"
export SPRINTBIAS_MODEL_GATE=sonnet
_SPRINTBIAS_MODEL_COERCE_WARNED=""
assert_eq "MODEL_GATE=sonnet → grok-4.5" "grok-4.5" "$(sprintbias_resolve_model GATE 2>/dev/null)"
export SPRINTBIAS_MODEL_GATE=claude-opus-4
_SPRINTBIAS_MODEL_COERCE_WARNED=""
assert_eq "MODEL_GATE=claude-opus-4 → grok-4.5" "grok-4.5" "$(sprintbias_resolve_model GATE 2>/dev/null)"
# Native grok id passes through
export SPRINTBIAS_MODEL_GATE=grok-4.5
assert_eq "native grok id unchanged" "grok-4.5" "$(sprintbias_resolve_model GATE 2>/dev/null)"
unset SPRINTBIAS_MODEL_GATE
# Reverse: grok pin on claude-code → opus
export SPRINTBIAS_PROVIDER=claude-code
export SPRINTBIAS_MODEL_WORK=grok-4.5
_SPRINTBIAS_MODEL_COERCE_WARNED=""
assert_eq "grok pin on claude → opus" "opus" "$(sprintbias_resolve_model WORK 2>/dev/null)"
unset SPRINTBIAS_MODEL_WORK
unset SPRINTBIAS_PROVIDER
assert_eq "back to grok-build after coerce tests" "grok-build" "$(sprintbias_ai_tier)"

echo "Test 8c: the other provider's tier default counts as no pin (KK-31)"
# Guards: a one-run -g/-c switch prints no model warning unless the person
# pinned a model; a real cross-provider pin still warns once.
# _coerce PROVIDER MODEL -> converted value in $_cv, its stderr in $_e
_coerce() {
    local f; f="$(mktemp)"
    _SPRINTBIAS_MODEL_COERCE_WARNED=""
    _cv="$(SPRINTBIAS_PROVIDER="$1" sprintbias_coerce_model "$2" 2>"$f")"
    _e="$(cat "$f")"; rm -f "$f"
}
_coerce grok-build opus
assert_eq "opus under -g → grok-4.5" "grok-4.5" "$_cv"
assert_eq "opus under -g: no warning" "" "$_e"
_coerce claude-code grok-4.5
assert_eq "grok-4.5 under -c → opus" "opus" "$_cv"
assert_eq "grok-4.5 under -c: no warning" "" "$_e"
_coerce grok-build sonnet
assert_eq "sonnet under -g → grok-4.5" "grok-4.5" "$_cv"
assert_contains "sonnet under -g warns" "$_e" "model sonnet is not a grok-build model"
_coerce claude-code grok-4
assert_eq "grok-4 under -c → opus" "opus" "$_cv"
assert_contains "grok-4 under -c warns" "$_e" "model grok-4 is not a claude-code model"
_coerce claude-code opus
assert_eq "opus under -c unchanged" "opus" "$_cv"
assert_eq "opus under -c: no warning" "" "$_e"
_coerce grok-build grok-4.5
assert_eq "grok-4.5 under -g unchanged" "grok-4.5" "$_cv"
assert_eq "grok-4.5 under -g: no warning" "" "$_e"
# The silent path leaves the once-per-shell flag unset, so a later real pin still warns.
_SPRINTBIAS_MODEL_COERCE_WARNED=""
export SPRINTBIAS_PROVIDER=grok-build
sprintbias_coerce_model opus >/dev/null 2>&1
assert_eq "silent conversion leaves the warn flag unset" "" "${_SPRINTBIAS_MODEL_COERCE_WARNED:-}"
_e="$(sprintbias_coerce_model sonnet 2>&1 >/dev/null)"
assert_contains "a later sonnet pin still warns" "$_e" "model sonnet"
unset SPRINTBIAS_PROVIDER
_SPRINTBIAS_MODEL_COERCE_WARNED=""

echo "Test 9: tool mapping (map known Claude names; fail-open on unknown)"
# shellcheck source=/dev/null
source docs/sprintbias/cli/grok.sh
mapped="$(_sprintbias_grok_map_tools "Read,Edit,Write,Bash,Grep,Glob")"
assert_eq "map core tools" "read_file,search_replace,write,bash,grep,list_dir" "$mapped"
# Grok Build 1.0.92 --tools takes `bash` for the shell; the older ids map to it, because
# one unknown id makes Grok drop the whole allowlist.
assert_eq "run_terminal_cmd maps to bash" "bash" "$(_sprintbias_grok_map_tools "run_terminal_cmd")"
assert_eq "run_terminal_command maps to bash" "bash" "$(_sprintbias_grok_map_tools "run_terminal_command")"
mapped_agent="$(_sprintbias_grok_map_tools "Read,Edit,Agent" || true)"
# Agent is skipped; Read+Edit still map
assert_eq "Agent skipped, rest map" "read_file,search_replace" "$mapped_agent"
if _sprintbias_grok_map_tools "Read,UnknownTool" >/dev/null 2>&1; then
  echo "  FAIL: unmapped tool should fail-open (return non-zero)"
  FAIL=$((FAIL + 1))
else
  echo "  PASS: unmapped tool fails open"
  PASS=$((PASS + 1))
fi

echo "Test 10: profile file ships under docs (ship mirrors to src)"
assert_true "cli/grok.sh exists in docs" test -f "$SPRINTBIAS/cli/grok.sh"

echo "Test 11: provider banner once per process"
# Capture stderr only (pipe so -t 2 is false; no /dev/tty double in CI).
banner_out=$(
  SPRINTBIAS_CLI=grok SPRINTBIAS_PROVIDER=grok-build SPRINTBIAS_MODE=exec \
  GROK_AGENT= CLAUDECODE= \
  bash -c '
    source "'"$SPRINTBIAS"'/lib.sh"
    sprintbias_announce_provider
    sprintbias_announce_provider
  ' 2>&1 >/dev/null
)
assert_contains "banner names grok" "$banner_out" "Provider: grok (grok-build)"
assert_contains "banner names mode" "$banner_out" "mode: exec"
# Exactly one banner line (second call is a no-op).
banner_lines=$(printf '%s\n' "$banner_out" | grep -c 'Provider:' || true)
assert_eq "banner once only" "1" "$banner_lines"

echo "Test 12: every AI role resolves to grok-4.5 under grok-build (empty config)"
export SPRINTBIAS_PROVIDER=grok-build
unset SPRINTBIAS_MODEL_GATE SPRINTBIAS_MODEL_WORK SPRINTBIAS_MODEL_CHAT
_SPRINTBIAS_MODEL_COERCE_WARNED=""
for _role in GATE WORK CHAT PLAN_THINK PROFILE TRIAGE FEATURE IDEA BREAK EXCELLENCE; do
  _m="$(sprintbias_tier_model "$_role" 2>/dev/null)"
  assert_eq "tier_model $_role → grok-4.5" "grok-4.5" "$_m"
done

echo "Test 13: grok profile always passes --model grok-4.5 (empty and opus)"
# Fake grok prints argv so we can assert --model without network.
_fake_bin="$TMPDIR/bin"
mkdir -p "$_fake_bin"
printf '#!/bin/sh\nprintf "%%s\\n" "$*"\n' > "$_fake_bin/grok"
chmod +x "$_fake_bin/grok"
_argv=$(
  PATH="$_fake_bin:$PATH" \
  SPRINTBIAS_CLI=grok SPRINTBIAS_PROVIDER=grok-build SPRINTBIAS_MODE=exec \
  GROK_AGENT= CLAUDECODE= \
  bash -c '
    source "'"$SPRINTBIAS"'/lib.sh"
    sprintbias_run -p "hi" 2>/dev/null
  '
)
assert_contains "empty model → --model grok-4.5" "$_argv" "--model grok-4.5"
_argv_opus=$(
  PATH="$_fake_bin:$PATH" \
  SPRINTBIAS_CLI=grok SPRINTBIAS_PROVIDER=grok-build SPRINTBIAS_MODE=exec \
  GROK_AGENT= CLAUDECODE= \
  bash -c '
    source "'"$SPRINTBIAS"'/lib.sh"
    sprintbias_run -p "hi" --model opus 2>/dev/null
  '
)
assert_contains "raw --model opus coerced in profile" "$_argv_opus" "--model grok-4.5"
if grep -qE -- '--model opus(\s|$)' <<<"$_argv_opus"; then
  echo "  FAIL: profile still forwarded --model opus"; FAIL=$((FAIL + 1))
else
  echo "  PASS: profile does not forward --model opus"; PASS=$((PASS + 1))
fi

echo "Test 14: spine scripts use sprintbias_tier_model (not bare resolve)"
for _pair in \
  "gate-lib.sh:sprintbias_tier_model GATE" \
  "work.sh:sprintbias_tier_model WORK" \
  "chat.sh:sprintbias_tier_model CHAT" \
  "plan-think.sh:sprintbias_tier_model PLAN_THINK" \
  "profile.sh:sprintbias_tier_model PROFILE"
do
  _file="${_pair%%:*}"; _needle="${_pair#*:}"
  if grep -qF "$_needle" "$SPRINTBIAS/scripts/$_file" 2>/dev/null; then
    echo "  PASS: $_file uses $_needle"; PASS=$((PASS + 1))
  else
    echo "  FAIL: $_file missing $_needle"; FAIL=$((FAIL + 1))
  fi
done

echo "Test 15: stream-json dual-host contract (work-shaped argv)"
# work.sh requests neutral --output-format stream-json. Profiles must translate:
#   Grok  → streaming-messages-json, never forward --verbose
#   Claude → stream-json + auto --verbose
# Regression: Grok CLI rejects stream-json and --verbose (exit 2, zero work).
_argv_work=$(
  PATH="$_fake_bin:$PATH" \
  SPRINTBIAS_CLI=grok SPRINTBIAS_PROVIDER=grok-build SPRINTBIAS_MODE=exec \
  GROK_AGENT= CLAUDECODE= \
  bash -c '
    source "'"$SPRINTBIAS"'/lib.sh"
    sprintbias_run -p "hi" --model grok-4.5 \
      --tools "Read,Edit,Write,Bash,Grep,Glob,Agent" \
      --permissions auto \
      --output-format stream-json --verbose 2>/dev/null
  '
)
assert_contains "work stream-json → streaming-messages-json" "$_argv_work" "--output-format streaming-messages-json"
assert_not_contains "work never forwards stream-json to grok" "$_argv_work" "stream-json"
assert_not_contains "work never forwards --verbose to grok" "$_argv_work" "--verbose"
assert_contains "work tools map on grok" "$_argv_work" "--tools read_file,search_replace,write,bash,grep,list_dir"
assert_contains "work permissions auto on grok" "$_argv_work" "--permission-mode auto"
# work.sh itself must not hardcode Claude-only --verbose on the AI line
if grep -nE -- '--output-format stream-json --verbose' "$SPRINTBIAS/scripts/work.sh" >/dev/null 2>&1; then
  echo "  FAIL: work.sh still passes Claude-only --verbose with stream-json"
  FAIL=$((FAIL + 1))
else
  echo "  PASS: work.sh uses neutral stream-json (no --verbose on AI line)"
  PASS=$((PASS + 1))
fi
# Claude profile: same call site must keep stream-json and add --verbose
printf '#!/bin/sh\nprintf "%%s\\n" "$*"\n' > "$_fake_bin/claude"
chmod +x "$_fake_bin/claude"
_argv_claude=$(
  PATH="$_fake_bin:$PATH" \
  SPRINTBIAS_CLI=claude SPRINTBIAS_PROVIDER=claude-code SPRINTBIAS_MODE=exec \
  GROK_AGENT= CLAUDECODE= \
  bash -c '
    source "'"$SPRINTBIAS"'/lib.sh"
    sprintbias_run -p "hi" --model opus \
      --tools "Read,Edit,Write,Bash,Grep,Glob,Agent" \
      --permissions auto \
      --output-format stream-json 2>/dev/null
  '
)
assert_contains "claude keeps stream-json" "$_argv_claude" "--output-format stream-json"
assert_contains "claude auto-adds --verbose for stream-json" "$_argv_claude" "--verbose"
_deny='--disallowedTools ScheduleWakeup,CronCreate,CronDelete,CronList,Monitor,RemoteTrigger'
assert_contains "claude maps tools → allowedTools" "$_argv_claude" "--allowedTools Read,Edit,Write,Bash,Grep,Glob,Agent"
assert_contains "claude exec removes the session-scheduling tools" "$_argv_claude" "$_deny"
# Guards #862: the denylist holds without a caller's --tools and with --skip-permissions.
_argv_claude_skip=$(
  PATH="$_fake_bin:$PATH" \
  SPRINTBIAS_CLI=claude SPRINTBIAS_PROVIDER=claude-code SPRINTBIAS_MODE=exec \
  GROK_AGENT= CLAUDECODE= \
  bash -c '
    source "'"$SPRINTBIAS"'/lib.sh"
    sprintbias_run -p "hi" --model opus --skip-permissions 2>/dev/null
  '
)
assert_contains "claude exec denylist without --tools" "$_argv_claude_skip" "$_deny"
assert_contains "claude exec keeps --dangerously-skip-permissions" "$_argv_claude_skip" "--dangerously-skip-permissions"
assert_not_contains "claude exec without --tools adds no allowedTools" "$_argv_claude_skip" "--allowedTools"
assert_not_contains "grok line carries no --disallowedTools" "$_argv_work" "--disallowedTools"

echo "Test 16: a config that still sets the retired MODEL_SPLIT / MODEL_DEPS reads clean"
_t16="$(mktemp -d)"
mkdir -p "$_t16/docs"
cp -R "$SPRINTBIAS" "$_t16/docs/sprintbias"
cp "$SB_SRC/sprint.sh" "$_t16/sprint.sh"
printf 'MODEL_SPLIT=opus\nMODEL_DEPS=opus\n' >> "$_t16/docs/sprintbias.conf"
_rc16=0
_out16="$( (cd "$_t16" && SPRINTBIAS_PROVIDER=claude-code bash sprint.sh config show </dev/null 2>&1) )" || _rc16=$?
assert_eq "config show exits 0 with retired keys set" "0" "$_rc16"
assert_false "config show prints no error for retired keys" grep -qiE 'error|unknown' <<<"$_out16"
rm -rf "$_t16"

echo "Test 17: shipped default.conf — -g switch is quiet, Claude still gets opus (#803)"
# Guards: the shipped MODEL_DEFAULT must name no provider, so a one-run -g
# switch prints no conversion warning, while each profile fills its own default.
_t17="$(mktemp -d)"
: > "$_t17/sprintbias.conf"
_t17_env=(PATH="$_fake_bin:$PATH" GROK_AGENT= CLAUDECODE= SPRINTBIAS_MODE=exec
  SPRINTBIAS_CONFIG_FILE="$_t17/sprintbias.conf"
  SPRINTBIAS_CONFIG_DEFAULT_FILE="$SPRINTBIAS/default.conf"
  SPRINTBIAS_CONFIG_LOCAL_FILE="$_t17/none.conf")
_g17="$(env "${_t17_env[@]}" SPRINTBIAS_CLI=grok SPRINTBIAS_PROVIDER=grok-build bash -c '
  source "'"$SPRINTBIAS"'/lib.sh"
  m="$(sprintbias_tier_model WORK)"
  echo "model=$m"
  sprintbias_run -p "hi" --model "$m"
' 2>&1)"
assert_contains "-g on default install resolves grok-4.5" "$_g17" "model=grok-4.5"
assert_contains "-g on default install passes --model grok-4.5" "$_g17" "--model grok-4.5"
assert_not_contains "-g on default install prints no conversion warning" "$_g17" "is not a grok-build model"
_c17="$(env "${_t17_env[@]}" SPRINTBIAS_CLI=claude SPRINTBIAS_PROVIDER=claude-code bash -c '
  source "'"$SPRINTBIAS"'/lib.sh"
  sprintbias_provider_exec -p "hi" --model "$(sprintbias_resolve_model WORK)"
  echo "---"
  sprintbias_provider_interactive "hi" --model "$(sprintbias_resolve_model CHAT)"
' 2>/dev/null)"
assert_contains "claude exec on default install passes --model opus" "${_c17%%---*}" "--model opus"
assert_contains "claude interactive on default install passes --model opus" "${_c17##*---}" "--model opus"
assert_not_contains "claude interactive keeps the scheduling tools" "${_c17##*---}" "--disallowedTools"
printf 'MODEL_DEFAULT=opus\n' > "$_t17/sprintbias.conf"
_p17="$(env "${_t17_env[@]}" SPRINTBIAS_CLI=grok SPRINTBIAS_PROVIDER=grok-build bash -c '
  source "'"$SPRINTBIAS"'/lib.sh"
  echo "model=$(sprintbias_tier_model WORK)"
' 2>&1)"
assert_contains "pinned opus on grok converts to grok-4.5" "$_p17" "model=grok-4.5"
assert_absent "pinned opus (the Claude tier default) on grok: no warning" "$_p17" "is not a grok-build model"
printf 'MODEL_DEFAULT=sonnet\n' > "$_t17/sprintbias.conf"
_p17="$(env "${_t17_env[@]}" SPRINTBIAS_CLI=grok SPRINTBIAS_PROVIDER=grok-build bash -c '
  source "'"$SPRINTBIAS"'/lib.sh"
  echo "model=$(sprintbias_tier_model WORK)"
' 2>&1)"
assert_contains "pinned sonnet on grok converts to grok-4.5" "$_p17" "model=grok-4.5"
assert_contains "pinned sonnet on grok still warns" "$_p17" "is not a grok-build model"
rm -rf "$_t17"

echo "Test 18: work and the breaker send their rules at system level; headless Claude loads project settings only (#905)"
# Guards: a worker whose rules ride in the opening message, so the person's
# user-level CLAUDE.md, hooks and auto-memory outrank the harness (#905).
_t18="$(mktemp -d)"
export STUB_LIB="$ROOT/docs/tests/lib-work-stub.sh"
mkdir -p "$_t18/p/docs/tasks"/{backlog,next,doing,review,done,blocked} "$_t18/p/docs/plans" "$_t18/p/docs/tmp" "$_t18/bin"
cp -R "$SPRINTBIAS" "$_t18/p/docs/sprintbias"; cp "$SB_SRC/sprint.sh" "$_t18/p/"
rm -f "$_t18/p/docs/sprintbias.local.conf"
(cd "$_t18/p" && git init -q)
# The fake CLI keeps each call: its -p, its system prompt, its argv, its memory env.
for _cli in claude grok; do
  cat > "$_t18/bin/$_cli" <<'FAKE'
#!/usr/bin/env bash
n=$(ls -d "$CAP"/call.* 2>/dev/null | wc -l | tr -d ' '); d="$CAP/call.$n"; mkdir -p "$d"
prev=""
for a; do
  case "$prev" in -p) printf '%s' "$a" > "$d/turn" ;; --append-system-prompt|--rules) printf '%s' "$a" > "$d/system" ;; esac
  prev="$a"
done
printf '%s\n' "$@" > "$d/argv"
printf '%s' "${CLAUDE_CODE_DISABLE_AUTO_MEMORY:-}" > "$d/mem"
# A clean end with no JSON result, so work resumes the task once.
. "$STUB_LIB" --stub; stub_result --raw stopped
FAKE
  chmod +x "$_t18/bin/$_cli"
done
_seed18() {
  rm -f "$_t18"/p/docs/tasks/*/*.md
  printf '# Task 100: Thing\n\n**Plan**: none\n**Tests**: docs/tests/t.sh\n\nBuild the thing.\n\n## Questions\n\n**Status: READY**\n' > "$_t18/p/docs/tasks/next/100-thing.md"
}
_run18() {   # _run18 CLI CAPDIR CMD... — CMD in the sandbox with the fake CLI
  local cli="$1" cap="$2"; shift 2
  rm -rf "$cap"; mkdir -p "$cap"
  (cd "$_t18/p" && env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u GROK_AGENT -u AI_AGENT -u SPRINTBIAS_IN_AGENT \
    PATH="$_t18/bin:$PATH" CAP="$cap" SPRINTBIAS_CLI="$cli" SPRINTBIAS_PROVIDER= SPRINTBIAS_MODE=exec \
    SPRINTBIAS_FAST=off SPRINTBIAS_BREAK=off SPRINTBIAS_RETRIES=0 NO_COLOR=1 \
    SPRINTBIAS_CONFIG_LOCAL_FILE="$_t18/none.conf" "$@" </dev/null >/dev/null 2>&1) || true
}
for _cli in claude grok; do
  _seed18; _run18 "$_cli" "$_t18/$_cli" bash docs/sprintbias/scripts/work.sh
  _c="$_t18/$_cli/call.0"
  _sys="$(cat "$_c/system" 2>/dev/null || true)"; _turn="$(cat "$_c/turn" 2>/dev/null || true)"
  assert_contains "$_cli work: the task rules ride at system level" "$_sys" "Rules:"
  assert_contains "$_cli work: the orient line rides at system level" "$_sys" "Project instructions:"
  assert_contains "$_cli work: the proof rule rides at system level" "$_sys" "Test loop: three steps"
  assert_contains "$_cli work: the result rule rides at system level" "$_sys" "verdict is one of: REVIEW, DECISION"
  assert_contains "$_cli work: the opening message carries the task" "$_turn" "Task file: docs/tasks/doing/100-thing.md"
  assert_contains "$_cli work: …its body" "$_turn" "Build the thing."
  assert_not_contains "$_cli work: …and no rules" "$_turn" "Rules:"
  assert_not_contains "$_cli work: …nor the result rule" "$_turn" "verdict is one of"
  # The resume after a run with no result: the nudge joins the task, the rules stay at system level.
  assert_contains "$_cli work resume: the nudge rides in the opening message" "$(cat "$_t18/$_cli/call.1/turn" 2>/dev/null)" "ended without ## Completed or its JSON result"
  assert_contains "$_cli work resume: the rules stay at system level" "$(cat "$_t18/$_cli/call.1/system" 2>/dev/null)" "Rules:"
done
_av="$(cat "$_t18/claude/call.0/argv" 2>/dev/null)"
assert_contains "claude work: the rules use --append-system-prompt" "$_av" "--append-system-prompt"
assert_contains "claude work: headless loads project and local settings only" "$(tr '\n' ' ' <<<"$_av")" "--setting-sources project,local"
assert_eq "claude work: headless turns auto-memory off" "1" "$(cat "$_t18/claude/call.0/mem" 2>/dev/null)"
_gv="$(cat "$_t18/grok/call.0/argv" 2>/dev/null)"
assert_contains "grok work: the rules use --rules" "$_gv" "--rules"
assert_contains "grok work: headless turns cross-session memory off" "$_gv" "--no-memory"
assert_not_contains "grok work: no Claude --setting-sources" "$_gv" "--setting-sources"
# The breaker: its rules at system level, a one-line opening naming the task file.
for _cli in claude grok; do
  _seed18; mv "$_t18/p/docs/tasks/next/100-thing.md" "$_t18/p/docs/tasks/review/"
  _run18 "$_cli" "$_t18/b-$_cli" bash -c 'source docs/sprintbias/lib.sh; sprintbias_break_run docs/tasks/review/100-thing.md docs/tmp/b.log'
  _c="$_t18/b-$_cli/call.0"
  assert_contains "$_cli breaker: its rules ride at system level" "$(cat "$_c/system" 2>/dev/null)" "You are the breaker"
  assert_eq "$_cli breaker: a one-line opening message names the task file" \
    "Break the change in task file docs/tasks/review/100-thing.md, by the rules in your system prompt." "$(cat "$_c/turn" 2>/dev/null)"
done
assert_contains "claude breaker: project and local settings only" "$(tr '\n' ' ' < "$_t18/b-claude/call.0/argv")" "--setting-sources project,local"
# Interactive sessions keep the person's own setup.
_ia="$(PATH="$_t18/bin:$PATH" CAP="$_t18/ia" SPRINTBIAS_CLI=claude bash -c 'mkdir -p "$CAP"; source "'"$SPRINTBIAS"'/lib.sh"; sprintbias_provider_interactive -p "hi" --append-system-prompt "rules"; cat "$CAP/call.0/argv"' 2>/dev/null)"
assert_not_contains "claude interactive: the person's settings stay" "$_ia" "--setting-sources"
echo "Test 19: worker sessions leave whole-codebase runs to the harness; headless sessions leave commit and push to the person (#904)"
# Guards: a worker that burns minutes on the full suite or a run-everything
# script inside a task, and a headless pass that commits or pushes now that
# #905 stopped loading the person's own git hook.
cat > "$_t18/p/docs/project.md" <<'MAP'
# Map

## Commands
**Test:** `bash docs/tests/run-all.sh` — the full suite
**Test one:** none

## Known edges
- test speed: `docs/tests/t.sh` takes no filter, so each task runs all of it
MAP
printf 'TEST_SUITE=npm test\n' >> "$_t18/p/docs/sprintbias.conf"
printf '# Plan 7: P\n\n**Status**: STARTED\n' > "$_t18/p/docs/plans/7-p.md"
_seed19() {   # _seed19 PLAN — task 100 in next/, in PLAN, proven by the run-everything t.sh
  rm -f "$_t18"/p/docs/tasks/*/*.md
  printf '# Task 100: Thing\n\n**Plan**: %s\n**Tests**: docs/tests/t.sh\n\nBuild the thing.\n\n## Questions\n\n**Status: READY**\n' "$1" > "$_t18/p/docs/tasks/next/100-thing.md"
}
_suite19=('Bash(npm test:*)' 'Bash(bash npm test:*)'
  'Bash(docs/tests/run-all.sh:*)' 'Bash(bash docs/tests/run-all.sh:*)' 'Bash(./docs/tests/run-all.sh:*)' 'Bash(bash ./docs/tests/run-all.sh:*)'
  'Bash(docs/tests/t.sh:*)' 'Bash(bash docs/tests/t.sh:*)' 'Bash(./docs/tests/t.sh:*)' 'Bash(bash ./docs/tests/t.sh:*)')
_git19=('Bash(git commit:*)' 'Bash(git push:*)' 'Bash(git -C * commit *)' 'Bash(git -C * push *)' 'Bash(git -c * commit *)')
for _plan in 7 none; do
  _seed19 "$_plan"; _run18 claude "$_t18/w-$_plan" bash docs/sprintbias/scripts/work.sh
  for _call in 0 1; do
    _what="claude work (plan $_plan, $([ "$_call" = 0 ] && echo worker || echo resume))"
    _av="$(cat "$_t18/w-$_plan/call.$_call/argv" 2>/dev/null)"
    assert_eq "$_what: one --disallowedTools list" "1" "$(grep -c -- '^--disallowedTools$' <<<"$_av")"
    _dl="$(grep -A1 -- '^--disallowedTools$' <<<"$_av" | tail -1)"
    assert_contains "$_what: the session-scheduling tools stay removed" "$_dl" "ScheduleWakeup,CronCreate,CronDelete,CronList,Monitor,RemoteTrigger"
    for _p in "${_suite19[@]}" "${_git19[@]}"; do assert_contains "$_what: denies $_p" "$_dl" "$_p"; done
    assert_not_contains "$_what: the neutral flag never reaches the CLI" "$_av" "--deny-commands"
  done
done
assert_contains "work prompt: names what the harness runs for the task" "$(cat "$_t18/w-none/call.0/turn" 2>/dev/null)" \
  "The harness runs this task's proof (bash docs/tests/t.sh) when it lands, and the whole suite (npm test) runs on its own"
assert_not_contains "claude work: git add stays allowed" "$_dl" "git add"
assert_not_contains "claude work: git mv stays allowed" "$_dl" "git mv"
# The gate and the breaker (ship <id>): headless, so git is denied; outside work, so no test command is.
_seed19 none
_run18 claude "$_t18/g19" bash -c 'source docs/sprintbias/lib.sh; source docs/sprintbias/scripts/gate-lib.sh; sprintbias_gate_init gate >/dev/null 2>&1; sprintbias_gate_review docs/tasks/next/100-thing.md'
mv "$_t18/p/docs/tasks/next/100-thing.md" "$_t18/p/docs/tasks/review/"
_run18 claude "$_t18/b19" bash -c 'source docs/sprintbias/lib.sh; sprintbias_break_run docs/tasks/review/100-thing.md docs/tmp/b.log'
for _s in g19:gate b19:breaker; do
  _dl="$(grep -A1 -- '^--disallowedTools$' "$_t18/${_s%%:*}/call.0/argv" 2>/dev/null | tail -1)"
  for _p in "${_git19[@]}"; do assert_contains "claude ${_s#*:}: denies $_p" "$_dl" "$_p"; done
  assert_not_contains "claude ${_s#*:}: runs the suite freely (outside work)" "$_dl" "run-all.sh"
  assert_not_contains "claude ${_s#*:}: …and TEST_SUITE" "$_dl" "npm test"
done
# chat: interactive, the person's own session; no pattern at all.
_ia="$(PATH="$_t18/bin:$PATH" CAP="$_t18/ia19" SPRINTBIAS_CLI=claude bash -c 'mkdir -p "$CAP"; source "'"$SPRINTBIAS"'/lib.sh"; sprintbias_provider_interactive -p "hi" --deny-commands "npm test"; cat "$CAP/call.0/argv"' 2>/dev/null)"
assert_not_contains "claude chat (interactive): no Bash( pattern" "$_ia" "Bash("
assert_not_contains "claude chat (interactive): no --deny-commands" "$_ia" "--deny-commands"
# Grok, the default profile and emit read the flag and drop it.
_seed19 none; _run18 grok "$_t18/gw19" bash docs/sprintbias/scripts/work.sh
_gv="$(cat "$_t18/gw19/call.0/argv" 2>/dev/null)"
assert_contains "grok work: the fake CLI ran" "$_gv" "--rules"
assert_not_contains "grok work: no Bash( pattern" "$_gv" "Bash("
assert_not_contains "grok work: no --deny-commands" "$_gv" "--deny-commands"
cp "$_t18/bin/claude" "$_t18/bin/othercli"
_dv="$(PATH="$_t18/bin:$PATH" CAP="$_t18/d19" SPRINTBIAS_CLI=othercli bash -c 'mkdir -p "$CAP"; source "'"$SPRINTBIAS"'/cli/default.sh"; sprintbias_provider_exec -p "hi" --deny-commands "npm test" >/dev/null; cat "$CAP/call.0/argv"' 2>/dev/null)"
assert_contains "default profile: the fake CLI ran" "$_dv" "hi"
assert_not_contains "default profile: no --deny-commands" "$_dv" "--deny-commands"
assert_not_contains "default profile: no denied command" "$_dv" "npm test"
_ev="$(cd "$_t18/p" && SPRINTBIAS_MODE=emit SPRINTBIAS_CLI=claude bash -c 'source docs/sprintbias/lib.sh; sprintbias_run -p "the task" --deny-commands "npm test"' 2>/dev/null)"
assert_contains "emit: the prompt prints" "$_ev" "the task"
assert_not_contains "emit: no Bash( pattern" "$_ev" "Bash("
assert_not_contains "emit: no --deny-commands" "$_ev" "--deny-commands"
assert_not_contains "emit: no denied command" "$_ev" "npm test"
rm -rf "$_t18"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
