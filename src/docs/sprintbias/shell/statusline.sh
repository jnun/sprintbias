#!/usr/bin/env bash
# SprintBias status line for Claude Code and Grok Build — one line that says
# which AI window this is when many are open at once:
#
#   crew-api  my-laptop  ctx:42%  $1.37 session  done 14:05
#
#   session name   Grok's session_name, else the Claude Code session name
#                  (the one ./sprint.sh agents shows), else the short id
#   machine        short host name — bold red over SSH
#   ctx:N%         context used; yellow from 40%, red from 50% (handoff time)
#   $X.XX session  what this session has cost so far
#   done <time>    when the AI last finished a reply (from reply-done.sh);
#                  a day name shows once it is not today
#
# The tool pipes its status JSON on stdin. Uses jq when present and plain
# sed otherwise; no git, no network. NO_COLOR=1 drops the colors.
# Installed by `./sprint.sh shell install --statusline`.

export LC_ALL=C
input="$(cat 2>/dev/null)"
US=$'\037'

# ── Read the fields ──────────────────────────────────────────────────
sid="" name="" ctx="" cost=""
if command -v jq >/dev/null 2>&1; then
  IFS="$US" read -r sid name ctx cost < <(printf '%s' "$input" | jq -r --arg us "$US" '[
      (.session_id // .sessionId // ""),
      (.session_name // "" | tostring | gsub("[[:cntrl:]]"; " ")),
      (.context_window.used_percentage // "" | tostring),
      (.cost.total_cost_usd // "" | tostring)
    ] | join($us)' 2>/dev/null) || true
else
  flat="$(printf '%s' "$input" | tr '\n' ' ')"
  str() { printf '%s' "$flat" | sed -n 's/.*"'"$1"'"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p'; }
  num() { printf '%s' "$flat" | sed -n 's/.*"'"$1"'"[[:space:]]*:[[:space:]]*\([0-9][0-9.eE+-]*\).*/\1/p'; }
  sid="$(str session_id)"; name="$(str session_name)"
  ctx="$(num used_percentage)"; cost="$(num total_cost_usd)"
fi
case "$sid" in [A-Za-z0-9]*) ;; *) sid="" ;; esac  # an id names a file below:
case "$sid" in *[!A-Za-z0-9._-]*) sid="" ;; esac  # a plain name, never . or ..

# ── Session name: Grok sends it; Claude Code keeps it in its registry ──
if [ -z "$name" ] && [ -n "$sid" ]; then
  reg="$(grep -l -E "\"sessionId\"[[:space:]]*:[[:space:]]*\"$sid\"" \
    "${CLAUDE_CONFIG_DIR:-$HOME/.claude}"/sessions/*.json 2>/dev/null | head -1)"
  if [ -n "$reg" ]; then
    if command -v jq >/dev/null 2>&1; then
      name="$(jq -r '.name // empty' "$reg" 2>/dev/null)"
    else
      name="$(tr '\n' ' ' < "$reg" | sed -n 's/.*"name"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')"
    fi
  fi
fi
name="$(printf '%s' "$name" | tr -d '\000-\037\177')"   # a name never moves the cursor
[ -z "$name" ] && name="${sid:0:8}"

# ── Last reply, written per session by reply-done.sh ─────────────────
done_at=""
stamp="${XDG_CONFIG_HOME:-$HOME/.config}/sprintbias/shell/done/$sid"
if [ -n "$sid" ] && [ -f "$stamp" ]; then
  read -r day hm dow < "$stamp" || true
  if [ -n "${hm:-}" ]; then
    if [ "$day" = "$(date +%Y%m%d)" ]; then done_at="$hm"; else done_at="$dow $hm"; fi
  fi
fi

# ── Draw ─────────────────────────────────────────────────────────────
host="$(uname -n 2>/dev/null)"; host="${host%%.*}"
B="" HOST_C="" CTX_C="" D="" R=""
if [ -z "${NO_COLOR:-}" ]; then
  B=$'\033[1m' D=$'\033[2m' R=$'\033[0m' HOST_C=$'\033[34m'
  [ -n "${SSH_CONNECTION:-}" ] && HOST_C=$'\033[1;31m'
fi

line=""
add() { line="${line:+$line  }$1"; }
[ -n "$name" ] && add "$B$name$R"
add "$HOST_C$host$R"
case "$ctx" in
  [0-9]*)
    pct="$(printf '%.0f' "$ctx" 2>/dev/null)" || pct=""
    case "$pct" in ''|*[!0-9]*|????*) pct="" ;; esac   # 0-999, never inf or nan
    if [ -n "$pct" ]; then
      if [ -n "$R" ]; then
        if   [ "$pct" -ge 50 ]; then CTX_C=$'\033[31m'
        elif [ "$pct" -ge 40 ]; then CTX_C=$'\033[33m'
        else CTX_C=$'\033[32m'; fi
      fi
      add "${CTX_C}ctx:$pct%$R"
    fi ;;
esac
case "$cost" in
  [0-9]*) usd="$(printf '%.2f' "$cost" 2>/dev/null)" || usd=""
          case "$usd" in [0-9]*.[0-9][0-9]) add "$D\$$usd session$R" ;; esac ;;
esac
[ -n "$done_at" ] && add "${D}done $done_at$R"
printf '%s\n' "$line"
exit 0
