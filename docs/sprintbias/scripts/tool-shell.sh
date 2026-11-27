#!/bin/bash
# tool-shell.sh COMMAND — the shell prefix every AI tool command runs through
# while a run is live (Claude Code's CLAUDE_CODE_SHELL_PREFIX, set by
# sprintbias_mark_env). Claude Code starts it as the leader of a new session
# with the whole command as one argument. When this shell leads its own
# process group it appends that group, and a "#GROUP START" line with its
# start time, to each file in SPRINTBIAS_RUN_GROUPS (colon-separated), so the run's cleanup can stop what the command left
# behind even when nothing visible ties it to the run (macOS hides the
# environment of Apple's own programs). Then it runs the command: through the
# person's own prefix when they set one, else through their shell. A
# framework hook saved as the person's prefix (a run nested in one from an
# older framework copy) is skipped, so a hook never runs a hook.
read -r g t <<<"$(LC_ALL=C ps -o pgid=,lstart= -p $$ 2>/dev/null)"; t="$(echo $t)"
if [ "$g" = "$$" ] && [ -n "${SPRINTBIAS_RUN_GROUPS:-}" ]; then
    IFS=: read -ra _files <<<"$SPRINTBIAS_RUN_GROUPS"
    for _f in "${_files[@]}"; do [ -n "$_f" ] && printf '%s\n#%s %s\n' "$g" "$g" "$t" >> "$_f" 2>/dev/null; done
fi
case "${SPRINTBIAS_USER_SHELL_PREFIX%% *}" in */scripts/tool-shell.sh) SPRINTBIAS_USER_SHELL_PREFIX="" ;; esac
if [ -n "${SPRINTBIAS_USER_SHELL_PREFIX:-}" ]; then
    # A prefix that names one program, even at a path with a space, runs as is.
    [ -f "$SPRINTBIAS_USER_SHELL_PREFIX" ] && [ -x "$SPRINTBIAS_USER_SHELL_PREFIX" ] \
        && exec "$SPRINTBIAS_USER_SHELL_PREFIX" "$@"
    set -f
    # shellcheck disable=SC2086  # the person's prefix may carry its own arguments
    exec $SPRINTBIAS_USER_SHELL_PREFIX "$@"
fi
case "${SHELL:-}" in */bash|*/zsh) [ -x "$SHELL" ] && exec "$SHELL" -c "$@" ;; esac
exec /bin/bash -c "$@"
