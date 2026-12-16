#!/usr/bin/env bash
# lib-chat-folder.sh — shared setup for the chat <folder> scripts
# (test-chat-folder*.sh): the scratch board, task and plan helpers, the stub
# CLI, sweep and the typist steps. Source it after lib-chat.sh, on a terminal
# (HAVE_PTY=1). Dev-only (does not ship).
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

TMP="$ROOT_TMP/folder"; mkdir -p "$TMP"

ago() { python3 -c 'import datetime,sys; print(datetime.date.today() - datetime.timedelta(days=int(sys.argv[1])))' "$1"; }

board() {  # board NAME -> a scratch project with an empty backlog/
    local b="$TMP/$1"
    mkdir -p "$b/docs/tasks"/{backlog,next,doing,review,done} "$b/docs/tmp" "$b/tmp"
    cp -R "$SB" "$b/docs/sprintbias"
    rm -f "$b/docs/sprintbias.local.conf" "$b/docs/project.md"
    git -C "$b" init -q
    printf '%s' "$b"
}

task() {  # task BOARD ID CREATED [REPLY] -> backlog task whose stub reply is REPLY
    local f="$1/docs/tasks/backlog/$2-task-$2.md"
    printf '# Task %s: task %s\n\n**Created**: %s\n**Depends on**: none\n\n## Problem\n\nX.\n' "$2" "$2" "$3" > "$f"
    [ $# -ge 4 ] && printf '%s\n' "$4" > "$1/docs/tmp/reply-$2-task-$2.md"
}

FULL='STATUS: READY
ALIGNMENT: 8
RELEVANCE: RELEVANT
SOLVES: Adds the export button.
IMPACT: Touches app/export.ts and the toolbar.
WORKABLE: WORKABLE
RECOMMENDATION: Commit it to the sprint.'

# Stub CLI: logs each verdict prompt's task file, keeps the last prompt, sleeps
# when docs/tmp/slow-<task> exists (and logs "woke <task>" to docs/tmp/stub-woke
# only if that sleep runs to its end), and replies with docs/tmp/reply-<task>
# (else the FULL card).
cat > "$TMP/stub" <<STUB
#!/usr/bin/env bash
prompt=""
while [ \$# -gt 0 ]; do case "\$1" in -p) prompt="\$2"; shift 2 ;; *) shift ;; esac; done
f="\$(printf '%s\n' "\$prompt" | sed -n 's/^Read the task file at: //p' | head -1)"
n="\$(basename "\$f")"
echo "\$f" >> docs/tmp/stub-log
printf '%s\n' "\$prompt" > docs/tmp/last-prompt
[ -f "docs/tmp/slow-\$n" ] && sleep $SLOW && echo "woke \$n" >> docs/tmp/stub-woke
if [ -f "docs/tmp/reply-\$n" ]; then cat "docs/tmp/reply-\$n"; else cat <<'EOF'
$FULL
EOF
fi
STUB
chmod +x "$TMP/stub"

# sweep BOARD SCRIPT [ENV...] -> sweep output; SCRIPT is shell run as the
# terminal's typist (sleep, printf keys, edit files) with BOARD as cwd.
sweep() {
    local b="$1" typist="$2"; shift 2
    local cmd="cd '$b' && env -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u AI_AGENT -u SPRINTBIAS_IN_AGENT SPRINTBIAS_MODE=exec SPRINTBIAS_CLI='$TMP/stub' TMPDIR='$b/tmp' $* bash docs/sprintbias/scripts/chat-folder.sh backlog"
    pty_run "$cmd" "cd '$b' && { $typist
}" | tr -d '\r'
}

# A typist step that times out writes one line here; typist_tally prints each as
# a FAIL and counts it (the typist's own output goes into the terminal).
TYPIST_FAILS="$TMP/typist-fails"; export TYPIST_FAILS
typist_tally() {
    local l
    while IFS= read -r l; do bad "typist: $l"; done < <(cat "$TYPIST_FAILS" 2>/dev/null)
}

# left_in DIR -> pids of processes still open on DIR (their cwd): this run's
# sandbox only, never a machine-wide match.
left_in() {
    local d; d="$(cd "$1" && pwd -P)" || return 0
    if command -v lsof >/dev/null 2>&1; then lsof -t -- "$d" 2>/dev/null || true
    else for p in /proc/[0-9]*; do [ "$(readlink "$p/cwd" 2>/dev/null)" = "$d" ] && echo "${p#/proc/}"; done; fi
}

# Typist steps, no fixed sleeps: CARD waits for the first card's key row and
# the screen to settle, KEY for the screen to settle again (keys typed early
# wait in the terminal), PREFETCHED for card 2's prefetch to have started, and
# END for the sweep to finish and its summary to print (the typist ending
# closes the terminal's input).
CARD='pty_wait "[q] Quit" 30; pty_quiet'
KEY='pty_quiet'
# woke_none BOARD NAME -> pass when no slow stub slept to its end: the sweep
# stopped it first. An order check, so a busy machine cannot fail it.
woke_none() { [ ! -s "$1/docs/tmp/stub-woke" ] && ok "$2" || bad "$2 (the sweep waited out: $(cat "$1/docs/tmp/stub-woke"))"; }
PREFETCHED='for _ in $(seq 1 200); do grep -qF 2-task-2.md docs/tmp/stub-log 2>/dev/null && break; sleep 0.1; done
grep -qF 2-task-2.md docs/tmp/stub-log 2>/dev/null || echo "card 2 prefetch never started in 20 s ($PWD)" >> "$TYPIST_FAILS"'
END='pty_wait "Sweep complete" 20; pty_quiet 5'

card() {  # card OUT N TOTAL -> the lines of card N (header through key row)
    awk -v h="[$2/$3] " 'index($0, h) == 1 && $0 !~ /thinking/ {f=1} f {print} f && /\[q\] Quit/ {exit}' <<<"$1"
}

order() {  # order NAME TEXT NEEDLE... -> each needle on a later line than the last
    local name="$1" text="$2" last=0 n line; shift 2
    for n in "$@"; do
        line="$(grep -nF -- "$n" <<<"$text" | head -1 | cut -d: -f1)"
        if [ -z "$line" ] || [ "$line" -le "$last" ]; then bad "$name (out of order or missing: $n)"; return; fi
        last="$line"
    done
    ok "$name"
}

plan() {  # plan BOARD ID NAME STATUS [MEMBER...] -> docs/plans/ID-plan-ID.md
    local b="$1" id="$2" name="$3" st="$4" m; shift 4
    {
        printf '# Plan %s: %s\n\n**Created**: 2026-10-01\n**Status:** %s\n**Crew**: none\n\n## Goal\n\nG.\n\n## Member tasks\n\n<!-- One line per task. -->\n\n' "$id" "$name" "$st"
        for m in "$@"; do printf -- '- #%s — task %s\n' "$m" "$m"; done
        printf '\n## Signoff (human)\n\nNone.\n'
    } > "$b/docs/plans/$id-plan-$id.md"
}
planboard() {  # planboard NAME -> a board that can run ./sprint.sh newplan
    local b; b="$(board "$1")"
    mkdir -p "$b/docs/plans" "$b/docs/crew"
    cp "$SB_SRC/sprint.sh" "$b/"
    cp "$SB_SRC/docs/plans/.TEMPLATE-plan.md" "$b/docs/plans/"
    printf '%s' "$b"
}
inlib() { (cd "$1" && shift && source docs/sprintbias/lib.sh >/dev/null 2>&1 && "$@"); }
plan_of() { sed -n 's/^\*\*Plan\*\*: //p' "$1"; }
