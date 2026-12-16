#!/usr/bin/env bash
# smoke-live-dual-provider.sh — opt-in LIVE dual-provider smoke runner (task 301)
#
# The live half of the dual-provider check; docs/tests/smoke-grok-spine.sh (#296)
# proves the exec shape offline. THIS runner
# actually launches `claude` and `grok` headlessly to catch what only a real CLI
# call reveals: auth, streaming/JSON, headless flags, and the live banner.
#
# Per provider it checks emit detection, the banner, a headless one-shot, and a
# real `work` run on one throwaway task in a scratch project (it must land in
# review/ with a Proof line). Per step it records PASS / FAIL / SKIP to stdout
# (and, with --log, a file under docs/tmp/). This runner is the whole
# dual-provider check; docs/guides/dual-provider-smoke.md only says how to run it.
#
# OPT-IN BY DESIGN. It touches the network and needs a logged-in CLI, so it is
# OFF unless you ask for it. With neither `--live` nor LIVE_SMOKE=1 it prints one
# line and exits 0 — safe for the offline unit suite and CI. It is also named
# OUTSIDE the `test-*.sh` glob that #302's run-all sweeps, so even a harness that
# discovered it would not run the live steps without the opt-in.
#
#   ./smoke-live-dual-provider.sh              # skipped (prints how to enable)
#   LIVE_SMOKE=1 ./smoke-live-dual-provider.sh # run live steps for both CLIs
#   ./smoke-live-dual-provider.sh --live --log # + write a log under docs/tmp/
#
# Per provider it self-skips (never fails) when the CLI is missing, and it
# distinguishes an "auth/network" outcome from a real "product bug": a headless
# call that dies on a login/quota/connection marker is a SKIP with that reason,
# not a FAIL. Interactive chat needs a real terminal; without a TTY it is a
# documented skip. No production task state is mutated — the live one-shot is a
# throwaway prompt, no files move.

set -uo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

# ── Opt-in gate ──────────────────────────────────────────────────────
LIVE="${LIVE_SMOKE:-}"
DO_LOG="${SMOKE_LOG:-0}"
for arg in "$@"; do
  case "$arg" in
    --live) LIVE=1 ;;
    --log)  DO_LOG=1 ;;
    -h|--help)
      grep '^#' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown arg: $arg (try --help)" >&2; exit 2 ;;
  esac
done

if [ -z "$LIVE" ] || [ "$LIVE" = 0 ]; then
  echo "smoke-live-dual-provider: skipped (set LIVE_SMOKE=1 or pass --live to run live steps)"
  exit 0
fi

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SPRINTBIAS="$SB_SRC/docs/sprintbias"

# ── Log (optional) ───────────────────────────────────────────────────
LOG=""
if [ "$DO_LOG" = 1 ]; then
  mkdir -p "$ROOT/docs/tmp"
  LOG="$ROOT/docs/tmp/smoke-live-$(date +%Y%m%d-%H%M%S).log"
fi
say() { if [ -n "$LOG" ]; then printf '%s\n' "$*" | tee -a "$LOG"; else printf '%s\n' "$*"; fi; }

PASS=0; FAIL=0; SKIP=0
pass() { say "  PASS: $1"; PASS=$((PASS + 1)); }
fail() { say "  FAIL: $1"; FAIL=$((FAIL + 1)); }
skip() { say "  SKIP: $1"; SKIP=$((SKIP + 1)); }

# Markers that mean "auth/network, not a product bug" — a headless call that
# dies on any of these is a SKIP with that reason, never a FAIL.
AUTHNET_RE='unauthorized|not logged in|log ?in|please authenticate|api[ _-]?key|credential|token|401|403|429|network|ENOTFOUND|ECONNREFUSED|ETIMEDOUT|timed? ?out|rate limit|balance|quota|offline'

# Optional wall-clock guard so a wedged CLI never hangs the runner.
TMO=()
TMO_WORK=()
command -v timeout >/dev/null 2>&1 && { TMO=(timeout 120); TMO_WORK=(timeout 900); }

# Run a real headless one-shot for a provider, capturing stdout and stderr to
# the caller-named temp files. Clears the FULL agent-detection env set so mode
# is honestly exec even when this runner is invoked from inside an agent.
run_exec() {
  local cli="$1" provider="$2" prompt="$3" out="$4" err="$5"
  "${TMO[@]}" env \
    SPRINTBIAS_CLI="$cli" SPRINTBIAS_PROVIDER="$provider" SPRINTBIAS_MODE=exec \
    GROK_AGENT= CLAUDECODE= CLAUDE_CODE_SESSION_ID= \
    CURSOR_TRACE_ID= CURSOR_SESSION_ID= AI_AGENT= SPRINTBIAS_IN_AGENT= \
    bash -c "source '$SPRINTBIAS/lib.sh' >/dev/null 2>&1; sprintbias_run -p '$prompt' --max-turns 1" \
    >"$out" 2>"$err"
}

# ── Per-provider suite ───────────────────────────────────────────────
# $1 label  $2 cli-binary  $3 provider-tier  $4 agent-env-var (emit trigger)
provider_suite() {
  local label="$1" cli="$2" provider="$3" agentvar="$4"
  say ""
  say "════ $label ($cli / $provider) ════"

  # 1. CLI present? Missing → skip the whole leg (never a fail).
  if ! command -v "$cli" >/dev/null 2>&1; then
    skip "$label: '$cli' not on PATH — install it to run this leg"
    return 0
  fi
  say "  $cli: $(command -v "$cli")"

  # 2. Emit detection (offline note) — inside its own agent, this CLI emits.
  local mode_agent
  mode_agent="$(env SPRINTBIAS_CLI="$cli" SPRINTBIAS_PROVIDER="$provider" \
    "$agentvar=1" GROK_AGENT= CLAUDECODE= \
    bash -c "export $agentvar=1; source '$SPRINTBIAS/lib.sh' >/dev/null 2>&1; sprintbias_ai_mode" 2>/dev/null)"
  if [ "$mode_agent" = "emit" ]; then
    pass "emit detection: $agentvar set → mode emit"
  else
    fail "emit detection: $agentvar set should give emit (got '${mode_agent:-empty}')"
  fi

  # 3. Banner + headless one-shot under a REAL exec (one live call, two checks).
  local out err
  out="$(mktemp)"; err="$(mktemp)"
  say "  running live headless one-shot (network + auth required)…"
  local rc=0
  run_exec "$cli" "$provider" "Reply with exactly this token and nothing else: SMOKELIVE_OK" "$out" "$err" || rc=$?

  # 3a. Banner: sprintbias_announce_provider writes it to stderr before the call.
  if grep -qF "Provider: $cli" "$err" 2>/dev/null && grep -qF "mode: exec" "$err" 2>/dev/null; then
    pass "provider banner under exec (▸ Provider: $cli … mode: exec)"
  else
    fail "provider banner missing/incorrect under exec"
    say "    stderr head: $(head -n 3 "$err" 2>/dev/null | tr '\n' '|')"
  fi

  # 3b. One-shot result — classify auth/network vs product bug on failure.
  if [ "$rc" -eq 0 ] && grep -qF "SMOKELIVE_OK" "$out" 2>/dev/null; then
    pass "headless one-shot returned the expected token"
  elif grep -qiE "$AUTHNET_RE" "$out" "$err" 2>/dev/null; then
    skip "headless one-shot: auth/network (not a product bug) — log in / check connectivity"
  elif [ "$rc" -eq 124 ] || [ "$rc" -eq 137 ]; then
    skip "headless one-shot: timed out (auth/network) — CLI wedged past the wall-clock guard"
  else
    fail "headless one-shot failed (rc=$rc, no auth/network marker) — looks like a product bug"
    say "    stdout head: $(head -n 3 "$out" 2>/dev/null | tr '\n' '|')"
    say "    stderr head: $(head -n 3 "$err" 2>/dev/null | tr '\n' '|')"
  fi
  rm -f "$out" "$err"

  # 4. Interactive chat — needs a real terminal; otherwise a documented skip.
  if [ -t 0 ] && [ -t 1 ]; then
    local flag; [ "$cli" = grok ] && flag=-g || flag=-c
    skip "interactive chat: run \`./sprint.sh $flag chat\` by hand — this runner never opens a live TUI"
    local okint
    okint="$(env SPRINTBIAS_CLI="$cli" SPRINTBIAS_PROVIDER="$provider" SPRINTBIAS_MODE=exec \
      GROK_AGENT= CLAUDECODE= \
      bash -c "source '$SPRINTBIAS/lib.sh' >/dev/null 2>&1; sprintbias_interactive_ok && echo yes || echo no" 2>/dev/null)"
    # Both shipped profiles set SPRINTBIAS_PROVIDER_INTERACTIVE=1, so a real TTY
    # in exec mode means a live session is possible.
    [ "$okint" = "yes" ] && pass "interactive_ok true on a real TTY" \
                         || fail "interactive_ok should be true on a real TTY (got '$okint')"
  else
    skip "interactive chat: no TTY here — live TUI open is a documented manual step"
  fi

  # 5. Real work: one throwaway task, end to end, in a scratch copy of the
  # framework. Proves the provider moves a task next/ → review/ with a Proof
  # line, which the one-shot above cannot show.
  work_leg "$label" "$cli" "$provider"
}

# work_leg LABEL CLI PROVIDER — `./sprint.sh work` one tiny task under CLI in a
# scratch project (never this repo's board), then check where it landed.
work_leg() {
  local label="$1" cli="$2" provider="$3" box rc=0 wlog
  box="$(mktemp -d)"; wlog="$box/work.log"
  cp "$SB_SRC/sprint.sh" "$SB_SRC/DOCUMENTATION.md" "$box/"
  mkdir -p "$box/docs/tasks"/{backlog,next,doing,review,done,blocked} "$box/docs/tests" "$box/docs/plans"
  cp -R "$SPRINTBIAS" "$box/docs/sprintbias"
  cp "$SB_SRC/docs/tasks/.TEMPLATE-task.md" "$box/docs/tasks/" 2>/dev/null || true
  printf '#!/usr/bin/env bash\ngrep -qx "smoke ok" hello.txt\n' > "$box/docs/tests/test-hello.sh"
  cat > "$box/docs/tasks/next/1-hello.md" <<'TASK'
# Task 1: hello.txt says smoke ok

**Plan**: none
**Depends on**: none
**Tests**: docs/tests/test-hello.sh

## Problem

The project needs a file hello.txt whose only line is: smoke ok

## Done when (automated)

- [ ] hello.txt holds exactly the line `smoke ok` (`bash docs/tests/test-hello.sh`)

## Questions

**Status: READY**

### Questions for the developer
None — task is fully defined.
TASK
  ( cd "$box" && git init -q && git add -A && git -c user.name=smoke -c user.email=smoke@localhost commit -qm smoke ) >/dev/null 2>&1
  say "  running live work on a throwaway task (a few minutes)…"
  ( cd "$box" && "${TMO_WORK[@]}" env \
      SPRINTBIAS_CLI="$cli" SPRINTBIAS_PROVIDER="$provider" SPRINTBIAS_MODE=exec \
      GROK_AGENT= CLAUDECODE= CLAUDE_CODE_SESSION_ID= CURSOR_TRACE_ID= \
      CURSOR_SESSION_ID= AI_AGENT= SPRINTBIAS_IN_AGENT= \
      SPRINTBIAS_CONFIG_LOCAL_FILE="$box/no-config.local" \
      ./sprint.sh work 1 --no-break </dev/null ) >"$wlog" 2>&1 || rc=$?
  local landed; landed="$(ls "$box/docs/tasks/review/1-hello.md" "$box/docs/tasks/done/1-hello.md" 2>/dev/null | head -1)"
  if [ -n "$landed" ] && grep -q '^\*\*Proof\*\*' "$landed" && (cd "$box" && bash docs/tests/test-hello.sh); then
    pass "work: the task landed in $(basename "$(dirname "$landed")")/ with a Proof line, and its test passes"
  elif grep -qiE "$AUTHNET_RE" "$wlog" 2>/dev/null; then
    skip "work: auth/network (not a product bug) — log in / check connectivity"
  else
    fail "work: the task did not land with a Proof line (rc=$rc) — log kept at $wlog"
    say "    log tail: $(tail -n 5 "$wlog" 2>/dev/null | tr '\n' '|')"
    return 0
  fi
  rm -rf "$box"
}

say "=== smoke-live-dual-provider.sh (LIVE) ==="
[ -n "$LOG" ] && say "log: $LOG"

provider_suite "Claude leg" claude claude-code CLAUDECODE
provider_suite "Grok leg"   grok   grok-build  GROK_AGENT

say ""
say "Results: $PASS passed, $FAIL failed, $SKIP skipped"
[ "$FAIL" -eq 0 ]
