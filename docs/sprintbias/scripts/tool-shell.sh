#!/bin/bash
# tool-shell.sh COMMAND — the shell prefix every AI tool command runs through
# while a run is live (Claude Code's CLAUDE_CODE_SHELL_PREFIX, set by
# sprintbias_mark_env). Claude Code starts it as the leader of a new session
# with the whole command as one argument. When this shell leads its own
# process group it appends that group, a "#GROUP START" line with its start
# time and a ">GROUP COMMAND" line (the command's first line) to each file in
# SPRINTBIAS_RUN_GROUPS (colon-separated), so the run's cleanup can stop what
# the command left behind even when nothing visible ties it to the run (macOS
# hides the environment of Apple's own programs). Then it runs the command as
# its child: through the person's own prefix when they set one, else through
# their shell. Once the command ends it adds "!GROUP EXIT" to each record still
# there, so a run that waits on the command (sprintbias_run_bounded) reads its
# exit code. A framework hook saved as the person's prefix (a run nested in one
# from an older framework copy) is skipped, so a hook never runs a hook.
read -r g t <<<"$(LC_ALL=C ps -o pgid=,lstart= -p $$ 2>/dev/null)"; t="$(echo $t)"
_files=()
if [ "$g" = "$$" ] && [ -n "${SPRINTBIAS_RUN_GROUPS:-}" ]; then
    IFS=: read -ra _files <<<"$SPRINTBIAS_RUN_GROUPS"
    _c="${1%%$'\n'*}"; _c="${_c:0:200}"
    for _f in "${_files[@]}"; do [ -n "$_f" ] && printf '%s\n#%s %s\n>%s %s\n' "$g" "$g" "$t" "$g" "$_c" >> "$_f" 2>/dev/null; done
fi
case "${SPRINTBIAS_USER_SHELL_PREFIX%% *}" in */scripts/tool-shell.sh) SPRINTBIAS_USER_SHELL_PREFIX="" ;; esac
_rc=0
if [ -n "${SPRINTBIAS_USER_SHELL_PREFIX:-}" ]; then
    # A prefix that names one program, even at a path with a space, runs as is.
    if [ -f "$SPRINTBIAS_USER_SHELL_PREFIX" ] && [ -x "$SPRINTBIAS_USER_SHELL_PREFIX" ]; then
        "$SPRINTBIAS_USER_SHELL_PREFIX" "$@" || _rc=$?
    else
        set -f
        # shellcheck disable=SC2086  # the person's prefix may carry its own arguments
        $SPRINTBIAS_USER_SHELL_PREFIX "$@" || _rc=$?
    fi
else
    case "${SHELL:-}" in */bash|*/zsh) [ -x "$SHELL" ] && _sh="$SHELL" ;; esac
    "${_sh:-/bin/bash}" -c "$@" || _rc=$?
fi
# The record is gone once the run swept it: the exit line never brings it back.
for _f in ${_files[@]+"${_files[@]}"}; do [ -n "$_f" ] && [ -f "$_f" ] && printf '!%s %s\n' "$g" "$_rc" >> "$_f" 2>/dev/null; done
exit "$_rc"
