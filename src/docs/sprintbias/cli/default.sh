#!/usr/bin/env bash
# docs/sprintbias/cli/default.sh — Bare-minimum CLI profile for SprintBias
#
# Fallback profile used when SPRINTBIAS_CLI is set to an unsupported provider
# or when no provider-specific profile exists.  Passes only the prompt via
# -p and any extra arguments.  A generic CLI has no portable system-prompt
# flag, so --append-system-prompt rides in the turn itself: the -p value is
# the system prompt, a blank line, then the turn (the order
# sprintbias_emit_prompt prints).  All richer flags (model, tools, budget, turn
# and output-format caps) are dropped — but no longer silently: the first
# time a run actually supplies one, a one-line warning naming the dropped
# capabilities is printed to stderr (once per shell session).
#
# Loaded by sprintbias_load_profile (lib.sh) when no matching profile is found.

sprintbias_provider_exec() {
  local prompt="" system_prompt=""
  local -a extra_args=()
  local -a dropped=()

  while [ $# -gt 0 ]; do
    case "$1" in
      -p)                    prompt="$2"; shift 2 ;;
      # Consume richer flags so they don't leak to the CLI, but note any that
      # carry a real value so we can warn the user they were dropped.
      --model)               [ -n "$2" ] && dropped+=("model selection");  shift 2 ;;
      --tools)               [ -n "$2" ] && dropped+=("tool restriction");  shift 2 ;;
      --budget)              [ -n "$2" ] && dropped+=("budget caps");       shift 2 ;;
      --max-turns)           [ -n "$2" ] && dropped+=("turn caps");         shift 2 ;;
      --output-format)       [ -n "$2" ] && dropped+=("JSON output");       shift 2 ;;
      --append-system-prompt) system_prompt="$2"; shift 2 ;;
      --permissions|--name|--deny-commands) shift 2 ;;
      --skip-permissions)    shift ;;
      --)                    shift; extra_args+=("$@"); break ;;
      *)                     extra_args+=("$1"); shift ;;
    esac
  done

  # Warn once per session, only when a dropped flag actually carried a value.
  if [ ${#dropped[@]} -gt 0 ] && [ -z "${_SPRINTBIAS_DROP_WARNED:-}" ]; then
    local list
    list=$(printf '%s, ' "${dropped[@]}"); list="${list%, }"
    printf 'SprintBias: %s has no profile — %s unsupported, running without them.\n' \
      "$SPRINTBIAS_CLI" "$list" >&2
    _SPRINTBIAS_DROP_WARNED=1
  fi

  # The system prompt leads the turn, so the opening turn stays its own
  # paragraph at the end; alone, it becomes the whole turn.
  if [ -n "$system_prompt" ]; then
    if [ -n "$prompt" ]; then
      prompt="$system_prompt

$prompt"
    else
      prompt="$system_prompt"
    fi
  fi

  local -a cmd=("$SPRINTBIAS_CLI")
  [ -n "$prompt" ] && cmd+=(-p "$prompt")

  if [ ${#extra_args[@]} -gt 0 ]; then
    cmd+=("${extra_args[@]}")
  fi

  "${cmd[@]}"
}

# The read of a plain log, run with `python3 -c` after _SPRINTBIAS_RESULT_PICK_PY with LOG RC:
# error for a non-zero RC, else finished; the final message is the text of the last result
# object it prints, else the whole log. No single quotes in this code.
_SPRINTBIAS_DEFAULT_READ_PY="$(cat <<'PYEOF'
import sys
raw = open(sys.argv[1], errors="replace").read()
t = raw
for d in [last_result(raw)[0]] + [last_result(l)[0] for l in raw.splitlines()]:
    if isinstance(d, dict) and isinstance(d.get("result") or d.get("text"), str):
        t = d.get("result") or d.get("text")
rc = sys.argv[2] if len(sys.argv) > 2 else ""
emit("error" if rc not in ("", "0") else "finished", "", "", t.rstrip("\n"))
PYEOF
)"

# profile_interpret_run LOG [rc] — the no-result-object reading of a run.
# Called by sprintbias_interpret_run (lib.sh). The default profile drops
# --output-format entirely, so the log is plain provider stdout with no result
# JSON to key off. Derive the normalized record from what a plain log does
# carry:
#   empty / absent log     -> no_start  (the CLI produced nothing at all)
#   rc given and non-zero  -> error     (the run exited badly, when a caller
#                                        threads the rc through as $2)
#   otherwise              -> finished  (sprintbias_session_result reads the
#                                        JSON result from the raw text below)
# The raw stdout becomes the final message (a result object's text when it
# prints one). There is no structured result here,
# so cost/turns have no honest source — they stay empty (unknown), never a
# faked 0. This is the first-class no-JSON case, not a Claude-shape assumption.
profile_interpret_run() {
  local log="$1" rc="${2:-}"
  SPRINTBIAS_RUN_OUTCOME="" SPRINTBIAS_RUN_TURNS="" SPRINTBIAS_RUN_COST=""
  SPRINTBIAS_RUN_VERDICT_TEXT=""
  if [ ! -s "$log" ]; then
    SPRINTBIAS_RUN_OUTCOME="no_start"
    return 0
  fi
  # A CLI that does print a result object: its message is the final text.
  _sprintbias_read_run "$_SPRINTBIAS_DEFAULT_READ_PY" "$log" "$rc" 2>/dev/null
  [ -n "$SPRINTBIAS_RUN_OUTCOME" ] && return 0
  SPRINTBIAS_RUN_VERDICT_TEXT="$(cat "$log")"
  if [ -n "$rc" ] && [ "$rc" != "0" ]; then
    SPRINTBIAS_RUN_OUTCOME="error"
  else
    SPRINTBIAS_RUN_OUTCOME="finished"
  fi
  return 0
}

# No sprintbias_provider_interactive here on purpose: a generic CLI can't be
# trusted to host a live REPL, so this profile does not set
# SPRINTBIAS_PROVIDER_INTERACTIVE. sprintbias_interactive_ok then returns false and
# sprintbias_run_interactive routes chat to the one-shot sprintbias_provider_exec
# above — while chat.sh points the user at the guide for the full experience.
