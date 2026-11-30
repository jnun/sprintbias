#!/usr/bin/env bash
# SprintBias reply-done hook for Claude Code and Grok Build: when the AI
# finishes a reply (the Stop event), note the time for this session, so the
# status line (statusline.sh) can show "done <time>" and a quiet window
# stands out. Uses jq when present, plain sed otherwise; no network.
# Installed by `./setup.sh` (scripts/shell_ai.py install).

export LC_ALL=C
input="$(cat 2>/dev/null)"
if command -v jq >/dev/null 2>&1; then
  sid="$(printf '%s' "$input" | jq -r '.session_id // .sessionId // empty' 2>/dev/null)"
else
  sid="$(printf '%s' "$input" | tr '\n' ' ' \
    | sed -n 's/.*"session_\{0,1\}[iI]d"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')"
fi
[ -z "$sid" ] && sid="${GROK_SESSION_ID:-}"
case "$sid" in [A-Za-z0-9]*) ;; *) exit 0 ;; esac   # the id names a file:
case "$sid" in *[!A-Za-z0-9._-]*) exit 0 ;; esac   # a plain name, never . or ..

dir="${XDG_CONFIG_HOME:-$HOME/.config}/sprintbias/shell/done"
mkdir -p "$dir" 2>/dev/null || exit 0
date '+%Y%m%d %H:%M %a' > "$dir/.$sid.$$" 2>/dev/null && mv -f "$dir/.$sid.$$" "$dir/$sid"
# Sessions from over a week ago are long finished: drop their notes.
find "$dir" -type f -mtime +7 -exec rm -f {} + 2>/dev/null
exit 0
