#!/usr/bin/env bash
# lib-work-stub.sh — the one stub that fakes the AI for the suite. Dev-only
# (does not ship). Every session result line a test fakes comes from here, so
# a change to the result contract (build.md: the JSON result rule) is a
# one-file edit; test-ai-stub.sh guards that.
#
#   . lib-work-stub.sh --stub   load the stub alone: stub_result, stub_end,
#                               stub_cli and STUB_LIB, for tests with their own
#                               sandbox. Builds nothing.
#   . lib-work-stub.sh          the parallel-pool setup (test-work-parallel,
#                               test-work-backlog-prereq): the above, plus
#                               counters, $STUB, a board in $B and its helpers.
#                               Source it after set -euo pipefail.
#
# stub_result [--error SUBTYPE] [--raw TEXT] [--set KEY=JSON]… [--drop KEY]…
#             [VERDICT [SUMMARY [FIELD=VALUE]…]]
#   prints one session result line: success by default; VERDICT ends the
#   result text with the fenced JSON result ({"verdict", "summary", fields},
#   digits as numbers); --raw sets the result text verbatim; --set adds or
#   overrides a top-level key with a JSON value; --drop removes one.
# stub_end [ARGS]  stub_result ARGS, then exit ${STUB_RC:-0}.
# stub_cli PATH [HOOK]  writes the step stub CLI to PATH (SPRINTBIAS_CLI).
#
# A fake CLI of its own (a provider-surface test) prints its result with
#   . "$STUB_LIB" --stub; stub_result …
# STUB_LIB is exported when this file is sourced.
#
# The step stub reads -p PROMPT and plays the step the prompt names:
#   gate     "The task file is at: X — read it first." or a READY, COMPLETE
#            contract. With a task file it logs "gate <file> <epoch>", stamps
#            **Status: STUB_GATE** (READY) and ends with that verdict;
#            STUB_GATE=NOSTAMP ends with neither.
#   lane     "You are polishing one area": writes its Report file ("cases: 3");
#            its audit finds the seeded bug in src/bug.sh and fixes it, one
#            lane per board (STUB_LANE_BLIND: only when the prompt says "The full suite
#            fails"; STUB_STUCK: half a fix, reported open; a --safe prompt:
#            reported open; STUB_FILES names the files); STUB_PERSON adds a
#            person line.
#   repair   a polish repair prompt: reports "open: still" (STUB_REPAIR_FIX:
#            fixes the seeded bug and reports it fixed).
#   breaker  "You are the breaker": sleeps STUB_BREAK_PAUSE_<id>, waits for the
#            events line STUB_BREAK_UNTIL_<id> names, adds a **Breaker**: line,
#            ends CLEAN with cases/fixed/filed.
#   done     a contract naming "unmet" (promote's done check): ends
#            STUB_DONE (DONE) with unmet=STUB_UNMET.
#   worker   anything else: each "Task file:" in turn (a batch logs its prompt
#            to $STUB_EVENTS.batch). Per task: logs work-start/work-end, sleeps
#            STUB_PAUSE_<id> (default STUB_PAUSE, else 0), waits for each
#            events line STUB_UNTIL_<id> names, comma-separated (60 s at
#            most), and writes
#            ## Completed with a proof line (STUB_WORK_FILES: also src/w-<id>.sh
#            and ### Files changed). STUB_NOPROOF_<id>: no proof line.
#            STUB_FAIL_<id>: no ## Completed, error result, exit 1.
#            STUB_SKIP_<id>: ends clean with no ## Completed. STUB_RESUME_<id>:
#            that until the resume prompt (STUB_JSONONLY_<id>: the resume ends
#            with only its REVIEW result). STUB_NEWTASK_<id>=N drops a READY
#            task N+k in next/ (k counts in $STUB_COUNTER, recorded in
#            $STUB_ENV). STUB_SPLIT_<id>="M:PLAN:FOLDER …" files follow-on M
#            (STUB_OWNER_HUMAN, STUB_UNREADY shape it). STUB_SELF_MOVE="<ids>"
#            moves the task to review/ itself, then sleeps STUB_LINGER_<id>.
#            Ends REVIEW once a task has ## Completed; STUB_AFTER_<id> keeps
#            the session up that long after its result.
# Each step appends to $STUB_EVENTS when set ("EVENT ID EPOCH [SLOT]", one line
# each, so a line's place is its order), and sources $STUB_ENV first.
#
# STUB_HOOK=<file> is sourced after the step is known, with prompt, step
# (gate|lane|repair|breaker|done|worker), fs (the Task files), f and id (the
# first) and g (the gate's file) set. A hook plays a test's own behavior and
# ends with stub_end, or returns to let the default step run.

STUB_LIB="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-stub.sh"
export STUB_LIB

# _stub_json TEXT -> TEXT as a JSON string (backslash, quote and control
# characters escaped; other text as is).
_stub_json() {
    local s="$1"
    s="${s//\\/\\\\}"; s="${s//\"/\\\"}"
    s="${s//$'\n'/\\n}"; s="${s//$'\r'/\\r}"; s="${s//$'\t'/\\t}"
    s="${s//$'\b'/\\b}"; s="${s//$'\f'/\\f}"
    printf '"%s"' "$s"
}

# _stub_put KEY VALUE — set KEY in the _sk/_sv ordered map (in place when set).
_stub_put() {
    local i=0
    while [ "$i" -lt "${#_sk[@]}" ]; do
        if [ "${_sk[$i]}" = "$1" ]; then _sv[$i]="$2"; return; fi
        i=$((i + 1))
    done
    _sk+=("$1"); _sv+=("$2")
}

# _stub_obj SEP -> the _sk/_sv map as a JSON object; SEP is ":" or ": ".
_stub_obj() {
    local i=0 out="" kv=", "
    [ "$1" = ":" ] && kv=","
    while [ "$i" -lt "${#_sk[@]}" ]; do
        [ -n "${_sv[$i]+x}" ] && [ "${_sv[$i]}" != $'\001' ] && out="${out:+$out$kv}$(_stub_json "${_sk[$i]}")$1${_sv[$i]}"
        i=$((i + 1))
    done
    printf '{%s}' "$out"
}

# Prints {"type":"result",…} in plain bash, no python3: a stub prints many
# of these, one per session.
stub_result() {
    local raw="" has_raw=0 pos=() kv k v n=0 inner
    local _sk=(type subtype num_turns duration_ms total_cost_usd)
    local _sv=('"result"' '"success"' 1 1 0)
    while [ $# -gt 0 ]; do
        case "$1" in
            --error) _stub_put subtype "$(_stub_json "$2")"; _stub_put is_error true; shift 2 ;;
            --raw)   raw="$2"; has_raw=1; shift 2 ;;
            --set)   _stub_put "${2%%=*}" "${2#*=}"; shift 2 ;;
            --drop)  _stub_put "$2" $'\001'; shift 2 ;;
            *)       pos+=("$1"); shift ;;
        esac
    done
    if [ "${#pos[@]}" -gt 0 ]; then
        local outer_k=("${_sk[@]}") outer_v=("${_sv[@]}")
        _sk=(verdict); _sv=("$(_stub_json "${pos[0]}")")
        [ "${#pos[@]}" -gt 1 ] && [ -n "${pos[1]}" ] && { _sk+=(summary); _sv+=("$(_stub_json "${pos[1]}")"); }
        for kv in "${pos[@]:2}"; do
            k="${kv%%=*}"; v=""; case "$kv" in *=*) v="${kv#*=}" ;; esac
            case "$v" in ''|*[!0-9]*) _stub_put "$k" "$(_stub_json "$v")" ;; *) _stub_put "$k" "$((10#$v))" ;; esac
        done
        inner="$(_stub_obj ': ')"
        _sk=("${outer_k[@]}"); _sv=("${outer_v[@]}")
        raw='```json'$'\n'"$inner"$'\n''```'; has_raw=1
    fi
    [ "$has_raw" -eq 1 ] && _stub_put result "$(_stub_json "$raw")"
    _stub_obj ':'; echo
}
stub_end() { stub_result "$@"; exit "${STUB_RC:-0}"; }

# stub_cli PATH [HOOK] -> the step stub CLI at PATH; it runs as PATH itself, so
# pgrep -f PATH finds a live session.
stub_cli() {
    {
        printf '#!/usr/bin/env bash\n'
        [ -n "${2:-}" ] && printf 'STUB_HOOK=%q\n' "$2"
        printf '. %q --stub\n_stub_cli "$@"\n' "$STUB_LIB"
    } > "$1"
    chmod +x "$1"
}

_stub_log() { if [ -n "${STUB_EVENTS:-}" ]; then echo "$*" >> "$STUB_EVENTS"; fi; }
_stub_var() { eval "printf '%s' \"\${$1:-}\""; }

_stub_cli() {
    prompt=""
    while [ $# -gt 0 ]; do case "$1" in -p) prompt="$2"; shift 2 ;; *) shift ;; esac; done
    if [ -f "${STUB_ENV:-}" ]; then set -a; . "$STUB_ENV"; set +a; fi
    fs="$(printf '%s\n' "$prompt" | sed -n 's/^Task file: \([^ ]*\.md\).*/\1/p')"
    f="$(printf '%s\n' "$fs" | head -1)"
    id="${f##*/}"; id="${id%%-*}"
    g="$(printf '%s\n' "$prompt" | sed -n 's/^The task file is at: \(.*\) — read it first\.$/\1/p' | head -1)"
    rep="$(printf '%s\n' "$prompt" | sed -n 's/^Report file: \([^ ]*\) .*/\1/p' | tail -1)"
    case "$prompt" in
        *"You are polishing one area"*) step=lane ;;
        *"from the polish pass"*|*"The full suite fails after the polish"*) step=repair ;;
        *"You are the breaker"*) step=breaker ;;
        *"verdict is one of: READY, COMPLETE"*) step=gate ;;
        *'"unmet"'*) step=done ;;
        *) if [ -n "$g" ]; then step=gate; else step=worker; fi ;;
    esac
    if [ -n "${STUB_HOOK:-}" ]; then . "$STUB_HOOK"; fi
    "_stub_$step"
}

_stub_gate() {
    local v="${STUB_GATE:-READY}"
    if [ -n "$g" ] && [ -f "$g" ]; then
        _stub_log "gate ${g##*/} $(date +%s)"
        [ "$v" = NOSTAMP ] && stub_end --raw "Read the task."
        sed -i.b '/^\*\*Status: [A-Z ]*\*\*$/d' "$g" && rm -f "$g.b"
        printf '\n**Status: %s**\n\n### Questions for the developer\nNone — task is fully defined.\n' "$v" >> "$g"
    fi
    stub_end "$v"
}

_stub_lane() {
    local tid line
    _stub_log lane
    tid="$(printf '%s\n' "$prompt" | sed -n 's|^  docs/tasks/[a-z]*/\([0-9]*\)-.*|\1|p' | head -1)"
    : > "$rep"; echo "cases: 3" >> "$rep"
    # One lane finds it by audit (the first to claim it); a lane handed the
    # suite failure always does.
    case "$prompt" in *"The full suite fails"*) ;; *)
        { [ -z "${STUB_LANE_BLIND:-}" ] && mkdir -p docs/tmp && mkdir docs/tmp/.stub-bug-claim 2>/dev/null; } || prompt="" ;;
    esac
    case "$prompt" in ?*)
        if grep -q BUG src/bug.sh 2>/dev/null; then
            line="#$tid: the seeded bug in src/bug.sh | test: bash t/bug.sh | files: ${STUB_FILES:-src/bug.sh}"
            case "$prompt" in
                *"Change no file except the report"*) echo "open $line" >> "$rep" ;;
                *) if [ -n "${STUB_STUCK:-}" ]; then echo "half" >> src/bug.sh; echo "open $line" >> "$rep"
                   else echo 'echo ok' > src/bug.sh
                       echo "fixed #$tid: the seeded bug in src/bug.sh because it printed BUG | test: bash t/bug.sh | files: src/bug.sh" >> "$rep"; fi ;;
            esac
        fi ;;
    esac
    [ -n "${STUB_PERSON:-}" ] && echo "person #$tid: sign in to the store console — only the account owner holds the login" >> "$rep"
    stub_end
}

_stub_repair() {
    _stub_log repair
    if [ -n "${STUB_REPAIR_FIX:-}" ]; then echo 'echo ok' > src/bug.sh; echo "fixed: the seeded bug because it printed BUG" > "$rep"
    else echo "open: still" > "$rep"; fi
    stub_end
}

_stub_breaker() {
    local u
    _stub_log "break-start $id $(date +%s) ${SPRINTBIAS_SLOT:-}"
    sleep "$(_stub_var "STUB_BREAK_PAUSE_$id")" 2>/dev/null || true
    u="$(_stub_var "STUB_BREAK_UNTIL_$id")"
    if [ -n "$u" ]; then
        for _ in $(seq 1 600); do grep -q "^$u " "$STUB_EVENTS" && break; sleep 0.1; done
    fi
    printf '\n**Breaker**: 1 cases tried · 0 fixed · 0 filed\n' >> "$f"
    _stub_log "break-end $id $(date +%s)"
    stub_end CLEAN "" cases=1 fixed=0 filed=0
}

_stub_done() { stub_end "${STUB_DONE:-DONE}" "" "unmet=${STUB_UNMET:-}"; }

# _stub_one FILE: the worker on one task; 1 when it fails.
_stub_one() {
    local t="$1" i sp m r pl fo own n k p u
    i="${t##*/}"; i="${i%%-*}"
    _stub_log "work-start $i $(date +%s) ${SPRINTBIAS_SLOT:-}"
    p="$(_stub_var "STUB_PAUSE_$i")"; sleep "${p:-${STUB_PAUSE:-0}}"
    u="$(_stub_var "STUB_UNTIL_$i")"
    if [ -n "$u" ]; then
        for _ in $(seq 1 600); do
            (IFS=,; for e in $u; do grep -q "^$e " "$STUB_EVENTS" || exit 1; done) && break; sleep 0.1
        done
    fi
    if [ -n "$(_stub_var "STUB_FAIL_$i")" ] || [ -n "$(_stub_var "STUB_SKIP_$i")" ]; then
        :   # a failing or skipping worker writes no ## Completed
    elif [ -n "$(_stub_var "STUB_RESUME_$i")" ] && case "$prompt" in *"ended without ## Completed or its JSON result"*) false ;; *) true ;; esac; then
        :   # its first run ends with no ## Completed, so work resumes it
    elif [ -n "$(_stub_var "STUB_RESUME_$i")" ] && [ -n "$(_stub_var "STUB_JSONONLY_$i")" ]; then
        _stub_jsononly=1
    elif [ -n "$(_stub_var "STUB_NOPROOF_$i")" ]; then
        printf '\n## Completed\n\n**Summary**: did it\n' >> "$t"
    elif [ -n "${STUB_WORK_FILES:-}" ]; then
        mkdir -p src; echo "w$i" > "src/w-$i.sh"
        printf '\n## Completed\n\n**Summary**: did it\n\n### Files changed\n- src/w-%s.sh\n\n**Proof**: 2026-10-24 · true · pass\n' "$i" >> "$t"
    else
        printf '\n## Completed\n\n**Summary**: did it\n\n**Proof**: 2026-10-24 · true · pass\n' >> "$t"
    fi
    n="$(_stub_var "STUB_NEWTASK_$i")"
    if [ -n "$n" ] && [ -z "$(_stub_var "STUB_FAIL_$i")" ]; then
        k=$(( $(cat "$STUB_COUNTER" 2>/dev/null || echo 0) + 1 )); echo "$k" > "$STUB_COUNTER"
        m=$((n + k))
        printf '# Task %s: More %s\n\n**Plan**: none\n**Depends on**: none\n\n## Done when (automated)\n\n- [ ] `true`\n\n## Questions\n\n**Status: READY**\n' "$m" "$m" > "docs/tasks/next/$m-more-$m.md"
        echo "STUB_NEWTASK_$m=$n" >> "$STUB_ENV"
    fi
    # Follow-on tasks, as a worker past half its context files them.
    for sp in $(_stub_var "STUB_SPLIT_$i"); do
        m="${sp%%:*}"; r="${sp#*:}"; pl="${r%%:*}"; fo="${r#*:}"
        own=""; [ -n "${STUB_OWNER_HUMAN:-}" ] && own="**Owner**: human\n"
        printf "# Task %s: Rest of %s\n\n${own}**Plan**: %s\n**Depends on**: %s\n**Parent**: %s\n\n## Done when (automated)\n\n- [ ] \`true\`\n\n## Questions\n\n**Status: READY**\n" \
            "$m" "$i" "$pl" "$i" "$i" > "docs/tasks/$fo/$m-rest-$m.md"
        [ -n "${STUB_UNREADY:-}" ] && sed -i.b 's/^\*\*Status: READY\*\*$/**Status: NEEDS INPUT**/' "docs/tasks/$fo/$m-rest-$m.md" && rm -f "docs/tasks/$fo/$m-rest-$m.md.b"
    done
    if [ -n "$(_stub_var "STUB_FAIL_$i")" ]; then
        _stub_log "work-end $i $(date +%s)"
        return 1
    fi
    case " ${STUB_SELF_MOVE:-} " in
        *" $i "*) mv "$t" "docs/tasks/review/${t##*/}"; sleep "$(_stub_var "STUB_LINGER_$i")" 2>/dev/null || true ;;
    esac
    _stub_log "work-end $i $(date +%s)"
}

_stub_worker() {
    local t rc=0 n done_any="" a
    _stub_jsononly=""
    n="$(printf '%s\n' "$fs" | grep -c . || true)"
    _stub_log "session $(for t in $fs; do b="${t##*/}"; printf '%s ' "${b%%-*}"; done)"
    if [ "$n" -gt 1 ] && [ -n "${STUB_EVENTS:-}" ]; then printf '%s' "$prompt" > "$STUB_EVENTS.batch"; fi
    for t in $fs; do _stub_one "$t" || rc=1; done
    [ "$rc" -eq 0 ] || STUB_RC=1 stub_end --error error_during_execution
    for t in $fs; do grep -qs '^## Completed' "$t" && done_any=1; done
    if [ -n "$_stub_jsononly" ]; then stub_result REVIEW "resumed alone"
    elif [ -n "$done_any" ] && [ "$n" -gt 1 ]; then stub_result REVIEW "the batch"
    elif [ -n "$done_any" ]; then stub_result REVIEW "did it"
    else stub_result; fi
    a="$(_stub_var "STUB_AFTER_${id:-x}")"
    if [ -n "$a" ]; then sleep "$a"; _stub_log "after-end $id $(date +%s)"; fi
    exit "${STUB_RC:-0}"
}

[ "${1:-}" = --stub ] && return 0

# --- The parallel-pool setup ------------------------------------------------
# shellcheck disable=SC2034  # PASS, FAIL, WORK and $B are read by the caller
PASS=0
FAIL=0
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
WORK="$ROOT/docs/sprintbias/scripts/work.sh"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

ok()   { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad()  { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }

STUB="$TMP/stub"
stub_cli "$STUB"

B="$TMP/board"
mkdir -p "$B/docs/sprintbias" "$B/docs/tasks"/{backlog,next,doing,review,done,blocked} "$B/docs/tmp"
cp -R "$ROOT/docs/sprintbias/." "$B/docs/sprintbias/"
cp "$ROOT/sprint.sh" "$B/sprint.sh"
rm -f "$B/docs/sprintbias.local.conf"
(cd "$B" && git init -q)
unset SPRINTBIAS_FAST SPRINTBIAS_CONFIG_FILE SPRINTBIAS_CONFIG_LOCAL_FILE SPRINTBIAS_BREAK SPRINTBIAS_RUN_LOCK
# Pool workers take a second unless a case sets its own pause.
export NO_COLOR=1 STUB_EVENTS="$TMP/events" STUB_PAUSE="${STUB_PAUSE:-1}"

# task ID [DEPENDS] [TOUCHING] → a READY task in next/
task() {
    {
        printf '# Task %s: Thing %s\n\n**Depends on**: %s\n\n## Problem\n\nX\n\n' "$1" "$1" "${2:-none}"
        printf '## Done when (automated)\n\n- [ ] `true`\n\n## Grounding\n\n'
        [ -n "${3:-}" ] && printf '**Touching:** %s\n\n' "$3"
        printf '## Questions\n\n**Status: READY**\n'
    } > "$B/docs/tasks/next/$1-thing-$1.md"
}
work() {
    (cd "$B" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$STUB" SPRINTBIAS_ATTEMPT_TIMEOUT=0 \
        SPRINTBIAS_RETRIES=0 SPRINTBIAS_PROGRESS_SECS=0 \
        bash docs/sprintbias/scripts/work.sh "$@" </dev/null 2>&1 || true)
}
# at EVENT ID -> the event's line in $STUB_EVENTS: its order, exact under any load.
# Compare order with at; sec gives the epoch second for a check that measures a duration.
at() { awk -v e="$1" -v i="$2" '$1 == e && $2 == i { print NR; exit }' "$STUB_EVENTS"; }
sec() { awk -v e="$1" -v i="$2" '$1 == e && $2 == i { print $3; exit }' "$STUB_EVENTS"; }
# slot_at EVENT ID -> the SPRINTBIAS_SLOT that run saw (empty when unset)
slot_at() { awk -v e="$1" -v i="$2" '$1 == e && $2 == i { print $4; exit }' "$STUB_EVENTS"; }
line_of() { printf '%s\n' "$out" | grep -nF -- "$1" | head -1 | cut -d: -f1; }
