# shellcheck shell=bash
# docs/sprintbias/lib.sh — shared helper library for SprintBias scripts
# Sourced (not executed) — no shebang or set -euo pipefail; the caller provides those.
#
# Source this once at the top of any script that needs config or AI access:
#
#     source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib.sh"
#
# Provides:
#   Colours: RED GREEN YELLOW BLUE CYAN DIM BOLD NC
#   sed_escape STRING          — escape special chars for sed replacement
#   sed_inplace ARGS...        — portable in-place sed (macOS + Linux)
#   move_file SRC DEST         — git mv SRC DEST || mv SRC DEST (lifecycle rule)
#   sprintbias_move_rule         — one-line move rule for AI prompts (same behavior)
#   run_with_timeout SECS CMD… — portable timeout (coreutils, gtimeout, or shell)
#   run_with_timeout_dots SECS CMD… — same, with progress dots on the TTY while waiting
#   _sprintbias_heartbeat_start / _stop — tick dots on the TTY during a quiet,
#                                output-captured run so it never looks hung
#   sprintbias_stream_last_step LOG — latest step of a live stream-json log, one line
#   kebab_case STRING          — lowercase, hyphenated slug
#   sprintbias_slug NAME [MAX]    — kebab_case + length cap + empty guard (returns 1)
#   sprintbias_cfg KEY            — read a value: config.local overrides config
#   sprintbias_cfg_set KEY VALUE [FILE] — update or append a value (default: tracked config)
#   sprintbias_fast_on            — true when fast mode is on for this run
#   sprintbias_fast_parallel      — fast mode's parallel default for work/polish
#   sprintbias_fast_rules         — what fast mode adds to the finishing rule
#       (subagents, cross-plan reach); prints nothing when fast is off
#   sprintbias_resolve_model SFX  — model resolution: env > config > default;
#       provider-foreign ids remapped (opus on grok → grok-4.5, etc.)
#   sprintbias_coerce_model MODEL — remap Claude/Grok-only ids for active tier
#   sprintbias_tier_model SFX     — resolve + strong default on
#       claude-code (opus) and grok-build (grok-4.5) when config is empty
#   sprintbias_orient             — orientation block every AI prompt carries (instructions, workflow, project map)
#   sprintbias_grounding_rule     — the ## Grounding contract (gate writes, work fills gaps)
#   sprintbias_grounding_conflicts FILE — conflict bullets from a task's ## Grounding
#   sprintbias_profile_check      — no-AI health check of project.md (paths, staleness)
#   sprintbias_standards_rule     — design calls follow, improve or write a written standard (crew)
#   sprintbias_doc_sync_rule      — the write side: keep sources accurate or record ### Doc follow-ups
#   sprintbias_policy_doc PHASE   — the project's build|test|audit doc from the map's ## Policy (or empty)
#   sprintbias_policy PHASE       — one prompt line pointing at the framework and project policy docs
#   sprintbias_policy_checks      — doc<TAB>rule<TAB>command per Check: line in the policy docs
#   sprintbias_policy_rules       — doc<TAB>rule<TAB>checked|attacked|judged per rule in the project policy docs
#   sprintbias_rule_coverage      — the profile check line: ▸ Rules: N · checked · attacked · judged
#   sprintbias_baseline_offer     — profile prompt offer of the baseline audit task (once)
#   sprintbias_judged_fails [SKIP] — earlier rule fails with no Check: and no open check task
#   sprintbias_run_checks [LIST]  — run them (300 s each); sets SPRINTBIAS_CHECKS_N/_FAILED/_REPORT
#   sprintbias_doc_followups FILE — follow-up bullets from a finished task
#   sprintbias_file_doc_followups — collect follow-ups from review/ + done/ into one backlog task
#   sprintbias_conversation_method — contents of ai/conversation.md (loud fail if missing)
#   sprintbias_discuss_file SUBJECT — docs/tmp/<subject>_discuss.md (a session's decision checklist)
#   sprintbias_plan_discuss_file ID — docs/tmp/plan-<id>_discuss.md (held decisions)
#   sprintbias_checklist_line SUBJECT — prompt line naming that checklist; flags unchecked lines to resume
#   sprintbias_discuss_open_count FILE — number of unchecked `- [ ]` lines (0 if absent)
#   sprintbias_next_blocked_resolution — prompt: dependent in next/ held on task in blocked/
#       (two-path choice, demote inline for B, hand off to chat for A). Shared
#       by chat-sprint.sh and the chat-next folder walk so the logic is written once.
#   sprintbias_find_task ID [dirs…] — resolve a task file by numeric ID
#   sprintbias_task_stage ID        — lifecycle stage folder name (or empty)
#   sprintbias_task_path ID         — path to the task file (or empty)
#   sprintbias_review_verdict FILE — READY/BLOCKED/COMPLETE stamp from a gate review
#   sprintbias_open_questions / sprintbias_has_open_questions FILE
#   sprintbias_done_when FILE — a task's ## Done when (automated) body (old
#     ## Success criteria reads as it); _heading names it, _testable checks it
#   sprintbias_set_review_status FILE STATUS — rewrite stamp in last ## Questions
#   sprintbias_accept_suggestions FILE — fold (Suggestion: …) into Notes; clear Qs
#   sprintbias_demote_open_questions FILE [BLOCKED_DIR] — READY+openQ → blocked/
#   sprintbias_sweep_ready_open_questions [NEXT] [BLOCKED] — bulk demote next/
#   sprintbias_log_path KIND NAME — timestamped log path under docs/tmp
#   sprintbias_load_profile [cli] — source the provider profile (sprintbias_provider_exec)
#   sprintbias_ai_tier            — capability tier: claude-code|grok-build|cursor|openai|generic
#   sprintbias_ai_mode            — "emit" or "exec" for the current environment
#   sprintbias_orchestration_capable — true for tiers with emit subagent fan-out
#       (claude-code, grok-build)
#   sprintbias_subagent_type_for ROLE — Grok subagent_type per role (single seam;
#       work|gate|polish|chain → general-purpose today)
#   sprintbias_subagent_tool_name — "Task tool" | "spawn_subagent" for prompt wording
#   sprintbias_subagent_spawn_phrase [purpose] [role] — "Launch a NEW subagent …" fragment
#   sprintbias_subagent_own_fresh [role] — "its OWN fresh subagent (…)" fragment
#   sprintbias_subagent_parallel_dispatch [role] — parallel fan-out instruction line
#   sprintbias_subagent_no_nest   — "you are a worker, do NOT re-spawn" worker line
#   sprintbias_emitted            — true if the last sprintbias_run only emitted a prompt
#   sprintbias_announce_provider  — once per process: ▸ Provider: cli (tier) · mode: …
#   sprintbias_run ARGS…          — run AI: emit prompt to stdout, or exec the CLI
#   sprintbias_interactive_ok     — true if a live session is possible (exec mode,
#       interactive-capable provider, real TTY) — one source of truth
#   sprintbias_tty                — real pty slave path (/dev/ttysNN or /dev/pts/N)
#       for interactive CLI handoffs; falls back to /dev/tty
#   sprintbias_run_interactive A… — like sprintbias_run, but the exec path is a live
#       back-and-forth session (inherits the terminal) instead of one-shot
#   sprintbias_proof_rule         — worker test output: ## Test log, ### Edges found,
#       the **Proof**: line that lands a task (work + crew prompts)
#   sprintbias_break_mode         — BREAK: plan (default) | on | off
#   sprintbias_break_on           — true unless BREAK is off
#   sprintbias_break_task FILE    — true when the per-task breaker runs on FILE
#   sprintbias_in_open_plan FILE  — true when FILE's **Plan** names an open plan
#   sprintbias_break_rule FILE    — the breaker's instruction for one landed task
#   sprintbias_break_run FILE LOG — run the breaker headless (work, polish --break, promote)
#   sprintbias_proof_reruns / sprintbias_run_reruns CMD LOG N [tee] /
#       sprintbias_flaky_bug CMD WHO — the rerun rule proof and the plan's
#       full suite share: a failure that passes on a rerun files a flaky bug
#   sprintbias_break_signoff JOBS DRY FILE… — breaker before promote sign-off
#   sprintbias_plan_args [--bare [--cmd TEXT]] ARG… — normalize plan:N / plan N
#       into SPRINTBIAS_ARGS; a bare number stays a task (work, promote, polish, crew)
#   sprintbias_currency_block TASK_FILE FILES — plan + later tasks/commits on its files
#   sprintbias_change_manifest TASK_FILE [FILE…] — build audit change manifest;
#       sets SPRINTBIAS_CHANGED_FILES and SPRINTBIAS_CONTEXT_SOURCE
#   sprintbias_change_snapshot take|diff SNAP [ROOT…] — before/after snapshot of
#       docs/tasks + docs/plans; diff prints new|edited|moved|deleted per file
#       with +/- line counts (what an agent pass touched, no git needed)
#   sprintbias_parse_verdict TOKENS — (stdin) last VERDICT token, case/format tolerant
#   Dependency-graph helpers (pure, unit-testable — no AI):
#     SPRINTBIAS_OPEN_STAGES        — stages still holding incomplete work
#     sprintbias_stage_is_open STAGE — 0 when STAGE is an open (incomplete) stage
#     sprintbias_reverse_edge_value FILE — Dependents value (legacy Blocks fallback)
#     sprintbias_fold_target FILE   — id a task was folded into, or empty
#     sprintbias_classify_dep ID [MISSING_AS] — one token:
#         review|done|doing|next|backlog|blocked|folded|missing (policy knob)
#     sprintbias_has_proof FILE     — 0 when ## Completed carries a passing **Proof**: line
#     sprintbias_dep_landed ID      — 0 when ID is in done/, or review/ with proof
#         (the one "is this prerequisite met" rule; review/ without proof is
#         $SPRINTBIAS_UNPROVEN_LABEL and holds its dependents; a review/ task
#         with **Held**: fix #N counts only once fix #N lands)
#     sprintbias_held_fixes FILE    — fix ids named on FILE's **Held** line
#                                     and its ### Rules checked fail → #N lines
#     sprintbias_rules_checked FILE — rule<TAB>pass|fixed|fail<TAB>evidence
#     sprintbias_add_test_log FILE LINE — append LINE under FILE's ## Test log
#     sprintbias_file_fix_task ID "report" — file a linked fix task for a
#         rejected review/ task (**Fixes**, Crew, Plan, Held, dependent trace)
#     sprintbias_unmet_deps FILE    — dep ids not yet landed (missing = archived)
#     sprintbias_deps_not_sprint_ready FILE — dep ids still in backlog/ or blocked/
#         (empty = every dep is next/doing/review/done, folded, or archived)
#     sprintbias_dependents_of ID   — ids that depend on ID (forward + reverse edges)
#     sprintbias_rewrite_dep_id FROM TO — fold FROM→TO across Depends on/Dependents/
#         Blocks on every task; leave a fold note on FROM's kept file
#     sprintbias_ensure_reciprocal DEP DEPENDENT — ensure DEP lists DEPENDENT back
#   Plan-membership reverse index (plan file is authority; task **Plan** mirrors):
#     sprintbias_plan_member_ids PLAN_FILE — member task ids, one per line
#     sprintbias_primary_plan_of ID — the task's single primary (lowest) plan id
#     sprintbias_set_task_plan FILE VALUE — write the **Plan** field (none|id)
#     sprintbias_reconcile_task_plan ID — refresh one task's **Plan** from the plans
#     sprintbias_plan_index_drift [--fix] — report/repair Plan drift both ways
#     sprintbias_find_plan ID — path to docs/plans/ID-*.md or fail
#     sprintbias_list_plans — one line per plan: id, title, [STATUS], done/total
#     sprintbias_member_standing ID — open | landed | held | unproven | signed-off | missing
#     sprintbias_held_open_fixes ID — fix ids on ID's **Held** line not yet landed
#     sprintbias_held_label ID — 'held: fix #N' (one spelling for every listing)
#     sprintbias_plan_counts PLAN_FILE — open landed signed unproven missing total fixes moved held human
#     sprintbias_plan_state PLAN_FILE — done | review | open | backlog | empty (computed)
#     sprintbias_plan_open_fixes PLAN_FILE — open **Fixes**: tasks aimed at the plan

_SPRINTBIAS_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ── Colours ──────────────────────────────────────────────────────────
# Honour NO_COLOR by blanking the codes. Consumed by sourcing scripts.
# shellcheck disable=SC2034
if [ -n "${NO_COLOR:-}" ]; then
    RED='' GREEN='' YELLOW='' BLUE='' CYAN='' DIM='' BOLD='' NC=''
else
    RED=$'\033[0;31m'; GREEN=$'\033[0;32m'; YELLOW=$'\033[1;33m'
    BLUE=$'\033[0;34m'; CYAN=$'\033[0;36m'; DIM=$'\033[2m'
    BOLD=$'\033[1m';   NC=$'\033[0m'
fi

# ── Fences ───────────────────────────────────────────────────────────
# SPRINTBIAS_AWK_FENCE — one awk function every fence toggle shares; put it in
# front of the program: awk "$SPRINTBIAS_AWK_FENCE"' sb_fence($0, fence) { ... }'.
# sb_fence(s, open) is true for a line that opens a fence (open is 0) or closes
# the one open (open is 1), as CommonMark 4.5 reads it: a run of three or more
# backticks or tildes after any indent. A backtick fence's info string holds no
# backtick, so prose that quotes a fence inside backticks stays text. A fence
# closes only on a run of its own character, at least as long, with nothing
# after it, so a ``` block quoted inside a ```` fence stays inside.
# Callers pass their own state: sb_fence($0, fence) { fence = !fence; next }
# shellcheck disable=SC2016
# sb_rule_same(a, b) — awk: two rule texts (lowercased) name the same rule
# when either holds the other, or the shorter one's words (3 or more) appear
# in order in the longer: a breaker's short form drops words ("read the same
# data" for "read or write the same data"). Used by every rule-text match.
SPRINTBIAS_AWK_RULE_SAME='
function sb_rule_same(a, b,    wa, wb) {
    if (a == "" || b == "") return 0
    if (index(a, b) || index(b, a)) return 1
    if (split(a, wa, /[^a-z0-9]+/) > split(b, wb, /[^a-z0-9]+/)) return sb_rule_same_w(b, a)
    return sb_rule_same_w(a, b)
}
function sb_rule_same_w(s, l,    ws, wl, ns, nl, i, j, n) {
    ns = split(s, ws, /[^a-z0-9]+/); nl = split(l, wl, /[^a-z0-9]+/)
    j = 1; n = 0
    for (i = 1; i <= ns; i++) {
        if (ws[i] == "") continue
        n++
        while (j <= nl && wl[j] != ws[i]) j++
        if (j > nl) return 0
        j++
    }
    return n >= 3
}
'
SPRINTBIAS_AWK_FENCE='
function sb_fence(s, open,    c, n) {
    sub(/^[ \t]+/, "", s); sub(/[ \t\r]+$/, "", s)
    c = substr(s, 1, 1)
    if (c != "`" && c != "~") return 0
    n = 1; while (substr(s, n + 1, 1) == c) n++
    if (n < 3) return 0
    s = substr(s, n + 1)
    if (open) return (c == _sb_fc && n >= _sb_fn && s == "")
    if (c == "`" && index(s, "`")) return 0
    _sb_fc = c; _sb_fn = n
    return 1
}
'

# SPRINTBIAS_AWK_PROOF — the one proof-line match every reader shares
# (sprintbias_has_proof, the task index, status <id>); put it in front of the
# program beside SPRINTBIAS_AWK_FENCE. sb_proof(s) is true for a dated
# **Proof**: line whose result field, the text after its last ' · ', starts
# with the word pass: 'pass', 'pass.', 'pass (90)', 'pass, 90 tests',
# '**pass**', 'pass. Re-ran.' count; 'fail', 'fail (pass on rerun)', 'passes'
# and a line with no result field do not. A line that ends in the word pass
# ('2026-10-11 bash t.sh pass', '· 12/12 pass') counts as it always has, so
# no line an older reader counted reads unproven. Callers track the section:
# any line after column-0 ## Completed, outside fences.
# shellcheck disable=SC2016
SPRINTBIAS_AWK_PROOF='
function sb_proof(s,    i, r) {
    s = tolower(s); sub(/[ \t\r]+$/, "", s)
    if (s !~ /^(- )?\*\*proof(\*\*:|:\*\*)[[:space:]]*[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]/) return 0
    if (s ~ /[[:space:]]pass\.?$/) return 1
    r = ""
    while ((i = index(s, " · ")) > 0) { s = substr(s, i + length(" · ")); r = s }
    sub(/^[ \t*`_]+/, "", r)
    return (r ~ /^pass($|[^a-z0-9_\/-])/)
}
'

# ── Shell utilities ──────────────────────────────────────────────────

sed_escape() {
    printf '%s' "$1" | sed 's;[&/\\];\\&;g'
}

# Detect GNU vs BSD sed once per invocation — `sed --version` is a subprocess
# and sed_inplace runs in hot loops (config writes, task rewrites).
_SPRINTBIAS_SED_GNU=""
sed_inplace() {
    if [ -z "$_SPRINTBIAS_SED_GNU" ]; then
        if sed --version 2>/dev/null | grep -q GNU; then
            _SPRINTBIAS_SED_GNU=1
        else
            _SPRINTBIAS_SED_GNU=0
        fi
    fi
    if [ "$_SPRINTBIAS_SED_GNU" = 1 ]; then
        sed -i "$@"
    else
        sed -i '' "$@"
    fi
}

# Lifecycle move rule (agents + shell share this):
#   git mv SRC DEST || mv SRC DEST
# Always try git mv first (preserves history when tracked). When it fails —
# usual for new tasks not yet committed — finish the same move with plain mv.
move_file() {
    git mv "$1" "$2" 2>/dev/null || mv "$1" "$2"
}

# One-line rule for AI system prompts that tell a model to move task files.
# Same behavior as move_file. Include this string once; show concrete
# `git mv … || mv …` lines for each destination.
sprintbias_move_rule() {
    printf '%s' "Move task files with: git mv SRC DEST || mv SRC DEST (git mv keeps history; plain mv finishes the move for a file not yet committed). Commit, push and releases belong to the person: run them only when the person asks in this conversation."
}

# Strip the task template's authoring scaffolding from a task file.
# The template ships each section with a <!-- … --> guidance comment, plus the
# after-work "## Completed / ### Files changed" how-to block and an "AI:" footer.
# Those instruct whoever authors the task; once the task is run they are dead
# weight that costs context on every later read. Remove exactly those known
# template blocks — matched by a signature phrase so an author's own HTML notes
# (Reviewed dates, risk notes) survive — then squeeze the blank lines they leave
# behind. Idempotent: a task with no scaffolding passes through unchanged.
sprintbias_scrub_template_scaffold() {
    local file="$1"
    [ -f "$file" ] || return 0
    command -v awk >/dev/null 2>&1 || return 0
    local tmp
    tmp="$(mktemp 2>/dev/null)" || return 0
    # Detection keys off the "sb:hint" marker every template hint comment now
    # carries (docs/tasks/.TEMPLATE-task.md). The marker is wording-independent:
    # the template's guidance text can be reworded freely and an author's own
    # HTML note never trips it. The frozen phrase list below is the legacy path
    # for tasks minted from the pre-marker template — those exact strings match
    # that historical scaffold and so never need maintenance. Blank lines a
    # removed hint leaves behind are dropped surgically (only the blanks that
    # immediately followed it) so intentional blank lines elsewhere — inside
    # fenced code blocks especially — are never touched.
    if awk '
        function is_scaffold(s) {
            return (s ~ /sb:hint/ ||
                    s ~ /Full task-writing guidance is in/ ||
                    s ~ /audit trail of what was touched/ ||
                    s ~ /Concisely define the problem at a high level/ ||
                    s ~ /What done looks like\. When these/ ||
                    s ~ /Optional helpful hints that assist the developer/ ||
                    s ~ /Direct paths to docs or files known to be related/)
        }
        BEGIN { inc = 0; buf = ""; eat = 0 }
        {
            if (inc) {                          # accumulating a multi-line comment
                buf = buf $0 "\n"
                if ($0 ~ /-->/) {
                    inc = 0
                    if (is_scaffold(buf)) { eat = 1 }
                    else { printf "%s", buf; eat = 0 }
                    buf = ""
                }
                next
            }
            if ($0 ~ /<!--/ && $0 !~ /-->/) { inc = 1; buf = $0 "\n"; next }
            if ($0 ~ /<!--/ && $0 ~ /-->/) {    # single-line comment
                if (is_scaffold($0)) { eat = 1 }
                else { print; eat = 0 }
                next
            }
            if (eat && $0 ~ /^[ \t]*$/) { next } # drop only the blanks a hint left
            eat = 0
            print
        }
        END { if (inc) printf "%s", buf }        # unterminated comment: emit as-is, never lose data
    ' "$file" > "$tmp" && [ -s "$tmp" ]; then
        cat "$tmp" > "$file"
    fi
    rm -f "$tmp" 2>/dev/null
    return 0
}

# Portable timeout: run_with_timeout SECONDS CMD [ARGS…]
# For external programs, prefer GNU coreutils `timeout` (or `gtimeout` on
# macOS). Neither can exec a *shell function* — they only run programs on
# PATH — so when the target is a function (e.g. sprintbias_run) we always take
# the shell-watchdog path, which backgrounds the function and kills it on
# expiry. This keeps the timeout guarantee everywhere without export -f /
# bash -c gymnastics. Returns the command's exit code.
run_with_timeout() {
    local secs="$1"; shift
    if [ "$(type -t "${1:-}")" != "function" ]; then
        if command -v timeout >/dev/null 2>&1; then
            timeout "${secs}s" "$@"; return $?
        elif command -v gtimeout >/dev/null 2>&1; then
            gtimeout "${secs}s" "$@"; return $?
        fi
    fi
    # Shell watchdog: handles shell functions and hosts without coreutils.
    # disown the watcher so bash doesn't print a "Terminated" job-control
    # notice when we kill it after the command finishes ahead of the timeout.
    "$@" &
    local pid=$!
    { sleep "$secs" && kill "$pid" 2>/dev/null; } &
    local watcher=$!
    disown "$watcher" 2>/dev/null
    wait "$pid" 2>/dev/null
    local ret=$?
    # Its sleep first: once the watcher dies the sleep is re-parented and
    # pkill -P can no longer find it (it would linger, holding output open).
    pkill -P "$watcher" 2>/dev/null
    kill "$watcher" 2>/dev/null
    return $ret
}

# run_with_timeout_dots SECONDS CMD [ARGS…]
# Same timeout contract as run_with_timeout, plus a simple progress ticker so
# long headless AI calls (chat backlog verdicts, etc.) do not look hung.
# Dots go to /dev/tty (or stderr) so they stay visible under
#   out=$(run_with_timeout_dots …)
# Command stdout is captured and replayed on this function's stdout when the
# command finishes — callers still parse the real result. Command stderr is
# discarded during the wait (triage callers already silenced it); banners that
# write /dev/tty (sprintbias_announce_provider) still show.
run_with_timeout_dots() {
    local secs="$1"; shift
    local tmp pid ret n=0 out
    # We own the ticker for this call — suppress any provider-level heartbeat
    # nested inside "$@" so dots never double up. `local` scopes the claim to
    # this call and is inherited by the backgrounded subshell that runs "$@".
    local _SPRINTBIAS_HEARTBEAT_ON=1

    tmp=$(mktemp "${TMPDIR:-/tmp}/sprintbias-wait.XXXXXX") || return 1

    run_with_timeout "$secs" "$@" >"$tmp" 2>/dev/null &
    pid=$!

    out=/dev/tty
    if ! { true >"$out"; } 2>/dev/null; then
        out=/dev/stderr
    fi

    while kill -0 "$pid" 2>/dev/null; do
        # Plain dots, wrapping so they "cross" the terminal over long waits.
        printf '.' >"$out" 2>/dev/null || true
        n=$((n + 1))
        if [ $((n % 48)) -eq 0 ]; then
            printf '\n' >"$out" 2>/dev/null || true
        fi
        sleep 1
    done
    wait "$pid" 2>/dev/null
    ret=$?

    if [ "$n" -gt 0 ]; then
        printf '\n' >"$out" 2>/dev/null || true
    fi

    cat "$tmp"
    rm -f "$tmp"
    return "$ret"
}

# ── Progress heartbeat ───────────────────────────────────────────────
# A headless AI run that captures its own stdout/stderr leaves the terminal
# silent, so a multi-minute pass looks hung. These two helpers tick dots on
# the TTY while such a run is in flight, then close the line. Unlike
# run_with_timeout_dots (which owns the command), these bracket a call the
# provider already runs in the foreground: _start backgrounds a ticker,
# _stop kills it. Both are no-ops when there is no terminal to draw on
# (output captured, piped, or CI) and when a heartbeat is already running
# (an outer run_with_timeout_dots owns the line) so dots never double up.
# Pace with SPRINTBIAS_HEARTBEAT_SECS (default 2). Pair every _start with _stop.
#
# Two guards keep a ticker from outliving its run:
#   - Calls pair up: a _start skipped because an outer ticker owns the line
#     counts itself, and its _stop only uncounts, leaving the outer ticker and
#     the "line is owned" flag alone. So a later _start, such as a provider
#     retry, still sees the line owned and starts no second ticker.
#   - The ticker watches the shell that started it and exits when that shell
#     is gone, so a run killed by run_with_timeout's watchdog (which never
#     reaches _stop) cannot leave dots printing over the next prompt.
_SPRINTBIAS_HEARTBEAT_PID=""
_SPRINTBIAS_HEARTBEAT_SKIPS=0
_sprintbias_heartbeat_start() {
    local owner
    # Skip if an outer ticker already owns the line, or there is no TTY.
    if [ -n "${_SPRINTBIAS_HEARTBEAT_ON:-}" ] || ! { true >/dev/tty; } 2>/dev/null; then
        _SPRINTBIAS_HEARTBEAT_SKIPS=$((${_SPRINTBIAS_HEARTBEAT_SKIPS:-0} + 1))
        return 0
    fi
    _SPRINTBIAS_HEARTBEAT_ON=1
    # This (sub)shell's pid: $$ names the top-level script, and bash 3.2 has
    # no BASHPID, so ask a child for its parent.
    owner="$(exec sh -c 'echo $PPID')"
    ( trap 'exit 0' TERM
      n=0
      while kill -0 "$owner" 2>/dev/null; do
          sleep "${SPRINTBIAS_HEARTBEAT_SECS:-2}"
          kill -0 "$owner" 2>/dev/null || exit 0
          printf '.' >/dev/tty 2>/dev/null || exit 0
          n=$((n + 1))
          [ $((n % 48)) -eq 0 ] && printf '\n' >/dev/tty 2>/dev/null
      done ) &
    _SPRINTBIAS_HEARTBEAT_PID=$!
    # disown so bash prints no "Terminated" job notice when we kill it.
    disown "$_SPRINTBIAS_HEARTBEAT_PID" 2>/dev/null || true
}
_sprintbias_heartbeat_stop() {
    # A skipped _start's pair only uncounts; the call that started the
    # ticker stops it and frees the line.
    if [ "${_SPRINTBIAS_HEARTBEAT_SKIPS:-0}" -gt 0 ]; then
        _SPRINTBIAS_HEARTBEAT_SKIPS=$((_SPRINTBIAS_HEARTBEAT_SKIPS - 1))
        return 0
    fi
    [ -n "${_SPRINTBIAS_HEARTBEAT_PID:-}" ] || return 0
    kill "$_SPRINTBIAS_HEARTBEAT_PID" 2>/dev/null || true
    _SPRINTBIAS_HEARTBEAT_PID=""
    # Close the dotted line so the next banner/result starts clean.
    { printf '\n' >/dev/tty; } 2>/dev/null || true
    unset _SPRINTBIAS_HEARTBEAT_ON 2>/dev/null || true
}

# kebab_case "Some Title!" -> "some-title"
kebab_case() {
    printf '%s' "$1" \
        | tr '[:upper:]' '[:lower:]' \
        | sed 's/[^a-zA-Z0-9-]/-/g; s/--*/-/g; s/^-//; s/-$//'
}

# sprintbias_slug NAME [MAXLEN] -> a filename-safe slug for NAME.
# kebab-cases NAME, caps it to MAXLEN chars (default 50) and trims any trailing
# hyphen the cut leaves behind. Prints the slug on stdout; a truncation note
# goes to stderr so it never pollutes command-substitution capture. Returns 1
# with empty output when NAME has no slug-able characters (all symbols/unicode)
# so callers reject it instead of writing "NNN-.md" or a hidden ".md".
sprintbias_slug() {
    local name="$1" max="${2:-50}" slug
    slug="$(kebab_case "$name")"
    if [ "${#slug}" -gt "$max" ]; then
        slug="${slug:0:$max}"
        slug="${slug%-}"
        echo -e "${YELLOW}Note: Filename truncated to $max characters${NC}" >&2
    fi
    [ -n "$slug" ] || return 1
    printf '%s' "$slug"
}

SPRINTBIAS_CONFIG_FILE="${SPRINTBIAS_CONFIG_FILE:-${_SPRINTBIAS_LIB_DIR}/config}"
# Semi-permanent LOCAL overlay: same KEY=VALUE format, read with precedence
# OVER the tracked config, and gitignored so a personal CLI/model pin never
# lands in the repo.
# A key present here wins; present-but-empty (KEY=) deliberately clears the
# tracked value. Pins here are still below env vars and per-run --model. See
# DOCUMENTATION.md → Local config overlay.
SPRINTBIAS_CONFIG_LOCAL_FILE="${SPRINTBIAS_CONFIG_LOCAL_FILE:-${_SPRINTBIAS_LIB_DIR}/config.local}"

# ── Config reader ────────────────────────────────────────────────────
# Read KEY, preferring config.local over config. Prints the value (possibly
# empty) and returns 0 when KEY is present in FILE; returns 1 when absent so
# the caller can fall through to the next file.
_sprintbias_cfg_read_file() {
    local key="$1" file="$2"
    [ -f "$file" ] || return 1
    awk -F= -v k="$key" '
        !/^[[:space:]]*#/ && $1 == k { val = substr($0, length(k) + 2); found = 1 }
        END { if (found) { print val } else { exit 1 } }
    ' "$file"
}

# Reads KEY from the config, with config.local taking precedence. Returns an
# empty string if the key is absent from both (or neither file exists). A key
# written as `KEY=` in config.local overrides a non-empty tracked value with
# empty — the documented way to clear a shipped/tracked pin locally.
sprintbias_cfg() {
    local key="$1"
    _sprintbias_cfg_read_file "$key" "$SPRINTBIAS_CONFIG_LOCAL_FILE" && return 0
    _sprintbias_cfg_read_file "$key" "$SPRINTBIAS_CONFIG_FILE" && return 0
    return 0
}

# ── Config writer ────────────────────────────────────────────────────
# Updates a key in-place, or appends it if not present. FILE defaults to the
# tracked config; pass "$SPRINTBIAS_CONFIG_LOCAL_FILE" for a per-machine pin.
sprintbias_cfg_set() {
    local key="$1" value="$2" file="${3:-$SPRINTBIAS_CONFIG_FILE}"
    if [ ! -f "$file" ]; then
        echo "${key}=${value}" > "$file"
        return
    fi
    if grep -q "^${key}=" "$file"; then
        # Escape the replacement for a |-delimited sed s-command: a literal
        # |, &, or \ in the value would otherwise corrupt the substitution.
        local esc_value
        esc_value=$(printf '%s' "$value" | sed 's/[\\&|]/\\&/g')
        sed_inplace "s|^${key}=.*|${key}=${esc_value}|" "$file"
    else
        echo "${key}=${value}" >> "$file"
    fi
}

# ── Fast mode ────────────────────────────────────────────────────────
# sprintbias_fast_on — true when this run is in fast mode (autonomous, high
# throughput); false means steady. The one place scripts read the mode.
# Precedence, highest first:
#   env SPRINTBIAS_FAST   per-run: a leading ./sprint.sh --fast / --steady, or
#                       work / polish --fast, exports it for that one run
#   config.local FAST     per-machine switch, written by ./sprint.sh fast on|off
#   config FAST           tracked default
#   off                   when nothing above is set
sprintbias_fast_on() {
    local v="${SPRINTBIAS_FAST:-$(sprintbias_cfg FAST)}"
    case "$v" in on|ON|On|1|true|yes) return 0 ;; esac
    return 1
}

# sprintbias_fast_parallel [STEADY] — settle the caller's PARALLEL / MAX_JOBS
# for work and polish. STEADY=1 (a --steady flag) runs sequentially; with no
# parallel flag and fast on, run in parallel at 4 jobs; otherwise the flags
# stand (--jobs N keeps its count).
sprintbias_fast_parallel() {
    if [ "${1:-0}" -eq 1 ]; then
        PARALLEL=0
    elif [ "${PARALLEL:-0}" -eq 0 ] && sprintbias_fast_on; then
        PARALLEL=1; MAX_JOBS=4
    fi
}

# sprintbias_fast_state — prints "on" or "off" (for banners and status).
sprintbias_fast_state() {
    if sprintbias_fast_on; then printf 'on'; else printf 'off'; fi
}

# sprintbias_fast_rules — what fast mode adds to the finishing rule
# (sprintbias_assume_rule, every mode): reach. Subagents build missing pieces,
# and a goal may touch another plan's task. Prints nothing when fast is off, so
# callers splice it in unconditionally. Loads in every fast session: keep it short.
sprintbias_fast_rules() {
    sprintbias_fast_on || return 0
    cat <<'EOF'
Fast mode adds reach:
- Start a subagent to build a missing piece the goal needs; it lands in
  review/ with a proof line like any task.
- Touching another plan's task: read that plan's Goal first, serve both goals,
  and add to that plan: Touched by plan N: #id — what and why
EOF
}

# ── Model resolver ───────────────────────────────────────────────────
# Usage: model=$(sprintbias_resolve_model WORK)
#
# Precedence, highest first:
#   env SPRINTBIAS_MODEL_<SUFFIX>  per-role, this-shell override
#   env SPRINTBIAS_MODEL_DEFAULT   per-run lever — what a spine command's
#                                --model <id> flag exports for one invocation
#   config MODEL_<SUFFIX>        per-role pin (config.local overrides config)
#   config MODEL_DEFAULT         global pin  (config.local overrides config)
#   empty                        CLI picks its own
# The two config reads go through sprintbias_cfg, so a semi-permanent local pin
# in docs/sprintbias/config.local wins over the tracked config at each key.
# Non-empty results are coerced for the active provider (see
# sprintbias_coerce_model) so a leftover MODEL_GATE=opus after switching to
# Grok never reaches the CLI as an unknown model id.
sprintbias_resolve_model() {
    local suffix="$1"
    local env_var="SPRINTBIAS_MODEL_${suffix}"
    local val=""

    # Per-role env var wins outright.
    if [ "${!env_var+set}" = "set" ]; then
        val="${!env_var}"
    # A single --model <id> on a spine command exports SPRINTBIAS_MODEL_DEFAULT so
    # one invocation pins every role it touches without editing config. It beats
    # config (a per-run choice should) but yields to an explicit per-role env.
    elif [ -n "${SPRINTBIAS_MODEL_DEFAULT:-}" ]; then
        val="$SPRINTBIAS_MODEL_DEFAULT"
    else
        # Config per-script model
        val=$(sprintbias_cfg "MODEL_${suffix}")
        if [ -z "$val" ]; then
            # Config global default
            val=$(sprintbias_cfg "MODEL_DEFAULT")
        fi
    fi

    sprintbias_coerce_model "$val"
}

# sprintbias_coerce_model MODEL
# Map a resolved model id onto something the active provider understands.
# Empty stays empty (caller / CLI may pick their own default). Claude-only
# aliases (opus, sonnet, haiku, claude-*) on grok-build → grok-4.5; Grok
# aliases (grok-*) on claude-code → opus. Warns once per process when a
# remap happens so the operator can clear stale MODEL_* pins in config.
sprintbias_coerce_model() {
    local model="$1" tier coerced=""
    if [ -z "$model" ]; then
        printf ''
        return 0
    fi
    tier="$(sprintbias_ai_tier)"
    case "$tier" in
        grok-build)
            case "$model" in
                opus|sonnet|haiku|OPUS|SONNET|HAIKU|claude*|Claude*|CLAUDE*)
                    coerced="grok-4.5"
                    ;;
            esac
            ;;
        claude-code)
            case "$model" in
                grok*|Grok*|GROK*)
                    coerced="opus"
                    ;;
            esac
            ;;
    esac
    if [ -n "$coerced" ]; then
        if [ -z "${_SPRINTBIAS_MODEL_COERCE_WARNED:-}" ]; then
            printf 'SprintBias: model %s is not valid for %s — using %s\n' \
                "$model" "$tier" "$coerced" >&2
            printf '  Clear stale MODEL_* pins in docs/sprintbias/config (or re-run setup).\n' >&2
            _SPRINTBIAS_MODEL_COERCE_WARNED=1
        fi
        printf '%s' "$coerced"
        return 0
    fi
    printf '%s' "$model"
}

# ── Tier-aware model resolver ────────────────────────────────────────
# Usage: model=$(sprintbias_tier_model FEATURE)
#
# Like sprintbias_resolve_model, but when nothing is configured (env/config both
# empty) and the provider tier supports model selection, fall back to a strong
# default instead of letting the CLI pick a cheaper one. For interactive,
# reasoning-heavy flows — feature Q&A, idea Feynman, chat — and for the work
# spine (gate / work / polish), the best model is worth it unless the user has
# pinned one.
#   claude-code → opus
#   grok-build  → grok-4.5 (re-verify with `grok models` if the product renames)
# Other tiers return empty (their default.sh passthrough would only warn).
# Provider-foreign pins are already remapped by sprintbias_resolve_model.
sprintbias_tier_model() {
    local suffix="$1" model
    model="$(sprintbias_resolve_model "$suffix")"
    if [ -z "$model" ]; then
        case "$(sprintbias_ai_tier)" in
            claude-code) model="opus" ;;
            grok-build)  model="grok-4.5" ;;
        esac
    fi
    printf '%s' "$model"
}

# ── Task helpers ─────────────────────────────────────────────────────

# ── Knowing what you need to know ────────────────────────────────────
# docs/project.md (written by `./sprint.sh profile`) is the ONE map
# of where a project's knowledge lives: stack, code layout, commands, sources of
# truth, environments. Every AI prompt orients through sprintbias_orient — one
# wording, every command, every mode and provider. Tasks ground themselves in
# that map through sprintbias_grounding_rule (gate writes it, work fills gaps).
SPRINTBIAS_PROJECT_MAP="${SPRINTBIAS_PROJECT_MAP:-docs/project.md}"

# The instruction file the active provider auto-loads.
_sprintbias_instructions_file() {
    case "$(sprintbias_ai_tier)" in
        claude-code) printf 'CLAUDE.md' ;;
        grok-build)  printf 'AGENTS.md' ;;
        *)           printf 'CLAUDE.md / AGENTS.md' ;;
    esac
}

# The split rule: rule 9's handoff for a `work` worker. Past half its context
# with Done when items open, it lands what is finished and files the rest as a
# follow-on task (**Parent** and **Depends on**: the task, the same **Plan**),
# which the runner finds by **Parent** and prints as "↳ #N continued as #M"
# (work.sh _follow_ons). With nothing finished, the ## Notes handoff stays.
sprintbias_split_rule() {
    printf '%s\n' "Handoff: past half your context window, stop at a safe point. With Done when items open, finish the current item, prove it with ./sprint.sh proof <id>, file the rest with ./sprint.sh newtask \"<what is left>\" (**Parent** and **Depends on**: <id>, this **Plan**, the open items word for word) and end; with nothing finished, write what is done and the next step where the next session reads first (DOCUMENTATION.md, rule 9)."
}

# Orientation block for every AI prompt: where instructions, workflow, and the
# project map live, and the one policy for sources of truth. No leading or
# trailing newline — callers place it on its own line. Always returns 0.
# `sprintbias_orient work` swaps the handoff line for the split rule.
sprintbias_orient() {
    printf 'Project instructions: %s (auto-loaded when present). SprintBias task workflow: DOCUMENTATION.md.\n' \
        "$(_sprintbias_instructions_file)"
    if [ "${1:-}" = work ]; then
        sprintbias_split_rule
    else
        printf '%s\n' "Handoff: past half your context window, stop at a safe point, write what is done, the next step, open calls and files to read where the next session reads first, start or name that session, and help it take over before you end (DOCUMENTATION.md, rule 9)."
    fi
    if [ -f "$SPRINTBIAS_PROJECT_MAP" ]; then
        printf '%s' "Project map: $SPRINTBIAS_PROJECT_MAP — stack, code layout, commands, sources of truth, and environments. Start there and read the sources your work touches; check docs/history/ first for why an area is the way it is. Sources of truth are the authority: never change one to make your work fit it, and when your work conflicts with one, name the conflict instead of working around it. Deploys and secrets are human-owned."
        grep -q '^## Known edges' "$SPRINTBIAS_PROJECT_MAP" 2>/dev/null \
            && printf '%s' " Its ## Known edges lists cases that broke before: test the ones your change touches."
    else
        printf '%s' "Project map: none yet ($SPRINTBIAS_PROJECT_MAP, created with ./sprint.sh profile) — orient from the instructions file and the code; check docs/history/ first for why an area is the way it is. Deploys and secrets are human-owned."
    fi
    return 0
}

# sprintbias_policy_doc build|test|audit — the project's own policy doc, from
# the map's ## Policy section: `path`, or `path` (## Section) in section form.
# An old map with **Invariants:** and no Policy **Build:** line reads it as
# build. A line may sit in a "- " bullet; a ./ prefix is dropped. Prints
# nothing and returns 1 when the map names none, the path is missing, or it
# names a framework guide (those load anyway). Reads CRLF maps.
sprintbias_policy_doc() {
    local map="$SPRINTBIAS_PROJECT_MAP" key line path rest
    case "${1:-}" in build) key=Build ;; test) key=Test ;; audit) key=Audit ;; *) return 1 ;; esac
    [ -f "$map" ] || return 1
    line="$(tr -d '\r' < "$map" | awk -v k="**$key:**" '
        /^## / { in_p = ($0 ~ /^## Policy[ \t]*$/); next }
        { l = $0; sub(/^[-*] +/, "", l) }
        in_p && index(l, k) == 1 { print l; exit }')"
    if [ -z "$line" ] && [ "$key" = Build ]; then
        line="$(tr -d '\r' < "$map" | grep -m1 -E '^([-*] +)?\*\*Invariants:\*\*' || true)"
    fi
    case "$line" in *'`'*'`'*) ;; *) return 1 ;; esac
    rest="${line#*\`}"; path="${rest%%\`*}"; rest="${rest#*\`}"
    path="${path#./}"
    [ -n "$path" ] && [ -e "${path%/}" ] || return 1
    # The framework guides load anyway: naming one is no project doc.
    case "$path" in docs/sprintbias/guides/*) return 1 ;; esac
    rest="${rest%% — *}"
    case "$rest" in
        ' ('*')'*) rest="${rest# }"; printf '`%s` %s)\n' "$path" "${rest%)*}" ;;
        *) printf '`%s`\n' "$path" ;;
    esac
}

# sprintbias_policy build|test|audit — the one pointer line a phase's prompt
# carries: the framework guide, then the project's doc when the map names one
# that exists. A pointer, never the rule text, so a rule has one home. Unknown
# phase: prints nothing, returns 1.
sprintbias_policy() {
    local fw doc
    case "${1:-}" in build|test|audit) ;; *) return 1 ;; esac
    fw="docs/sprintbias/guides/$1.md"
    if doc="$(sprintbias_policy_doc "$1")"; then
        printf "We %s by \`%s\`, then the project's %s; read both before you start, and the project's doc wins where they differ.\n" "$1" "$fw" "$doc"
    else
        printf 'We %s by `%s`; read it before you start.\n' "$1" "$fw"
    fi
}

# sprintbias_policy_checks — one line per `Check:` line in the policy docs:
# doc<TAB>rule<TAB>command. Framework guides first (build, test, audit), then
# the project docs the map's ## Policy names, each doc once (a whole-doc
# pointer covers its sections). The rule is the nearest top-level bullet
# above; the command is the line's first backticked span. Fenced lines are
# examples and never run. A Check: line with no backticks warns on stderr.
sprintbias_policy_checks() {
    local refs="" ph d ref path sec seen="|"
    for ph in build test audit; do refs="$refs\`docs/sprintbias/guides/$ph.md\`"$'\n'; done
    for ph in build test audit; do
        d="$(sprintbias_policy_doc "$ph")" && refs="$refs$d"$'\n'
    done
    while IFS= read -r ref; do
        [ -n "$ref" ] || continue
        path="${ref#\`}"; path="${path%%\`*}"; sec=""
        case "$ref" in *'` ('*')') sec="${ref#*\` (}"; sec="${sec%)}" ;; esac
        case "$seen" in *"|$path||"*|*"|$path|$sec|"*) continue ;; esac
        if [ -n "$sec" ] && printf '%s' "$refs" | grep -Fxq "\`$path\`"; then continue; fi
        seen="$seen$path|$sec|"
        [ -f "$path" ] || continue
        awk -v doc="$path" -v sec="$sec" "$SPRINTBIAS_AWK_FENCE"'
            BEGIN { on = (sec == ""); if (!on) { match(sec, /^#+/); slvl = RLENGTH } }
            { sub(/\r$/, "") }
            sb_fence($0, fence) { fence = !fence; next }
            fence { next }
            /^#+[ \t]/ {
                rule = ""
                if (sec != "") {
                    match($0, /^#+/); l = RLENGTH; t = $0; sub(/[ \t]+$/, "", t)
                    if (t == sec) on = 1; else if (on && l <= slvl) on = 0
                }
                next
            }
            !on { next }
            /^[ \t]*([-*][ \t]+)?Check:/ {
                s = $0; i = index(s, "`"); c = ""
                if (i) { s = substr(s, i + 1); j = index(s, "`"); if (j > 1) c = substr(s, 1, j - 1) }
                if (c == "") printf "⚠ %s:%d: Check: line has no backticked command, skipped\n", doc, NR > "/dev/stderr"
                else printf "%s\t%s\t%s\n", doc, rule, c
                next
            }
            /^[-*][ \t]/ { rule = $0; sub(/^[-*][ \t]+/, "", rule) }
        ' "$path"
    done <<< "$refs"
    return 0
}

# sprintbias_policy_rules — one line per rule in the project's own policy docs
# (the map's ## Policy lines; an old **Invariants:** map reads as Build):
# doc<TAB>rule<TAB>checked|attacked|judged. A rule is a top-level bullet: a
# Check: line makes it checked, a Break: line and no Check: attacked, neither
# judged. A Check: or Break: written as its own bullet belongs to the rule
# above. Fenced lines are examples. Each doc once; a section pointer reads only
# that section (a whole-doc pointer covers it). A missing doc is skipped.
sprintbias_policy_rules() {
    local refs="" ph d ref path sec seen="|"
    for ph in build test audit; do
        d="$(sprintbias_policy_doc "$ph")" && refs="$refs$d"$'\n'
    done
    while IFS= read -r ref; do
        [ -n "$ref" ] || continue
        path="${ref#\`}"; path="${path%%\`*}"; sec=""
        case "$ref" in *'` ('*')') sec="${ref#*\` (}"; sec="${sec%)}" ;; esac
        case "$seen" in *"|$path||"*|*"|$path|$sec|"*) continue ;; esac
        if [ -n "$sec" ] && printf '%s' "$refs" | grep -Fxq "\`$path\`"; then continue; fi
        seen="$seen$path|$sec|"
        [ -f "$path" ] || continue
        awk -v doc="$path" -v sec="$sec" "$SPRINTBIAS_AWK_FENCE"'
            function flush() {
                if (rule != "") printf "%s\t%s\t%s\n", doc, rule, (chk ? "checked" : (brk ? "attacked" : "judged"))
                rule = ""; chk = 0; brk = 0
            }
            BEGIN { on = (sec == ""); if (!on) { match(sec, /^#+/); slvl = RLENGTH } }
            { sub(/\r$/, "") }
            sb_fence($0, fence) { fence = !fence; next }
            fence { next }
            /^#+[ \t]/ {
                flush()
                if (sec != "") {
                    match($0, /^#+/); l = RLENGTH; t = $0; sub(/[ \t]+$/, "", t)
                    if (t == sec) on = 1; else if (on && l <= slvl) on = 0
                }
                next
            }
            !on { next }
            /^[ \t]*([-*][ \t]+)?Check:/ { if (rule != "") chk = 1; next }
            /^[ \t]*([-*][ \t]+)?Break:/ { if (rule != "") brk = 1; next }
            /^[-*][ \t]/ { flush(); rule = $0; sub(/^[-*][ \t]+/, "", rule) }
            END { flush() }
        ' "$path"
    done <<< "$refs"
    return 0
}

# sprintbias_rule_coverage — the one coverage line for profile check, or
# nothing when the map's policy docs hold no rules:
#   ▸ Rules: 12 · 7 checked · 3 attacked · 2 judged
sprintbias_rule_coverage() {
    sprintbias_policy_rules | awk -F'\t' '
        { n++; c[$3]++ }
        END { if (n) printf "▸ Rules: %d · %d checked · %d attacked · %d judged\n", n, c["checked"], c["attacked"], c["judged"] }'
}

# The baseline: one task that audits the existing code against new policy docs.
SPRINTBIAS_BASELINE_TITLE="Audit the code against our policy docs"

# sprintbias_baseline_offer — the profile prompt's one-time offer of the
# baseline task: printed only when the map has no ## Policy section yet (or no
# map exists) and no task with the baseline title is in any docs/tasks/ folder.
sprintbias_baseline_offer() {
    local map="$SPRINTBIAS_PROJECT_MAP"
    if [ -f "$map" ] && tr -d '\r' < "$map" | grep -qE '^## Policy[[:space:]]*$'; then return 0; fi
    # Each file's own first line (awk FNR; sed's 1s reads one title for all
    # files). The one glob matches files only, so awk never meets a bare pattern.
    if awk 'FNR == 1 { sub(/\r$/, ""); if (sub(/^# Task [0-9]+: /, "")) print }' \
       docs/tasks/*/*.md 2>/dev/null | grep -qxF "$SPRINTBIAS_BASELINE_TITLE"; then
        return 0
    fi
    cat <<OFFER
- If the map you write gains a ## Policy section, end by offering this once:
  ./sprint.sh newtask "$SPRINTBIAS_BASELINE_TITLE" — it checks the code that
  already exists against the new rules and files each finding as a fix task.
OFFER
}

# sprintbias_open_rule_checks — the open "Write the check for rule: <rule>"
# tasks: path<TAB>rule, one line each, from backlog/ next/ doing/ blocked/
# review/. Each file's own first line (awk FNR; sed's 1s reads one title for
# all files), and only files that exist: awk stops at an unmatched glob. The
# title phrase matches in any case, as newtask accepts it.
sprintbias_open_rule_checks() {
    local open_files=() g
    for g in docs/tasks/backlog/*.md docs/tasks/next/*.md docs/tasks/doing/*.md \
             docs/tasks/blocked/*.md docs/tasks/review/*.md; do
        [ -f "$g" ] && open_files+=("$g")
    done
    [ "${#open_files[@]}" -gt 0 ] || return 0
    awk 'FNR == 1 { sub(/\r$/, ""); l = tolower($0)
        if (match(l, /^# task [0-9]+:[ \t]*write the check for rule:[ \t]*/)) print FILENAME "\t" substr($0, RLENGTH + 1) }' \
        "${open_files[@]}" 2>/dev/null || true
}

# sprintbias_rule_check_open RULE — the path of an open check task that covers
# RULE (case ignored; sb_rule_same, as sprintbias_judged_fails matches), or
# nothing. newtask calls it under the ID lock, so parallel
# breakers filing the same rule make one task.
sprintbias_rule_check_open() {
    local rule="$1"
    [ -n "$rule" ] || return 0
    sprintbias_open_rule_checks | RULE="$rule" awk -F'\t' "$SPRINTBIAS_AWK_RULE_SAME"'
        BEGIN { k = tolower(ENVIRON["RULE"]) }
        { if (sb_rule_same(tolower($2), k)) { print $1; exit } }'
}

# sprintbias_judged_fails [SKIP_FILE] — earlier rule fails the breaker can
# match: rule<TAB>#id[,#id…], one line per rule, from each task's ### Rules
# checked (fail or fail, fixed) across docs/tasks/*/, SKIP_FILE left out. A
# rule that now has a Check: line, or that an open task titled "Write the
# check for rule: <rule>" covers, is not listed. Rules match on their text,
# ignoring case.
sprintbias_judged_fails() {
    local skip="${1:-}" f id r v ev raw="" checked open
    while IFS= read -r f; do
        [ -n "$f" ] && [ "$f" != "$skip" ] || continue
        id="${f##*/}"; id="${id%%-*}"
        while IFS=$'\t' read -r r v ev; do
            case "$v" in fail|fixed) raw="$raw$r"$'\t'"#$id"$'\n' ;; esac
        done < <(sprintbias_rules_checked "$f")
    done < <(grep -il '^#* *rules checked' docs/tasks/*/*.md 2>/dev/null || true)
    [ -n "$raw" ] || return 0
    checked="$(sprintbias_policy_checks 2>/dev/null | cut -f2)"
    open="$(sprintbias_open_rule_checks | cut -f2)"
    printf '%s' "$raw" | CHECKED="$checked" OPEN="$open" awk -F'\t' "$SPRINTBIAS_AWK_RULE_SAME"'
        BEGIN {
            nc = split(tolower(ENVIRON["CHECKED"]), ck, "\n")
            no = split(tolower(ENVIRON["OPEN"]), op, "\n")
        }
        {
            k = tolower($1)
            for (i = 1; i <= nc; i++) if (sb_rule_same(ck[i], k)) next
            for (i = 1; i <= no; i++) if (sb_rule_same(op[i], k)) next
            if (!(k in ids)) { order[++n] = k; name[k] = $1; ids[k] = $2 }
            else if (index("," ids[k] ",", "," $2 ",") == 0) ids[k] = ids[k] "," $2
        }
        END { for (i = 1; i <= n; i++) printf "%s\t%s\n", name[order[i]], ids[order[i]] }'
}

# sprintbias_judged_fails_rule FILE — the breaker's file-once instruction with
# the earlier rule fails it can match (after a leading newline, so it splices
# onto the line before), or nothing when there are none.
sprintbias_judged_fails_rule() {
    local list
    list="$(sprintbias_judged_fails "${1:-}")"
    [ -n "$list" ] || return 0
    cat <<'RULE'

Earlier rule fails with no Check: line yet. When a rule this change fails is
one of these, it has now failed twice: file one task for it with
./sprint.sh newtask "Write the check for rule: <the rule as listed>". When
newtask says one is already open, add this change's evidence to that task's
## Problem instead. That task builds the check command and proposes the Check: line under ### Doc follow-ups
(a person changes the policy doc).
RULE
    printf '%s\n' "$list" | awk -F'\t' '{ printf "- %s (%s)\n", $1, $2 }'
}

# sprintbias_run_checks [LIST] — run each check (default: sprintbias_policy_checks)
# from the current folder, 300 s each. Sets SPRINTBIAS_CHECKS_N (count run),
# SPRINTBIAS_CHECKS_FAILED (the failing lines) and SPRINTBIAS_CHECKS_REPORT
# (rule, doc, command, exit or timeout, output tail). Returns 1 on a failure.
sprintbias_run_checks() {
    local list line doc rest rule cmd rc start out secs="${_SPRINTBIAS_CHECK_TIMEOUT:-300}"
    SPRINTBIAS_CHECKS_N=0; SPRINTBIAS_CHECKS_FAILED=""; SPRINTBIAS_CHECKS_REPORT=""
    if [ $# -gt 0 ]; then list="$1"; else list="$(sprintbias_policy_checks)"; fi
    [ -n "$list" ] || return 0
    out="$(mktemp "${TMPDIR:-/tmp}/sb-check.XXXXXX")"
    while IFS= read -r line; do
        [ -n "$line" ] || continue
        doc="${line%%$'\t'*}"; rest="${line#*$'\t'}"; rule="${rest%%$'\t'*}"; cmd="${rest#*$'\t'}"
        SPRINTBIAS_CHECKS_N=$((SPRINTBIAS_CHECKS_N + 1))
        start=$SECONDS
        run_with_timeout "$secs" bash -c "$cmd" > "$out" 2>&1 < /dev/null; rc=$?
        [ "$rc" -eq 0 ] && continue
        SPRINTBIAS_CHECKS_FAILED="$SPRINTBIAS_CHECKS_FAILED$line"$'\n'
        if [ $((SECONDS - start)) -ge "$secs" ]; then rc="timed out after ${secs}s"; else rc="exited $rc"; fi
        SPRINTBIAS_CHECKS_REPORT="$SPRINTBIAS_CHECKS_REPORT- ${rule:-(no rule)} ($doc): \`$cmd\` $rc. Output:"$'\n'"$(tail -n 20 "$out" | sed 's/^/    /')"$'\n'
    done <<< "$list"
    rm -f "$out"
    [ -z "$SPRINTBIAS_CHECKS_FAILED" ]
}

# The grounding contract: before a task is worked, its file names the sources
# it relies on, copies the terms it uses, and settles its conflicts. Shared by
# the gate (writes it) and work (fills what is missing) so both say it once.
sprintbias_grounding_rule() {
    cat <<'EOF'
Grounding (before any other work): the task file carries a ## Grounding
section after ## References. Write it, or add what is missing, as build.md
## Grounding says.

## Grounding

**Sources:** `path` (what it governs), comma-separated: the map entries this task touches.
**Standards:** `path` → section, the rule for each design call; 'None — no design calls.' when none.
**Terms:**
- **term** — definition copied word for word from the glossary; 'None.' when it has none.
**Conflicts:**
- <what disagrees with what> → <how the work proceeds>
('None found.' when there are none.)

A conflict that changes scope is decided like any call. A decision that goes against a policy rule is rewritten in place as
- Consequence: <what changes for people>, was <what it replaces, or none>, because <why; it departs from "<the rule>" in `<its doc>`>
EOF
}

# The standards loop for crew sessions, builders and passes alike. A task the
# gate grounded carries it on its **Standards:** line; a task filed mid-plan
# (a fix, a pass finding) reaches a member ungated, so the member carries it.
sprintbias_standards_rule() {
    cat <<'EOF'
Standards: every design call follows, improves or writes a written rule, as
build.md ## Grounding says. Building, name the rule on the task's ## Grounding
**Standards:** line. Reviewing, check the work against the rule, and where the
review finds the rule unclear or silent, write or improve it before you file the fix.
EOF
}

# The write side of the same policy: work that changes what a source of truth
# describes keeps that source accurate, or records the gap for later. Used by
# work (exec + emit). Follow-ups are collected into one backlog task by
# sprintbias_file_doc_followups, so no gap is lost in a done/ file.
sprintbias_doc_sync_rule() {
    local ph d list="\`docs/sprintbias/guides/build.md\`, \`test.md\`, \`audit.md\`"
    for ph in build test audit; do
        d="$(sprintbias_policy_doc "$ph")" && list="$list, $d"
    done
    cat <<'EOF'
Docs stay in step with the work: build.md ## Docs in step says which sources
you update in this task and which go under ### Doc follow-ups. Governing
sources such as instruction files (CLAUDE.md, AGENTS.md) and the
policy docs:
EOF
    printf '%s\n' "$list"
    cat <<'EOF'
stay as written, each rule and its Check: line; a change one needs is a Doc
follow-up, because only a person changes a rule. The format:

### Doc follow-ups
- `path` — what needs to change and why

A standard you wrote or improved under **Standards:** is part of this task.
Leave the subsection out when there is nothing to follow up.
EOF
}

# The parallel-work contract: several agents may work one checkout at once
# (`work 1443` in one terminal, `work 1452` in another, or a crew). doing/ is
# the claim; each task file is its agent's announcement. Lists the tasks in
# doing/ when the prompt is built (SELF, a task path or name, is left out) and
# tells the agent to look again, since siblings start later. Used by work
# (exec + emit) and crew. Always returns 0.
sprintbias_parallel_rule() {
    local self="${1:-}" f crew others="" n=0
    self="${self##*/}"
    for f in docs/tasks/doing/[0-9]*-*.md; do
        [ -f "$f" ] && [ "${f##*/}" != "$self" ] || continue
        n=$((n + 1))
        # A pile of abandoned doing/ files must not bloat every prompt.
        [ "$n" -le 8 ] || continue
        crew="$(sprintbias_meta_value "$f" Crew)"
        case "$crew" in ''|[Nn]one) crew="" ;; *) crew=" (crew: $crew)" ;; esac
        others="${others}
- $f$crew"
    done
    cat <<'EOF'
Parallel work: other agents may share this checkout. Each task in
docs/tasks/doing/ is one of them, and its file is its announcement.
- Announce: keep one **Touching:** line (the files you expect to change) in
  your task current: update the one it has, or add it to ## Grounding, since
  only the first counts. When your tools can message other sessions
  (Claude Code: ListAgents, SendMessage), send each running agent your task id
  and Touching list.
- See theirs with grep -H Touching docs/tasks/doing/*.md at the start and
  whenever a file changes under you. On a shared file, re-read it right before
  each edit and change only your part. Where two tasks rework the same code, the
  lower task id owns it; the other builds around it and notes the overlap under
  ## Completed.
- Changes you did not make belong to another agent: leave them, and never
  stash, reset, checkout, or revert them. A problem you spot in their files
  goes to that agent, or under your ## Completed.
EOF
    [ "$n" -gt 8 ] && others="${others}
- …and $((n - 8)) more in docs/tasks/doing/"
    [ -n "$others" ] && printf 'In doing/ when you started:%s\n' "$others"
    return 0
}

# The test output contract: the ## Test log, ### Edges found, ## Completed with
# **Summary**:, the proof command that writes the **Proof**: line landing the
# task (scripts/proof.sh owns its format) and the blocked ## Outcome. The judgment (how to
# test, which edge cases) lives once in test.md, named by the policy line.
# Used by work (exec + emit) and crew next to sprintbias_parallel_rule.
sprintbias_proof_rule() {
    sprintbias_policy test
    cat <<'EOF'
Test loop: build, test, adjust, resolve, fix, submit, in that order (test.md ## Test loop and ## Edge cases say how). Record as you go:
- A failing test: ## Test log (command, failing test, error excerpt).
- Each edge case or bug you find: ### Edges found: - <class>: <case>.
- Submit for review: open ## Completed with **Summary**: <one plain sentence: what
  changed> and the tests you ran; run ./sprint.sh proof <id> "<targeted test
  command>" (a pass writes the **Proof**: line: landed, its dependents may
  start) and move to review/. Without it the task is "in review, unproven".
Cannot start (no reasonable reading, or access or credentials only the person
holds): add ## Outcome with **Result**: blocked and a one-line **Reason**:. Stop.
EOF
}

# The breaker: a fresh-context agent tries to break landed work. BREAK (config
# / config.local, or env SPRINTBIAS_BREAK) picks when it runs:
#   plan (default) — a plan member lands on proof and gets a read-only audit
#                    (polish --code, read-only); the breaker runs once over the
#                    plan at promote plan:N. A task in no plan keeps today's
#                    per-task breaker, since no plan-wide pass reaches it.
#   on             — the breaker runs after every task; dependents wait on it.
#   off            — no breaker and no audit (also `work`/`promote --no-break`).
# Any other value reads as plan. Used by work, promote and polish --break.
sprintbias_break_mode() {
    local v="${SPRINTBIAS_BREAK:-$(sprintbias_cfg BREAK)}"
    case "$(printf '%s' "$v" | tr '[:upper:]' '[:lower:]')" in
        off|0|false|no) printf off ;;
        on|1|true|yes)  printf on ;;
        *)              printf plan ;;
    esac
}
sprintbias_break_on() {
    [ "$(sprintbias_break_mode)" != off ]
}

# sprintbias_in_open_plan FILE -> 0 when FILE's **Plan** names a plan file in
# docs/plans/ (an archived plan's promote plan:N has run, so it reads as none).
sprintbias_in_open_plan() {
    local p
    p="$(sprintbias_meta_value "$1" Plan | tr -d '[:space:]')"
    p="${p#\#}"
    [[ "$p" =~ ^[0-9]+$ ]] || return 1
    sprintbias_find_plan "$p" >/dev/null 2>&1
}

# sprintbias_break_task FILE -> 0 when the per-task breaker runs on FILE (after
# work lands it, and before promote signs it off): BREAK=on, or BREAK=plan and
# FILE is in no open plan.
sprintbias_break_task() {
    case "$(sprintbias_break_mode)" in
        on)  return 0 ;;
        off) return 1 ;;
    esac
    ! sprintbias_in_open_plan "$1"
}

# sprintbias_rules_contract — the per-rule verdict contract, said once and
# spliced into the breaker and both polish --code prompts, so a manual audit
# and the automatic one report alike. sprintbias_rules_checked reads it back;
# a `fail → #N` line holds the task through _sprintbias_held_ids.
sprintbias_rules_contract() {
    cat <<'EOF'
Rules checked: judge the change against each policy rule it touches (the
policy docs named above; a rule is a top-level bullet). List only the rules
the change touches, one line each, citing the file:line that shows it, under
### Rules checked in the task's ## Completed:

### Rules checked
- <rule, short> — pass (<file:line>)
- <rule, short> — fail, fixed (<file:line>)
- <rule, short> — fail → #N

A rule the change breaks: fix it and mark it fail, fixed. One you cannot fix:
file it with ./sprint.sh newtask "<the rule and the case>" and name it as
fail → #N. A rule fail keeps the task's **Proof**: line (its own tests pass);
the fail → #N line holds it out of done/ until #N lands.
EOF
}

# sprintbias_rules_checked FILE — the verdicts under FILE's ### Rules checked,
# one tab-separated line each: rule, pass|fixed|fail, evidence (file:line) or
# fix ids ("#N", or "#N #M" when one line names several). Order kept. Reads
# `->` as `→`, an en dash as the em dash, runs of spaces or tabs as one space,
# `*` bullets, a bold or backticked
# verdict, any heading case, and CRLF files; fenced blocks are skipped. The
# section ends at the next heading. A near-contract verdict (any case, then punctuation:
# "fail - #12", "Pass (a:1)", "pass.") still reads; lines with no verdict word
# after a dash are skipped. No section or an empty one prints nothing; always
# returns 0.
sprintbias_rules_checked() {
    [ -f "$1" ] || return 0
    tr -d '\r' < "$1" | awk "$SPRINTBIAS_AWK_FENCE"'
        sb_fence($0, fence) { fence = !fence; next }
        fence { next }
        /^#+ / { in_r = (tolower($0) ~ /^#+ rules checked[ \t]*:?[ \t]*$/); next }
        !in_r || !/^[-*+] / { next }
        {
            # Read the forms people and agents type: an en dash for the em
            # dash, a tab for a space, a bold or backticked verdict.
            # Runs of spaces read as one, so "—  fail" keeps its verdict.
            line = substr($0, 3); gsub(/->/, "→", line); gsub(/[ \t]+/, " ", line)
            sub(/^ /, "", line)
            gsub(/ – /, " — ", line); gsub(/\*\*|__/, "", line)
            while (match(line, / `(pass|fail)/)) line = substr(line, 1, RSTART) substr(line, RSTART + 2)
            # The verdict follows the first " — " (or " - ") whose tail is a
            # whole verdict, in any case: pass or passed then end or "(";
            # fail, fixed then end or "("; fail or failed then end, "→" or
            # "#N" (punctuation or a backtick may sit between). So the rule
            # name may hold a dash, and the evidence or a note after the
            # verdict may too.
            # No whole verdict anywhere: fall back to the first separator
            # whose tail starts with the word pass, passed, fail or failed in
            # any case, then punctuation or end ("fail - #12", "fail: #12",
            # "Pass (a:1)"). There a " — " hit beats a " - " hit, since the
            # contract writes " — ", so a rule name may hold " - fail ...".
            n = 0
            for (tier = 1; tier <= 2 && n == 0; tier++)
                for (k = 1; k <= 2 && !(tier == 2 && n > 0); k++) {
                    d = (k == 1) ? " — " : " - "
                    for (off = 0; (i = index(substr(line, off + 1), d)) > 0; off += i) {
                        t = substr(line, off + i + length(d))
                        if (tier == 1) hit = (tolower(t) ~ /^(pass(ed)?[`.:,; \t-]*(\(|$)|fail(ed)?[` \t]*,[ \t]*fixed[`.:,; \t-]*(\(|$)|fail(ed)?[`.:,; \t-]*(→|\(?#[0-9]|$))/)
                        else hit = (tolower(t) ~ /^(pass|passed|fail|failed)([^a-z0-9_-]|$)/)
                        if (hit && (n == 0 || off + i < n)) { n = off + i; sep = length(d) }
                    }
                }
            if (n == 0) next
            rule = substr(line, 1, n - 1); sub(/ +$/, "", rule); rest = substr(line, n + sep); lr = tolower(rest)
            if (lr ~ /^fail(ed)?[ \t]*,[ \t]*fixed/) { v = "fixed"; sub(/^[^,]*,[ \t]*[^ \t(.,:;]*/, "", rest) }
            else if (lr ~ /^fail/) { v = "fail"; rest = substr(rest, (lr ~ /^failed/) ? 7 : 5) }
            else { v = "pass"; rest = substr(rest, (lr ~ /^passed/) ? 7 : 5) }
            ev = rest
            # The fix id is the #N after "→" when there is one, else a #N
            # right after the verdict ("fail #12", "fail: #12", "fail (#12)").
            # A #N inside the note is prose (an example id) and names no fix.
            # Ids after "→" are all kept ("→ #12, #13"), with or without "#".
            if (v == "fail") {
                ids = ""
                if (match(ev, /→[ \t]*#?[0-9]+([ \t]*(,|and|&)?[ \t]*#?[0-9]+)*/)) {
                    t = substr(ev, RSTART, RLENGTH)
                    while (match(t, /[0-9]+/)) { ids = ids (ids == "" ? "" : " ") "#" substr(t, RSTART, RLENGTH); t = substr(t, RSTART + RLENGTH) }
                }
                else if (match(ev, /^[ \t.,:;`(-]*#[0-9]+/)) { t = substr(ev, RSTART, RLENGTH); sub(/^[^#]*/, "", t); ids = t }
                ev = ids
            }
            else {
                # Evidence in parens is the balanced group right after the
                # verdict; a note after its closing paren is dropped.
                sub(/^[ \t.,:;`-]*/, "", ev)
                if (substr(ev, 1, 1) == "(") {
                    depth = 0
                    for (j = 1; j <= length(ev); j++) {
                        c = substr(ev, j, 1)
                        if (c == "(") depth++
                        else if (c == ")") { depth--; if (depth == 0) break }
                    }
                    ev = substr(ev, 2, j - 2)
                }
                sub(/[ \t.`]+$/, "", ev); sub(/^[ \t]+/, "", ev)
            }
            printf "%s\t%s\t%s\n", rule, v, ev
        }'
    return 0
}

# sprintbias_break_attack — how a breaker attacks a change, said once for the
# per-task rule and the plan-area rule.
sprintbias_break_attack() {
    cat <<'EOF'
- Start from real use: the commands and inputs as people type or paste them
  (the project's README, docs, help and examples; shell quoting; the tools
  they come from), and each form the docs promise. Reach for extremes after
  those pass.
- Write tests designed to fail, aimed at the changed code, next to the
  task's tests: first each Break: line of the policy rules the change
  touches, then the classes in test.md ## Edge cases. Run only them and the task's
  targeted tests.
EOF
}

# sprintbias_break_plan_rule PLAN_FILE AREA REPORT FILE… — the plan-area
# breaker's instruction: every FILE's change in one area of plan PLAN_FILE,
# at sign-off. It fixes what it can and writes what it cannot to REPORT in a
# fixed form; the shell files those (sprintbias_plan_break_pass).
sprintbias_break_plan_rule() {
    local plan="$1" area="$2" report="$3" f list=""
    shift 3
    for f in "$@"; do list="$list
  $f"; done
    cat <<EOF
You are the breaker: a fresh pair of eyes on one area ($area) of a plan
($plan) at sign-off. Find what the plan's change gets wrong, as a whole,
before a person sees it.
$(sprintbias_policy test)
$(sprintbias_policy audit)
Task files:$list
Read each one's ## Done when and ### Files changed, then the changed code
as one change (one git diff on all those files, or read them).
$(sprintbias_break_attack)
- A failure that is a real defect: fix the code, run the task's targeted
  tests, and list it under that task's ### Edges found in ## Completed:
  - <class>: <the case>
- Leave each **Proof**: line as it is, and file nothing yourself.
Report file: $report — write it last, in exactly this form:
cases: <N cases you tried>
fixed: <N you fixed>
defect #<task id>: <the failing case> | test: <command that fails>
defect none: <the failing case> | test: <command that fails>
One defect line per defect you could not fix, naming the task it belongs
to (none when it belongs to no task); no defect lines when none is left.
EOF
}

# sprintbias_break_rule TASK_FILE — the breaker's whole instruction. Bounded:
# targeted tests only. Attacks come from the Break: lines of the rules the
# change touches, then test.md ## Edge cases (named by the test policy line).
sprintbias_break_rule() {
    local id="${1##*/}"; id="${id%%-*}"
    cat <<EOF
You are the breaker: a fresh pair of eyes on a task that just landed. Find
what its change gets wrong before a person sees it.
$(sprintbias_policy test)
$(sprintbias_policy audit)
Task file: $1 — read its ## Done when and ## Completed (### Files changed),
then the changed code (git diff on those files, or read them).
$(sprintbias_break_attack)
- Re-prove with ./sprint.sh proof $id "<targeted test command>": it rewrites
  the **Proof**: line. Your notes go on the **Breaker**: line.
- A failure that does not reproduce on rerun is a flaky test: file it with ./sprint.sh newbug "Flaky test: <cmd> (#<id>)", never by removing **Proof**:.
- A failure that is a real defect: fix the code and re-prove it. When a - Decided: line caused it,
  re-decide it by best practice, fix, and replace that line (say what
  changed). A defect in a neighboring code path is fixed too, as deep as a
  solid result needs; add its files to ### Files changed. Only one you cannot
  fix after auditing it: file it with ./sprint.sh newtask "<the failing case>",
  then run ./sprint.sh proof $id "<the failing test>": it logs the failure
  under ## Test log and removes **Proof**:.
- List each real defect you fixed or filed under ### Edges found in
  ## Completed: - <class>: <the case>
- A test left failing names its filed task (in its name or a comment such as
  "fails until #N"); only then mark it expected-failure / skip / todo.
- Add under ## Completed: **Breaker**: <N> cases tried · <N> fixed · <N> filed
- Change the task file, the code each defect lives in, and its tests.

$(sprintbias_rules_contract)$(sprintbias_judged_fails_rule "$1")
EOF
}

# sprintbias_break_run FILE LOG [KIND] — run the breaker headless on one landed task
# (exec). Bounded: SPRINTBIAS_BREAK_MAX_TURNS (50) turns, SPRINTBIAS_BREAK_TIMEOUT
# (2400; 0 = no limit) seconds of wall clock, BUDGET_BREAK where a cap is set
# (--max clears it), MODEL_BREAK. Past the time limit the breaker and every
# process under it are killed, FILE gets a "**Breaker**: not run (timed out …)"
# line when it has none, and this returns 124: the task lands as the worker
# left it, the way a breaker crash does.
# Returns the CLI's exit code; output goes to LOG. Used by work, polish --break
# and the sign-off check. KIND names a policy phase whose pointer line joins
# the prompt; none, test or audit add none.
sprintbias_break_run() {
    local file="$1" log="$2" secs rc=0 kind="${3:-}" policy=""
    # Policy text for a kind; a test or audit run carries none. Set outside
    # the prompt's $(...): bash 3.2 cannot parse a case pattern's ")" there.
    # An unknown kind adds none and never fails the caller under set -e.
    case "$kind" in ""|test|audit) ;; *) policy="$(sprintbias_policy "$kind")" || policy="" ;; esac
    _sprintbias_break_exec "$log" "$(sprintbias_orient)
$policy

$(sprintbias_break_rule "$file")" || rc=$?
    if [ "$rc" -eq 124 ] && [ -f "$file" ] && [ -z "$(sprintbias_break_line "$file")" ]; then
        secs="$(_sprintbias_break_cap "${SPRINTBIAS_BREAK_TIMEOUT:-}" 2400 0)"
        printf '\n**Breaker**: not run (timed out after %ss, %s) — re-run: ./sprint.sh polish --break %s\n' \
            "$secs" "${SPRINTBIAS_TODAY:-$(date +%Y-%m-%d)}" "$(task_id "$file")" >> "$file"
    fi
    # A clean exit that wrote no **Breaker**: line gets the not-run form the
    # timeout and sign-off paths write, so promote's sign-off sees it.
    if [ "$rc" -eq 0 ] && [ -f "$file" ] && [ -z "$(sprintbias_break_line "$file")" ]; then
        printf '\n**Breaker**: not run (no line written, %s) — re-run: ./sprint.sh polish --break %s\n' \
            "${SPRINTBIAS_TODAY:-$(date +%Y-%m-%d)}" "$(task_id "$file")" >> "$file"
    fi
    sprintbias_break_stamp_cost "$file" "$log"
    return "$rc"
}

# _sprintbias_break_exec LOG PROMPT — one bounded breaker CLI run (the bounds
# above), output to LOG. Past the time limit it kills the CLI's whole process
# tree and returns 124; else the CLI's exit code.
_sprintbias_break_exec() {
    local log="$1" prompt="$2" model args secs turns pid watcher="" flag="" rc=0
    secs="$(_sprintbias_break_cap "${SPRINTBIAS_BREAK_TIMEOUT:-}" 2400 0)"
    turns="$(_sprintbias_break_cap "${SPRINTBIAS_BREAK_MAX_TURNS:-}" 50 1)"
    model="$(sprintbias_tier_model BREAK)"
    args=(--tools "Read,Edit,Write,Bash,Grep,Glob" --permissions auto \
        --max-turns "$turns")
    [ -n "$model" ] && args+=(--model "$model")
    if sprintbias_budget_capable && [ -n "${SPRINTBIAS_BUDGET_BREAK:-}" ]; then
        args+=(--budget "$SPRINTBIAS_BUDGET_BREAK")
    fi
    sprintbias_run -p "$prompt" "${args[@]}" --output-format stream-json > "$log" 2>&1 &
    pid=$!
    if [ "$secs" -gt 0 ]; then
        flag="$(mktemp "${TMPDIR:-/tmp}/sb-break-to.XXXXXX")"; rm -f "$flag"
        # Watchdog: on expiry, mark the timeout and kill the breaker's whole
        # tree, children first (the CLI is a grandchild of $pid). Its output is
        # detached so it never holds a caller's $(…) capture open.
        ( sleep "$secs"
          kill -0 "$pid" 2>/dev/null || exit 0
          : > "$flag"
          all="$pid"; todo="$pid"
          while [ -n "$todo" ]; do
              kids=""
              for p in $todo; do kids="$kids $(pgrep -P "$p" 2>/dev/null | tr '\n' ' ')"; done
              todo="$(echo $kids)"; all="$todo $all"
          done
          kill $all 2>/dev/null ) </dev/null >/dev/null 2>&1 &
        watcher=$!
    fi
    wait "$pid" 2>/dev/null || rc=$?
    if [ -n "$watcher" ]; then
        # Its sleep first: once the watcher dies the sleep is re-parented.
        pkill -P "$watcher" 2>/dev/null || true
        kill "$watcher" 2>/dev/null || true
        wait "$watcher" 2>/dev/null || true
        if [ -f "$flag" ]; then rm -f "$flag"; rc=124; fi
    fi
    return "$rc"
}

# sprintbias_run_cost LOG — the run's cost in USD (e.g. 1.37) from the last
# stream-json result event in LOG; nothing when the provider reports none.
sprintbias_run_cost() {
    [ -f "$1" ] && command -v python3 >/dev/null 2>&1 || return 0
    python3 - "$1" <<'PY' 2>/dev/null || true
import json, sys
cost = None
for line in open(sys.argv[1], errors="replace"):
    try:
        e = json.loads(line)
    except ValueError:
        continue
    if isinstance(e, dict) and e.get("type") == "result" and e.get("total_cost_usd") is not None:
        cost = e["total_cost_usd"]
if cost is not None:
    print("%.2f" % float(cost))
PY
}

# sprintbias_break_stamp_cost FILE LOG — append "· $N.NN" to FILE's **Breaker**:
# line when LOG reports a cost and the line has none yet (status --edges sums it).
sprintbias_break_stamp_cost() {
    local file="$1" cost
    [ -n "$(sprintbias_break_line "$file")" ] || return 0
    grep -qE '^\*\*Breaker\*\*:.*· \$[0-9]' "$file" && return 0
    cost="$(sprintbias_run_cost "$2")"
    case "$cost" in ""|0.00) return 0 ;; esac
    python3 - "$file" "$cost" <<'PY' || true
import sys
p, cost = sys.argv[1], sys.argv[2]
lines = open(p).read().split("\n")
for i, l in enumerate(lines):
    if l.startswith("**Breaker**:"):
        lines[i] = l.rstrip() + " · $" + cost
        break
open(p, "w").write("\n".join(lines))
PY
}

# sprintbias_break_signoff JOBS DRY FILE… — the breaker before sign-off (promote).
# Checks each FILE with no **Breaker**: line yet (the human test is skipped),
# JOBS at a time, each bounded by SPRINTBIAS_BREAK_TIMEOUT seconds (2400). A
# crash or timeout never blocks: it warns and stamps the task checked-not-run.
# DRY=1 lists what would be checked. Sets SPRINTBIAS_BREAK_LOST to the ids that
# lost their **Proof**: line, and SPRINTBIAS_BREAK_EMIT=1 when, in emit mode,
# the caller must hand the check to the agent first (the command is printed).
# Returns 0; does nothing when BREAK is off.
sprintbias_break_signoff() {
    local jobs="$1" dry="$2" f todo=() i n id b today
    shift 2
    SPRINTBIAS_BREAK_LOST=""; SPRINTBIAS_BREAK_EMIT=0
    sprintbias_break_on || return 0
    for f in "$@"; do
        [ -f "$f" ] || continue
        sprintbias_is_human_task "$f" && continue
        [ -n "$(sprintbias_break_line "$f")" ] && continue
        todo+=("$f")
    done
    n=${#todo[@]}
    [ "$n" -gt 0 ] || return 0
    echo "▸ Checking $n task(s) before sign-off (breaker)…"
    if [ "$dry" -eq 1 ]; then
        for f in "${todo[@]}"; do echo "  #$(task_id "$f")  would be checked  $(task_title "$f")"; done
        return 0
    fi
    if [ "$(sprintbias_ai_mode)" = "emit" ]; then
        local ids=""
        for f in "${todo[@]}"; do ids="$ids $(task_id "$f")"; done
        echo "  Run the breaker first, then promote again (or skip it: --no-break):"
        for id in $ids; do echo "    ./sprint.sh polish --break $id"; done
        SPRINTBIAS_BREAK_EMIT=1
        return 0
    fi
    mkdir -p docs/tmp
    local tmp lane l=0 k pids=() held=() slot; tmp="$(mktemp -d "${TMPDIR:-/tmp}/sb-break.XXXXXX")"
    [ "${jobs:-1}" -ge 1 ] 2>/dev/null || jobs=1
    # Tasks that changed a common file share a lane and run one after another,
    # so two breakers never edit the same file at once; lanes run in parallel,
    # each with its own SPRINTBIAS_SLOT so their tests keep data apart.
    while IFS= read -r lane; do
        [ -n "$lane" ] || continue
        slot=$(sprintbias_lane_slot "$jobs" ${held[@]+"${held[@]}"})
        ( if [ -n "$slot" ]; then export SPRINTBIAS_SLOT="$slot"; else unset SPRINTBIAS_SLOT; fi
          for k in $lane; do
            f="${todo[$k]}"
            had=0; sprintbias_has_proof "$f" && had=1
            rc=0
            # Detached from the caller's output: the timeout watcher must not
            # hold a $(…) capture open. sprintbias_break_run owns the one
            # timeout (it kills the whole CLI tree and stamps the task).
            sprintbias_break_run "$f" \
                "$(sprintbias_log_path break "$(basename "$f")")" audit </dev/null >/dev/null 2>&1 || rc=$?
            printf '%s %s\n' "$had" "$rc" > "$tmp/$k"
          done ) &
        pids+=("$!"); held+=("$!:$slot")
        # A free slot: wait until fewer than JOBS lanes run (bash 3.2 has no wait -n).
        while :; do
            l=0
            for k in "${pids[@]}"; do kill -0 "$k" 2>/dev/null && l=$((l + 1)); done
            [ "$l" -lt "$jobs" ] && break
            sleep 1
        done
    done <<EOT
$(sprintbias_break_lanes "${todo[@]}")
EOT
    wait
    today="${SPRINTBIAS_TODAY:-$(date +%Y-%m-%d)}"
    i=0
    for f in "${todo[@]}"; do
        id="$(task_id "$f")"
        local had=0 rc=1
        [ -f "$tmp/$i" ] && read -r had rc < "$tmp/$i"
        i=$((i + 1))
        if [ "$rc" -ne 0 ] && [ -z "$(sprintbias_break_line "$f")" ]; then
            printf '\n**Breaker**: not run (crashed or timed out, %s) — re-run: ./sprint.sh polish --break %s\n' "$today" "$id" >> "$f"
            echo "  ⚠ #$id  breaker did not finish — checked, not run; signing off as it was"
        else
            b="$(sprintbias_break_line "$f")"
            echo "  #$id  **Breaker**: ${b:-(no line written)}"
        fi
        if [ "$had" = "1" ] && ! sprintbias_has_proof "$f"; then
            SPRINTBIAS_BREAK_LOST="$SPRINTBIAS_BREAK_LOST $id"
        fi
    done
    rm -rf "$tmp"
    SPRINTBIAS_BREAK_LOST="${SPRINTBIAS_BREAK_LOST# }"
    return 0
}

# sprintbias_lane_slot JOBS PID:SLOT… — the SPRINTBIAS_SLOT for the next
# parallel breaker lane: the lowest number from 1 that no live lane in PID:SLOT
# holds, as work's pool gives its jobs; empty when JOBS is 1 (one lane at a
# time runs the project's default test setup).
sprintbias_lane_slot() {
    local jobs="$1" s ps used; shift
    [ "$jobs" -gt 1 ] 2>/dev/null || return 0
    for ((s=1; ; s++)); do
        used=0
        for ps in "$@"; do
            [ "${ps#*:}" = "$s" ] && kill -0 "${ps%%:*}" 2>/dev/null && { used=1; break; }
        done
        [ "$used" -eq 0 ] && { echo "$s"; return 0; }
    done
}

# sprintbias_break_lanes FILE… — group tasks into lanes for parallel breakers:
# one line per lane (longest first), the 0-based indexes of FILE… that run one
# after another.
# Tasks whose ### Files changed lists share a code path join one lane (.md prose
# files do not join lanes); tasks with no list share one lane (unknown reach).
sprintbias_break_lanes() {
    python3 - "$@" <<'PY' 2>/dev/null || { local i=0 f; for f in "$@"; do echo "$i"; i=$((i + 1)); done; }
import re, sys
files = sys.argv[1:]
paths = []
for f in files:
    try:
        text = open(f, errors="replace").read()
    except OSError:
        text = ""
    m = re.search(r"^### Files changed[ \t]*\n(.*?)(?=^#|\Z)", text, re.M | re.S)
    if not m:
        paths.append(None)
        continue
    # List items or bare path lines, up to the first blank line after a path.
    # A stray match only joins two lanes (safe); a missed path runs two
    # breakers on one file at once, so read every line.
    got = set()
    for line in m.group(1).splitlines():
        if not line.strip():
            if got:
                break
            continue
        for p in re.findall(r"[A-Za-z0-9_()./-]+", line.split(" (")[0]):
            p = p.rstrip(".")
            if ("/" in p or re.search(r"\.[A-Za-z0-9]{1,6}$", p)) and not p.lower().endswith(".md"):
                got.add(p)
    paths.append(got)
parent = list(range(len(files)))
def find(i):
    while parent[i] != i:
        parent[i] = parent[parent[i]]
        i = parent[i]
    return i
unknown = [i for i, p in enumerate(paths) if p is None]
for i in range(len(files)):
    for j in range(i):
        if (paths[i] is not None and paths[j] is not None and paths[i] & paths[j]) \
           or (i in unknown and j in unknown):
            parent[find(i)] = find(j)
lanes = {}
for i in range(len(files)):
    lanes.setdefault(find(i), []).append(str(i))
# Longest lane first, so it starts while the short ones fill the other slots.
import os
for n, lane in enumerate(sorted(lanes.values(), key=lambda l: (-len(l), int(l[0]))), 1):
    if not os.environ.get("SB_AREAS"):
        print(" ".join(lane))
        continue
    # The area: the deepest folder the lane's code paths share.
    dirs = [os.path.dirname(p) for i in lane for p in (paths[int(i)] or ())]
    if all(paths[int(i)] is None for i in lane):
        area = "unlisted"
    else:
        try:
            area = os.path.commonpath(dirs) if dirs else ""
        except ValueError:
            area = ""
        area = area or "lane %d" % n
    print(" ".join(lane) + "\t" + area)
PY
}

# sprintbias_break_areas FILE… — the lanes of sprintbias_break_lanes, each
# with its area: "IDX IDX…<TAB>AREA", the area the deepest folder its code
# paths share, "unlisted" for tasks with no ### Files changed, else "lane N".
sprintbias_break_areas() {
    local i=0 f
    SB_AREAS=1 sprintbias_break_lanes "$@" | grep . && return 0
    for f in "$@"; do printf '%s\tlane %s\n' "$i" "$((i + 1))"; i=$((i + 1)); done
}

# sprintbias_test_roots -> the folders a **Tests** script may live in, one per
# line, each ending in /: docs/tests/ plus config TEST_ROOTS (space-separated,
# e.g. TEST_ROOTS=scripts/ ios/scripts/). promote runs nothing outside them.
# Read once per process (_sb_test_roots); no subshell per lookup.
_sb_test_roots=""
_sprintbias_test_roots_load() {
    [ -n "$_sb_test_roots" ] && return 0
    local r cfg
    cfg="${SPRINTBIAS_TEST_ROOTS-$(sprintbias_cfg TEST_ROOTS)}"
    _sb_test_roots="docs/tests/"
    for r in $cfg; do
        r="${r#./}"; r="${r%/}/"
        case "$r" in /|/*|*../*) continue ;; esac
        case " $_sb_test_roots " in *" $r "*) ;; *) _sb_test_roots="$_sb_test_roots $r" ;; esac
    done
}
sprintbias_test_roots() {
    local r
    _sprintbias_test_roots_load
    for r in $_sb_test_roots; do printf '%s\n' "$r"; done
}

# sprintbias_test_in_root PATH -> exit 0 when PATH sits under a test root.
sprintbias_test_in_root() {
    local r
    case "$1" in /*|*../*) return 1 ;; esac
    _sprintbias_test_roots_load
    for r in $_sb_test_roots; do
        case "$1" in "$r"?*) return 0 ;; esac
    done
    return 1
}

# sprintbias_tests_entries VALUE -> the checks in a **Tests** value, one line
# each: "check<TAB>PATH<TAB>ARGS", or once "prose<TAB>WORDS" for the words that
# are no check. Entries split on commas and semicolons; backticks, a leading
# ./, a bash/sh runner word and (parenthesized notes, nested too) drop. In an
# entry, the first word under a test root starts a check; so does a first word
# shaped like a script path elsewhere (a / and an extension, or absolute), only
# to be refused by the root guard. A sentence's closing . or : leaves a path.
# After a check, another .sh under a root starts a second one (legacy
# `a.sh b.sh`); any other word is an argument, even a file under a root
# (scripts/pytest.sh tests/test_api.py with TEST_ROOTS=scripts/ tests/).
# `none`, `n/a`, `-` and empty give nothing. Shared by validate and promote,
# so they read a field alike.
sprintbias_tests_entries() {
    local abs='^/[A-Za-z0-9_./-]+$' raw="$1" low entry w pw cur args prose="" words=() pre='^[A-Za-z0-9_.][A-Za-z0-9_./-]*/[A-Za-z0-9_./-]*\.[A-Za-z0-9]+$' strip='\([^()]*\)'
    raw="${raw//\`/}"; raw="${raw//$'\r'/}"
    while [[ "$raw" =~ $strip ]]; do raw="${raw/"${BASH_REMATCH[0]}"/}"; done
    low=$(printf '%s' "$raw" | tr '[:upper:]' '[:lower:]' | tr -d '[:space:]')
    case "$low" in ""|none|n/a|-) return 0 ;; esac
    while IFS= read -r entry; do
        cur=""; args=""; words=()
        read -r -a words <<< "$entry" || true
        for w in ${words[@]+"${words[@]}"}; do
            w="${w#./}"; pw="${w%[.:]}"
            if [ -z "$cur" ] && { [ "$w" = bash ] || [ "$w" = sh ]; }; then continue; fi
            if { [ -z "$cur" ] && { sprintbias_test_in_root "$pw" || [[ "$pw" =~ $pre ]] || [[ "$pw" =~ $abs ]]; }; } \
               || { [ -n "$cur" ] && [ "${pw%.sh}" != "$pw" ] && sprintbias_test_in_root "$pw"; }; then
                [ -n "$cur" ] && printf 'check\t%s\t%s\n' "$cur" "$args"
                cur="$pw"; args=""
            elif [ -n "$cur" ]; then
                args="${args:+$args }$w"
            else
                prose="${prose:+$prose }$w"
            fi
        done
        [ -n "$cur" ] && printf 'check\t%s\t%s\n' "$cur" "$args"
    done <<EOT
$(printf '%s\n' "$raw" | tr ',;' '\n\n')
EOT
    [ -n "$prose" ] && printf 'prose\t%s\n' "$prose"
    return 0
}

# sprintbias_test_cmd PATH — the command that runs one **Tests** file, as the
# project runs it: a .sh file with bash; any other file with config TEST_RUN
# ({} is the path, {file} its name; no placeholder appends the path), else a
# .py file with pytest, an executable directly, anything else with bash.
sprintbias_test_cmd() {
    local p="$1" run
    case "$p" in *.sh) printf 'bash %s' "$p"; return 0 ;; esac
    run="${SPRINTBIAS_TEST_RUN:-$(sprintbias_cfg TEST_RUN)}"
    if [ -n "$run" ]; then
        case "$run" in
            *"{}"*|*"{file}"*) run="${run//\{\}/$p}"; printf '%s' "${run//\{file\}/${p##*/}}" ;;
            *) printf '%s %s' "$run" "$p" ;;
        esac
    elif [ "${p%.py}" != "$p" ]; then
        printf 'python3 -m pytest -q %s' "$p"
    elif [ -x "$p" ]; then
        case "$p" in /*) printf '%s' "$p" ;; *) printf './%s' "$p" ;; esac
    else
        printf 'bash %s' "$p"
    fi
}

# sprintbias_break_line FILE — the **Breaker**: summary the breaker wrote, or nothing.
sprintbias_break_line() {
    grep -m1 '^\*\*Breaker\*\*:' "$1" 2>/dev/null | sed 's/^\*\*Breaker\*\*:[[:space:]]*//' || true
}

# sprintbias_consequence_rule -> the rule for calls that change the product
# for people: a word they read, a stored or public name, or what they can do.
# Such a call is written as a Consequence line in place of its Decided line, so
# sprintbias_consequence_list can show it first in every end report. Printed
# by sprintbias_assume_rule and spliced alone into the chat prompts.
sprintbias_consequence_rule() {
    cat <<'EOF'
- A call is a Consequence when it adds, renames or changes the meaning of a
  word people read (glossary, UI copy), a stored or public name (table,
  column, API field or path, permission, sync or config key), or what a
  person can do (an action added, removed or replaced, a role's reach).
  Write it in place of its Decided line, in the same spot:
  - Consequence: <what changes for people>, was <what it replaces, or none>, because <why>
  When the was side is a term in the glossary the project map lists under
  Sources of truth, name that term.
  Building a task, restate in ### Decided each ## Notes Consequence that holds.
EOF
}

# sprintbias_consequence_list FILE... -> each "- Consequence:" line in the
# files (indented continuation lines joined on; fenced code skipped; a line
# repeated in one file, such as a Rework call copied into ## Completed, listed
# once), as "<repo path>: Consequence: ...", then one "Change one:" line. A
# task with calls under ## Completed has built them, so its planned ## Notes
# calls (the same calls before the build reworded them) drop out.
# Prints nothing when no file has one. End reports (plan think, work, crew)
# print it first.
sprintbias_consequence_list() {
    local f out
    out="$(for f in "$@"; do
        [ -f "$f" ] || continue
        awk -v p="${f#"$PWD"/}" "$SPRINTBIAS_AWK_FENCE"'
            function flush() { if (cur != "" && !(cur in seen)) { seen[cur] = 1; n++; line[n] = cur; sec[n] = where; if (where == "done") built = 1 }; cur = "" }
            { sub(/\r$/, "") }
            sb_fence($0, fence) { flush(); fence = !fence; next }
            fence { next }
            /^## / { flush(); where = ($0 ~ /^## Notes[[:space:]]*$/) ? "notes" : ($0 ~ /^## Completed[[:space:]]*$/) ? "done" : (where == "done" ? "done" : "") }
            /^[[:space:]]*[-*+][[:space:]]+(\*\*)?Consequence(\*\*)?:/ {
                flush(); match($0, /^[[:space:]]*/); ind = RLENGTH
                cur = $0; sub(/^[[:space:]]*[-*+][[:space:]]+/, "", cur)
                sub(/^\*\*Consequence:\*\*|^\*\*Consequence\*\*:/, "Consequence:", cur)
                next
            }
            cur != "" && /^[[:space:]]+[^[:space:]]/ && !/^[[:space:]]*[-*+][[:space:]]/ {
                match($0, /^[[:space:]]*/)
                if (RLENGTH > ind) { l = $0; sub(/^[[:space:]]+/, "", l); cur = cur " " l; next }
            }
            { flush() }
            END { flush(); for (i = 1; i <= n; i++) if (!(built && sec[i] == "notes")) print p ": " line[i] }
        ' "$f"
    done)"
    [ -n "$out" ] || return 0
    printf '%s\n' "$out"
    printf 'Change one: ./sprint.sh newtask "<the change you want>"\n'
}

# sprintbias_consequence_show [INDENT] -> sprintbias_consequence_list output
# (stdin) as one short line per call for a person: "#12  <what changes>"
# ("plan 4" for a plan file), wrapped at 78 columns. The was and because
# parts stay in the file; the Change one line drops (the caller says it).
sprintbias_consequence_show() {
    awk -v ind="${1:-  }" '
        /^Change one:/ { next }
        {
            path = $0; sub(/: Consequence: .*/, "", path)
            what = $0; sub(/^[^:]*: Consequence: /, "", what)
            k = index(what, ", was "); if (k > 0) what = substr(what, 1, k - 1)
            b = path; sub(/.*\//, "", b); id = b; sub(/-.*/, "", id)
            lab = (path ~ /(^|\/)plans\//) ? "plan " id : "#" id
            out = ind sprintf("%-8s", lab); col = length(out); first = 1
            nw = split(what, w, " ")
            for (i = 1; i <= nw; i++) {
                if (!first && col + 1 + length(w[i]) > 78) { print out; out = ind sprintf("%-8s", "") w[i]; col = length(out); continue }
                out = out (first ? "" : " ") w[i]; col += (first ? 0 : 1) + length(w[i]); first = 0
            }
            print out
        }'
}

# sprintbias_assume_rule -> the finishing rule, one string for every mode:
# decide and record, ask only goal questions in a live conversation, keep
# blocked/ for work that cannot start. Spliced by work (exec + emit), the gate,
# plan think and crew: the places that make best-practice calls. The chat
# sessions (chat, chat plan, the sprint walk) leave it out: chat is where
# questions get dug into with the person. Fast mode adds sprintbias_fast_rules.
sprintbias_assume_rule() {
    cat <<'EOF'
Finish the work:
- Decide each open call by best practice, good security, elegant code and the
  best UX. Record each call as one bullet in the file you work on (a task's
  ## Notes before work, its ### Decided under ## Completed during work, a
  plan's ## Decided section):
  - Decided: X, because Y
  The person sees every call at the end and changes one with
  ./sprint.sh newtask "<the change you want>".
  Decide and build each design choice inside the example's class (a rounding
  rule, a format, a limit). A scope-out names its task: - Decided: X is out of scope, because Y; filed as #N
EOF
    sprintbias_consequence_rule
    cat <<'EOF'
- A check only a person can make (real hardware, a live device or account,
  look and feel) goes under ## Signoff (human); build to the most reasonable
  assumption, prove what a test can reach (simulate, stub, fake it), and land.
  Name that assumption under ### Assumptions in ## Completed. Both gather into
  the plan's one human test.
- Ask the person only in a live conversation, and only when the answer changes
  the goal or the result: yes/no, or 1/2/3 with one marked (suggested). Go on
  with the suggested option meanwhile. Without a conversation, decide.
- blocked/ is for work with no reasonable reading. Missing access: build to a stub, land, and file
  the person's step as an **Owner**: human task; it holds work only with a **Safety hold**: <why> line.
- A tool or process idea becomes ./sprint.sh newtask "…"; then back to the goal.
- Commit, push, release, promote --accept and promote plan:N stay the person's.
EOF
}

# Print the bullets under '### Doc follow-ups' in FILE (one per line, "- "
# kept, "* " and "+ " filed as "- ", CRLF read as LF; a "- None" bullet
# is skipped). The list ends at the next heading or at the first
# margin line that is not a bullet (a bold field such as **Breaker**:, a
# paragraph); blank lines and indented continuation lines keep it going.
# Nothing when absent.
sprintbias_doc_followups() {
    local f="$1"
    [ -f "$f" ] || return 0
    awk '
        { sub(/\r$/, "") }
        /^#+ / { in_f = ($0 ~ /^### Doc follow-ups[[:space:]]*$/); next }
        !in_f || /^[[:space:]]*$/ || /^[ \t]/ { next }
        /^[-*+] / { sub(/^[-*+] /, "- "); if ($0 !~ /^- *None([^[:alnum:]]|$)/) print; next }
        { in_f = 0 }
    ' "$f"
}

# Collect every Doc follow-up from finished tasks (review/ + done/) into ONE
# open backlog task, so doc gaps become work instead of dying in done/. The
# tracker is found by its marker; a new one is created (via create-task.sh)
# only when no tracker is waiting in backlog/. Each line carries its source
# task id and is filed once — trackers in any folder count as already filed —
# so this is safe to run at the start and end of every work and promote.
# Prints one summary line when it filed anything. Best-effort: never fails.
SPRINTBIAS_DOC_FOLLOWUPS_MARKER="<!-- sb:doc-followups -->"
sprintbias_file_doc_followups() {
    local marker="$SPRINTBIAS_DOC_FOLLOWUPS_MARKER" f id line item new=() trackers tracker=""
    local scripts_dir="$_SPRINTBIAS_LIB_DIR/scripts"
    trackers=$(grep -lF -- "$marker" docs/tasks/*/*.md 2>/dev/null || true)
    for f in $(grep -l '^### Doc follow-ups' docs/tasks/review/*.md docs/tasks/done/*.md 2>/dev/null || true); do
        grep -qF -- "$marker" "$f" && continue
        id=$(basename "$f" | grep -oE '^[0-9]+' || true)
        while IFS= read -r line; do
            [ -z "$line" ] && continue
            item="- [ ] ${line#- } (from #${id:-?})"
            # Filed already when a tracker bullet holds "<text>" and
            # "(from #N)", whatever its checkbox, strike (~~), or a note added
            # around the text. The closing paren keeps #7 from matching #77.
            if [ -n "$trackers" ] && printf '%s\n' "$trackers" \
                | SB_FU_TEXT="${line#- }" SB_FU_FROM="(from #${id:-?})" xargs awk '
                    BEGIN { t = ENVIRON["SB_FU_TEXT"]; gsub(/~~/, "", t); fr = ENVIRON["SB_FU_FROM"] }
                    /^- / { l = $0; gsub(/~~/, "", l)
                            if (index(l, t) && index(l, fr)) { found = 1; exit } }
                    END { exit !found }' 2>/dev/null; then
                continue
            fi
            new+=("$item")
        done <<< "$(sprintbias_doc_followups "$f")"
    done
    [ ${#new[@]} -eq 0 ] && return 0

    tracker=$(printf '%s\n' "$trackers" | grep '^docs/tasks/backlog/' | head -1 || true)
    if [ -z "$tracker" ]; then
        local out
        out="$(bash "$scripts_dir/create-task.sh" "Bring project docs in step with landed work" 2>&1)" || true
        tracker="$(printf '%s\n' "$out" | grep -oE 'docs/tasks/backlog/[^ ]+\.md' | tail -1)"
        if [ -z "$tracker" ] || [ ! -f "$tracker" ]; then
            echo "▸ Could not file ${#new[@]} doc follow-up(s): task creation failed" >&2
            return 0
        fi
        awk -v m="$marker" -v dw="## $(sprintbias_done_when_heading "$tracker")" '
            /^## Problem/ { print; print ""; print "Landed work changed what project documents describe, or found gaps in"; print "them (a missing term, a moved source). Each item under ## Follow-ups names"; print "the document, what must change, and the task it came from."; print ""; skip = 1; next }
            index($0, dw) == 1 { print; print ""; print "- [ ] Every item under ## Follow-ups is resolved: the named document states"; print "      the current facts, or the item is struck with a one-line reason."; print "- [ ] Project-map items are settled: `./sprint.sh profile check` is clean."; print ""; skip = 1; next }
            /^## / { skip = 0 }
            skip { next }
            { print }
            END { print ""; print m; print "## Follow-ups"; print "" }
        ' "$tracker" > "$tracker.tmp" && mv "$tracker.tmp" "$tracker"
    fi
    printf '%s\n' "${new[@]}" >> "$tracker"
    local tid
    tid=$(basename "$tracker" | grep -oE '^[0-9]+' || true)
    echo "▸ Filed ${#new[@]} doc follow-up(s) into task #${tid:-?} ($tracker)"
    echo "    Docs to bring in step with this work. When you're ready:"
    echo "    → ./sprint.sh work ${tid:-$tracker}"
    return 0
}

# sprintbias_grounding_missing FILE — the ## Grounding lines FILE lacks, on
# one line, comma-separated (**Sources:**, **Standards:**, **Terms:**,
# **Conflicts:**), or "## Grounding" when the section is missing. Nothing when
# all four are there. Reads CRLF files; a line under another ## heading does
# not count, nor does a fenced example. The gate resumes once on a gap, then warns.
sprintbias_grounding_missing() {
    [ -f "$1" ] || return 0
    awk "$SPRINTBIAS_AWK_FENCE"'
        { sub(/\r$/, "") }
        sb_fence($0, fence) { fence = !fence; next }
        fence { next }
        /^## / { in_g = ($0 ~ /^## Grounding[[:space:]]*$/); if (in_g) seen = 1; next }
        in_g && match($0, /^\*\*(Sources|Standards|Terms|Conflicts):\*\*/) { have[substr($0, 3, RLENGTH - 5)] = 1 }
        END {
            if (!seen) { print "## Grounding"; exit }
            n = split("Sources Standards Terms Conflicts", k, " "); out = ""
            for (i = 1; i <= n; i++) if (!(k[i] in have)) out = out (out == "" ? "" : ", ") "**" k[i] ":**"
            if (out != "") print out
        }
    ' "$1"
}

# Print the conflict bullets recorded under ## Grounding → **Conflicts:** in
# FILE (one per line, leading "- " kept). Nothing when absent or "None found."
# Fenced examples are skipped.
sprintbias_grounding_conflicts() {
    local f="$1"
    [ -f "$f" ] || return 0
    awk "$SPRINTBIAS_AWK_FENCE"'
        sb_fence($0, fence) { fence = !fence; next }
        fence { next }
        /^## / { in_g = ($0 ~ /^## Grounding[[:space:]]*$/); in_c = 0; next }
        in_g && /^\*\*Conflicts:\*\*/ { in_c = 1; next }
        in_g && /^\*\*[A-Za-z ]+:\*\*/ { in_c = 0; next }
        in_c && /^- / { if ($0 !~ /^- *None/) print }
    ' "$f"
}

# The map method, one source for every command that writes the map (profile,
# and crew setup when the project has none): the scan, the format, the rules.
# Each caller adds its own session rules (profile confirms, crew setup decides).
# Run from the project root so the stamp names its HEAD.
sprintbias_map_checked_line() {
    local line head
    line="**Checked:** $(date +%Y-%m-%d)"
    head="$(git rev-parse --short HEAD 2>/dev/null || true)"
    [ -n "$head" ] && line="$line @ $head"
    printf '%s\n' "$line"
}

sprintbias_map_scan() {
    cat <<'EOF'
Start by scanning the project to auto-detect what you can:
- Stack: file extensions, manifests (package.json, Cargo.toml, go.mod,
  pyproject.toml, Gemfile, pom.xml, …), linters/formatters (.eslintrc,
  .prettierrc, rustfmt.toml, .editorconfig, …), test configs and test folders,
  a few source files for error handling and patterns.
- Code: the top-level layout — what lives where, and where new code goes.
- Commands: how to run, test, lint, and build (manifest scripts, Makefile,
  justfile, README, CI steps). The full test command is also TEST_SUITE in
  docs/sprintbias/config (run once at plan sign-off); note when the two differ.
- Sources of truth: documents that hold authority — README, CONTRIBUTING,
  architecture notes, decision records (docs/adr, decisions/), glossary /
  lexicon / taxonomy files, API specs (openapi, graphql schema, proto), design
  system docs, SECURITY.md, style guides. Include the instruction files the
  project owns (CLAUDE.md, AGENTS.md, .cursorrules, …) as sources, read-only.
  Note the documents that hold the project's rules: how it builds (the rules
  every change keeps: tenant isolation, money that must balance, records never
  edited), how it tests, and how it audits work before review and release.
- Environments: local setup (docker-compose, devcontainer, .env.example —
  variable NAMES only), CI (.github/workflows, .gitlab-ci.yml, …), and deploy
  (deploy workflows, Dockerfile, IaC such as *.tf, platform config such as
  vercel.json / fly.toml / Procfile) with who may deploy.
EOF
}

# The output format and the shared rules; $1 is the **Checked:** line. Ends on
# a RULES list callers may extend with their own "- …" lines.
sprintbias_map_format() {
    local checked="$1"
    cat <<EOF
OUTPUT FORMAT — one screen, these sections, one line per field. Every path in
backticks. Leave out a field the project does not have; add a line under
Sources of truth for any other authority document you confirm.
\`\`\`
# Project Profile

**Language:** ...
**Framework:** ...
**Tests:** ...
**Style:** ...
**Error handling:** ...
**Patterns:** ...

## Code
**Structure:** \`src/\` app code · \`lib/\` shared · ...
**New code goes:** ...

## Commands
**Run:** \`...\`
**Test:** \`...\` — the full suite; set the same command as TEST_SUITE in \`docs/sprintbias/config\`
**Lint:** \`...\`
**Build:** \`...\`

## Sources of truth
**Glossary:** \`docs/GLOSSARY.md\` — terms and their meanings (lexicon / taxonomy)
**Architecture:** \`...\` — ...
**Decisions:** \`...\` — ...
**API:** \`...\` — ...
**Security:** \`...\` — ...
**Instructions:** \`CLAUDE.md\` — agent instructions the project owns

## Policy
**Build:** \`docs/guides/build.md\` — how we build: rules every change keeps
**Test:** \`docs/guides/test.md\` — how we prove work
**Audit:** \`docs/guides/audit.md\` — what is checked before review and release

## Environments
**Local:** \`...\` — ...
**CI:** \`...\` — ...
**Deploy:** \`...\` — who may deploy (default: human-owned)

## Known edges
- <class>: <the concrete case that broke> (#id)

$checked
\`\`\`

RULES:
- Pointers and one-line facts only; never copy a document's content into the map.
- ## Policy: **Build:**, **Test:** and **Audit:** point at the project's own
  docs that already hold those rules (the framework's docs/sprintbias/guides/
  ones load anyway); leave a line out when no doc holds them, and the section
  when none does. Rules never go under ## Known edges. When the rules are one
  section of a larger file, name it after the path:
  \`CLAUDE.md\` (## Rules), never \`CLAUDE.md#rules\`.
- ## Known edges: cases that broke before (promote --reject adds them; agents
  test those their change touches). Keep its cases on update, merging lines
  of one class, at ~15 lines. Leave the section out when there are none.
- Record variable NAMES, never secret values. Do not open .env files that hold real values.
- End the file with exactly this line: $checked
EOF
}

# sprintbias_dead_pointers — repo paths cited in the files agents are told to
# read (docs/crew/*.md and the map's Policy docs) that do not exist, one
# "path (citing file)" line each. A token counts as a repo path when it holds
# a / and its first segment is a folder at the project root, so names relative
# to another folder (help/x.md) pass; a ../ link resolves from its file.
# Section, anchor and line-ref suffixes, a leading @ and edge punctuation are
# stripped; placeholders, globs, URLs, fenced examples, HTML comments (sb:hint
# examples) and lines marked (new) are skipped. Run from the project root; no AI.
sprintbias_dead_pointers() {
    local files=() f ph doc p src
    for f in docs/crew/*.md; do
        [ -f "$f" ] && [ "${f##*/}" != ".TEMPLATE-crew.md" ] && files+=("$f")
    done
    for ph in build test audit; do
        doc="$(sprintbias_policy_doc "$ph")" || continue
        doc="${doc#\`}"; doc="${doc%%\`*}"
        [ -f "$doc" ] && files+=("$doc")
    done
    [ ${#files[@]} -gt 0 ] || return 0
    awk "$SPRINTBIAS_AWK_FENCE"'
        FNR == 1 { fence = 0; cmt = 0 }
        { sub(/\r$/, "") }
        !cmt && sb_fence($0, fence) { fence = !fence; next }
        fence || index($0, "(new)") { next }
        { line = ""; rest = $0
          while (rest != "") {
            if (cmt) { k = index(rest, "-->"); if (!k) { rest = ""; break }; cmt = 0; rest = substr(rest, k + 3) }
            else { k = index(rest, "<!--"); if (!k) { line = line rest; break }; line = line substr(rest, 1, k - 1) " "; cmt = 1; rest = substr(rest, k + 4) }
          }
          gsub(/\]\(/, " ", line); gsub(/[`,]/, " ", line)
          n = split(line, tok, /[ \t]+/)
          for (i = 1; i <= n; i++) {
            t = tok[i]
            sub(/^[("'\''*@]+/, "", t); sub(/[)\],.:;!?"'\''*]+$/, "", t)
            sub(/^\.\//, "", t)
            if (t !~ /\// || t ~ /^\// || t ~ /[<>{}\[\]*$~]/ || t ~ /:\/\// \
                || index(t, "...") || index(t, "…") || t ~ /^path\/to\//) continue
            sub(/#.*/, "", t); sub(/(:[0-9][0-9-]*)+$/, "", t); sub(/[)\],.:;]+$/, "", t)
            if (t != "" && t !~ /^-/) print t "\t" FILENAME
          } }
    ' "${files[@]}" | sort -u | while IFS=$'\t' read -r p src; do
        case "$p" in
            ../*) f="${src%/*}"; [ "$f" = "$src" ] && f=.  # a root file's folder is .
                  f="$f/$p" ;;  # a link relative to its citing file
            */*) [ -d "${p%%/*}" ] || continue; f="$p" ;;
            *) continue ;;
        esac
        [ -e "${f%/}" ] || printf '%s (%s)\n' "$p" "$src"
    done
}

# Deterministic health check of the project map (no AI). Prints one line per
# problem to stdout and returns 1; prints nothing and returns 0 when current.
# Checks: the map exists, every path it lists exists, and nothing it tracks
# (listed paths, manifests, CI/deploy files, new top-level docs) changed since
# its **Checked:** stamp. Callers that only want a nudge: `… >&2 || true`.
sprintbias_profile_check() {
    local map="$SPRINTBIAS_PROJECT_MAP" issues=0 p missing=()
    if [ ! -f "$map" ]; then
        echo "▸ No project map yet — run ./sprint.sh profile so agents know where your sources of truth live."
        return 1
    fi

    # ## Known edges (lines appended by promote --reject) is read on every task:
    # past ~15 lines, ask for a prune.
    local edges
    edges=$(awk '/^## / { in_k = ($0 ~ /^## Known edges/); next } in_k && /^- / { n++ } END { print n + 0 }' "$map")
    if [ "$edges" -gt 15 ]; then
        echo "▸ Project map has $edges ## Known edges lines (keep ~15) — merge cases of one class, drop ones a test now covers: ./sprint.sh profile"
        issues=1
    fi

    # A map from before ## Policy: its **Invariants:** line still reads as
    # Build (sprintbias_policy_doc); ask for the refresh that moves it.
    if tr -d '\r' < "$map" | grep -qE '^([-*] +)?\*\*Invariants:\*\*' \
       && ! tr -d '\r' < "$map" | awk '/^## / { in_p = ($0 ~ /^## Policy[ \t]*$/); next } in_p && /^([-*] +)?\*\*Build:\*\*/ { f = 1 } END { exit !f }'; then
        echo "▸ Project map uses **Invariants:** — it now reads as ## Policy **Build:**; move it there: ./sprint.sh profile"
        issues=1
    fi

    # Listed paths: backticked, space-free tokens outside ## Commands and
    # ## Known edges, each tagged with its section. Every path must exist; only paths outside
    # ## Code are tracked for change (code folders change on every task).
    local tagged paths tracked
    tagged=$(awk '
        /^## / { sec = $0; next }
        sec ~ /^## (Commands|Known edges)/ || /^\*\*Checked:\*\*/ { next }
        { t = (sec ~ /^## Code/) ? "code" : "src"
          while (match($0, /`[^` ]+`/)) {
              p = substr($0, RSTART + 1, RLENGTH - 2); $0 = substr($0, RSTART + RLENGTH)
              sub(/#.*/, "", p)  # CLAUDE.md#rules names CLAUDE.md
              if (p != "") print t "\t" p } }
    ' "$map" | grep -vE $'\t''([*<>$]|-|https?:)' || true)
    paths=$(printf '%s\n' "$tagged" | cut -f2 | sed '/^$/d' | sort -u)
    tracked=$(printf '%s\n' "$tagged" | awk -F'\t' '$1 == "src" { print $2 }' | sort -u)
    while IFS= read -r p; do
        [ -z "$p" ] && continue
        [ -e "${p%/}" ] || missing+=("$p")
    done <<< "$paths"
    if [ ${#missing[@]} -gt 0 ]; then
        echo "▸ Project map lists ${#missing[@]} path(s) that no longer exist: ${missing[*]} — refresh: ./sprint.sh profile"
        issues=1
    fi

    # Pointers inside the files agents are told to read (crew files, Policy
    # docs). A missing Policy doc itself is the listed-path line above.
    local dead
    dead="$(sprintbias_dead_pointers)"
    if [ -n "$dead" ]; then
        echo "▸ $(printf '%s\n' "$dead" | wc -l | tr -d ' ') pointer(s) lead nowhere: $(printf '%s\n' "$dead" | awk 'NR <= 4 { s = s (NR > 1 ? ", " : "") $0 } NR == 5 { s = s ", …" } END { print s }') — fix the file or refresh: ./sprint.sh profile"
        issues=1
    fi

    local stamp sha date
    stamp=$(grep -m1 '^\*\*Checked:\*\*' "$map" || true)
    if [ -z "$stamp" ]; then
        echo "▸ Project map has no **Checked:** stamp — refresh: ./sprint.sh profile"
        return 1
    fi
    date=$(printf '%s' "$stamp" | grep -oE '[0-9]{4}-[0-9]{2}-[0-9]{2}' | head -1 || true)
    sha=$(printf '%s' "$stamp" | sed -n 's/.*@ *\([0-9a-fA-F]\{4,40\}\).*/\1/p')
    if [ -n "$sha" ] && git rev-parse --git-dir >/dev/null 2>&1 \
       && git cat-file -e "${sha}^{commit}" 2>/dev/null; then
        local changed added rel=() f l
        changed=$(git diff --name-only "$sha" -- 2>/dev/null || true)
        added=$( { git diff --name-only --diff-filter=A "$sha" -- 2>/dev/null; \
                   git ls-files --others --exclude-standard 2>/dev/null; } || true)
        while IFS= read -r f; do
            [ -z "$f" ] && continue
            [ "$f" = "${map#./}" ] && continue
            case "${f##*/}" in
                package.json|Cargo.toml|go.mod|pyproject.toml|Gemfile|pom.xml|build.gradle*|composer.json|requirements*.txt|Makefile|Dockerfile*|docker-compose*|compose.y*ml|*.tf)
                    rel+=("$f"); continue ;;
            esac
            case "$f" in .github/workflows/*|.gitlab-ci.yml|.circleci/*) rel+=("$f"); continue ;; esac
            while IFS= read -r l; do
                [ -z "$l" ] && continue
                l="${l%/}"
                if [ "$f" = "$l" ] || [ "${f#"$l"/}" != "$f" ]; then rel+=("$f"); break; fi
            done <<< "$tracked"
        done <<< "$changed"
        while IFS= read -r f; do
            # the map itself sits at docs/project.md, a top-level doc
            [ "$f" = "${map#./}" ] && continue
            case "$f" in [!/]*.md) [ "${f%/*}" = "$f" ] && rel+=("$f") ;; esac
            case "$f" in docs/[!/]*.md) [ "${f#docs/*/}" = "$f" ] && rel+=("$f") ;; esac
        done <<< "$added"
        if [ ${#rel[@]} -gt 0 ]; then
            local uniq shown n
            uniq=$(printf '%s\n' "${rel[@]}" | sort -u)
            n=$(printf '%s\n' "$uniq" | wc -l | tr -d ' ')
            shown=$(printf '%s\n' "$uniq" | head -4 | paste -sd, - | sed 's/,/, /g')
            [ "$n" -gt 4 ] && shown="$shown, …"
            echo "▸ Project map may be out of date — $n file(s) it tracks changed since ${date:-its last check} ($shown) — refresh: ./sprint.sh profile"
            issues=1
        fi
    fi
    return "$issues"
}

# Load the shared Conversation Method (docs/sprintbias/ai/conversation.md) for
# injection into interactive chat prompts. Prints the file body on stdout.
# Loud-fails (message on stderr, return 1) if the file is missing — callers that
# need the method must not continue without it. Walk-agnostic: same text for
# chat <id>, chat-sprint, and (later) chat plan.
sprintbias_conversation_method() {
    local f="$_SPRINTBIAS_LIB_DIR/ai/conversation.md"
    if [ ! -f "$f" ]; then
        echo -e "${RED}ERROR: Conversation Method missing: $f${NC}" >&2
        echo "Expected docs/sprintbias/ai/conversation.md (shipped with SprintBias)." >&2
        return 1
    fi
    cat "$f"
}

# Question checklist for a chat subject (task-<id>, plan-<id>, …): the goal
# questions for the user, raised one at a time (ai/conversation.md → Many decisions). One path, named
# once, so the writer and the walker cannot drift. plan think writes the plan
# checklist; chat plan works it.
sprintbias_discuss_file() {
    printf 'docs/tmp/%s_discuss.md' "$1"
}
sprintbias_plan_discuss_file() {
    sprintbias_discuss_file "plan-$1"
}

# Count open items in a decision checklist: unchecked `- [ ]` lines, nested
# follow-ups included. Prints 0 when the file is absent.
sprintbias_discuss_open_count() {
    local f="$1" n=0
    [ -f "$f" ] && n=$(grep -cE '^[[:space:]]*- \[ \]' "$f" || true)
    printf '%s' "${n:-0}"
}

# Prompt line naming a session's decision checklist. With open items left from an
# earlier session it says resume there first; otherwise it names the file to
# list into when two or more decisions come up.
sprintbias_checklist_line() {
    local f n
    f="$(sprintbias_discuss_file "$1")"
    n="$(sprintbias_discuss_open_count "$f")"
    if [ "$n" -gt 0 ]; then
        printf '\nDECISION CHECKLIST: %s holds %s unchecked item(s) from an earlier session. Say so in one line, then run the work loop from the first unchecked line before anything else.' "$f" "$n"
    else
        printf '\nDECISION CHECKLIST: %s — when you hold two or more decisions for the user, write them here as a checklist and run the work loop (Conversation Method → Many decisions).' "$f"
    fi
}

# ── Shared walkthrough: dependent in next/ held on an undefined task in blocked/ ──
# Lexicon: <D> is DEPENDENT (on hold) — not blocked. <B> is BLOCKED (cannot
# start: no reasonable reading, or access or credentials the person holds). The executor HOLDS <D> until every Depends-on
# prerequisite leaves blocked/ and lands (review/ with proof, or done/). Both the no-id
# sprint walk (chat-sprint.sh) and the folder walk (chat next) surface this
# edge the same way. Written once here so neither reimplements — and drifts
# from — the other.
#
# Emits the prompt block that tells the conversational layer how to walk ONE such
# edge: present the two real paths as a choice, action Path B (demote) inline,
# hand Path A (define the dependency) off to chat's fresh-context chain, and gate
# the drop path behind an on-the-spot edge audit. Path A's hand-off mirrors
# chat.sh's own emit-vs-exec split: an emit-mode orchestration-capable session
# (claude-code / grok-build) can spawn a fresh subagent; every other environment
# prints the command to run in a fresh window. Always returns 0 so it is safe
# in `x=$(sprintbias_next_blocked_resolution)`.
sprintbias_next_blocked_resolution() {
    local path_a
    if [ "$(sprintbias_ai_mode)" = "emit" ] && sprintbias_orchestration_capable; then
        path_a="Hand it to a fresh context; resolve nothing inline. $(sprintbias_subagent_spawn_phrase "the most-upstream dependency still in blocked/ (the one whose own **Depends on** has no blocked deps left; lowest id breaks ties)" chain). Its whole instruction: 'Run ./sprint.sh chat <dep-id> and carry that task as far toward READY as you can: read any *Context from chat* note in its file, refine it, decide each open question by the finishing rule, write the pick into the body as - Decided: X, because Y, and report those calls back.' Tell the user in one line which task the fresh agent picked up."
    else
        path_a="Hand it off; resolve nothing inline. Give the user the command to run in a fresh window:  ./sprint.sh chat <dep-id>  (the most-upstream dependency still in blocked/). Each session stays small that way."
    fi
    printf '%s' "─── DEPENDENT ON HOLD: <D> in next/ depends on <B> in blocked/ ───
<D> is dependent (waiting on its prerequisite), not blocked; <B> is blocked (cannot start yet). work holds <D> in next/ until every **Depends on** prerequisite has landed (review/ with a **Proof**: line) or is in done/. Close the loop: pick the path best practice supports (A when the dependency is real and still needed, B when <D> should leave the sprint), say which and why in one line, and act; the user can redirect with one keystroke.

PATH A — resolve <B> (the dependency is real and still needed):
${path_a}
chat <B> re-enters the sprint through the shared gate (bash docs/sprintbias/scripts/promote-to-sprint.sh <B-file>): READY goes to next/ and releases <D>; still unable to start stays in blocked/.

PATH B — move <D> back to backlog/ (pull it out of the sprint), inline:
  git mv docs/tasks/next/<D-file> docs/tasks/backlog/<D-file> || mv docs/tasks/next/<D-file> docs/tasks/backlog/<D-file>
Other next/ tasks that depend on <B> are already separate findings in this list (same blocked id <B>); name them and offer A or B for each. Say 'the sprint no longer holds work waiting on <B>' only when none remain.

DROP THE EDGE — only for a stale or spurious dependency, and only after a quick read-only audit: read what <D>'s Problem and Done when need from <B>, and check whether that need is already met elsewhere or gone. Only then remove <B> from <D>'s **Depends on** line. A need that still stands is a real dependency: take A or B."
}

# Resolve a task file by numeric ID. Prints "path<TAB>stage-dir" on success.
# Default search order matches the task lifecycle (open stages only).
sprintbias_find_task() {
    local id="$1"; shift
    local dirs=("$@")
    if [ ${#dirs[@]} -eq 0 ]; then
        dirs=(docs/tasks/blocked docs/tasks/backlog docs/tasks/next docs/tasks/doing)
    fi
    local dir match
    for dir in "${dirs[@]}"; do
        match=$(find "$dir" -maxdepth 1 -name "${id}-*.md" 2>/dev/null | head -1) || true
        if [ -n "$match" ]; then
            printf '%s\t%s' "$match" "$dir"
            return 0
        fi
    done
    return 1
}

# The task lifecycle folders, in order. One source of truth for every script
# that iterates stages (search, validate, check-alignment, sync, chat-sprint…).
# shellcheck disable=SC2034
SPRINTBIAS_STAGES=(backlog next doing blocked review "done")

# ── The per-run task index (read-only views) ─────────────────────────
# plan check and status read every member's folder and a few header fields
# many times over. sprintbias_task_index_build reads the task folders once
# (bash globs) and the fields once (one awk over every file) into sparse
# arrays keyed by task id, so each later lookup is pure bash. Only the
# read-only views build it, in the parent shell before any $(...) (a
# subshell's index dies with it); scripts that move files never do.
# Antifragile: a lookup whose id is not indexed, or whose indexed file has
# moved, rescans the folders with find before reading missing, and a cached
# field is used only while the file still sits at its indexed path.
# Sourcing lib.sh clears the index, so nothing inherited from the
# environment is ever trusted; it is never exported.
unset SPRINTBIAS_TASK_INDEXED SPRINTBIAS_IDX_PATH SPRINTBIAS_IDX_OWNER \
    SPRINTBIAS_IDX_HELD SPRINTBIAS_IDX_FIXES SPRINTBIAS_IDX_REWORKED \
    SPRINTBIAS_IDX_CREW SPRINTBIAS_IDX_PROOF SPRINTBIAS_IDX_RESULT \
    SPRINTBIAS_IDX_FIX_PAIRS

# sprintbias_task_index_build -> fill the index from docs/tasks/. Stage
# precedence matches the scan: the first SPRINTBIAS_STAGES folder holding an
# id wins. Header fields follow sprintbias_meta_value (first match anywhere,
# stored with a leading '=' when present), the proof flag follows
# sprintbias_has_proof and the result sprintbias_outcome_result. Also
# collects SPRINTBIAS_IDX_FIX_PAIRS, "FIX_ID TARGET_ID" per open task
# carrying **Fixes**: #N, for sprintbias_plan_open_fixes.
sprintbias_task_index_build() {
    local stage f b id files=() us o h x r c p res target
    unset SPRINTBIAS_IDX_PATH SPRINTBIAS_IDX_OWNER SPRINTBIAS_IDX_HELD \
        SPRINTBIAS_IDX_FIXES SPRINTBIAS_IDX_REWORKED SPRINTBIAS_IDX_CREW \
        SPRINTBIAS_IDX_PROOF SPRINTBIAS_IDX_RESULT
    SPRINTBIAS_IDX_PATH=(); SPRINTBIAS_IDX_FIX_PAIRS=""
    # Every file the open-fix scan reads ([0-9]*.md in the open folders) goes
    # to awk in scan order; only a canonical id's first file is indexed. A
    # padded id or a twin still yields its fix pair, as the scan does.
    for stage in "${SPRINTBIAS_STAGES[@]}"; do
        for f in "docs/tasks/$stage"/[0-9]*.md; do
            [ -f "$f" ] || continue
            b="${f##*/}"; id="${b%%-*}"
            if [[ "$b" == *-*.md && "$id" =~ ^([1-9][0-9]{0,17}|0)$ ]] \
                && [ -z "${SPRINTBIAS_IDX_PATH[$id]:-}" ]; then
                SPRINTBIAS_IDX_PATH[$id]="$f"
            else
                case "$stage" in backlog|next|doing|blocked) ;; *) continue ;; esac
            fi
            files+=("$f")
        done
    done
    us=$'\037'
    if [ ${#files[@]} -gt 0 ]; then
        while IFS="$us" read -r f o h x r c p res; do
            [ -n "$f" ] || continue
            b="${f##*/}"; id="${b%%-*}"
            case "$f" in docs/tasks/backlog/*|docs/tasks/next/*|docs/tasks/doing/*|docs/tasks/blocked/*)
                if [[ "$x" =~ [0-9]+ ]]; then
                    target="${BASH_REMATCH[0]}"
                    SPRINTBIAS_IDX_FIX_PAIRS="$SPRINTBIAS_IDX_FIX_PAIRS$id $target"$'\n'
                fi ;;
            esac
            [[ "$id" =~ ^([1-9][0-9]{0,17}|0)$ ]] && [ "${SPRINTBIAS_IDX_PATH[$id]:-}" = "$f" ] || continue
            # Fields are cached only for a file awk emitted (PROOF marks it):
            # one awk could not open (moved mid-build, unreadable) reads live.
            SPRINTBIAS_IDX_OWNER[$id]="$o"; SPRINTBIAS_IDX_HELD[$id]="$h"
            SPRINTBIAS_IDX_FIXES[$id]="$x"; SPRINTBIAS_IDX_REWORKED[$id]="$r"
            SPRINTBIAS_IDX_CREW[$id]="$c"; SPRINTBIAS_IDX_PROOF[$id]="$p"
            SPRINTBIAS_IDX_RESULT[$id]="$res"
        # LC_ALL=C: every label matched is ASCII, and a stray non-UTF-8 byte
        # (a Latin-1 title) makes a UTF-8 awk abort, losing every later file.
        # xargs: one awk at any normal size, more batches only past ARG_MAX
        # (done/ grows forever); one argv holding every file fails outright.
        done < <(printf '%s\0' "${files[@]}" | LC_ALL=C xargs -0 awk -v US="$us" "$SPRINTBIAS_AWK_FENCE$SPRINTBIAS_AWK_PROOF"'
            # A file that cannot be opened (moved since the glob, unreadable)
            # is dropped up front: some awks abort on it, losing every later file.
            BEGIN { for (i = 1; i < ARGC; i++) if ((getline _l < ARGV[i]) < 0) delete ARGV[i]; else close(ARGV[i]) }
            function flush() {
                if (fn != "") print fn US m["owner"] US m["held"] US m["fixes"] US m["reworked"] US m["crew"] US proof US res
            }
            FNR == 1 { flush(); fn = FILENAME; split("", m); fence = 0; inc = 0; proof = 0; cap = 0; res = ""; gotres = 0 }
            {
                raw = $0; low = tolower(raw)
                # Header fields, as sprintbias_meta_value reads them.
                if (low ~ /^[[:space:]]*\*\*(owner|held|fixes|reworked|crew)(\*\*[[:space:]]*:|:\*\*)/) {
                    k = low; sub(/^[[:space:]]*\*\*/, "", k); sub(/[*:].*$/, "", k)
                    if (!(k in m)) { v = raw; gsub(/\r/, "", v); sub(/^[^:]*:(\*\*)?[[:space:]]*/, "", v); m[k] = "=" v }
                }
                # The ## Outcome **Result**:, as sprintbias_outcome_field reads it.
                if (raw ~ /^## Outcome[[:space:]\r]*$/) cap = 1
                else {
                    if (cap && raw ~ /^## /) cap = 0
                    if (cap && !gotres && index(raw, "**Result**:") == 1) {
                        v = substr(raw, 12); gsub(/[[:space:]]/, "", v); res = tolower(v); gotres = 1
                    }
                }
                # The proof line, as sprintbias_has_proof reads it.
                if (sb_fence(raw, fence)) fence = !fence
                else if (!fence && !proof) {
                    if (raw ~ /^## Completed[[:space:]]*$/) inc = 1
                    else if (inc && sb_proof(raw)) proof = 1
                }
            }
            END { flush() }' 2>/dev/null)
    fi
    SPRINTBIAS_TASK_INDEXED=1
}

# _sprintbias_idx_has FILE -> 0 when the index holds FILE at its indexed path
# (sets _sb_id), so its cached fields may be read.
_sprintbias_idx_has() {
    [ -n "${SPRINTBIAS_TASK_INDEXED:-}" ] || return 1
    local b="${1##*/}"
    _sb_id="${b%%-*}"
    [[ "$_sb_id" =~ ^([1-9][0-9]{0,17}|0)$ ]] || return 1
    [ "${SPRINTBIAS_IDX_PATH[$_sb_id]:-}" = "$1" ] && [ -n "${SPRINTBIAS_IDX_PROOF[$_sb_id]:-}" ] && [ -f "$1" ]
}

# _sprintbias_locate ID -> 0 and sets _sb_loc to the task file's path, or 1
# when no lifecycle folder holds it. No subshell. The index answers when it
# holds the id and the file is still there; else one find over the folders in
# SPRINTBIAS_STAGES order (the first folder listed wins).
_sprintbias_locate() {
    local id="$1" p="" s dirs=()
    _sb_loc=""
    if [ -n "${SPRINTBIAS_TASK_INDEXED:-}" ] && [[ "$id" =~ ^([1-9][0-9]{0,17}|0)$ ]]; then
        p="${SPRINTBIAS_IDX_PATH[$id]:-}"
        if [ -n "$p" ] && [ -f "$p" ]; then _sb_loc="$p"; return 0; fi
    fi
    for s in "${SPRINTBIAS_STAGES[@]}"; do
        if [ -d "docs/tasks/$s" ]; then dirs+=("docs/tasks/$s"); fi
    done
    [ ${#dirs[@]} -gt 0 ] || return 1
    _sb_loc=$(find "${dirs[@]}" -maxdepth 1 -name "${id}-*.md" 2>/dev/null | head -1) || true
    # An indexed file that vanished is mid-move: one more scan catches it
    # landing in a folder this scan had already passed.
    if [ -z "$_sb_loc" ] && [ -n "$p" ]; then
        _sb_loc=$(find "${dirs[@]}" -maxdepth 1 -name "${id}-*.md" 2>/dev/null | head -1) || true
    fi
    [ -n "$_sb_loc" ]
}

# sprintbias_task_stage ID -> stage folder name (backlog|next|doing|blocked|review|done)
# or empty if no file matches. Scans every lifecycle folder.
sprintbias_task_stage() {
    _sprintbias_locate "$1" || return 1
    local s="${_sb_loc#docs/tasks/}"
    printf '%s' "${s%%/*}"
}

# sprintbias_task_path ID -> absolute-or-relative path to the task file, or empty.
sprintbias_task_path() {
    _sprintbias_locate "$1" || return 1
    printf '%s' "$_sb_loc"
}

# Timestamped log path: sprintbias_log_path gate 42-fix-thing.md
sprintbias_log_path() {
    local kind="$1" name="$2"
    printf 'docs/tmp/log-%s-%s-%s.json' "$kind" "${name%.md}" "$(date +%Y%m%d-%H%M%S)"
}

# sprintbias_run_live NAME -> 0 when the work run that last started task NAME
# (a doing/ basename) is still going, so another run must leave the task alone.
# Reads the run journals work writes (docs/tmp/run-work-*.jsonl): the newest
# task_started event for NAME names its run; that run is over when its journal
# holds a run_end event, or its "run" event's pid is gone or is no longer a
# work.sh process (a reused pid). No journal for NAME (a task left before
# journals, or moved in by hand) counts as over. With OWN_PID (a work run's own
# pid), a task that run started last counts as not held: the run's own job
# state says whether it still has the task.
sprintbias_run_live() {
    local name="$1" own="${2:-}" last j pid cmd
    last="$(grep -HF "\"event\":\"task_started\",\"task\":\"$name\"" \
        docs/tmp/run-work-*.jsonl 2>/dev/null \
        | sed -n 's/^\(.*\.jsonl\):{"ts":"\([^"]*\)".*/\2 \1/p' | sort | tail -1)" || last=""
    [ -n "$last" ] || return 1
    j="${last#* }"
    grep -q '"event":"run_end"' "$j" 2>/dev/null && return 1
    pid="$(grep -m1 '"event":"run"' "$j" 2>/dev/null \
        | sed -n 's/.*"pid":"\([0-9][0-9]*\)".*/\1/p')" || pid=""
    [ -n "$pid" ] || return 1
    [ "$pid" = "$own" ] && return 1
    kill -0 "$pid" 2>/dev/null || return 1
    cmd="$(ps -o command= -p "$pid" 2>/dev/null || true)"
    case "$cmd" in ''|*work.sh*) return 0 ;; esac
    return 1
}

# sprintbias_run_lock KIND -> one run (work, promote) owns the checkout at a
# time. Takes docs/tmp/run.lock ("PID KIND START") and exports
# SPRINTBIAS_RUN_LOCK, so commands the run starts (a worker's ./sprint.sh
# calls) pass. A second run while the holder is live stops with the holder's
# pid and kind. A lock whose pid is gone, or is no longer a work.sh or
# promote.sh process (a reused pid), is stale and is taken over.
sprintbias_run_lock() {
    local kind="$1" lock="docs/tmp/run.lock" pid k started cmd
    if [ -n "${SPRINTBIAS_RUN_LOCK:-}" ] && kill -0 "$SPRINTBIAS_RUN_LOCK" 2>/dev/null; then
        return 0
    fi
    mkdir -p docs/tmp 2>/dev/null || return 0
    if [ -f "$lock" ] && read -r pid k started < "$lock" && [ -n "${pid:-}" ] \
        && [ "$pid" != "$$" ] && kill -0 "$pid" 2>/dev/null; then
        cmd="$(ps -o command= -p "$pid" 2>/dev/null || true)"
        case "$cmd" in
            *work.sh*|*promote.sh*)
                echo "✗ A $k run (pid $pid, started $started) is live in this checkout." >&2
                echo "  Let it finish (or stop it: kill $pid), or run in a separate clone." >&2
                exit 1 ;;
        esac
    fi
    printf '%s %s %s\n' "$$" "$kind" "$(date +%H:%M:%S)" > "$lock" 2>/dev/null || true
    export SPRINTBIAS_RUN_LOCK="$$"
}

# task_id "12-fix-auth.md" (or a full path) -> "12"
task_id() {
    local b="${1##*/}"
    printf '%s' "${b%%-*}"
}

# task_title FILE -> first "# " heading, without "# " or a "Task N: " prefix.
# Guards grep so a heading-less file yields empty (not a pipefail non-zero
# that would trip set -e in `x=$(task_title f)`).
task_title() {
    { grep -m1 '^# ' "$1" 2>/dev/null || true; } | tr -d '\r' | sed 's/^# *//; s/^Task [0-9]*: *//'
}

# sprintbias_plan_title FILE -> the plan's heading without "# " or "Plan N: ",
# CR stripped. Shared by every plan listing.
sprintbias_plan_title() {
    task_title "$1" | sed 's/^Plan [0-9]*: *//'
}

# sprintbias_is_task_name NAME -> exit 0 when NAME (a basename) has the task
# file shape <id>-<slug>.md. README.md, notes.md or a bare 3.md in a task
# folder is not a task and never counts as work.
sprintbias_is_task_name() {
    [[ "$1" =~ ^[0-9]+-.+\.md$ ]]
}

# sprintbias_is_folder_doc NAME -> exit 0 when NAME (a basename) describes or
# lists its folder instead of being a work item: README.md, INDEX.md (any
# case) and the TEMPLATE / .TEMPLATE files. Every walk over a work folder skips these;
# validate flags any other name that is not a task (foo.md, 12.md).
sprintbias_is_folder_doc() {
    case "$1" in
        [Rr][Ee][Aa][Dd][Mm][Ee].md|[Ii][Nn][Dd][Ee][Xx].md|TEMPLATE*|.TEMPLATE*) return 0 ;;
    esac
    return 1
}

# sprintbias_count_tasks DIR -> how many task files (<id>-<slug>.md) sit
# directly in DIR; 0 for a missing folder.
sprintbias_count_tasks() {
    local f n=0
    for f in "$1"/*.md; do
        [ -f "$f" ] || continue
        sprintbias_is_task_name "${f##*/}" && n=$((n + 1))
    done
    printf '%s\n' "$n"
}

# sprintbias_task_summary FILE -> one sentence for a history record: the
# **Summary**: line under ## Completed; else the first sentence of the prose
# that opens ## Completed (before any ### heading or list); else empty.
# Shared by `plan done` and `history record`.
sprintbias_task_summary() {
    # The **Summary**: line is taken whole (wrapped lines joined); only the
    # prose fallback is cut to its first sentence. CRLF files read the same.
    awk '
      { sub(/\r$/, "") }
      /^## / { if (on) exit; if ($0 ~ /^## Completed[ \t]*$/) on = 1; next }
      !on { next }
      insum {
        if ($0 ~ /^[ \t]*$/ || /^#/ || /^\*\*[^*]+\*\*:/ || /^[ \t]*([-*+]|[0-9]+\.)[ \t]/) exit
        sub(/^[ \t]+/, ""); summ = summ " " $0; next
      }
      /^\*\*Summary\*\*:/ { sub(/^\*\*Summary\*\*:[ \t]*/, ""); summ = $0; found = 1; insum = 1; next }
      stop { next }
      /^###/ || /^[ \t]*([-*+]|[0-9]+\.)[ \t]/ { stop = 1; next }
      /^[ \t]*$/ { if (prose != "") stop = 1; next }
      /^\*\*[^*]+\*\*:/ || /^<!--/ { next }
      { prose = prose (prose == "" ? "" : " ") $0 }
      END { if (found) print "S" summ; else print "P" prose }' "$1" \
      | sed -E 's/^([SP])[[:space:]]+/\1/; /^P/s/([.!?])[[:space:]].*$/\1/; s/[[:space:]]+$//; s/^[SP]//'
}

# task_feature FILE -> value of the **Feature**: field (empty if absent).
# Same pipefail/set -e guard as task_title.
task_feature() {
    { grep -m1 '\*\*Feature\*\*:' "$1" 2>/dev/null || true; } | sed 's/.*\*\*Feature\*\*: *//'
}

# sprintbias_review_verdict FILE -> READY | BLOCKED | COMPLETE | "" (no verdict).
# Reads only the LAST "## Questions" section and requires the line-anchored
# bold stamp gate's review writes. A loose grep for "Status: BLOCKED"
# anywhere in the file once mis-routed a READY task to blocked/ because its
# body *quoted* the verdict vocabulary — this helper exists so no script
# ever parses the stamp loosely again.
# COMPLETE = work already in the codebase (moves to review/). Not the done/
# lifecycle folder. Legacy **Status: DONE** stamps normalize to COMPLETE.
sprintbias_review_verdict() {
    local v
    v=$(awk '/^## Questions[[:space:]]*$/{s=""; f=1} f{s=s $0 "\n"} END{printf "%s", s}' "$1" 2>/dev/null \
        | { grep -m1 -E '^\*\*Status: (READY|BLOCKED|COMPLETE|DONE)\*\*[[:space:]]*$' || true; } \
        | sed 's/\*//g; s/Status: //; s/[[:space:]]*$//')
    [ "$v" = "DONE" ] && v="COMPLETE"
    printf '%s' "$v"
}

# sprintbias_open_questions FILE -> one plain line per still-open question (stdout).
# Sources (same convention as chat-sprint / gate):
#   (a) '### Questions for the developer' under ## Questions
#   (b) a strict inline "Open questions:" label in ## Notes
# Keeps top-level list items; drops resolved/answered/decided/settled/none
# sentinels — first word after the marker, or mid-line "— resolved" / "(resolved)".
# Empty output = all questions answered (turned into body instruction). Prefer
# fold-into-body + delete over mid-line markers; markers only prevent false holds.
sprintbias_open_questions() {
    local file="$1"
    {
        awk '
            /^### Questions for the developer[[:space:]]*$/ { cap=1; next }
            cap && /^(## |### )/ { cap=0 }
            cap { print }
        ' "$file"
        awk '
            /^[#>*[:space:]]*[Oo]pen [Qq]uestions?[[:space:]:*]*$/ { cap=1; next }
            cap && (/^[[:space:]]*$/ || /^(## |### )/) { cap=0 }
            cap { print }
        ' "$file"
    } 2>/dev/null \
        | grep -E '^([-*]|[0-9]+\.)[[:space:]]' \
        | grep -viE '^([-*]|[0-9]+\.)[[:space:]]+\**(resolved|answered|decided|settled|none)\b' \
        | grep -viE '(—|–|-)[[:space:]]*\**(resolved|answered|decided|settled)\b' \
        | grep -viE '\((resolved|answered|decided|settled)\)' \
        | sed -E 's/^([-*]|[0-9]+\.)[[:space:]]*//; s/\*\*//g; s/[[:space:]]+/ /g' \
        || true
}

# sprintbias_has_open_questions FILE -> exit 0 when a question still needs an
# answer. Open questions keep the task out of work and out of next/ until each
# answer is written as body instruction and the question is deleted.
sprintbias_has_open_questions() {
    local qs
    qs="$(sprintbias_open_questions "$1")"
    [ -n "$qs" ]
}

# ── Task done-when sections ──────────────────────────────────────────
# A task proves done under '## Done when (automated)' (outcomes plus the tests
# or commands that prove them) and lists what a person checks under
# '## Signoff (human)'. Older tasks carry '## Success criteria' instead; it reads
# as Done when (automated). The heading text is a contract: every reader goes
# through these helpers, so the fallback lives in one place.
SPRINTBIAS_DONE_WHEN_HEADING="Done when (automated)"
SPRINTBIAS_SIGNOFF_HEADING="Signoff (human)"
SPRINTBIAS_DONE_WHEN_LEGACY_HEADING="Success criteria"

# sprintbias_done_when_heading FILE -> the heading text (no '## ') that holds
# FILE's automated done-when: the new heading when present, else the old one.
# With neither, prints the new heading (what a writer should create) and
# returns 1.
sprintbias_done_when_heading() {
    local f="$1"
    if grep -qE '^## Done when \(automated\)[[:space:]]*$' "$f" 2>/dev/null; then
        printf '%s' "$SPRINTBIAS_DONE_WHEN_HEADING"
    elif grep -qE '^## Success criteria[[:space:]]*$' "$f" 2>/dev/null; then
        printf '%s' "$SPRINTBIAS_DONE_WHEN_LEGACY_HEADING"
    else
        printf '%s' "$SPRINTBIAS_DONE_WHEN_HEADING"
        return 1
    fi
}

# sprintbias_done_when FILE -> body of the task's automated done-when section
# (stdout), HTML comments such as the template's sb:hint scaffold removed.
# Empty when the task has neither heading.
sprintbias_done_when() {
    local f="$1" h
    h="$(sprintbias_done_when_heading "$f")" || return 0
    awk -v h="## $h" '
        !cap {
            line = $0; sub(/[[:space:]]+$/, "", line)
            if (line == h) cap = 1
            next
        }
        /^## / { exit }
        incom { if (index($0, "-->")) incom = 0; next }
        {
            gsub(/<!--.*-->/, "")
            if (index($0, "<!--")) { sub(/<!--.*/, ""); incom = 1 }
            print
        }
    ' "$f" 2>/dev/null
}

# sprintbias_done_when_testable FILE -> exit 0 when the automated done-when
# names at least one test or command, written in backticks
# (`bash docs/tests/test-x.sh`, `npm test`). A backticked heading such as
# `## Problem` does not count. The gate keeps a task out of next/ until this holds.
sprintbias_done_when_testable() {
    sprintbias_done_when "$1" | grep -qE '`[^`#[:space:]][^`]*`'
}

# sprintbias_set_review_status FILE STATUS
# Rewrite **Status: …** in the LAST ## Questions section as its one stamp line
# (creates it if the section exists without one; drops any later stamp line).
# STATUS is READY | BLOCKED | COMPLETE.
sprintbias_set_review_status() {
    local file="$1" status="$2"
    [ -f "$file" ] || return 1
    case "$status" in
        READY|BLOCKED|COMPLETE) ;;
        *) return 1 ;;
    esac
    python3 - "$file" "$status" <<'PY' || return 1
import re, sys
path, status = sys.argv[1], sys.argv[2]
text = open(path, encoding="utf-8").read()
parts = re.split(r"(?m)^(?=## Questions\s*$)", text)
if len(parts) < 2:
    sys.exit(1)
head, last = "".join(parts[:-1]), parts[-1]
stamp = f"**Status: {status}**"
# A stamp is a line of its own; prose that quotes one stays as written.
line = re.compile(r"(?m)^\*\*Status: (READY|BLOCKED|COMPLETE|DONE)\*\*[ \t]*$")
m = line.search(last)
if m:
    # Rewrite at the match, then drop any later stamp line (a resume that stamped again).
    rest = re.sub(r"(?m)^\*\*Status: (READY|BLOCKED|COMPLETE|DONE)\*\*[ \t]*(\n|\Z)", "", last[m.end():])
    last = last[:m.start()] + stamp + rest
else:
    # Insert stamp right after the ## Questions heading.
    last = re.sub(
        r"(?m)^(## Questions\s*\n)",
        r"\1\n" + stamp + "\n",
        last,
        count=1,
    )
open(path, "w", encoding="utf-8").write(head + last)
PY
}

# sprintbias_accept_suggestions FILE
# For each still-open question that carries (Suggestion: …), fold the suggestion
# into ## Notes as a "- Decided:" line and delete the question. Questions
# without a suggestion stay. When the list is empty, write
# "None — task is fully defined." under ### Questions for the developer.
# Prints: settled=N remaining=M
# Exit 0 always when file exists (even if nothing settled).
sprintbias_accept_suggestions() {
    local file="$1"
    [ -f "$file" ] || return 1
    python3 - "$file" <<'PY'
import re, sys
path = sys.argv[1]
text = open(path, encoding="utf-8").read()

q_heads = list(re.finditer(r"(?m)^## Questions\s*$", text))
if not q_heads:
    print("settled=0 remaining=0")
    sys.exit(0)
qh_start = q_heads[-1].start()
# From last ## Questions to EOF (or keep rest of file after we splice)
tail = text[qh_start:]
dev = re.search(r"(?m)^### Questions for the developer\s*\n", tail)
if not dev:
    print("settled=0 remaining=0")
    sys.exit(0)
dev_body_rel = dev.end()
# End of developer-questions body: next ## / ### heading after the dev heading
rest_after_dev = tail[dev_body_rel:]
end_m = re.search(r"(?m)^(?:## |### )", rest_after_dev)
if end_m:
    body = rest_after_dev[: end_m.start()]
    after_body = rest_after_dev[end_m.start() :]
else:
    body = rest_after_dev
    after_body = ""

# Parse list items; join continuation lines (indented or non-marker non-blank).
raw_lines = body.splitlines()
items = []  # full multi-line strings without trailing newline
cur = None
for line in raw_lines:
    if re.match(r"^([-*]|[0-9]+\.)\s", line):
        if cur is not None:
            items.append(cur)
        cur = line
    elif cur is not None and line.strip() and not re.match(r"^(## |### )", line):
        cur += " " + line.strip()
    else:
        if cur is not None:
            items.append(cur)
            cur = None
if cur is not None:
    items.append(cur)

sug_re = re.compile(r"\(\s*Suggestion\s*:\s*(.+?)\)\s*$", re.IGNORECASE | re.DOTALL)
sug_re_any = re.compile(r"\(\s*Suggestion\s*:\s*(.+?)\)", re.IGNORECASE | re.DOTALL)

def is_sentinel(plain: str) -> bool:
    if re.match(r"(?i)^(resolved|answered|decided|settled|none)\b", plain):
        return True
    if re.search(r"(?i)(?:—|–|\-)\s*(resolved|answered|decided|settled)\b", plain):
        return True
    if re.search(r"(?i)\((resolved|answered|decided|settled)\)", plain):
        return True
    return False

settled = []
keep = []
for chunk in items:
    plain = re.sub(r"^([-*]|[0-9]+\.)\s*", "", chunk.strip())
    plain = re.sub(r"\*\*", "", plain)
    plain = re.sub(r"\s+", " ", plain).strip()
    if is_sentinel(plain):
        continue
    m = sug_re.search(chunk) or sug_re_any.search(chunk)
    if m:
        suggestion = re.sub(r"\s+", " ", m.group(1).strip())
        topic = sug_re_any.sub("", plain)
        topic = re.sub(r"\s+", " ", topic).strip(" ?.")
        if len(topic) > 120:
            topic = topic[:117] + "..."
        settled.append((topic, suggestion))
    else:
        keep.append(chunk.strip())

if keep:
    renum = []
    n = 1
    for k in keep:
        if re.match(r"^\d+\.\s", k):
            renum.append(re.sub(r"^\d+\.\s", f"{n}. ", k, count=1))
            n += 1
        else:
            renum.append(k)
    new_body = "\n".join(renum) + "\n"
else:
    new_body = "None — task is fully defined.\n"

new_tail = tail[:dev_body_rel] + new_body + after_body
text = text[:qh_start] + new_tail

if settled:
    notes_lines = []
    for topic, sug in settled:
        sug = sug.rstrip(" .")
        call = f"{topic}: {sug}" if topic else sug
        notes_lines.append(f"- Decided: {call}, because it was the suggested answer")
    block = "\n".join(notes_lines) + "\n"
    nm = re.search(r"(?m)^## Notes\s*$", text)
    if nm:
        # Insert block at end of ## Notes (before next ## heading)
        notes_start = nm.end()
        rest = text[notes_start:]
        nxt = re.search(r"(?m)^## ", rest)
        if nxt:
            insert_at = notes_start + nxt.start()
            text = text[:insert_at].rstrip() + "\n\n" + block + "\n" + text[insert_at:]
        else:
            text = text.rstrip() + "\n\n" + block + "\n"
    else:
        q_heads = list(re.finditer(r"(?m)^## Questions\s*$", text))
        at = q_heads[-1].start() if q_heads else len(text)
        text = text[:at] + "## Notes\n\n" + block + "\n" + text[at:]

open(path, "w", encoding="utf-8").write(text)
print(f"settled={len(settled)} remaining={len(keep)}")
PY
}

# sprintbias_demote_open_questions FILE [BLOCKED_DIR]
# Invariant enforcer: first takes each (Suggestion: …) as its answer; a
# question with none left keeps READY/COMPLETE out of next/. Rewrites stamp to BLOCKED, ensures a ## BLOCKED section, moves the
# file into BLOCKED_DIR (default docs/tasks/blocked). Loud report on stderr.
# Exit 0 if demoted, 1 if not applicable (no open Qs, every Q settled by its
# suggestion, or already blocked path without READY/COMPLETE stamp needing fix).
sprintbias_demote_open_questions() {
    local file="$1"
    local blocked_dir="${2:-docs/tasks/blocked}"
    local name id qs verdict dest
    [ -f "$file" ] || return 1
    sprintbias_has_open_questions "$file" || return 1
    # Speed first: a question with a (Suggestion: …) is answered by it.
    sprintbias_accept_suggestions "$file" >/dev/null 2>&1 || true
    if ! sprintbias_has_open_questions "$file"; then
        printf '▸ %s: took the suggested answer to each open question (## Notes)\n' "$(basename "$file" | cut -d- -f1)" >&2
        return 1
    fi
    verdict="$(sprintbias_review_verdict "$file")"
    name="$(basename "$file")"
    id="${name%%-*}"
    qs="$(sprintbias_open_questions "$file")"

    # Always fix stamp when open questions remain under READY/COMPLETE, or when
    # the file still lives under next/ with open questions (integrity bug).
    case "$verdict" in
        READY|COMPLETE|"")
            sprintbias_set_review_status "$file" "BLOCKED" || true
            ;;
    esac

    mkdir -p "$blocked_dir"
    dest="$blocked_dir/$name"
    # If already in blocked/, still rewrite stamp + ensure section; no move.
    if [ ! "$file" -ef "$dest" ] 2>/dev/null; then
        case "$file" in
            */next/*|*/doing/*)
                move_file "$file" "$dest"
                file="$dest"
                ;;
        esac
    fi

    # Ensure ## BLOCKED section (reuse gate helper if loaded; else local).
    if declare -F _sprintbias_gate_ensure_blocked_section >/dev/null 2>&1; then
        _sprintbias_gate_ensure_blocked_section "$file"
    elif ! grep -q '^## BLOCKED' "$file" 2>/dev/null; then
        {
            echo ""
            echo "## BLOCKED"
            echo ""
            echo "A question below has no reasonable answer yet, so the task cannot start."
            echo "Give it one (write the answer into the body and delete the question):"
            echo "./sprint.sh chat $id — then run it: ./sprint.sh work $id"
            echo ""
            echo "$qs" | sed 's/^/- /'
        } >> "$file"
    fi

    printf '⊘ %s: READY/COMPLETE + open questions — demoted to blocked/\n' "$id" >&2
    printf '  Open questions still pending:\n' >&2
    printf '%s\n' "$qs" | sed 's/^/    • /' >&2
    printf '  File: %s\n' "$file" >&2
    printf '  Answer it:  ./sprint.sh chat %s   # turn the answer into body instruction\n' "$id" >&2
    printf '  Then run:   ./sprint.sh work %s   # gates it back into next/ and works it\n' "$id" >&2
    return 0
}

# sprintbias_sweep_ready_open_questions [NEXT_DIR] [BLOCKED_DIR]
# Scan next/ for READY/COMPLETE (or any) tasks that still have open questions;
# demote each. Prints a banner when any move. Exit 0. Sets
# SPRINTBIAS_SWEEP_DEMOTED to the count.
sprintbias_sweep_ready_open_questions() {
    local next_dir="${1:-docs/tasks/next}"
    local blocked_dir="${2:-docs/tasks/blocked}"
    local f n=0
    SPRINTBIAS_SWEEP_DEMOTED=0
    [ -d "$next_dir" ] || return 0
    for f in "$next_dir"/*.md; do
        [ -f "$f" ] || continue
        sprintbias_is_task_name "${f##*/}" || continue
        if sprintbias_has_open_questions "$f"; then
            if sprintbias_demote_open_questions "$f" "$blocked_dir"; then
                n=$((n + 1))
            fi
        fi
    done
    SPRINTBIAS_SWEEP_DEMOTED=$n
    if [ "$n" -gt 0 ]; then
        printf '\n▸ Integrity sweep: demoted %s next/ task(s) with open questions → blocked/\n' "$n" >&2
        printf '  A READY stamp with open questions is invalid — work will not run them.\n' >&2
        printf '  Answer each listed task:  ./sprint.sh chat <id>, then ./sprint.sh work <id>\n\n' >&2
    fi
    return 0
}

# _sprintbias_meta_cached FILE FIELD -> 0 when the task index answers FIELD
# for FILE (Owner, Held, Fixes, Reworked, Crew), setting _sb_meta (the value)
# and _sb_meta_found (1 when the field is present). 1 = read the file.
_sprintbias_meta_cached() {
    _sprintbias_idx_has "$1" || return 1
    case "$2" in
        Owner)    _sb_meta="${SPRINTBIAS_IDX_OWNER[$_sb_id]:-}" ;;
        Held)     _sb_meta="${SPRINTBIAS_IDX_HELD[$_sb_id]:-}" ;;
        Fixes)    _sb_meta="${SPRINTBIAS_IDX_FIXES[$_sb_id]:-}" ;;
        Reworked) _sb_meta="${SPRINTBIAS_IDX_REWORKED[$_sb_id]:-}" ;;
        Crew)     _sb_meta="${SPRINTBIAS_IDX_CREW[$_sb_id]:-}" ;;
        *)        return 1 ;;
    esac
    _sb_meta_found=0
    case "$_sb_meta" in =*) _sb_meta_found=1; _sb_meta="${_sb_meta#=}" ;; esac
    return 0
}

# sprintbias_meta_value FILE FIELD -> value of '**FIELD**:' or the hand-written
# '**FIELD:**' (empty if absent).
# FIELD is the label without asterisks, e.g. "Depends on" or "Dependents".
# Guards so a missing field never trips set -e under command substitution.
sprintbias_meta_value() {
    local file="$1" field="$2"
    if _sprintbias_meta_cached "$file" "$field"; then
        [ "$_sb_meta_found" = 1 ] && printf '%s\n' "$_sb_meta"
        return 0
    fi
    { grep -m1 -iE "^[[:space:]]*\*\*${field}(\*\*[[:space:]]*:|:\*\*)" "$file" 2>/dev/null || true; } \
        | tr -d '\r' | sed -E 's/^[^:]*:(\*\*)?[[:space:]]*//'
}

# sprintbias_plan_followups PLAN_ID
# Open tasks (backlog/next/doing/blocked) that came out of plan PLAN_ID's work —
# stamped **From plan**: PLAN_ID — and are not already bound to another plan.
# One id per line, lowest first. Shared by `newplan … from:N` and `plan done`.
sprintbias_plan_followups() {
    local pid="$1" stage f id from plan
    for stage in "${SPRINTBIAS_OPEN_STAGES[@]}"; do
        for f in "docs/tasks/$stage"/*.md; do
            [ -f "$f" ] || continue
            sprintbias_is_task_name "${f##*/}" || continue
            from=$(sprintbias_meta_value "$f" "From plan"); from="${from//[[:space:]#]/}"
            [ "$from" = "$pid" ] || continue
            plan=$(sprintbias_meta_value "$f" "Plan"); plan="${plan//[[:space:]#]/}"
            case "$plan" in ""|none|None|"$pid") ;; *) continue ;; esac
            sprintbias_is_plan_human_test "$f" && continue   # a deferred human test is no follow-up
            id=$(basename "$f" | grep -oE '^[0-9]+' || true)
            [ -n "$id" ] && printf '%s\n' "$id"
        done
    done | sort -n
}

# sprintbias_iter_id_list VALUE
# Parse a Depends-on / Dependents style value (comma/space list, N-M ranges).
# Emits one line per token:
#   id <N>     — a numeric task ID (ranges expand to one line each)
#   bad <tok>  — a non-numeric token that is not none/n/a/-
# Empty value, missing field, or whole-value 'none' / 'n/a' / '-' emits nothing.
# Shared by sprintbias_unmet_deps (queue gating) and validate-tasks.sh (integrity).
# Cycle detection among Depends-on edges is intentionally out of scope.
sprintbias_iter_id_list() {
    local raw="$1" tok lo hi n
    [ -z "$raw" ] && return 0
    case "$(printf '%s' "$raw" | tr '[:upper:]' '[:lower:]')" in
        none*|n/a*|-*|'') return 0 ;;
    esac
    # Word-split is intentional: commas become spaces, then each token is
    # classified. Double commas / stray spaces yield empty tokens that skip.
    # Leading '#' is stripped so both "291" and "#291" (plan/chat prose style)
    # parse as the same task id.
    # shellcheck disable=SC2086
    for tok in $(printf '%s' "$raw" | tr ',\r' '  '); do
        [ -z "$tok" ] && continue
        tok="${tok#\#}"
        if [[ "$tok" =~ ^([0-9]+)-([0-9]+)$ ]]; then
            lo=$((10#${BASH_REMATCH[1]})); hi=$((10#${BASH_REMATCH[2]}))
            if [ "$lo" -gt "$hi" ]; then
                printf 'bad %s\n' "$tok"
                continue
            fi
            for ((n=lo; n<=hi; n++)); do
                printf 'id %s\n' "$n"
            done
        elif [[ "$tok" =~ ^[0-9]+$ ]]; then
            printf 'id %s\n' "$tok"
        else
            printf 'bad %s\n' "$tok"
        fi
    done
    return 0
}

# sprintbias_has_proof FILE -> 0 when FILE records passing test proof: a
# '**Proof**:' line anywhere after its column-0 '## Completed' heading (a
# later heading such as ## Test log does not end the section), written as
# '**Proof**: YYYY-MM-DD · <targeted test commands> · pass'. The line must
# start with a date, and its last ' · ' field must start with the word 'pass';
# a note after it reads the same ('pass (90)', 'pass. Re-ran after the fix.'),
# and a line that ends in the word pass still counts. A result that records a failure ('fail (pass on rerun)'), a line with no
# result field, one before ## Completed (template hints, Notes), or one inside
# a fenced code block does not count. Hand-written variants read the same:
# '**Proof:**', a '- ' bullet, 'PASS'. The match is SPRINTBIAS_AWK_PROOF.
sprintbias_has_proof() {
    local file="$1"
    [ -f "$file" ] || return 1
    if _sprintbias_idx_has "$file"; then
        [ "${SPRINTBIAS_IDX_PROOF[$_sb_id]:-0}" = 1 ]
        return
    fi
    # LC_ALL=C: a non-UTF-8 byte would make a UTF-8 awk abort on tolower.
    LC_ALL=C awk "$SPRINTBIAS_AWK_FENCE$SPRINTBIAS_AWK_PROOF"'
        sb_fence($0, fence) { fence = !fence; next }
        fence { next }
        /^## Completed[[:space:]]*$/ { inc = 1; next }
        inc && sb_proof($0) { found = 1; exit }
        END { exit found ? 0 : 1 }
    ' "$file"
}

# sprintbias_tidy_task FILE [--check] — repair a landed task's ## Completed in
# place, printing '  Repaired: <what> (<FILE>)' per repair. --check prints
# each <what> and writes nothing. Two repairs: a second column-0
# '## Completed' merges its body, in order, under the first (a labeled one,
# '## Completed (round 2)', keeps its label as a '### ' line); a '##' section
# that sits between ## Completed and content of Completed's below it (a known
# ### subsection, **Summary**: or a Proof line) moves, with its body, after
# the end of ## Completed. Headings in fences and <!-- --> comments are text.
# Every line is kept, and a file with nothing to repair is never rewritten, so
# a second run is a no-op. Used by work's _land_completed and validate --fix.
sprintbias_tidy_task() {
    local file="$1" mode="${2:-fix}" tmp out what
    [ -f "$file" ] || return 0
    tmp=$(mktemp "${TMPDIR:-/tmp}/sprintbias-tidy.XXXXXX") || return 0
    out="$(SB_OUT="$tmp" LC_ALL=C awk "$SPRINTBIAS_AWK_FENCE"'
        { L[++n] = $0; T[n] = ""; t = "" }
        cmt { if (index($0, "-->")) cmt = 0; next }
        sb_fence($0, fence) { fence = !fence; next }
        fence { next }
        /^<!--/ { if (!index(substr($0, 5), "-->")) cmt = 1; next }
        /^## Completed[ \t\r]*$/ { t = "comp" }
        t == "" && /^## Completed[ \t]+[^ \t\r]/ { t = "compl" }   # "## Completed (round 2)"
        t == "" && /^## / { t = "h2" }
        t == "" && (tolower($0) ~ /^(- )?\*\*proof(\*\*:|:\*\*)/ || /^\*\*Summary\*\*:/ || \
            /^### (Files changed|Decided|Edges found|Assumptions|Doc follow-ups|Rules checked)[ \t\r]*$/) { t = "mark" }
        { T[n] = t }
        function add(i, j,    k) {   # lines i..j onto the Completed body
            if (i > j) return
            if (nb && B[nb] !~ /^[ \t\r]*$/ && L[i] !~ /^[ \t\r]*$/) B[++nb] = ""
            for (k = i; k <= j; k++) B[++nb] = L[k]
        }
        function keep(i, j,    k) {  # lines i..j after Completed
            if (i > j) return
            for (k = i; k <= j; k++) R[++nr] = L[k]
        }
        END {
            for (c = 1; c <= n && T[c] != "comp"; c++) ;
            if (c > n) exit
            # Sections after the first ## Completed: [S[k], E[k]].
            for (i = c + 1; i <= n; i++) if (T[i] == "comp" || T[i] == "compl" || T[i] == "h2") { S[++ns] = i }
            e = n; for (k = ns; k >= 1; k--) { E[k] = e; e = S[k] - 1 }
            cend = ns ? S[1] - 1 : n
            add(c + 1, cend)
            last = 0
            for (k = 1; k <= ns; k++) {
                if (T[S[k]] == "comp") { add(S[k] + 1, E[k]); last = k; dup++; continue }
                if (T[S[k]] == "compl") {   # its label stays, as a ### line
                    h = L[S[k]]; sub(/[ \t\r]+$/, "", h); lab[++nl] = h
                    L[S[k]] = "#" L[S[k]]; add(S[k], E[k]); last = k; continue
                }
                for (m = S[k] + 1; m <= E[k] && T[m] != "mark"; m++) ;
                keep(S[k], m - 1); add(m, E[k])
                if (m <= E[k]) last = k
            }
            if (!last) exit
            if (dup) print "merged a second ## Completed into the first"
            for (k = 1; k <= nl; k++) print "merged " lab[k] " into the first ## Completed"
            for (k = 1; k <= last; k++) if (T[S[k]] == "h2") {
                h = L[S[k]]; sub(/[ \t\r]+$/, "", h); print "moved " h " after ## Completed"
            }
            o = ENVIRON["SB_OUT"]
            for (i = 1; i <= c; i++) print L[i] > o
            for (i = 1; i <= nb; i++) print B[i] > o
            if (nr && nb && B[nb] !~ /^[ \t\r]*$/) print "" > o
            for (i = 1; i <= nr; i++) print R[i] > o
            close(o)
        }
    ' "$file")" || { rm -f "$tmp"; return 0; }
    if [ -n "$out" ] && [ "$mode" = fix ] && [ -s "$tmp" ]; then
        cat "$tmp" > "$file"
        while IFS= read -r what; do printf '  Repaired: %s (%s)\n' "$what" "$file"; done <<< "$out"
    elif [ -n "$out" ]; then
        printf '%s\n' "$out"
    fi
    rm -f "$tmp"
    return 0
}

# The hold reason for a review/ prerequisite with no proof line. One spelling
# so every hold line (work, promote) reads the same.
# shellcheck disable=SC2034
SPRINTBIAS_UNPROVEN_LABEL="in review, unproven"

# sprintbias_dep_landed ID -> 0 when prerequisite ID is met: its file is in
# done/ (signed off), or in review/ with a proof line (landed). 1 for every
# other stage, and for review/ without proof ("in review, unproven"). An ID
# with no file returns 1 here; each caller applies its own missing-id policy
# (sprintbias_unmet_deps reads it as archived-complete, promote holds on it).
# The one rule for "is this prerequisite met": work, loop (through work),
# promote's close gate and the queue prompts all route through it.
# A **Held**: line that loops back (a hand edit naming the task itself, or two
# fixes naming each other) reads as not landed instead of recursing forever.
sprintbias_dep_landed() {
    local path fix fixes seen="${2:-} "
    case " $seen" in *" $1 "*) return 1 ;; esac
    _sprintbias_locate "$1" || return 1
    path="$_sb_loc"
    case "$path" in docs/tasks/done/*) return 0 ;; esac
    # Person work never holds the build: dependents build to the assumption
    # that the person's step happens, and the person does it at plan close.
    # Only a **Safety hold** (see sprintbias_is_safety_hold) holds them.
    if sprintbias_is_person_task "$path"; then
        sprintbias_is_safety_hold "$path" && return 1
        return 0
    fi
    case "$path" in
        docs/tasks/review/*)
            sprintbias_has_proof "$path" || return 1
            # A rejected original (**Held**: fix #N) releases nothing until
            # every fix it names has landed. Under BREAK=plan a plan member's
            # `fail → #N` rules lines hold its own sign-off, never a dependent.
            _sprintbias_held_ids "$path" dep; fixes="$_sb_held"
            for fix in $fixes; do
                sprintbias_dep_landed "$fix" "$seen$1" || return 1
            done
            return 0 ;;
        *)                   return 1 ;;
    esac
}

# sprintbias_held_fixes FILE -> the fix task ids named on FILE's '**Held**:'
# line ('**Held**: fix #412' or, after a second rejection, 'fix #412, fix
# #415'), one per line. Only '#N' counts, so a date or note on the line is not
# read as a fix id. Empty when the task carries no hold.
sprintbias_held_fixes() {
    local fix
    _sprintbias_held_ids "$1"
    for fix in $_sb_held; do printf '%s\n' "$fix"; done
}

# _sprintbias_held_ids FILE -> sets _sb_held to the '#N' ids on FILE's
# **Held**: line, space-separated, in order. No subshell when indexed.
_sprintbias_held_ids() {
    local v re='#([0-9]+)'
    _sb_held=""
    if _sprintbias_meta_cached "$1" Held; then v="$_sb_meta"
    else v="$(sprintbias_meta_value "$1" Held)"; fi
    while [[ "$v" =~ $re ]]; do
        _sb_held="$_sb_held${BASH_REMATCH[1]} "
        v="${v#*"${BASH_REMATCH[0]}"}"
    done
    # A rules fail (`fail → #N` under ### Rules checked) holds like a fix.
    # A fork-free read first, so a file with no section spawns nothing. With
    # a second arg `dep` (the dependent's view, sprintbias_dep_landed), a plan
    # member under BREAK=plan is held by its **Held** line alone.
    local body=""
    [ -f "$1" ] && IFS= read -r -d '' body < "$1" || true
    if [[ "$body" == *[Rr]ules\ [Cc]hecked* ]]; then
        if [ "${2:-}" = dep ] && [ "$(sprintbias_break_mode)" = plan ] \
           && sprintbias_in_open_plan "$1"; then
            return 0
        fi
        local r verdict ev id
        while IFS=$'\t' read -r r verdict ev; do
            [ "$verdict" = fail ] || continue
            for id in $ev; do
                id="${id#\#}"
                case " $_sb_held" in *" $id "*) ;; *) _sb_held="$_sb_held$id " ;; esac
            done
        done < <(sprintbias_rules_checked "$1")
    fi
}

# sprintbias_add_test_log FILE LINE -> append LINE to FILE's '## Test log'
# section, creating the section (before ## Completed, else at the end of the
# file) when it is missing. Headings inside fenced blocks (a quoted example)
# are text, as the readers see them.
sprintbias_add_test_log() {
    local file="$1" line="$2" tmp
    [ -f "$file" ] || return 1
    tmp=$(mktemp "${TMPDIR:-/tmp}/sprintbias-testlog.XXXXXX") || return 1
    # A ## Test log anywhere (also below ## Completed) takes the line, so
    # the file never gains a second one. LC_ALL=C: log text need not be UTF-8.
    local have=0
    LC_ALL=C awk "$SPRINTBIAS_AWK_FENCE"'
        sb_fence($0, fence) { fence = !fence; next }
        !fence && /^## Test log[[:space:]]*$/ { found = 1; exit }
        END { exit !found }' "$file" && have=1
    SB_LINE="$line" LC_ALL=C awk -v have="$have" "$SPRINTBIAS_AWK_FENCE"'
        BEGIN { l = ENVIRON["SB_LINE"] }
        function flush() { if (pend != "") { printf "%s", pend; pend = "" } }
        sb_fence($0, fence) { fence = !fence; flush(); print; next }
        fence { print; next }
        /^## Test log[[:space:]]*$/ && !done { intl = 1; print; next }
        intl && /^## / { print l; print ""; flush(); intl = 0; done = 1; print; next }
        intl && /^[[:space:]]*$/ { pend = pend $0 "\n"; next }
        intl { flush(); print; next }
        !have && !done && /^## Completed[[:space:]]*$/ {
            print "## Test log"; print ""; print l; print ""; done = 1
        }
        { print }
        END {
            if (intl) { print l; done = 1 }
            else if (!done) { print ""; print "## Test log"; print ""; print l }
        }
    ' "$file" > "$tmp" && cat "$tmp" > "$file"
    rm -f "$tmp"
}

# ── Reruns and flaky tests ───────────────────────────────────────────
# A failure that does not reproduce on a rerun is a flaky test, filed as a
# bug to fix later; it never costs the work its pass. proof.sh and promote.sh
# (the plan's full suite) both run their commands through these.

# sprintbias_proof_reruns — PROOF_RERUNS as a whole number. Absent or empty
# reads 2; a value that is not a whole number (abc, -1, 2.5) reads 2 with one
# warning line on stderr. Reads the config forms the caps take: a trailing
# comment, quotes, spaces, CRLF.
sprintbias_proof_reruns() {
    local raw v
    raw="$(sprintbias_cfg PROOF_RERUNS)"
    v="${raw%%#*}"
    v="$(printf '%s' "$v" | tr -d "\"' \t\r")"
    [ -n "$v" ] || { printf '2'; return 0; }
    case "$v" in
        *[!0-9]*) ;;
        *) v="$(printf '%s' "$v" | sed 's/^0*//')"; v="${v:-0}"
           [ "${#v}" -le 9 ] && { printf '%s' "$v"; return 0; } ;;
    esac
    echo "⚠ PROOF_RERUNS=$raw is not a whole number; using 2." >&2
    printf '2'
}

# sprintbias_tail_block FILE — FILE's last 20 lines as an indented code block
# for a markdown log. A fence marker is escaped so a reader never sees a fence
# open in the log; LC_ALL=C because test output need not be UTF-8.
sprintbias_tail_block() {
    tail -n 20 "$1" | LC_ALL=C tr -d '\r' \
        | LC_ALL=C sed -E 's/^([[:space:]]*)(```|~~~)/\1\\\2/; s/^/      /'
}

# sprintbias_run_reruns CMD LOG RERUNS [tee] — run CMD (bash -c, stdin from
# /dev/null, from the current folder) until it passes, at most 1 + RERUNS
# times. LOG holds the last run's output; tee also streams it. Sets SB_RUNS,
# SB_FAILS, SB_RC (the last run's code: 0 = passed) and, after a failing run,
# SB_FAIL_RC and SB_FAIL_TAIL (the last failing run's code and its
# sprintbias_tail_block). Returns 0; read SB_RC.
sprintbias_run_reruns() {
    local cmd="$1" log="$2" max="$3" mode="${4:-}" had_e=0
    case "$-" in *e*) had_e=1; set +e ;; esac
    SB_RUNS=0 SB_FAILS=0 SB_RC=0 SB_FAIL_RC="" SB_FAIL_TAIL=""
    while :; do
        SB_RUNS=$((SB_RUNS + 1))
        if [ "$mode" = tee ]; then
            bash -c "$cmd" </dev/null 2>&1 | tee "$log"
            SB_RC=${PIPESTATUS[0]}
        else
            bash -c "$cmd" </dev/null >"$log" 2>&1
            SB_RC=$?
        fi
        [ "$SB_RC" -eq 0 ] && break
        SB_FAILS=$((SB_FAILS + 1)) SB_FAIL_RC="$SB_RC"
        SB_FAIL_TAIL="$(sprintbias_tail_block "$log")"
        [ "$SB_FAILS" -gt "$max" ] && break
        echo "  ↻ exit $SB_RC; rerun $SB_FAILS of $max: $cmd"
    done
    [ "$had_e" -eq 1 ] && set -e
    return 0
}

# _sprintbias_section_append FILE HEADING LINE — LINE goes last in FILE's
# column-0 '## HEADING' section (outside fences), before its trailing blank
# lines; no such section: one is added at the end of the file.
_sprintbias_section_append() {
    local tmp
    tmp=$(mktemp "${TMPDIR:-/tmp}/sprintbias-section.XXXXXX") || return 1
    SB_H="## $2" SB_LINE="$3" LC_ALL=C awk "$SPRINTBIAS_AWK_FENCE"'
        BEGIN { h = ENVIRON["SB_H"]; l = ENVIRON["SB_LINE"] }
        function flush() { printf "%s", pend; pend = "" }
        sb_fence($0, fence) { fence = !fence; flush(); print; next }
        fence { print; next }
        $0 == h && !done { ins = 1; print; next }
        ins && /^## / { print l; print ""; pend = ""; ins = 0; done = 1; print; next }
        ins && /^[[:space:]]*$/ { pend = pend $0 "\n"; next }
        { flush(); print }
        END {
            if (ins) print l
            else if (!done) { print ""; print h; print ""; print l }
        }
    ' "$1" > "$tmp" && cat "$tmp" > "$1"
    rm -f "$tmp"
}

# sprintbias_flaky_bug CMD WHO — record that CMD failed, then passed on a
# rerun (counts from sprintbias_run_reruns), for WHO ('#585', 'plan 43').
# A bug titled 'Flaky test: CMD (' already in docs/bugs/ is the same flake:
# it gains one dated ## Notes line. Otherwise ./sprint.sh newbug files
# 'Flaky test: CMD (WHO)' and its ## Problem carries the failing run's exit
# code and last 20 lines. Sets SB_FLAKY_BUG to the bug's path and
# SB_FLAKY_NEW (1 = filed now). Filing that fails warns once and leaves
# SB_FLAKY_BUG empty; it never stops the caller. The look-up and the filing
# hold one lock (its own: newbug takes sprintbias_lock inside), so crew
# members flaking on the same command at once file one bug; a lock held
# past ~10s is taken as stale, and an unwritable tree goes on unlocked.
sprintbias_flaky_bug() {
    local lock tries=0 stole=0 held=0
    lock="$(dirname "$SPRINTBIAS_DOC_STATE")/.sprint-flaky.lock"
    while :; do
        mkdir "$lock" 2>/dev/null && { held=1; break; }
        [ -d "$lock" ] || break
        tries=$((tries + 1))
        if [ "$tries" -ge 100 ]; then
            [ "$stole" -eq 1 ] && break
            rmdir "$lock" 2>/dev/null; stole=1 tries=0
            continue
        fi
        sleep 0.1
    done
    _sprintbias_flaky_bug_locked "$@"
    [ "$held" -eq 1 ] && rmdir "$lock" 2>/dev/null
    return 0
}

_sprintbias_flaky_bug_locked() {
    local cmd="$1" who="$2" f first t out path tmp note
    cmd="$(printf '%s' "$cmd" | LC_ALL=C tr '\r\n' '  ')"
    note="- $(date +%Y-%m-%d) · $who · $SB_FAILS of $SB_RUNS runs failed"
    SB_FLAKY_BUG="" SB_FLAKY_NEW=0
    for f in docs/bugs/[0-9]*.md; do
        [ -f "$f" ] || continue
        IFS= read -r first < "$f" || true
        t="${first#\# Bug }"; t="${t#*: }"
        if [[ "$t" == "Flaky test: $cmd ("* ]]; then
            _sprintbias_section_append "$f" Notes "$note" && SB_FLAKY_BUG="$f"
            return 0
        fi
    done
    out="$(bash "$_SPRINTBIAS_LIB_DIR/scripts/create-bug.sh" "Flaky test: $cmd ($who)" 2>&1 </dev/null)" || true
    path="$(printf '%s\n' "$out" | LC_ALL=C tr -d '\033' | grep -o 'docs/bugs/[^[:space:]]*\.md' | tail -1)" || true
    if [ -z "$path" ] || [ ! -f "$path" ]; then
        echo "⚠ Could not file the flaky-test bug for \`$cmd\` (./sprint.sh newbug: $(printf '%s' "$out" | LC_ALL=C tr -d '\033' | sed 's/\[[0-9;]*m//g' | head -1)); file it by hand." >&2
        return 0
    fi
    tmp=$(mktemp "${TMPDIR:-/tmp}/sprintbias-flaky.XXXXXX") || return 0
    SB_PROBLEM="\`$cmd\` failed, then passed on a rerun ($who): $SB_FAILS of $SB_RUNS runs failed. A test that fails only sometimes hides real failures and costs reruns; find what makes it flaky (timing, order, shared state) and fix it.

The failing run exited $SB_FAIL_RC. Its last 20 lines:

$SB_FAIL_TAIL" \
    SB_STEPS="1. From the project root, run \`$cmd\` several times.
2. Compare a failing run's output with a passing one." \
    SB_DONE="- [ ] \`$cmd\` passes on every run." \
    SB_NOTE="$note" LC_ALL=C awk "$SPRINTBIAS_AWK_FENCE"'
        BEGIN {
            body["## Problem"] = ENVIRON["SB_PROBLEM"]
            body["## Steps to reproduce"] = ENVIRON["SB_STEPS"]
            body["## Success criteria"] = ENVIRON["SB_DONE"]
            body["## Notes"] = ENVIRON["SB_NOTE"]
        }
        sb_fence($0, fence) { fence = !fence }
        !fence && incom { if (index($0, "-->")) incom = 0; next }
        !fence && /^<!--/ { if (!index($0, "-->")) incom = 1; next }
        !fence && /^## / { skip = 0 }
        !fence && ($0 in body) { print; print ""; print body[$0]; print ""; skip = 1; next }
        skip { next }
        { sub(/\[CRITICAL [|] HIGH [|] MEDIUM [|] LOW\]/, "LOW"); print }
    ' "$path" > "$tmp" && cat "$tmp" > "$path"
    rm -f "$tmp"
    SB_FLAKY_BUG="$path" SB_FLAKY_NEW=1
    return 0
}

# sprintbias_edge_text "report" — the one-line form a ## Known edges entry
# takes: list markers dropped, tabs, CRs and runs of spaces squeezed, 200 chars.
sprintbias_edge_text() {
    local text
    text=$(printf '%s\n' "$1" | tr '\t\r' '  ' | sed -E 's/^[[:space:]]*([-*]|[0-9]+[.)])[[:space:]]+//' \
        | sed '/^[[:space:]]*$/d' | paste -sd' ' - | tr -s ' ' | sed -E 's/^ //; s/ $//')
    [ "${#text}" -gt 200 ] && text="${text:0:197}..."
    printf '%s' "$text"
}

# sprintbias_add_known_edge ID "report" — append one line to the project map's
# ## Known edges (created when missing): the rejected case, so later work on
# that area tests it. Silent no-op without a map. Called by promote --reject.
sprintbias_add_known_edge() {
    local id="$1" text map="$SPRINTBIAS_PROJECT_MAP" tmp
    [ -f "$map" ] || return 0
    text=$(sprintbias_edge_text "$2")
    [ -n "$text" ] || return 0
    tmp="$map.edge.$$"
    SB_EDGE="- $text (#$id)" awk '
        BEGIN { e = ENVIRON["SB_EDGE"] }
        /^## / { if (in_k && !done) { print e; print ""; done = 1 } in_k = ($0 ~ /^## Known edges/) }
        in_k && /^[[:space:]]*$/ && !done { blank++; next }
        in_k && blank { for (; blank > 0; blank--) print "" }
        { print }
        END {
            if (in_k && !done) { print e; done = 1 }
            if (!done) { print ""; print "## Known edges"; print ""; print e }
        }' "$map" > "$tmp" && mv "$tmp" "$map"
    return 0
}

# ── The plan's full suite (promote plan:N, polish --break plan:N) ──

# sprintbias_member_paths FILE — the file paths a member says it touched: its
# ### Files changed lines, its **Touching:** line and its **Tests** paths.
sprintbias_member_paths() {
  {
    awk '
      /^### Files changed[[:space:]]*$/ { cap = 1; next }
      cap && /^#/ { cap = 0 }
      cap { print }
    ' "$1"
    { grep -m1 -E '^\*\*Touching:?\*\*:?' "$1" || true; } | sed -E 's/\([^)]*\)//g'
    sprintbias_meta_value "$1" "Tests"
  } | tr ',`' '  ' | tr ' \t' '\n\n' \
    | { grep -E '^[A-Za-z0-9_.][A-Za-z0-9_./-]*\.[A-Za-z0-9]+$' || true; } | awk '!seen[$0]++'
}

# sprintbias_member_hit FILE FAILLINES — exit 0 when the failing lines name one of the
# member's paths (full path, or a basename of 4+ characters).
sprintbias_member_hit() {
  local p b
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    grep -qF -- "$p" "$2" && return 0
    b="${p##*/}"
    [ "${#b}" -ge 4 ] && grep -qF -- "$b" "$2" && return 0
  done <<EOF
$(sprintbias_member_paths "$1")
EOF
  return 1
}

# sprintbias_failing_tests SUITE LOG — the **Tests** value for an unattributed suite fix:
# each script the log names as 'script FAIL (<name>)' (run-all.sh) that exists
# under docs/tests/; else SUITE's own script when it is a docs/tests/ path;
# else none. A ./docs/tests/ suite path counts as docs/tests/.
sprintbias_failing_tests() {
  local out="" n s
  while IFS= read -r n; do
    [ -n "$n" ] && [ -f "docs/tests/$n" ] && out="${out:+$out, }docs/tests/$n"
  done <<EOF
$(sed -nE 's/.*script FAIL \(([^)/]+)\).*/\1/p' "$2" | awk '!seen[$0]++')
EOF
  if [ -z "$out" ]; then
    for s in $1; do
      s="${s#./}"
      case "$s" in docs/tests/*) [ -f "$s" ] && { out="$s"; break; } ;; esac
    done
  fi
  printf '%s' "${out:-none}"
}

# sprintbias_tree_fingerprint SUITE — one hash of the working tree as the suite would see
# it: every tracked and untracked, non-ignored file (content, plus the
# executable bit), docs/tmp/ left out so the suite's own log, scratch and the
# stamp never invalidate a run, and the TEST_SUITE command folded in. Hashing
# reads files only (git hash-object without -w writes no objects). Prints
# nothing when git cannot take it: the caller then runs the suite every time.
# With a second argument "code", the work-item folders (docs/tasks, docs/plans,
# docs/bugs) are left out too: a change there is no change to the code.
sprintbias_tree_fingerprint() {
  local list ex=(':(exclude)docs/tmp')
  [ "${2:-}" = code ] && ex+=(':(exclude)docs/tasks' ':(exclude)docs/plans' ':(exclude)docs/bugs')
  command -v git >/dev/null 2>&1 || return 0
  git rev-parse --is-inside-work-tree >/dev/null 2>&1 || return 0
  list=$(mktemp "${TMPDIR:-/tmp}/sprintbias-fp.XXXXXX")
  # -z: git quotes non-ASCII names otherwise, and a quoted name is no file.
  git ls-files -z -co --exclude-standard -- . "${ex[@]}" 2>/dev/null \
    | while IFS= read -r -d '' p; do
        [ -f "$p" ] || continue
        if [ -x "$p" ]; then printf 'x %s\n' "$p"; else printf -- '- %s\n' "$p"; fi
      done | LC_ALL=C sort -k2 > "$list"
  {
    printf 'suite %s\n' "$1"
    cut -c3- "$list" | git hash-object --stdin-paths 2>/dev/null | paste -d' ' "$list" -
  } | git hash-object --stdin 2>/dev/null || true
  rm -f "$list"
}

# sprintbias_suite_cmd — the TEST_SUITE command as a shell runs it: a CR from a Windows
# editor and one pair of quotes around the whole value (TEST_SUITE="npm test",
# no inner quote of that kind) dropped, so the command runs instead of failing as "command not found".
sprintbias_suite_cmd() {
  local v
  v=$(sprintbias_cfg TEST_SUITE | tr -d '\r')
  v="${v#"${v%%[![:space:]]*}"}"; v="${v%"${v##*[![:space:]]}"}"
  local q
  for q in '"' "'"; do
    case "$v" in
      "$q"*"$q") case "${v:1:${#v}-2}" in *"$q"*) ;; *) v="${v:1:${#v}-2}"; break ;; esac ;;
    esac
  done
  printf '%s' "$v"
}

# sprintbias_plan_suite PLAN_FILE FRESH "BATCH_IDS" — the plan's full suite
# (config TEST_SUITE), once. A green run stamps the tree fingerprint in
# docs/tmp/promote-plan-N-suite.pass and is reused on an unchanged tree unless
# FRESH=1; a pass on rerun files a flaky-test bug and goes on. A red run files
# fix tasks (each BATCH member whose files the failing lines name, else one
# unattributed fix on the plan) and returns 1. Returns 0 green or no suite.
sprintbias_plan_suite() {
    local PLAN_FILE="$1" fresh="${2:-0}" batch=" ${3:-} " PLAN_ID mid
    local SUITE SUITE_LOG SUITE_STAMP FP STAMP_FP STAMP_AT SUITE_RC BUG
    local FAIL_LINES EXCERPT TARGETS REPORT_TEXT
    PLAN_ID=$(sprintbias_plan_file_id "$PLAN_FILE")
    SUITE="$(sprintbias_suite_cmd)"
    if [ -z "$SUITE" ]; then
      echo "  No full suite: TEST_SUITE is empty in docs/sprintbias/config, so no suite ran."
      echo "  Set it to your project's full test command (e.g. TEST_SUITE=npm test) to gate"
      echo "  sign-off on it. Go on with the human checks below."
    else
      mkdir -p docs/tmp
      SUITE_LOG="docs/tmp/promote-plan-$PLAN_ID-suite.log"
      # Pass stamp: "<fingerprint> <time>" from the last green run on this plan.
      SUITE_STAMP="docs/tmp/promote-plan-$PLAN_ID-suite.pass"
      FP=$(sprintbias_tree_fingerprint "$SUITE")
      STAMP_FP=""; STAMP_AT=""
      [ -f "$SUITE_STAMP" ] && read -r STAMP_FP STAMP_AT < "$SUITE_STAMP" || true
      if [ "$fresh" -eq 0 ] && [ -n "$FP" ] && [ "$FP" = "$STAMP_FP" ]; then
        SUITE_RC=0
        echo "  ✓ Full suite reused: it passed at $STAMP_AT and nothing changed since (--fresh re-runs it)."
      else
        echo "  Running the full suite once:  $SUITE"
        # A red run reruns up to PROOF_RERUNS more times; one that then passes
        # is a flaky test: filed as a bug, and sign-off goes on.
        sprintbias_run_reruns "$SUITE" "$SUITE_LOG" "$(sprintbias_proof_reruns)"
        SUITE_RC=$SB_RC
        # Only a green run is reused; a failure clears the old stamp.
        rm -f "$SUITE_STAMP"
        if [ "$SUITE_RC" -eq 0 ]; then
          [ -n "$FP" ] && printf '%s %s\n' "$FP" "$(date '+%Y-%m-%d %H:%M')" > "$SUITE_STAMP"
          echo "  ✓ Full suite passed. Output: $SUITE_LOG"
          if [ "$SB_FAILS" -gt 0 ]; then
            sprintbias_flaky_bug "$SUITE" "plan $PLAN_ID"
            if [ -z "$SB_FLAKY_BUG" ]; then BUG="no bug filed (see the warning)"
            elif [ "$SB_FLAKY_NEW" -eq 1 ]; then BUG="filed $SB_FLAKY_BUG"
            else BUG="noted on $SB_FLAKY_BUG"; fi
            echo "  ⚠ Flaky: it failed $SB_FAILS of $SB_RUNS runs, then passed; $BUG. No fix task: sign-off goes on."
          fi
        fi
      fi
      if [ "$SUITE_RC" -ne 0 ]; then
        FAIL_LINES=$(mktemp "${TMPDIR:-/tmp}/sprintbias-suitefail.XXXXXX")
        { grep -iE 'fail|error|✗|not ok|traceback|exception|assert' "$SUITE_LOG" || true; } > "$FAIL_LINES"
        if [ -s "$FAIL_LINES" ]; then EXCERPT=$(head -40 "$FAIL_LINES"); else EXCERPT=$(tail -40 "$SUITE_LOG"); cp "$SUITE_LOG" "$FAIL_LINES"; fi
        echo "  ✗ Full suite failed (exit $SUITE_RC). Full output: $SUITE_LOG"
        printf '%s\n' "$EXCERPT" | sed 's/^/      /'
        echo ""
        # Route: each member whose files the failing lines name. No match: one
        # unattributed fix on the plan (the failure may predate it).
        TARGETS=""
        for mid in $(sprintbias_plan_member_ids "$PLAN_FILE"); do
          case "$batch" in *" $mid "*) ;; *) continue ;; esac
          sprintbias_member_hit "$(sprintbias_task_path "$mid")" "$FAIL_LINES" && TARGETS="$TARGETS$mid "
        done
        rm -f "$FAIL_LINES"
        # Still no match, but the plan's unattributed fix (the stable title) has
        # landed: the suite it was to turn green is still red, so the new fix
        # goes back to it rather than opening a second unattributed one.
        if [ -z "$TARGETS" ]; then
          for mid in $batch; do
            [ "$(task_title "$(sprintbias_task_path "$mid")")" = "Fix plan $PLAN_ID: full suite failed at sign-off" ] \
              && TARGETS="$TARGETS$mid "
          done
        fi
        REPORT_TEXT="Full suite failed at plan $PLAN_ID sign-off: \`$SUITE\` exited $SUITE_RC. Failing output:
  $(printf '%s\n' "$EXCERPT" | sed 's/^/> /')"
        for mid in $TARGETS; do
          sprintbias_file_fix_task "$mid" "$REPORT_TEXT" || return 1
        done
        if [ -z "$TARGETS" ]; then
          echo "  The failure matches no member's work; filing one fix on plan $PLAN_ID."
          sprintbias_file_fix_task "" "$REPORT_TEXT" "" "$PLAN_FILE" "$(sprintbias_failing_tests "$SUITE" "$SUITE_LOG")" || return 1
        fi
        echo ""
        echo "  Nothing moved. Work the fix task(s), land them, then re-run:"
        echo "      ./sprint.sh promote plan:$PLAN_ID"
        return 1
      fi
    fi
  return 0
}

# sprintbias_plan_break_pass PLAN_FILE JOBS FRESH — the plan's break pass at
# sign-off (BREAK=plan; promote plan:N, polish --break plan:N). First the full
# suite (sprintbias_plan_suite): red files fix tasks and returns 1 before any
# breaker runs. Then one breaker per area over every proven member (review/
# or done/, a **Proof** line, no human task): the lanes of
# sprintbias_break_areas, all of a lane's tasks in one run, JOBS lanes at
# once, each bounded as sprintbias_break_run is. Each breaker fixes what it
# can and writes the rest to a report; the shell reruns each defect's test
# command: one that passes is a flaky-test bug, any other a fix task in the
# plan (on the named member, else unattributed). The plan's ## Break pass is
# rewritten, one **Breaker**: line per area; a crash or timeout reads
# "not run" and never blocks. When every lane ran and nothing was filed, the
# tree fingerprint goes to docs/tmp/promote-plan-N-break.pass. Returns 0, 1
# (suite red) or 2 (fix tasks filed). In emit mode it prints the commands and
# sets SPRINTBIAS_BREAK_EMIT=1 instead, until each task has a **Breaker**: line.
# Safety: it returns 3 and runs nothing while a live work run holds a member
# (sprintbias_plan_live_member). On an unchanged tree a clean pass is reused
# (the break stamp) unless FRESH=1. When the breakers changed code (the tree
# outside the work-item folders), the suite runs once more; red returns 1.
# Both stamps are written last, with the final tree fingerprint.
sprintbias_plan_break_pass() {
    local plan_file="$1" jobs="${2:-1}" fresh="${3:-0}" pid mid f ids files=()
    local lanes lane k area rc rep cases fixed nfix nfiled line did dcase cmd lfiles
    local tmp pids=() l n=0 out="" ran_all=1 filed_fix=0 today stamp fp emit_todo=""
    local live suite at code_before code_after held=() slot
    SPRINTBIAS_BREAK_EMIT=0
    pid=$(sprintbias_plan_file_id "$plan_file")
    today="${SPRINTBIAS_TODAY:-$(date +%Y-%m-%d)}"
    if live=$(sprintbias_plan_live_member "$plan_file"); then
        sprintbias_plan_live_line "$pid" "$live"
        return 3
    fi
    sprintbias_plan_break_input "$plan_file"
    ids="$SB_PASS_IDS"
    files=(${SB_PASS_FILES[@]+"${SB_PASS_FILES[@]}"})
    sprintbias_plan_suite "$plan_file" "$fresh" "$ids" || return 1
    [ ${#files[@]} -gt 0 ] || return 0
    suite="$(sprintbias_suite_cmd)"
    stamp="docs/tmp/promote-plan-$pid-break.pass"
    if [ "$fresh" -eq 0 ] && sprintbias_plan_break_fresh "$pid"; then
        read -r _ at < "$stamp" || true
        echo "  ✓ Break pass reused: it ran clean at $at and nothing changed since (--fresh re-runs it)."
        return 0
    fi
    lanes=$(sprintbias_break_areas "${files[@]}")
    echo ""
    echo "▸ Break pass: one breaker per area over $(printf '%s' "$ids" | wc -w | tr -d ' ') task(s)…"

    if [ "$(sprintbias_ai_mode)" = "emit" ]; then
        while IFS="$(printf '\t')" read -r lane area; do
            [ -n "$lane" ] || continue
            line=""; for k in $lane; do line="$line #$(task_id "${files[$k]}")"; done
            echo "  $area:$line"
            out="$out**Breaker**: $area · checked per task (emit mode)
"
        done <<<"$lanes"
        for f in "${files[@]}"; do
            [ -n "$(sprintbias_break_line "$f")" ] || emit_todo="$emit_todo $(task_id "$f")"
        done
        if [ -n "$emit_todo" ]; then
            echo "  Run the breaker first, then promote again (or skip it: --no-break):"
            for mid in $emit_todo; do echo "    ./sprint.sh polish --break $mid"; done
            SPRINTBIAS_BREAK_EMIT=1
            return 0
        fi
        _sprintbias_break_section "$plan_file" "$today" "$out"
        return 0
    fi

    mkdir -p docs/tmp
    tmp="$(mktemp -d "${TMPDIR:-/tmp}/sb-pbreak.XXXXXX")"
    [ "$jobs" -ge 1 ] 2>/dev/null || jobs=1
    code_before=$(sprintbias_tree_fingerprint "$suite" code)
    while IFS="$(printf '\t')" read -r lane area; do
        [ -n "$lane" ] || continue
        n=$((n + 1))
        rep="docs/tmp/promote-plan-$pid-break-$n.report"
        rm -f "$rep"
        lfiles=(); for k in $lane; do lfiles+=("${files[$k]}"); done
        slot=$(sprintbias_lane_slot "$jobs" ${held[@]+"${held[@]}"})
        ( rc=0
          if [ -n "$slot" ]; then export SPRINTBIAS_SLOT="$slot"; else unset SPRINTBIAS_SLOT; fi
          _sprintbias_break_exec "docs/tmp/promote-plan-$pid-break-$n.log" "$(sprintbias_orient)

$(sprintbias_break_plan_rule "$plan_file" "$area" "$rep" "${lfiles[@]}")" </dev/null >/dev/null 2>&1 || rc=$?
          printf '%s\n' "$rc" > "$tmp/$n" ) &
        pids+=("$!"); held+=("$!:$slot")
        # A free slot: wait until fewer than JOBS lanes run (bash 3.2 has no wait -n).
        while :; do
            l=0
            for k in "${pids[@]}"; do kill -0 "$k" 2>/dev/null && l=$((l + 1)); done
            [ "$l" -lt "$jobs" ] && break
            sleep 1
        done
    done <<<"$lanes"
    wait
    code_after=$(sprintbias_tree_fingerprint "$suite" code)

    n=0
    while IFS="$(printf '\t')" read -r lane area; do
        [ -n "$lane" ] || continue
        n=$((n + 1))
        rep="docs/tmp/promote-plan-$pid-break-$n.report"
        rc=1; [ -f "$tmp/$n" ] && read -r rc < "$tmp/$n"
        if [ "$rc" -ne 0 ] || [ ! -f "$rep" ]; then
            ran_all=0
            echo "  ⚠ $area: breaker did not finish — not run; sign-off goes on"
            out="$out**Breaker**: $area · not run (crashed or timed out)
"
            continue
        fi
        cases=$(sed -nE 's/^cases:[[:space:]]*([0-9]+).*/\1/p' "$rep" | head -1)
        fixed=$(sed -nE 's/^fixed:[[:space:]]*([0-9]+).*/\1/p' "$rep" | head -1)
        nfiled=0
        while IFS= read -r line; do
            did=$(printf '%s' "$line" | sed -nE 's/^defect #?([0-9]+|none):.*/\1/p')
            dcase=$(printf '%s' "$line" | sed -E 's/^defect #?[^:]*:[[:space:]]*//; s/[[:space:]]*\| *test:.*$//')
            cmd=$(printf '%s' "$line" | sed -nE 's/.*\| *test:[[:space:]]*//p' | sed -E 's/^`(.*)`$/\1/')
            [ -n "$dcase" ] || continue
            if [ -n "$cmd" ]; then
                sprintbias_run_reruns "$cmd" "docs/tmp/promote-plan-$pid-break-$n.rerun.log" "$(sprintbias_proof_reruns)"
                if [ "$SB_RC" -eq 0 ]; then
                    # The breaker's own run failed: count it, so the bug says so.
                    [ "$SB_FAILS" -gt 0 ] || { SB_FAILS=1; SB_FAIL_RC=1; SB_FAIL_TAIL="      (the breaker's run; its output was not kept)"; }
                    SB_RUNS=$((SB_RUNS + 1))
                    sprintbias_flaky_bug "$cmd" "plan $pid"
                    echo "  ⚠ $area: flaky, not a defect: $cmd — ${SB_FLAKY_BUG:-no bug filed}"
                    nfiled=$((nfiled + 1))
                    continue
                fi
            fi
            local report="- $dcase${cmd:+ — fails: \`$cmd\`}"
            if [ "$did" != none ] && case " $ids " in *" $did "*) true ;; *) false ;; esac; then
                sprintbias_file_fix_task "$did" "$report" || { echo "  ⚠ $area: could not file the fix for #$did: $dcase" >&2; ran_all=0; continue; }
            else
                sprintbias_file_fix_task "" "$report" "Fix plan $pid: $dcase" "$plan_file" "" \
"The break pass at plan $pid sign-off ($today, area $area) found a defect it
could not fix and could not tie to one member. The case is under ## Test log.
Fix it in this task; the plan signs off once it lands." \
                    || { echo "  ⚠ $area: could not file the fix: $dcase" >&2; ran_all=0; continue; }
            fi
            nfiled=$((nfiled + 1)); filed_fix=1
        done < <(grep -E '^defect ' "$rep" || true)
        echo "  $area: ${cases:-0} cases · ${fixed:-0} fixed · $nfiled filed"
        out="$out**Breaker**: $area · ${cases:-0} cases · ${fixed:-0} fixed · $nfiled filed
"
    done <<<"$lanes"
    rm -rf "$tmp"
    _sprintbias_break_section "$plan_file" "$today" "$out"
    sprintbias_lift_edges "${files[@]}"
    rm -f "$stamp"
    if [ "$filed_fix" -eq 1 ]; then return 2; fi
    # Changed code (or a tree git cannot fingerprint): the suite once more, so
    # sign-off never rests on a run from before the breakers' edits.
    if [ -n "$suite" ] && { [ -z "$code_before" ] || [ "$code_before" != "$code_after" ]; }; then
        echo ""
        echo "  The breakers changed code: running the full suite once more."
        sprintbias_plan_suite "$plan_file" 1 "$ids" || return 1
    fi
    # Last, with the final fingerprint: the pass wrote the plan, task and bug
    # files, so a stamp taken earlier would never match this tree again.
    fp=$(sprintbias_tree_fingerprint "$suite")
    if [ -n "$fp" ]; then
        at="$(date '+%Y-%m-%d %H:%M')"
        [ -n "$suite" ] && printf '%s %s\n' "$fp" "$at" > "docs/tmp/promote-plan-$pid-suite.pass"
        [ "$ran_all" -eq 1 ] && printf '%s %s\n' "$fp" "$at" > "$stamp"
    fi
    return 0
}

# sprintbias_plan_break_input PLAN_FILE — the break pass's input: every plan
# member in review/ or done/ with a **Proof** line that is no human task.
# Sets SB_PASS_IDS ("id id ") and the SB_PASS_FILES array.
sprintbias_plan_break_input() {
    local mid f
    SB_PASS_IDS=""; SB_PASS_FILES=()
    for mid in $(sprintbias_plan_member_ids "$1"); do
        f=$(sprintbias_task_path "$mid" 2>/dev/null) || continue
        case "$f" in docs/tasks/review/*|docs/tasks/done/*) ;; *) continue ;; esac
        sprintbias_has_proof "$f" || continue
        sprintbias_is_human_task "$f" && continue
        SB_PASS_IDS="$SB_PASS_IDS$mid "; SB_PASS_FILES+=("$f")
    done
}

# sprintbias_plan_break_fresh PLAN_ID — 0 when the plan's break stamp matches
# the tree as it stands (the last clean pass still holds).
sprintbias_plan_break_fresh() {
    local stamp="docs/tmp/promote-plan-$1-break.pass" sfp fp
    [ -f "$stamp" ] || return 1
    read -r sfp _ < "$stamp" || true
    fp=$(sprintbias_tree_fingerprint "$(sprintbias_suite_cmd)")
    [ -n "$fp" ] && [ "$fp" = "$sfp" ]
}

# sprintbias_plan_live_member PLAN_FILE — prints the first member a live work
# run still holds (sprintbias_run_live on its file name, in any folder: a
# plan-mode audit runs after its task reaches review/). 1 when none.
sprintbias_plan_live_member() {
    local mid f
    for mid in $(sprintbias_plan_member_ids "$1"); do
        f=$(sprintbias_task_path "$mid" 2>/dev/null) || continue
        sprintbias_run_live "$(basename "$f")" && { printf '%s' "$mid"; return 0; }
    done
    return 1
}

# sprintbias_plan_live_line PLAN_ID MEMBER_ID — the one refusal line.
sprintbias_plan_live_line() {
    echo "  Held — #$2 is still in a live work run (its build or audit). Nothing ran and nothing moved. When that run ends:  ./sprint.sh promote plan:$1"
}

# sprintbias_plan_break_preview PLAN_FILE FRESH — what the pass would do, for
# --dry-run: reused, or the lanes with their areas and tasks. Runs nothing.
sprintbias_plan_break_preview() {
    local pid lane area k line
    pid=$(sprintbias_plan_file_id "$1")
    sprintbias_plan_break_input "$1"
    if [ ${#SB_PASS_FILES[@]} -eq 0 ]; then
        echo "  (dry-run) No break pass: no member has a **Proof** line."
    elif [ "${2:-0}" -eq 0 ] && sprintbias_plan_break_fresh "$pid"; then
        echo "  (dry-run) The break pass would be reused: nothing changed since it last ran clean."
    else
        echo "  (dry-run) The break pass would run after the suite, one breaker per area:"
        while IFS="$(printf '\t')" read -r lane area; do
            [ -n "$lane" ] || continue
            line=""; for k in $lane; do line="$line #$(task_id "${SB_PASS_FILES[$k]}")"; done
            echo "    $area:$line"
        done <<<"$(sprintbias_break_areas "${SB_PASS_FILES[@]}")"
    fi
}

# _sprintbias_break_section PLAN_FILE DATE LINES — write the plan's
# ## Break pass section with LINES, in place of any earlier one (else at the end).
_sprintbias_break_section() {
    SB_BODY="$3" SB_DATE="$2" python3 - "$1" <<'PYEOF'
import os, re, sys
p = sys.argv[1]
text = open(p).read()
body = "## Break pass\n\nChecked " + os.environ["SB_DATE"] + ", one breaker per area.\n\n" + os.environ["SB_BODY"].rstrip("\n") + "\n"
m = re.search(r"^## Break pass[ \t]*\n.*?(?=^## |\Z)", text, re.M | re.S)
if m:
    rest = text[m.end():]
    text = text[:m.start()] + body + ("\n" if rest else "") + rest
else:
    text = text.rstrip("\n") + "\n\n" + body
open(p, "w").write(text)
PYEOF
}

# sprintbias_lift_edges FILE… — copy each "- <class>: <case>" line under a
# task's ### Edges found (the defects its worker or breaker confirmed) into the
# project map's ## Known edges, once (a case wrapped onto indented lines
# joins its bullet). Run at sign-off, one task at a time, so
# parallel agents never edit the map together. Silent no-op without a map.
sprintbias_lift_edges() {
    local f id line n=0
    [ -f "$SPRINTBIAS_PROJECT_MAP" ] || return 0
    for f in "$@"; do
        [ -f "$f" ] || continue
        id="$(task_id "$f")"
        while IFS= read -r line; do
            line="$(sprintbias_edge_text "$line")"
            [ -n "$line" ] || continue
            # Once: the same text already under ## Known edges, from any task.
            SB_EDGE="$line" awk '
                /^## / { in_k = ($0 ~ /^## Known edges/); next }
                in_k && /^- / { b = substr($0, 3); sub(/[ \t\r]*\(#[0-9]+\)[ \t\r]*$/, "", b)
                    if (b == ENVIRON["SB_EDGE"]) { found = 1; exit } }
                END { exit !found }' "$SPRINTBIAS_PROJECT_MAP" && continue
            sprintbias_add_known_edge "$id" "$line"
            n=$((n + 1))
        done < <(tr -d '\r' < "$f" | awk '
            function out() { if (cur != "") print cur; cur = "" }
            /^### Edges found/ { out(); on = 1; next }
            /^#/ { out(); on = 0; next }
            on && /^[-*] / { out(); cur = $0; next }
            on && cur != "" && /^[ \t]+[^ \t]/ { sub(/^[ \t]+/, ""); cur = cur " " $0; next }
            { out() }
            END { out() }')
    done
    [ "$n" -gt 0 ] && echo "▸ Added $n case(s) to ## Known edges in $SPRINTBIAS_PROJECT_MAP"
    return 0
}

# sprintbias_file_fix_task ORIGINAL_ID "report" [TITLE] -> file a linked fix
# task for a rejected review/ task (TITLE defaults to "Fix #ID: <its title>"). One shared path for promote --reject and for failing
# suite output (plan sign-off). The fix task goes through create-task.sh, so its
# id is drawn under the id lock, and carries:
#   **Fixes**: #ORIGINAL_ID, plus the original's **Crew**, **Plan** and **Tests**
#     (and a member line on that plan, right under the original's)
#   ## Done when (automated) — one "add a test" line per reported item; an item
#     marked 'human:' / 'signoff:', or one about look, feel or wording, goes
#     under ## Signoff (human) instead
#   ## Test log — the report verbatim
# Items: each '- ' / '* ' / 'N. ' bullet, else each blank-line paragraph (a
# multi-line error excerpt stays one item). The original stays in review/ with
# '**Held**: fix #NEW' and a Test log line. Each dependent of the original that
# is landed (review/ + proof) or signed off (done/) gets a re-check line in its
# ## Test log; done/ dependents are flagged in the output and never moved.
# Sets SPRINTBIAS_FIX_ID / SPRINTBIAS_FIX_TASK. Returns 1 (message on stderr)
# when ORIGINAL_ID is not in review/, the report is empty, or creation fails.
#
# Unattributed mode: sprintbias_file_fix_task "" "report" [TITLE] PLAN_FILE [TESTS] [PROBLEM]
# — a plan's full suite failed and no member's files match. The fix is on the
# plan, not a task: **Fixes**: none, **Crew**: none (the orcha routes it),
# **Tests**: TESTS (else none), a member line at the end of the plan's
# ## Member tasks. Nothing is held and no dependent is re-checked. Its title,
# 'Fix plan N: full suite failed at sign-off', is the stable marker: an open
# task with that title is the plan's open unattributed fix, and promote plan:N
# sends a still-red, unmatched suite back to a landed one. PROBLEM, when
# given, is the ## Problem text in place of the full-suite one (the break pass).
sprintbias_file_fix_task() {
    local orig_id="$1" report="$2" orig title out fix fid today
    local crew plan tests held items item first testable="" human="" proofcmd=""
    local dep dpath stage p kind signed=0 summary fence plan_file="${4:-}" unattr=0
    SPRINTBIAS_FIX_ID=""; SPRINTBIAS_FIX_TASK=""
    if [ -z "$orig_id" ]; then
        [ -n "$plan_file" ] && [ -f "$plan_file" ] || {
            echo "✗ An unattributed fix needs its plan file." >&2; return 1; }
        unattr=1
        plan=$(sprintbias_plan_file_id "$plan_file")
    fi
    [ "$unattr" -eq 1 ] && orig="$plan_file" || orig=$(sprintbias_task_path "$orig_id") || orig=""
    [ "$unattr" -eq 1 ] || case "$orig" in
        docs/tasks/review/*) ;;
        # Found broken after sign-off: the fix is linked, the original stays done.
        docs/tasks/done/*) signed=1 ;;
        "") echo "✗ No task #$orig_id found." >&2; return 1 ;;
        *)  echo "✗ #$orig_id is in ${orig#docs/tasks/}; reject works on landed work (review/ or done/)." >&2
            echo "  It has not landed yet — finish it first:  ./sprint.sh work $orig_id" >&2
            return 1 ;;
    esac
    if [ -z "$(printf '%s' "$report" | tr -d '[:space:]')" ]; then
        echo "✗ Say what is wrong: the report becomes the fix task's tests." >&2
        return 1
    fi
    today="${SPRINTBIAS_TODAY:-$(date +%Y-%m-%d)}"
    if [ "$unattr" -eq 1 ]; then title="Fix plan $plan: full suite failed at sign-off"
    else title=$(task_title "$orig"); fi
    # The log summary is the report's first non-blank line, bullet dropped.
    summary=$(printf '%s\n' "$report" | awk '/[^[:space:]]/ {
        sub(/^[[:space:]]*([-*]|[0-9]+[.)])[[:space:]]+/, ""); sub(/^[[:space:]]+/, ""); print; exit }')
    # The report is kept verbatim in a code fence one backtick longer than any
    # backtick run inside it, so a pasted ``` block cannot close it early.
    fence=$(printf '%s\n' "$report" | awk '{ while (match($0, /`+/)) { if (RLENGTH > m) m = RLENGTH; $0 = substr($0, RSTART + RLENGTH) } }
        END { n = (m >= 3) ? m + 1 : 3; while (n-- > 0) printf "`" }')
    if [ "$unattr" -eq 1 ]; then first="${3:-$title}"; else first="${3:-Fix #$orig_id: $title}"; fi
    out=$(bash "$_SPRINTBIAS_LIB_DIR/scripts/create-task.sh" "$first" 2>&1) || {
        printf '%s\n' "$out" >&2; return 1; }
    fix=$(printf '%s\n' "$out" | grep -oE 'docs/tasks/backlog/[^ ]+\.md' | tail -1)
    [ -n "$fix" ] && [ -f "$fix" ] || { printf '%s\n' "$out" >&2; return 1; }
    fid=$(task_id "$fix")

    if [ "$unattr" -eq 1 ]; then
        crew=""; tests="${5:-}"
        _sprintbias_write_field "$fix" "Fixes" "none" || true
    else
        crew=$(sprintbias_meta_value "$orig" "Crew")
        plan=$(sprintbias_meta_value "$orig" "Plan")
        tests=$(sprintbias_meta_value "$orig" "Tests")
        _sprintbias_write_field "$fix" "Fixes" "#$orig_id" || true
    fi
    [ -n "$crew" ] && _sprintbias_write_field "$fix" "Crew" "$crew"
    [ -n "$tests" ] && _sprintbias_write_field "$fix" "Tests" "$tests"
    local _k _a
    while IFS=$'\t' read -r _k p _a; do
        [ "$_k" = check ] || continue
        proofcmd="${proofcmd:+$proofcmd, }\`$(sprintbias_test_cmd "$p")${_a:+ $_a}\`"
    done <<EOT
$(sprintbias_tests_entries "$tests")
EOT

    # Each reported item → a test to add, or a human check.
    items=$(printf '%s\n' "$report" | awk '
        function emit() { if (cur != "") print cur; cur = "" }
        /^[[:space:]]*$/ { emit(); next }
        /^[[:space:]]*([-*]|[0-9]+[.)])[[:space:]]+/ {
            emit(); sub(/^[[:space:]]*([-*]|[0-9]+[.)])[[:space:]]+/, ""); cur = $0; bul = 1; next }
        { sub(/^[[:space:]]+/, ""); cur = (cur == "") ? $0 : cur " " $0 }
        END { emit() }')
    while IFS= read -r item; do
        [ -n "$item" ] || continue
        first="$item"
        [ "${#first}" -gt 160 ] && first="${first:0:157}..."
        if printf '%s' "$item" | grep -qiE '^(human|signoff):'; then
            human="$human- [ ] $(printf '%s' "$first" | sed -E 's/^[A-Za-z]+:[[:space:]]*//')
"
        elif printf '%s' "$item" | grep -qiE '(^|[^a-z])(looks?|feels?|wording|tone|ugly|confusing|hard to read)([^a-z]|$)' \
            && ! printf '%s' "$item" | grep -qiE '(^|[^a-z])looks? (up|for|into)([^a-z]|$)'; then
            human="$human- [ ] $first
"
        else
            testable="$testable- [ ] Add a test that fails on this, then make it pass: $first${proofcmd:+ ($proofcmd)}
"
        fi
    done <<EOF
$items
EOF
    if [ -n "$proofcmd" ]; then
        if [ "$unattr" -eq 1 ]; then first="The failing tests pass"; else first="The original's tests still pass"; fi
        testable="$testable- [ ] $first: $proofcmd
"
    fi
    if [ "$unattr" -eq 1 ]; then first="the full suite of plan $plan"; else first="#$orig_id"; fi
    [ -n "$testable" ] || testable="- [ ] Name the test that proves $first is fixed, in backticks.
"

    SB_DW="$testable" SB_SO="$human" SB_REP="$report" SB_TITLE="$title" SB_PATH="$orig" SB_PROB="${6:-}" \
    awk -v oid="$orig_id" -v today="$today" -v signed="$signed" -v fence="$fence" \
        -v unattr="$unattr" -v pid="$plan" '
        BEGIN { dw = ENVIRON["SB_DW"]; so = ENVIRON["SB_SO"]; rep = ENVIRON["SB_REP"]
                otitle = ENVIRON["SB_TITLE"]; opath = ENVIRON["SB_PATH"] }
        /^## Problem[[:space:]]*$/ {
            print; print ""
            if (unattr && ENVIRON["SB_PROB"] != "") {
                print ENVIRON["SB_PROB"]
            } else if (unattr) {
                print "Plan " pid "\047s full suite failed at sign-off on " today ". The failure matched no"
                print "member\047s files, so it may predate the plan. The failing output is under"
                print "## Test log. Fix it in this task; the plan signs off once the suite is green."
            } else if (signed) {
                print "Task #" oid " (" otitle ") was signed off, then found broken on " today "."
                print "The reported problems are under ## Test log. Fix them in this task."
            } else {
                print "Task #" oid " (" otitle ") was sent back from review on " today "."
                print "The reported problems are under ## Test log. Fix them in this task; #" oid
                print "stays in review/ (Held) and releases its dependents once this lands."
            }
            print ""; skip = 1; next }
        /^## Done when \(automated\)[[:space:]]*$/ { print; print ""; printf "%s", dw; print ""; skip = 1; next }
        /^## Signoff \(human\)[[:space:]]*$/ { print; print ""; if (so != "") { printf "%s", so; print "" } ; skip = 1; next }
        /^## References[[:space:]]*$/ {
            print; print ""; print opath; print ""
            print "## Test log"; print ""
            if (unattr && ENVIRON["SB_PROB"] != "") print "- " today " · break pass at plan " pid " sign-off (no member named):"
            else if (unattr) print "- " today " · full suite failed at plan " pid " sign-off (no member matched):"
            else print "- " today " · " (signed ? "found broken after sign-off" : "sent back from review") " (#" oid "):"
            print ""
            print fence; print rep; print fence; print ""
            skip = 1; next }
        /^## / { skip = 0 }
        /^<!-- sb:hint  After work only/ || /^<!-- sb:hint[[:space:]]*$/ { skip = 0 }
        skip { next }
        { print }
    ' "$fix" > "$fix.tmp" && mv "$fix.tmp" "$fix"

    # Unattributed: the fix joins the plan as its last member; nothing is held.
    if [ "$unattr" -eq 1 ]; then
        sprintbias_plan_add_member "$plan_file" "$fid" || true
        SPRINTBIAS_FIX_ID="$fid"; SPRINTBIAS_FIX_TASK="$fix"
        echo "✓ Filed fix task #$fid → $fix"
        echo "  **Fixes**: none · **Crew**: none · **Plan**: $plan · **Tests**: ${tests:-none}"
        echo "  The failure matches no member's work, so no member is held; the orcha routes the fix."
        return 0
    fi
    # **Plan**: list the fix on the original's plan (the plan file is the
    # membership authority), right under the original's member line.
    case "$plan" in ""|none|None) ;; *)
        p=$(sprintbias_find_plan "$plan" 2>/dev/null || true)
        if [ -n "$p" ] && [ -f "$p" ]; then
            # Only a member line counts: inside ## Member tasks, or anywhere
            # when the plan has no such heading. Not found: add at the end.
            SB_LINE="- #$fid — $(task_title "$fix")" awk -v oid="$orig_id" '
                BEGIN { line = ENVIRON["SB_LINE"] }
                FNR == NR { if ($0 ~ /^## Member tasks[[:space:]]*$/) has = 1; next }
                { print }
                /^## Member tasks[[:space:]]*$/ { sec = 1; next }
                sec && /^## / { sec = 0 }
                !ins && (sec || !has) && $0 ~ ("^- (\\[[ xX]\\] )?#0*" oid "([^0-9]|$)") {
                    print line (($0 ~ /\r$/) ? "\r" : ""); ins = 1 }
                END { exit !ins }
            ' "$p" "$p" > "$p.tmp" && mv "$p.tmp" "$p" \
                || { rm -f "$p.tmp"; sprintbias_plan_add_member "$p" "$fid" >/dev/null 2>&1 || true; }
        fi
        sprintbias_set_task_plan "$fix" "$plan" >/dev/null || true ;;
    esac

    SPRINTBIAS_FIX_ID="$fid"; SPRINTBIAS_FIX_TASK="$fix"
    if [ "$signed" -eq 1 ]; then
        # Already signed off: a log line links the fix; nothing is held.
        sprintbias_add_test_log "$orig" "- $today · found broken after sign-off: $summary → fix #$fid"
        echo "✓ Filed fix task #$fid → $fix"
        echo "  **Fixes**: #$orig_id · **Crew**: ${crew:-none} · **Plan**: ${plan:-none}"
        echo "  #$orig_id stays in done/ (signed off); the fix is linked in its ## Test log"
        return 0
    fi
    # The original stays in review/ and holds its dependents until the fix lands.
    # A hand-written 'none' is no hold; earlier fixes stay listed.
    held=$(sprintbias_meta_value "$orig" "Held")
    case "$held" in none|None|NONE) held="" ;; esac
    held="${held:+$held, }fix #$fid"
    _sprintbias_write_field "$orig" "Held" "$held" || true
    sprintbias_add_test_log "$orig" "- $today · sent back: $summary → fix #$fid"

    echo "✓ Filed fix task #$fid → $fix"
    echo "  **Fixes**: #$orig_id · **Crew**: ${crew:-none} · **Plan**: ${plan:-none}"
    echo "  #$orig_id stays in review/ with **Held**: $held"

    # Dependent trace.
    for dep in $(sprintbias_dependents_of "$orig_id"); do
        dpath=$(sprintbias_task_path "$dep") || continue
        stage=$(sprintbias_task_stage "$dep")
        kind=""
        case "$stage" in
            done)   kind="signed off" ;;
            review) sprintbias_has_proof "$dpath" && kind="landed" ;;
        esac
        if [ -z "$kind" ]; then
            echo "  · #$dep ($stage) waits on #$orig_id — held until fix #$fid lands"
            continue
        fi
        sprintbias_add_test_log "$dpath" "- $today · re-check: prerequisite #$orig_id was sent back (fix #$fid); re-run this task's tests once #$fid lands"
        if [ "$stage" = "done" ]; then
            echo "  ⚑ #$dep is signed off (done/) and builds on #$orig_id — re-check line added, not moved"
        else
            echo "  ↺ #$dep ($kind) builds on #$orig_id — re-check line added to its ## Test log"
        fi
    done
    return 0
}

# sprintbias_unmet_deps FILE -> prints the space-separated dependency task IDs that
# are NOT yet met: those still in backlog/, next/, doing/, or blocked/, and
# those in review/ without a proof line (in review, unproven). Empty output
# means every declared dependency has landed (review/ with proof) or is signed
# off (done/), or none were declared — so the task is clear to run.
#
# Reads the '**Depends on**:' metadata field via sprintbias_iter_id_list. 'none',
# an empty value, or a missing field all mean no dependencies. An ID that
# resolves to no task file anywhere is treated as complete (the task finished
# and was archived), so a stale reference can never wedge a queue. Malformed
# tokens are ignored here (queue gating); validate-tasks.sh reports them.
# Lexicon: unmet deps put the task on hold (dependent) — they do not make it
# blocked. Self-clearing: as each dependency lands in review/ with proof, the
# dependent becomes runnable on the next pass with no human action.
sprintbias_unmet_deps() {
    local file="$1" raw id unmet=""
    raw=$(sprintbias_meta_value "$file" "Depends on")
    [ -z "$raw" ] && return 0
    while read -r kind tok; do
        [ "$kind" = "id" ] || continue
        id="$tok"
        # Missing → archived-complete; otherwise the shared landed rule decides.
        if [ -n "$(sprintbias_task_stage "$id")" ] && ! sprintbias_dep_landed "$id"; then
            unmet="$unmet $id"
        fi
    done <<EOF
$(sprintbias_iter_id_list "$raw")
EOF
    [ -n "$unmet" ] && printf '%s' "$unmet" | tr ' ' '\n' \
        | grep -E '^[0-9]+$' | sort -un | tr '\n' ' ' | sed 's/[[:space:]]*$//'
    return 0
}

# sprintbias_deps_not_sprint_ready FILE -> space-separated dependency task IDs
# that are still outside the sprint: sitting in backlog/ or blocked/. Empty
# output means every declared dependency is already in next/ or doing/ (in the
# sprint), finished (review/ or done/), folded, or archived (no file — treated
# as complete). Distinct from sprintbias_unmet_deps, which also treats next/
# and doing/ as unmet (those are frontier holds for *running* a task). This
# helper answers "may this task enter next/?" — a task whose prerequisite is
# still in backlog/ or blocked/ is not workable for the sprint yet.
sprintbias_deps_not_sprint_ready() {
    local file="$1" raw id class out=""
    raw=$(sprintbias_meta_value "$file" "Depends on")
    [ -z "$raw" ] && return 0
    while read -r kind tok; do
        [ "$kind" = "id" ] || continue
        id="$tok"
        # missing → done (archived-complete); folded is never open work.
        # Person work without a Safety hold never keeps a task out of next/.
        _sprintbias_locate "$id" && sprintbias_is_person_task "$_sb_loc" \
            && ! sprintbias_is_safety_hold "$_sb_loc" && continue
        class=$(sprintbias_classify_dep "$id" done)
        case "$class" in
            backlog|blocked) out="$out $id" ;;
        esac
    done <<EOF
$(sprintbias_iter_id_list "$raw")
EOF
    [ -n "$out" ] && printf '%s' "$out" | tr ' ' '\n' \
        | grep -E '^[0-9]+$' | sort -un | tr '\n' ' ' | sed 's/[[:space:]]*$//'
    return 0
}

# ── Dependency-graph helpers ─────────────────────────────────────────
# Shared primitives so work/chat/split stop inventing half-answers to the same
# three questions: what stage is a dep in, who depends on a task, and how do we
# rewrite edges when one id folds into another. Built on sprintbias_task_stage /
# sprintbias_task_path / sprintbias_meta_value / sprintbias_iter_id_list. Pure enough
# to unit-test without AI — they read and rewrite files under docs/tasks/ from
# the repo root, no network and no model. Reverse-edge reads honour both the
# canonical **Dependents** and the legacy **Blocks** spelling.

# Open lifecycle stages — the folders that still hold incomplete work. review/
# and done/ are complete. One source of truth so scripts stop copying the list.
# shellcheck disable=SC2034
SPRINTBIAS_OPEN_STAGES=(backlog next doing blocked)

# sprintbias_stage_is_open STAGE -> 0 if the stage holds incomplete work.
sprintbias_stage_is_open() {
    local s
    for s in "${SPRINTBIAS_OPEN_STAGES[@]}"; do
        [ "$s" = "$1" ] && return 0
    done
    return 1
}

# sprintbias_reverse_edge_value FILE -> the reverse-dependency list value.
# Prefers the canonical **Dependents**; falls back to legacy **Blocks** for one
# compatibility window. Empty when neither field is set. Single reader so no
# script re-invents the Dependents←Blocks fallback (chat-sprint's reverse_edge).
sprintbias_reverse_edge_value() {
    local v
    v=$(sprintbias_meta_value "$1" "Dependents")
    [ -n "$v" ] && { printf '%s' "$v"; return 0; }
    sprintbias_meta_value "$1" "Blocks"
}

# sprintbias_fold_target FILE -> the id a task was folded into, or empty.
# Recognizes both fold-note shapes sprintbias_rewrite_dep_id may leave:
#   <!-- folded into #B YYYY-MM-DD -->   (kept-file marker)
#   **Folded into**: B                   (header form)
sprintbias_fold_target() {
    local file="$1" v
    [ -f "$file" ] || return 0
    v=$(sprintbias_meta_value "$file" "Folded into")
    if [ -z "$v" ]; then
        v=$( { grep -m1 -oE '<!-- *folded into #?[0-9]+' "$file" 2>/dev/null || true; } \
                | grep -oE '[0-9]+' | head -1 )
    fi
    v="${v#\#}"
    printf '%s' "$v"
}

# sprintbias_classify_dep ID [MISSING_AS] -> exactly one classification token:
#   review|done|doing|next|backlog|blocked  — the stage the file sits in
#   folded                                  — the file carries a fold marker
#   missing                                 — no file resolves anywhere
# A folded file reports `folded` regardless of the stage it still occupies, so a
# kept-but-folded task never masquerades as open work.
#
# Missing-id policy is the caller's. When an id resolves to no file this prints MISSING_AS if given (or
# $SPRINTBIAS_DEP_MISSING_AS), else the literal `missing`. Pass `done` to adopt the
# archived-is-complete reading sprintbias_unmet_deps uses today.
sprintbias_classify_dep() {
    local id="$1" missing_as="${2:-${SPRINTBIAS_DEP_MISSING_AS:-missing}}"
    local stage path
    stage=$(sprintbias_task_stage "$id") || stage=""
    if [ -z "$stage" ]; then
        printf '%s' "$missing_as"
        return 0
    fi
    path=$(sprintbias_task_path "$id") || path=""
    if [ -n "$path" ] && [ -n "$(sprintbias_fold_target "$path")" ]; then
        printf 'folded'
        return 0
    fi
    printf '%s' "$stage"
    return 0
}

# sprintbias_dependents_of ID -> the task ids that depend on ID (its reverse
# edges), one per line, numeric-sorted and de-duped. Two sources, unioned:
#   • every task whose **Depends on** names ID (authoritative forward edge)
#   • ID's own **Dependents** / legacy **Blocks** field (declared reverse edge)
# Scans all lifecycle folders so an edge from an archived task still surfaces.
# --forward keeps only the first source (the stored field can lag): status <id>.
# One grep picks the files whose Depends on line could name ID (the id itself
# or a range); only those are parsed.
sprintbias_dependents_of() {
    local forward=0
    [ "${1:-}" = "--forward" ] && { forward=1; shift; }
    local id="$1" stage f raw kind tok out="" self files=()
    for stage in "${SPRINTBIAS_STAGES[@]}"; do
        for f in docs/tasks/"$stage"/*.md; do
            [ -e "$f" ] && sprintbias_is_task_name "${f##*/}" && files+=("$f")
        done
    done
    if [ ${#files[@]} -gt 0 ] && [[ "$id" =~ ^[0-9]+$ ]]; then
        while IFS= read -r f; do
            [ -n "$f" ] || continue
            raw=$(sprintbias_meta_value "$f" "Depends on")
            [ -z "$raw" ] && continue
            while read -r kind tok; do
                [ "$kind" = "id" ] || continue
                [ "$((10#$tok))" = "$((10#$id))" ] && out="$out $(task_id "$f")"
            done <<EOF
$(sprintbias_iter_id_list "$raw")
EOF
        done < <(grep -liE "depends on.*((^|[^0-9])0*${id}([^0-9]|\$)|[0-9]-[0-9])" "${files[@]}" 2>/dev/null)
    fi
    self=""
    [ "$forward" -eq 1 ] || self=$(sprintbias_task_path "$id") || self=""
    if [ -n "$self" ]; then
        raw=$(sprintbias_reverse_edge_value "$self")
        while read -r kind tok; do
            [ "$kind" = "id" ] && out="$out $tok"
        done <<EOF
$(sprintbias_iter_id_list "$raw")
EOF
    fi
    [ -n "$out" ] && printf '%s' "$out" | tr ' ' '\n' \
        | grep -E '^[0-9]+$' | sort -un
    return 0
}

# _sprintbias_rewrite_field FILE FIELD FROM TO
# When FILE's **FIELD** id-list names FROM, rewrite it to TO (drop FROM, keep the
# other ids in first-seen order, de-dup) and edit the line in place. Prints 0 and
# returns 0 when it changed the file, returns 1 otherwise. Range tokens (N-M)
# normalize to explicit ids — the honest cost of surgically breaking a folded id
# out of a range. Internal to the dep-graph rewrite helper.
_sprintbias_rewrite_field() {
    local file="$1" field="$2" from="$3" to="$4"
    local raw kind tok seen=" " ids="" changed=0 new
    raw=$(sprintbias_meta_value "$file" "$field")
    [ -z "$raw" ] && return 1
    case " $(sprintbias_iter_id_list "$raw" | awk '$1=="id"{print $2}' | tr '\n' ' ') " in
        *" $from "*) : ;;
        *) return 1 ;;
    esac
    while read -r kind tok; do
        [ "$kind" = "id" ] || continue
        if [ "$tok" = "$from" ]; then tok="$to"; changed=1; fi
        case "$seen" in *" $tok "*) continue ;; esac
        seen="$seen$tok "
        ids="$ids, $tok"
    done <<EOF
$(sprintbias_iter_id_list "$raw")
EOF
    [ "$changed" = 1 ] || return 1
    new="${ids#, }"
    [ -z "$new" ] && new="none"
    sed_inplace "s|^\([[:space:]]*\)\*\*${field}\*\*[[:space:]]*:.*|\1**${field}**: ${new}|" "$file"
    return 0
}

# sprintbias_rewrite_dep_id FROM TO
# Fold id FROM into TO across every open and archived task: rewrite each
# **Depends on** / **Dependents** / legacy **Blocks** line that names FROM so it
# names TO instead, and leave a one-line fold note on FROM's own file when it is
# kept (`<!-- folded into #TO YYYY-MM-DD -->`, idempotent). Prints one line per
# rewritten file so callers/tests can assert the reach. A positive API — the
# rebuild routes through sprintbias_iter_id_list, not a bag of sed against ids.
# Date comes from $SPRINTBIAS_TODAY when set (deterministic tests), else `date`.
sprintbias_rewrite_dep_id() {
    local from="$1" to="$2" stage f changed fromfile existing today
    [ -n "$from" ] && [ -n "$to" ] || {
        printf 'usage: sprintbias_rewrite_dep_id FROM TO\n' >&2; return 2; }
    for stage in "${SPRINTBIAS_STAGES[@]}"; do
        for f in docs/tasks/"$stage"/*.md; do
            [ -e "$f" ] || continue
            sprintbias_is_task_name "${f##*/}" || continue
            changed=0
            _sprintbias_rewrite_field "$f" "Depends on" "$from" "$to" && changed=1
            _sprintbias_rewrite_field "$f" "Dependents" "$from" "$to" && changed=1
            _sprintbias_rewrite_field "$f" "Blocks" "$from" "$to" && changed=1
            [ "$changed" = 1 ] && printf '%s\n' "$f"
        done
    done
    fromfile=$(sprintbias_task_path "$from") || fromfile=""
    if [ -n "$fromfile" ]; then
        existing=$(sprintbias_fold_target "$fromfile")
        if [ "$existing" != "$to" ]; then
            today="${SPRINTBIAS_TODAY:-$(date +%Y-%m-%d)}"
            printf '\n<!-- folded into #%s %s -->\n' "$to" "$today" >> "$fromfile"
        fi
    fi
    return 0
}

# _sprintbias_write_field FILE FIELD VALUE
# Set **FIELD**'s value in FILE. Rewrites the line in place when the field is
# present (preserving indentation); otherwise inserts "**FIELD**: VALUE" right
# after the **Depends on** line. Returns 1 when the field is absent and there is
# no **Depends on** anchor to insert after. FIELD is a plain label; VALUE is a
# trusted id-list or 'none'. Internal to sprintbias_ensure_reciprocal.
_sprintbias_write_field() {
    local file="$1" field="$2" value="$3" tmp
    if grep -qiE "^[[:space:]]*\*\*${field}\*\*[[:space:]]*:" "$file" 2>/dev/null; then
        sed_inplace "s|^\([[:space:]]*\)\*\*${field}\*\*[[:space:]]*:.*|\1**${field}**: ${value}|" "$file"
        return 0
    fi
    grep -qiE '^[[:space:]]*\*\*Depends on\*\*[[:space:]]*:' "$file" 2>/dev/null || return 1
    tmp=$(mktemp "${TMPDIR:-/tmp}/sprintbias-field.XXXXXX") || return 1
    awk -v f="$field" -v v="$value" '
        { print }
        !ins && $0 ~ /^[[:space:]]*\*\*Depends on\*\*[[:space:]]*:/ {
            match($0, /^[[:space:]]*/); ind=substr($0, 1, RLENGTH)
            print ind "**" f "**: " v
            ins=1
        }
    ' "$file" > "$tmp" && cat "$tmp" > "$file"
    rm -f "$tmp"
    return 0
}

# sprintbias_ensure_reciprocal DEP DEPENDENT
# Make "DEPENDENT depends on DEP" reciprocal: ensure DEP's reverse-edge field
# lists DEPENDENT. No-op when DEP has no file or already lists DEPENDENT. Writes
# to the canonical **Dependents** unless only the legacy **Blocks** is present.
# Prints DEP's file path when it changed it. Optional convenience.
sprintbias_ensure_reciprocal() {
    local dep="$1" dependent="$2" depfile field raw kind tok new seen=" "
    depfile=$(sprintbias_task_path "$dep") || depfile=""
    [ -n "$depfile" ] || return 0
    field="Dependents"
    if [ -z "$(sprintbias_meta_value "$depfile" "Dependents")" ] \
       && [ -n "$(sprintbias_meta_value "$depfile" "Blocks")" ]; then
        field="Blocks"
    fi
    raw=$(sprintbias_reverse_edge_value "$depfile")
    while read -r kind tok; do
        [ "$kind" = "id" ] || continue
        [ "$tok" = "$dependent" ] && return 0
        case "$seen" in *" $tok "*) continue ;; esac
        seen="$seen$tok "
        new="${new:+$new, }$tok"
    done <<EOF
$(sprintbias_iter_id_list "$raw")
EOF
    new="${new:+$new, }$dependent"
    _sprintbias_write_field "$depfile" "$field" "$new" && printf '%s\n' "$depfile"
    return 0
}

# ── Declared files: the one path reader ──────────────────────────────
# Files every task appends to (a changelog) never hold two tasks apart: each
# agent re-reads before its edit and adds only its own lines.
# PARALLEL_SHARED_FILES in config lists them; none turns the exemption off.
# sprintbias_shared_files_init sets SPRINTBIAS_SHARED_FILES once per shell;
# call it in the parent shell before a loop of $(sprintbias_declared_files …).
sprintbias_shared_files_init() {
    [ -n "${SPRINTBIAS_SHARED_SET:-}" ] && return 0
    SPRINTBIAS_SHARED_FILES="$(sprintbias_cfg PARALLEL_SHARED_FILES)"
    case "$SPRINTBIAS_SHARED_FILES" in
        "") SPRINTBIAS_SHARED_FILES="CHANGELOG.md" ;;
        none) SPRINTBIAS_SHARED_FILES="" ;;
    esac
    SPRINTBIAS_SHARED_SET=1
}

# sprintbias_declared_files FILE [all] -> the files a task says it will change,
# one per line: its **Touching:** line (the ## Grounding announcement,
# sprintbias_parallel_rule). work's file-collision check and plan check's
# overlap groups both read paths here, so they agree on what a path is.
# References are files a task reads, so they hold nothing apart. The label may
# be bold, a bullet (- **Touching:**) or plain (Touching:); one inside a fenced
# code example is skipped. A label with nothing after it reads the bullet list
# directly under it.
# - Decided: the bullet-list form is read too. Agents write lists that way,
#   and a missed path is a silent conflict; it costs a few lines of awk.
# A link keeps its target, other parentheticals are notes; quotes, backticks,
# commas and :N line numbers drop; {a,b} expands (spaces inside braces drop,
# an unclosed brace closes at the word's end, at most 64 paths per word).
# ./ and // collapse and the repo root is stripped from an absolute path.
# A word counts as a path when it holds a '/' (a URL does not; N/A, I/O, 24/7
# and and/or are prose), ends in a 1-5 letter extension after a name (e.g, v2.0
# and Node.js are prose), is a dotfile (.env), or is a known dotless name
# (Makefile, Dockerfile, LICENSE). Prints nothing when the task has no
# Touching line — such a task conflicts with none.
# With all, it also reads the ## References and ### Files changed sections
# (column-0 headings) and tags each line: "T<TAB>path" (Touching),
# "R<TAB>path" (References), "F<TAB>path" (Files changed), unique per tag.
sprintbias_declared_files() {
    local f="$1" mode="${2:-}" root="$PWD"
    [ -f "$f" ] || return 0
    sprintbias_shared_files_init
    [ "$root" = "/" ] && root=""
    awk -v root="$root" -v mode="$mode" -v shared=" ${SPRINTBIAS_SHARED_FILES:-} " "$SPRINTBIAS_AWK_FENCE"'
    function add(p,    lp) {
      if (index(p, "://")) return
      if (p ~ /^([A-Za-z]\.)+[A-Za-z]?\.$/) return            # e.g. i.e. U.S.
      sub(/#.*/, "", p)
      while (p ~ /[.:]$/) p = substr(p, 1, length(p) - 1)
      sub(/:[0-9]+(-[0-9]+)?(:[0-9]+)?$/, "", p)              # :12  :3-40  :12:5
      if (root != "" && index(p, root "/") == 1) p = substr(p, length(root) + 2)
      gsub(/\/\/+/, "/", p)
      while (sub(/\/\.\//, "/", p)) ;
      while (substr(p, 1, 2) == "./") p = substr(p, 3)
      if (p == "" || p == "/" || p == ".") return
      if (p ~ /[$`\\*?|&=!<>^%~]/) return
      if (index(p, "/")) {
        if (p !~ /[.]/ && p ~ /^[^\/]+\/[^\/]+$/) {            # one slash, no dot
          lp = tolower(p)
          if (lp ~ /^[a-z]\/[a-z]$/ || lp ~ /^[0-9]+\/[0-9]+$/) return
          if (lp ~ /^(and\/or|or\/and|read\/write|client\/server|input\/output|tcp\/ip|yes\/no|on\/off|either\/or|true\/false)$/) return
        }
      } else if (p ~ /^(e\.g|i\.e|Ph\.D|Node\.js|Next\.js|Nuxt\.js|Vue\.js|React\.js|Express\.js)$/) {
        return
      } else if (!(p ~ /^[^.][^\/]*\.[A-Za-z][A-Za-z]?[A-Za-z]?[A-Za-z]?[A-Za-z]?$/ ||
                   p ~ /^\.[A-Za-z0-9_][A-Za-z0-9_.-]*$/ ||
                   p ~ /^[A-Z][A-Za-z]*file$/ ||
                   p ~ /^(LICENSE|README|CODEOWNERS|NOTICE|COPYING|AUTHORS|VERSION)$/)) {
        return
      }
      if (index(shared, " " p " ") || ((tag SUBSEP p) in seen)) return
      seen[tag SUBSEP p] = 1
      if (mode == "all") print tag "\t" p; else print p
    }
    # brace(W): W with its first {a,b} group expanded, recursively; NOUT caps it.
    function brace(w,    s, e, i, c, d, n, pre, inner, post, start) {
      if (NOUT >= 64) return
      s = index(w, "{")
      if (s == 0) { NOUT++; add(w); return }
      d = 0; e = 0; n = length(w)
      for (i = s; i <= n; i++) {
        c = substr(w, i, 1)
        if (c == "{") d++
        else if (c == "}" && --d == 0) { e = i; break }
      }
      if (e == 0) { NOUT++; add(w); return }
      pre = substr(w, 1, s - 1); inner = substr(w, s + 1, e - s - 1); post = substr(w, e + 1)
      d = 0; start = 1; n = length(inner)
      for (i = 1; i <= n + 1; i++) {
        c = (i <= n) ? substr(inner, i, 1) : ","
        if (c == "{") d++
        else if (c == "}") d--
        else if (c == "," && d == 0) { brace(pre substr(inner, start, i - start) post); start = i + 1 }
      }
    }
    function word(w) { if (w != "") { NOUT = 0; brace(w) } }
    function line(s,    m, t, i, c, d, w, n) {
      while (match(s, /\[[^\]]*\]\([^)]*\)/)) {                # [text](target) -> target
        m = substr(s, RSTART, RLENGTH); sub(/^\[[^\]]*\]\(/, "", m); sub(/\)$/, "", m)
        s = substr(s, 1, RSTART - 1) " " m " " substr(s, RSTART + RLENGTH)
      }
      gsub(/\([^)]*\)/, "", s)
      w = ""; d = 0; n = length(s)
      for (i = 1; i <= n; i++) {
        c = substr(s, i, 1)
        if (c == "{") d++
        else if (c == "}" && d > 0) d--
        if (d > 0) { if (c != " " && c != "\t") w = w c; continue }
        if (c == " " || c == "\t" || index(",;`*\"\047()[]<>", c)) { word(w); w = ""; continue }
        w = w c
      }
      while (d-- > 0) w = w "}"
      word(w)
    }
    BEGIN { tag = "T" }
    { gsub(/\r/, "") }
    sb_fence($0, fence) { fence = !fence; next }
    fence { next }
    list {
      if ($0 ~ /^[[:space:]]*$/ && !started) next
      if ($0 ~ /^[[:space:]]*[-*+][[:space:]]/) { started = 1; s = $0; sub(/^[[:space:]]*[-*+][[:space:]]+/, "", s); tag = "T"; line(s); next }
      if (mode != "all") exit
      list = 0
    }
    !touched && /^[[:space:]]*([-*+][[:space:]]+)?(\*\*Touching(:\*\*|\*\*[[:space:]]*:)|Touching:)/ {
      s = $0; sub(/^[^:]*:(\*\*)?/, "", s)
      if (s ~ /^[[:space:]]*$/) { list = 1; touched = 1; next }
      tag = "T"; line(s)
      if (mode != "all") exit
      touched = 1; next
    }
    mode == "all" && /^#+[[:space:]]/ {
      sec = ""
      if ($0 ~ /^## References[[:space:]]*$/) sec = "R"
      else if ($0 ~ /^### Files changed[[:space:]]*$/) sec = "F"
      next
    }
    # A bold field line (**Proof**:, **Breaker**:) ends the section: its
    # paths are tests run, not files changed.
    mode == "all" && sec != "" && /^\*\*[A-Za-z][^*]*(\*\*[[:space:]]*:|:\*\*)/ { sec = ""; next }
    mode == "all" && sec != "" && $0 !~ /^[[:space:]]*$/ {
      s = $0; sub(/^[[:space:]]*([-*+][[:space:]]+)?/, "", s); tag = sec; line(s)
    }
  ' "$f" 2>/dev/null || true
  return 0
}

# ── Plan shape: critical path, overlap, oversized members ────────────
# The rule, written once here and in help/plan.md (plan check). A member's
# kinds are read from its title, ## Problem and ## Done when (backticked code
# dropped, whole words, case ignored):
#   migration     migration, migrate, schema, column, table, backfill
#   rule change   rule, permission, policy, validation, sign-in, auth, behavior
#   UI            screen, page, form, button, UI, view
#   suite update  a line that updates (update, rewrite, adjust, migrate) suites
#                 or tests
# A member is flagged split when it spans 3 or more kinds, has more than 8
# Done when items, or lists more than 15 Touching paths. It is flagged sweep
# when one Done when item updates existing suites en masse: 10 or more suites,
# or all/every suite. Its size score is Done when items + Touching paths
# + 3 per kind + 5 for a sweep (larger reads bigger; a launch order may sort by it).
SPRINTBIAS_SHAPE_KINDS_MAX=3
SPRINTBIAS_SHAPE_DONE_MAX=8
SPRINTBIAS_SHAPE_TOUCH_MAX=15
SPRINTBIAS_SHAPE_SWEEP_MIN=10

# _sprintbias_shape_rows "COUNTS" FILE... -> one row per FILE (COUNTS holds its
# Touching path count, space-separated, in FILE order), fields split by US:
#   file kinds done touching score flag reason deps owner
# kinds: comma list (migration,rule,ui,suites); flag: split | sweep |
# split,sweep | empty; reason: plain words; deps: the **Depends on** ids,
# space-separated (sprintbias_iter_id_list's reading: N, #N, N-M); owner: human
# for an **Owner**: human task. One awk over every file.
_sprintbias_shape_rows() {
    local counts="$1"; shift
    [ "$#" -gt 0 ] || return 0
    LC_ALL=C awk -v counts="$counts" -v US=$'\037' \
        -v kmax="$SPRINTBIAS_SHAPE_KINDS_MAX" -v dmax="$SPRINTBIAS_SHAPE_DONE_MAX" \
        -v tmax="$SPRINTBIAS_SHAPE_TOUCH_MAX" -v smin="$SPRINTBIAS_SHAPE_SWEEP_MIN" \
        "$SPRINTBIAS_AWK_FENCE"'
    BEGIN { nc = split(counts, tcs, " ") }
    function has(t, w) { return index(t, " " w " ") > 0 }
    function norm(s) {
        s = tolower(s); gsub(/`[^`]*`/, " ", s); gsub(/[^a-z0-9]+/, " ", s)
        return " " s " "
    }
    function scan(raw, indone,    t, n, rest, num) {
        t = norm(raw)
        if (has(t, "migration") || has(t, "migrations") || has(t, "migrate") || has(t, "migrates") ||
            has(t, "schema") || has(t, "schemas") || has(t, "column") || has(t, "columns") ||
            has(t, "table") || has(t, "tables") || has(t, "backfill") || has(t, "backfills")) k["migration"] = 1
        if (has(t, "rule") || has(t, "rules") || has(t, "permission") || has(t, "permissions") ||
            has(t, "policy") || has(t, "policies") || has(t, "validation") || has(t, "sign in") ||
            has(t, "signin") || has(t, "auth") || has(t, "behavior") || has(t, "behaviour")) k["rule"] = 1
        if (has(t, "screen") || has(t, "screens") || has(t, "page") || has(t, "pages") ||
            has(t, "form") || has(t, "forms") || has(t, "button") || has(t, "buttons") ||
            has(t, "ui") || has(t, "view") || has(t, "views")) k["ui"] = 1
        if ((t ~ / (update|updates|updated|updating|rewrite|rewrites|rewritten|adjust|adjusts|adjusted|migrate|migrates) /) &&
            (t ~ / (suite|suites|tests|specs) /)) {
            k["suites"] = 1
            if (indone) {
                if (t ~ / (all|every) (the )?(existing )?(test )?(suite|suites|tests|specs) /) { sweep = 1; if (sweepn == "") sweepn = "all" }
                rest = t
                while (match(rest, / [0-9]+ (existing )?(test )?(suites|tests|specs) /)) {
                    num = substr(rest, RSTART + 1) + 0
                    if (num >= smin) { sweep = 1; if (sweepn == "" || (sweepn != "all" && num > sweepn + 0)) sweepn = num }
                    rest = substr(rest, RSTART + RLENGTH - 1)
                }
            }
        }
    }
    function deplist(v,    n, i, a, t, lo, hi, j) {
        gsub(/[,\r]/, " ", v); deps = ""
        if (tolower(v) ~ /^[[:space:]]*(none|n\/a|-)/) return
        n = split(v, a, /[[:space:]]+/)
        for (i = 1; i <= n; i++) {
            t = a[i]; sub(/^#/, "", t)
            if (t ~ /^[0-9]+-[0-9]+$/) {
                lo = substr(t, 1, index(t, "-") - 1) + 0; hi = substr(t, index(t, "-") + 1) + 0
                if (lo <= hi && hi - lo < 1000) for (j = lo; j <= hi; j++) deps = deps " " j
            } else if (t ~ /^[0-9]+$/) deps = deps " " (t + 0)
        }
    }
    function flush(    nk, kinds, words, reason, flag, score, tc) {
        if (fn == "") return
        tc = tcs[fi] + 0; nk = 0; kinds = ""; words = ""
        if ("migration" in k) { nk++; kinds = kinds ",migration"; words = words " + migration" }
        if ("rule" in k)      { nk++; kinds = kinds ",rule";      words = words " + rule change" }
        if ("ui" in k)        { nk++; kinds = kinds ",ui";        words = words " + UI" }
        if ("suites" in k)    { nk++; kinds = kinds ",suites"
            words = words (sweep ? " + suite sweep (" (sweepn == "all" ? "all suites" : sweepn " suites") ")" : " + suite update") }
        kinds = substr(kinds, 2); words = substr(words, 4)
        flag = ""; reason = ""
        if (nk >= kmax || done > dmax || tc > tmax) {
            flag = "split"
            if (nk >= kmax) reason = words
            if (done > dmax) reason = reason (reason == "" ? "" : "; ") done " Done when items"
            if (tc > tmax) reason = reason (reason == "" ? "" : "; ") tc " Touching paths"
        }
        if (sweep) {
            flag = flag (flag == "" ? "" : ",") "sweep"
            if (reason == "") reason = "suite sweep (" (sweepn == "all" ? "all suites" : sweepn " suites") ")"
        }
        score = done + tc + 3 * nk + (sweep ? 5 : 0)
        print fn US kinds US done US tc US score US flag US reason US substr(deps, 2) US owner
    }
    # An empty file has no FNR == 1: it still gets its (blank) row, so rows
    # stay one per FILE in order and COUNTS stays aligned.
    function blanks(upto) { while (fi + 1 < upto) { fi++; tc = tcs[fi] + 0; print ARGV[fi] US "" US 0 US tc US tc US "" US "" US "" US "" } }
    FNR == 1 { flush(); for (a = fi + 1; a < ARGC && ARGV[a] != FILENAME; a++) ; blanks(a)
               fn = FILENAME; fi++; split("", k); sweep = 0; sweepn = ""; done = 0
               fence = 0; sec = ""; deps = ""; gotdeps = 0; owner = ""; gotown = 0; title = 0 }
    { gsub(/\r/, "") }
    sb_fence($0, fence) { fence = !fence; next }
    fence { next }
    !gotdeps && tolower($0) ~ /^[[:space:]]*\*\*depends on(\*\*[[:space:]]*:|:\*\*)/ {
        v = $0; sub(/^[^:]*:(\*\*)?[[:space:]]*/, "", v); deplist(v); gotdeps = 1; next
    }
    !gotown && tolower($0) ~ /^[[:space:]]*\*\*owner(\*\*[[:space:]]*:|:\*\*)/ {
        v = tolower($0); sub(/^[^:]*:(\*\*)?[[:space:]]*/, "", v); gsub(/[`*]/, "", v)
        if (v ~ /^[[:space:]]*human/) owner = "human"; gotown = 1; next
    }
    !title && /^# / { title = 1; scan($0, 0); next }
    /^## / {
        sec = ""
        if ($0 ~ /^## Problem/) sec = "p"
        else if ($0 ~ /^## (Done when|Success criteria)/) sec = "d"
        next
    }
    sec == "p" { scan($0, 0); next }
    sec == "d" {
        if ($0 ~ /^[[:space:]]*[-*][[:space:]]*\[[ xX]\][[:space:]]*[^[:space:]]/) done++
        scan($0, 1)
    }
    END { flush(); blanks(ARGC) }
    ' "$@" 2>/dev/null || true
}

# sprintbias_task_shape FILE... -> one row per existing FILE, US-separated:
#   file kinds done touching score flag reason deps owner
# (see _sprintbias_shape_rows). The one shape rule: plan check and plan start
# read it here, and so may any later reader of a task's size.
sprintbias_task_shape() {
    local f counts="" files=()
    sprintbias_shared_files_init
    for f in "$@"; do
        [ -f "$f" ] || continue
        files+=("$f")
        counts="$counts $(sprintbias_declared_files "$f" | grep -c . || true)"
    done
    [ ${#files[@]} -gt 0 ] || return 0
    _sprintbias_shape_rows "$counts" "${files[@]}"
}

# sprintbias_plan_shape PLAN_FILE [flags] -> the Shape block plan check prints
# (two-space indent), or with flags only the oversized-member warnings plan
# start prints. Nothing for a plan with no members. Advice only: it changes no
# file and its exit is always 0.
#   Shape    member count, critical path (the longest **Depends on** chain
#            inside the plan, in tasks), widest (the most members at one depth
#            of that layering: what can run at once), missing task files
#   Path     the chain itself, when it is 2 or longer
#   Cycle    members whose Depends on loop; named once, left out of the path
#   Overlap  members that edit the same path (a Touching or Files changed
#            path), one line per set of members with the paths they share.
#            A References path is a read and holds nothing apart, as in work.
#   Flags    one line per oversized member still in backlog/, next/ or
#            blocked/ (landed work cannot be split): split and/or sweep with
#            its reason; a blocked/ one is acted on once it leaves blocked/
# Path and widest count agent work only: an **Owner**: human task (the plan's
# human test, a person step) is a member but no link in the chain. A
# dependency outside the plan adds nothing. One awk per member for its paths,
# one for every member's shape, one for the graph.
sprintbias_plan_shape() {
    local plan="$1" mode="${2:-}" id f st total=0 missing=0 counts="" paths="" p rows
    local files=() meta=""
    for id in $(sprintbias_plan_member_ids "$plan"); do
        total=$((total + 1))
        if ! _sprintbias_locate "$id"; then missing=$((missing + 1)); continue; fi
        f="$_sb_loc"; st="${f#docs/tasks/}"; st="${st%%/*}"
        p="$(sprintbias_declared_files "$f" all)"
        counts="$counts $(printf '%s\n' "$p" | grep -c '^T	' || true)"
        [ -n "$p" ] && paths="$paths$(printf '%s\n' "$p" | awk -v id="$id" -F'\t' '$1 != "R" {print "P\t" id "\t" $2}')"$'\n'
        files+=("$f"); meta="$meta$id $st"$'\n'
    done
    [ "$total" -gt 0 ] || return 0
    rows=""
    [ ${#files[@]} -gt 0 ] && rows="$(_sprintbias_shape_rows "$counts" "${files[@]}")"
    { printf '%s' "$meta" | awk '{print "M\t" $1 "\t" $2}'
      printf '%s\n' "$rows" | awk -F$'\037' 'NF {print "S\t" NR "\t" $2 "\t" $6 "\t" $7 "\t" $8 "\t" $9}'
      printf '%s' "$paths"
    } | awk -F'\t' -v mode="$mode" -v total="$total" -v missing="$missing" '
    $1 == "M" { n++; ids[n] = $2 + 0; stage[n] = $3; pos[$2 + 0] = n; next }
    $1 == "S" { r = $2; flag[r] = $4; reason[r] = $5; dep[r] = $6; own[r] = $7; next }
    $1 == "P" {
        i = pos[$2 + 0]; pth = $3; sub(/\/+$/, "", pth); if (pth == "") next
        if (!((pth SUBSEP i) in pm)) { pm[pth SUBSEP i] = 1; pl[pth] = pl[pth] " " i; pc[pth]++
            if (!(pth in pseen)) { pseen[pth] = 1; porder[++np] = pth } }
        next
    }
    END {
        # Graph over agent members: edges inside the plan only.
        for (i = 1; i <= n; i++) { inplan[i] = (own[i] != "human") }
        for (i = 1; i <= n; i++) {
            if (!inplan[i]) continue
            m = split(dep[i], d, " ")
            for (j = 1; j <= m; j++) {
                t = d[j] + 0
                if (!(t in pos)) continue
                x = pos[t]; if (!inplan[x] || ((x SUBSEP i) in edge)) continue
                edge[x SUBSEP i] = 1; nd[i]++; out[x] = out[x] " " i
                ins[i] = ins[i] " " x
            }
        }
        # Cycles: prune members with no live prerequisite, then members with
        # no live dependent; what is left loops.
        for (i = 1; i <= n; i++) live[i] = inplan[i]
        do { ch = 0
            for (i = 1; i <= n; i++) if (live[i]) {
                m = split(ins[i], d, " "); c = 0
                for (j = 1; j <= m; j++) if (live[d[j]]) c++
                if (c == 0) { live[i] = 0; ch = 1 }
            }
        } while (ch)
        for (i = 1; i <= n; i++) live2[i] = live[i]
        do { ch = 0
            for (i = 1; i <= n; i++) if (live2[i]) {
                m = split(out[i], d, " "); c = 0
                for (j = 1; j <= m; j++) if (live2[d[j]]) c++
                if (c == 0) { live2[i] = 0; ch = 1 }
            }
        } while (ch)
        # A survivor loops only when it reaches itself: a member between two
        # loops survives both prunes but is no part of either.
        for (i = 1; i <= n; i++) if (live2[i]) {
            split("", vis); qh = 1; qt = 0; m = split(out[i], d, " ")
            for (j = 1; j <= m; j++) if (live2[d[j]] && !(d[j] in vis)) { vis[d[j]] = 1; q[++qt] = d[j] }
            while (qh <= qt && !(i in vis)) { x = q[qh++]; m = split(out[x], d, " ")
                for (j = 1; j <= m; j++) if (live2[d[j]] && !(d[j] in vis)) { vis[d[j]] = 1; q[++qt] = d[j] } }
            if (i in vis) incyc[i] = 1
        }
        split("", q)
        cyc = ""; ncyc = 0; for (i = 1; i <= n; i++) if (incyc[i]) { ncyc++; cyc = cyc " #" ids[i] }
        # Longest-path layering over the rest (Kahn), cycle members dropped.
        qh = 1; qt = 0
        for (i = 1; i <= n; i++) if (inplan[i] && !incyc[i]) {
            m = split(ins[i], d, " "); c = 0
            for (j = 1; j <= m; j++) if (!incyc[d[j]]) c++
            indeg[i] = c; depth[i] = 1; par[i] = 0
            if (c == 0) q[++qt] = i
        }
        while (qh <= qt) {
            x = q[qh++]
            m = split(out[x], d, " ")
            for (j = 1; j <= m; j++) { y = d[j]; if (incyc[y]) continue
                if (depth[x] + 1 > depth[y] || (depth[x] + 1 == depth[y] && ids[x] < ids[par[y]])) { depth[y] = depth[x] + 1; par[y] = x }
                if (--indeg[y] == 0) q[++qt] = y }
        }
        best = 0; bi = 0
        for (k = 1; k <= qt; k++) { x = q[k]; lv[depth[x]]++
            if (depth[x] > best || (depth[x] == best && ids[x] < ids[bi])) { best = depth[x]; bi = x } }
        wide = 0; for (l in lv) if (lv[l] > wide) wide = lv[l]
        if (mode != "flags") {
            s = "  Shape:       " total " member" (total == 1 ? "" : "s") " · critical path " best " task" (best == 1 ? "" : "s") " · widest " wide " at once"
            if (missing > 0) s = s " · missing " missing
            print s
            if (best >= 2) { chain = ""; for (x = bi; x; x = par[x]) chain = "#" ids[x] (chain == "" ? "" : " → " chain); print "  Path:        " chain }
            if (cyc != "") print "  Cycle:      " cyc " — " (ncyc == 1 ? "its Depends on names itself" : "their Depends on loops") "; left out of the path"
            # Paths overlap as work.sh _paths_overlap reads them: a directory
            # holds its files, a partial path (lib.sh) names the longer one it
            # ends in. The shorter folds its members into each longer path and
            # is not listed itself.
            for (a = 1; a <= np; a++) { pa = porder[a]
                for (b = 1; b <= np; b++) { pb = porder[b]
                    if (length(pa) >= length(pb)) continue
                    if (index(pb, pa "/") != 1 && substr(pb, length(pb) - length(pa)) != "/" pa && index(pb, "/" pa "/") == 0) continue
                    fold[pa] = 1
                    for (i = 1; i <= n; i++) if (((pa SUBSEP i) in pm) && !((pb SUBSEP i) in pm)) { pm[pb SUBSEP i] = 1; grew[pb] = 1 }
                } }
            for (k = 1; k <= np; k++) { p = porder[k]; if (!(p in grew)) continue
                pl[p] = ""; pc[p] = 0; for (i = 1; i <= n; i++) if ((p SUBSEP i) in pm) { pl[p] = pl[p] " " i; pc[p]++ } }
            # Overlap: one line per set of members sharing paths.
            ng = 0
            for (k = 1; k <= np; k++) { p = porder[k]; if (pc[p] < 2 || (p in fold)) continue
                key = pl[p]; if (!(key in gi)) { gi[key] = ++ng; gkey[ng] = key; gsz[ng] = pc[p] }
                g = gi[key]; gp[g] = gp[g] (gn[g]++ < 3 ? (gp[g] == "" ? "" : ", ") p : "") }
            shown = 0; pre = "  Overlap:     "
            for (want = n; want >= 2 && shown < 6; want--) for (g = 1; g <= ng && shown < 6; g++) if (gsz[g] == want) {
                m = split(gkey[g], d, " "); who = ""
                for (j = 1; j <= m; j++) who = who (who == "" ? "" : " ") "#" ids[d[j]]
                print pre who "  " gp[g] (gn[g] > 3 ? " +" (gn[g] - 3) " more" : ""); pre = "               "; shown++
            }
            if (ng > shown) print "               +" (ng - shown) " more overlap group(s)"
        }
        pre = (mode == "flags") ? "⚠ " : "  Flags:       "
        for (i = 1; i <= n; i++) {
            if (flag[i] == "" || (stage[i] != "backlog" && stage[i] != "next" && stage[i] != "blocked")) continue
            w = flag[i]; sub(/,/, ", ", w)
            tail = (flag[i] ~ /split/) ? "plan think splits it" : "plan think moves the sweep to its own task"
            if (flag[i] == "split,sweep") tail = "plan think splits it and moves the sweep out"
            if (stage[i] == "blocked") tail = tail " once it leaves blocked/"
            printf "%s#%-5s %s: %s — %s\n", pre, ids[i], w, reason[i], tail
            if (mode != "flags") pre = "               "
        }
    }'
    return 0
}

# ── Plan-membership reverse index ────────────────────────────────────
# The plan FILE member list is the single authority for "who is in a plan"; the
# task **Plan** field is only a reverse index onto it. These helpers keep the
# two in sync without inventing a second membership algorithm: one reader over
# docs/plans/*.md decides membership, and the task field is rewritten to match
# — never the other direction. A task carries ONE primary
# **Plan** id (the lowest-numbered plan that lists it); any extra memberships
# live only on the plan files. Migrate on touch — done/ is never mass-rewritten.

SPRINTBIAS_PLANS_DIR="${SPRINTBIAS_PLANS_DIR:-docs/plans}"

# sprintbias_plan_member_ids PLAN_FILE -> member task ids, one per line, de-duped
# in first-seen order. Reads the "- #ID — title" member lines (checkbox
# optional). Same extraction plan-start.sh uses to collect members, so the two
# never disagree on who a plan lists. A padded id reads as the task's own id
# (#007 is task 7), because task files carry unpadded ids.
sprintbias_plan_member_ids() {
    local id
    _sprintbias_plan_read "$1"
    for id in $_sb_members; do printf '%s\n' "$id"; done
}

# _sprintbias_plan_read PLAN_FILE -> one pure-bash pass over the plan file,
# no subshell: sets _sb_members (the member ids, space-separated, as
# sprintbias_plan_member_ids lists them), _sb_title (as sprintbias_plan_title
# reads it) and _sb_latch (the **Status:** latch, whitespace removed).
# Members come from the ## Member tasks section only (up to the next ##
# heading), so a "- #N is decided" note elsewhere never makes N a member. A
# plan with no such heading (hand-written, older) lists members from the whole
# file, as before.
_sprintbias_plan_read() {
    local line n re='^- (\[[ xX]\] )?#([0-9]+)' tre='^Task [0-9]*: *' pre='^Plan [0-9]*: *' gott=0 gotl=0
    local sec=0 seen=0 all="" mre='^## Member tasks[[:space:]]*$'
    _sb_members=""; _sb_title=""; _sb_latch=""
    [ -f "$1" ] || return 0
    while IFS= read -r line || [ -n "$line" ]; do
        line="${line%$'\r'}"
        if [[ "$line" =~ $mre ]]; then
            sec=1; seen=1; continue
        elif [ "$sec" = 1 ] && [ "${line#\#\# }" != "$line" ]; then
            sec=0
        fi
        if [[ "$line" =~ $re ]]; then
            n="${BASH_REMATCH[2]}"; n="${n#"${n%%[!0]*}"}"; n="${n:-0}"
            case " $all " in *" $n "*) ;; *) all="${all:+$all }$n" ;; esac
            [ "$sec" = 1 ] || continue
            case " $_sb_members " in *" $n "*) ;; *) _sb_members="${_sb_members:+$_sb_members }$n" ;; esac
        elif [ "$gott" = 0 ] && [ "${line#\# }" != "$line" ]; then
            gott=1; line="${line//$'\r'/}"; line="${line#\#}"; line="${line#"${line%%[! ]*}"}"
            # task_title drops "Task N: ", then sprintbias_plan_title "Plan N: ".
            [[ "$line" =~ $tre ]] && line="${line:${#BASH_REMATCH[0]}}"
            [[ "$line" =~ $pre ]] && line="${line:${#BASH_REMATCH[0]}}"
            _sb_title="$line"
        elif [ "$gotl" = 0 ] && [ "${line#\*\*Status:\*\*}" != "$line" ]; then
            gotl=1; line="${line##*\*\*Status:\*\*}"; _sb_latch="${line//[[:space:]]/}"
        fi
    done < "$1"
    [ "$seen" = 1 ] || _sb_members="$all"
    return 0
}

# sprintbias_plan_waves PLAN_FILE -> the plan's open members laid out in waves
# for parallel work: wave 1 has no open in-plan prerequisite, wave N waits only
# on earlier waves. Each line names the task, its stage, its **Crew** holder,
# and what it waits on. Finished members (review/, done/) are left out. A
# dependency cycle is listed as Unordered rather than looping. bash 3.2: plain
# space-padded strings, no associative arrays. Always returns 0.
sprintbias_plan_waves() {
    local plan="$1" id path stage open=" " deps=" " remaining wave=0 ready line
    local d crew after outside
    for id in $(sprintbias_plan_member_ids "$plan"); do
        stage="$(sprintbias_task_stage "$id" 2>/dev/null || true)"
        case "$stage" in backlog|next|doing|blocked) open="$open$id " ;; esac
    done
    [ "$open" = " " ] && { echo "Every member is finished (review/ or done/)."; return 0; }
    # deps: "id:dep,dep;" pairs, in-plan open prerequisites only.
    for id in $open; do
        path="$(sprintbias_task_path "$id" 2>/dev/null || true)"
        d=""
        while read -r kind tok; do
            [ "$kind" = id ] && case "$open" in *" $tok "*) d="$d$tok," ;; esac
        done <<EOF
$(sprintbias_iter_id_list "$(sprintbias_meta_value "$path" "Depends on")")
EOF
        deps="$deps$id:$d; "
    done
    remaining="$open"
    while [ -n "${remaining// /}" ]; do
        ready=""
        for id in $remaining; do
            d="${deps#* $id:}"; d="${d%%;*}"
            local blocked=0 x
            for x in ${d//,/ }; do
                case "$remaining" in *" $x "*) blocked=1 ;; esac
            done
            [ "$blocked" -eq 0 ] && ready="$ready$id "
        done
        if [ -z "$ready" ]; then
            echo "Unordered (a dependency cycle holds these; settle it first):"
            for id in $remaining; do echo "- #$id"; done
            break
        fi
        wave=$((wave + 1))
        if [ "$wave" -eq 1 ]; then
            echo "Wave 1 (start together):"
        else
            echo "Wave $wave (each starts when its own prerequisites land in review/ with proof):"
        fi
        for id in $ready; do
            path="$(sprintbias_task_path "$id" 2>/dev/null || true)"
            stage="$(sprintbias_task_stage "$id" 2>/dev/null || true)"
            line="- #$id $(task_title "$path") [$stage/]"
            crew="$(sprintbias_meta_value "$path" Crew)"
            case "$crew" in ''|[Nn]one) ;; *) line="$line crew: $crew" ;; esac
            d="${deps#* $id:}"; d="${d%%;*}"; d="${d%,}"
            [ -n "$d" ] && line="$line, after #${d//,/, #}"
            outside=""
            for x in $(sprintbias_unmet_deps "$path"); do
                case "$open" in *" $x "*) ;; *) outside="$outside #$x" ;; esac
            done
            [ -n "$outside" ] && line="$line, waits outside the plan on$outside"
            echo "$line"
            remaining="${remaining/ $id / }"
        done
    done
    return 0
}

# sprintbias_plan_file_id PLAN_FILE -> the numeric plan id from its filename,
# leading zeros dropped (007-x.md is plan 7), so every view names the id the
# pickers accept. A name with no numeric id (notes.md) returns its prefix
# unchanged and callers skip it.
sprintbias_plan_file_id() {
    local b="${1##*/}"
    b="${b%%-*}"
    if [[ "$b" =~ ^[0-9]+$ ]]; then b="${b#"${b%%[!0]*}"}"; b="${b:-0}"; fi
    printf '%s' "$b"
}

# sprintbias_primary_plan_of TASK_ID -> the task's single primary plan id, or
# empty when no plan lists it. A task may appear on several plan files; the
# reverse index records only the LOWEST-numbered plan (locked decision). Scans
# docs/plans/*.md, skipping templates.
sprintbias_primary_plan_of() {
    local id="$1" f pid best="" mid
    for f in "$SPRINTBIAS_PLANS_DIR"/*.md; do
        [ -e "$f" ] || continue
        case "${f##*/}" in .TEMPLATE-*|TEMPLATE-*) continue ;; esac
        pid=$(sprintbias_plan_file_id "$f")
        [[ "$pid" =~ ^[0-9]+$ ]] || continue
        while IFS= read -r mid; do
            [ "$mid" = "$id" ] || continue
            # Lowest id by length, then digits: [ -lt ] errors past 64 bits.
            if [ -z "$best" ] || [ "${#pid}" -lt "${#best}" ] \
                || { [ "${#pid}" -eq "${#best}" ] && [[ "$pid" < "$best" ]]; }; then best="$pid"; fi
            break
        done <<EOF
$(sprintbias_plan_member_ids "$f")
EOF
    done
    printf '%s' "$best"
}

# sprintbias_set_task_plan TASK_FILE VALUE -> set **Plan** to VALUE ('none' or a
# plan id). Rewrites the line in place when present (preserving indent); for an
# older task with no **Plan** field, inserts it after **Docs** (or **Created**).
# Prints the file path when it changed the value, nothing when already correct.
sprintbias_set_task_plan() {
    local file="$1" value="$2" cur tmp
    [ -f "$file" ] || return 0
    [ -n "$value" ] || value="none"
    cur=$(sprintbias_meta_value "$file" "Plan"); [ -n "$cur" ] || cur="none"
    [ "$cur" = "$value" ] && return 0
    if grep -qiE '^[[:space:]]*\*\*Plan\*\*[[:space:]]*:' "$file" 2>/dev/null; then
        sed_inplace "s|^\([[:space:]]*\)\*\*Plan\*\*[[:space:]]*:.*|\1**Plan**: ${value}|" "$file"
        printf '%s\n' "$file"
        return 0
    fi
    # No **Plan** field (older task) — insert after **Docs**, else **Created**.
    local anchor="Docs"
    if ! grep -qiE '^[[:space:]]*\*\*Docs\*\*[[:space:]]*:' "$file" 2>/dev/null; then
        grep -qiE '^[[:space:]]*\*\*Created\*\*[[:space:]]*:' "$file" 2>/dev/null || return 1
        anchor="Created"
    fi
    tmp=$(mktemp "${TMPDIR:-/tmp}/sprintbias-plan.XXXXXX") || return 1
    awk -v v="$value" -v a="$anchor" '
        { print }
        !ins && $0 ~ ("^[[:space:]]*\\*\\*" a "\\*\\*[[:space:]]*:") {
            match($0, /^[[:space:]]*/); ind=substr($0, 1, RLENGTH)
            print ind "**Plan**: " v; ins=1
        }
    ' "$file" > "$tmp" && cat "$tmp" > "$file"
    rm -f "$tmp"
    printf '%s\n' "$file"
    return 0
}

# sprintbias_reconcile_task_plan TASK_ID -> derive the task's primary plan from the
# plan files (the authority) and write it onto the task's **Plan** field ('none'
# when no plan claims it). The one path that writes **Plan**. Skips done/ (no
# mass rewrite). Prints the file path when it changed the field.
sprintbias_reconcile_task_plan() {
    local id="$1" stage path primary
    stage=$(sprintbias_task_stage "$id") || stage=""
    [ -n "$stage" ] && [ "$stage" != "done" ] || return 0
    path=$(sprintbias_task_path "$id") || return 0
    [ -n "$path" ] || return 0
    primary=$(sprintbias_primary_plan_of "$id")
    sprintbias_set_task_plan "$path" "${primary:-none}"
}

# sprintbias_plan_index_drift [--fix] -> report every OPEN or review task whose
# **Plan** field disagrees with the plan files, one per line as
# "ID<TAB>field<TAB>computed". This catches drift both ways: a task that says
# Plan N when no plan lists it (removed member / stale id), and a task that says
# none (or a wrong id) when a plan does list it. With --fix each mismatch is
# rewritten to the computed primary. done/ is left untouched (migrate on touch).
sprintbias_plan_index_drift() {
    local fix=0; [ "${1:-}" = "--fix" ] && fix=1
    local stage f id cur primary
    for stage in backlog next doing blocked review; do
        for f in docs/tasks/"$stage"/*.md; do
            [ -e "$f" ] || continue
            sprintbias_is_task_name "${f##*/}" || continue
            id=$(task_id "$f")
            [[ "$id" =~ ^[0-9]+$ ]] || continue
            cur=$(sprintbias_meta_value "$f" "Plan"); [ -n "$cur" ] || cur="none"
            primary=$(sprintbias_primary_plan_of "$id"); [ -n "$primary" ] || primary="none"
            [ "$cur" = "$primary" ] && continue
            printf '%s\t%s\t%s\n' "$id" "$cur" "$primary"
            [ "$fix" -eq 1 ] && sprintbias_set_task_plan "$f" "$primary" >/dev/null
        done
    done
    return 0
}

# sprintbias_find_plan ID -> path to the plan file with id ID, or fail
# (return 1). Reads sprintbias_plan_files, so 7, 07 and 007-x.md all match and
# a duplicated id gives its lowest-sorting file. Shared by plan start/done/think
# and chat plan so pickers never diverge.
sprintbias_find_plan() {
    local id="$1" match
    [[ "$id" =~ ^[0-9]+$ ]] || return 1
    match=$(sprintbias_plan_files "$id" 2>/dev/null | head -1) || true
    [ -n "$match" ] && printf '%s' "$match" && return 0
    return 1
}

# sprintbias_pick_plan ID -> sprintbias_find_plan for a command that acts on
# one plan (plan start/done/think/polish, chat plan): a duplicated id keeps
# the listing's warning on stderr and names the file it uses, so the person
# sees which plan 7 a command touched.
sprintbias_pick_plan() {
    local files first
    [[ "${1:-}" =~ ^[0-9]+$ ]] || return 1
    files=$(sprintbias_plan_files "$1") || true
    first="${files%%$'\n'*}"
    [ -n "$first" ] || return 1
    [ "$first" = "$files" ] || echo "Using $first for plan $1." >&2
    printf '%s' "$first"
}

# sprintbias_plan_add_member PLAN_FILE ID -> add task ID to an existing plan:
# append "- #ID — <task title>" as the last line of its ## Member tasks list
# (the template placeholder line is replaced; a missing section is added at the
# end), then refresh the task's **Plan** field. Refuses, changing nothing, when
# ID names no task or a plan already lists it: one membership per task, so the
# **Plan** field always shows it. The one writer of membership for the sweep.
sprintbias_plan_add_member() {
    local plan="$1" id="$2" hit path in tmp
    [ -f "$plan" ] || { echo "No plan file: $plan" >&2; return 1; }
    [[ "$id" =~ ^[0-9]+$ ]] || { echo "Not a task id: $id" >&2; return 1; }
    hit=$(sprintbias_find_task "$id" docs/tasks/backlog docs/tasks/next docs/tasks/doing \
            docs/tasks/blocked docs/tasks/review docs/tasks/done) \
        || { echo "No task $id." >&2; return 1; }
    path="${hit%%$'\t'*}"
    in=$(sprintbias_primary_plan_of "$id")
    if [ -n "$in" ]; then
        echo "Task $id is already in plan $in ($(sprintbias_find_plan "$in" || echo "docs/plans/$in-*.md")); move it by editing the plan files." >&2
        return 1
    fi
    tmp=$(mktemp "${TMPDIR:-/tmp}/sprintbias-plan.XXXXXX") || return 1
    # The line rides in through ENVIRON: awk -v would expand a backslash in the
    # title (C:\new). A CRLF plan gets a CRLF line.
    SPRINTBIAS_MEMBER_LINE="- #$id — $(task_title "$path" | tr -d '\r')" awk '
        BEGIN { line = ENVIRON["SPRINTBIAS_MEMBER_LINE"] }
        NR == 1 && /\r$/ { line = line "\r" }
        { l[++n] = $0 }
        /^## Member tasks[[:space:]]*$/ { sec = n; next }
        sec && !end && /^## / { end = n }
        sec && !end && /^- (\[[ xX]\] )?#([0-9]+|ID)( |$)/ { last = n }
        !sec && /^- (\[[ xX]\] )?#[0-9]+/ { any = n }
        END {
            eol = (line ~ /\r$/) ? "\r" : ""
            # No section but member lines: the plan reads members from the
            # whole file, so a new heading would drop them; add after the last.
            if (!sec && any) { for (i = 1; i <= n; i++) { print l[i]; if (i == any) print line }; exit }
            if (!sec) { while (n && (l[n] == "" || l[n] == "\r")) n--; for (i = 1; i <= n; i++) print l[i]
                        print eol; print "## Member tasks" eol; print eol; print line; exit }
            if (!last) { last = end ? end - 1 : n; while (last > sec && (l[last] == "" || l[last] == "\r")) last-- }
            for (i = 1; i <= n; i++) {
                if (i == last && l[i] ~ /^- #ID /) { print line; continue }
                print l[i]
                if (i == last) { if (l[i] !~ /^- /) print eol; print line }
            }
        }' "$plan" > "$tmp" && cat "$tmp" > "$plan"
    rm -f "$tmp"
    sprintbias_reconcile_task_plan "$id" >/dev/null || true
    return 0
}

# sprintbias_is_orcha FILE -> true when a crew member file marks the
# orchestrator (**Orcha**: yes, or the older alias **Lead**: yes).
sprintbias_is_orcha() {
    local v
    v="$(sprintbias_meta_value "$1" Orcha)"
    [ -n "$v" ] || v="$(sprintbias_meta_value "$1" Lead)"
    [ "$(printf '%s' "$v" | tr '[:upper:]' '[:lower:]' | tr -d '[:space:]')" = "yes" ]
}

# sprintbias_has_orcha -> true when a member file in docs/crew/ is the orcha.
sprintbias_has_orcha() {
    local f
    for f in docs/crew/*.md; do
        [ -f "$f" ] || continue
        case "${f##*/}" in .TEMPLATE-*|TEMPLATE-*) continue ;; esac
        sprintbias_is_orcha "$f" && return 0
    done
    return 1
}

# sprintbias_plan_args [--bare [--cmd TEXT]] ARG… — the one plan-target reader.
# Fills SPRINTBIAS_ARGS with ARG… where `plan:N` and `plan N` both become
# `plan:N`. A bare number is always a task id. With --bare (the command takes a
# task or a plan), a bare N that names no task but a plan stops the command:
# `No task N. Did you mean: ./sprint.sh work plan N?` on stderr (other commands
# spell it `<cmd> plan:N`), exit 1.
# --cmd TEXT is the command words in that line (default: the script's name;
# crew.sh gets `crew <name>` from its $_name). A number right after count /
# --jobs / --rounds / --model, or after `--`, is left alone. Used by work,
# promote, polish and crew.
sprintbias_plan_args() {
    local bare=0 a skip=0 rest=0 prev_plan=0 cmd=""
    [ "${1:-}" = "--bare" ] && { bare=1; shift; }
    [ "$bare" -eq 1 ] && [ "${1:-}" = "--cmd" ] && { cmd="${2:-}"; shift 2; }
    if [ -z "$cmd" ]; then
        cmd="$(basename "$0" .sh)"
        [ "$cmd" = "crew" ] && [ -n "${_name:-}" ] && cmd="crew $_name"
    fi
    SPRINTBIAS_ARGS=()
    for a in "$@"; do
        if [ "$prev_plan" -eq 1 ]; then
            prev_plan=0
            case "$a" in ''|*[!0-9]*) SPRINTBIAS_ARGS+=("plan") ;; *) SPRINTBIAS_ARGS+=("plan:$a"); continue ;; esac
        fi
        if [ "$rest" -eq 1 ] || [ "$skip" -eq 1 ]; then skip=0; SPRINTBIAS_ARGS+=("$a"); continue; fi
        case "$a" in
            --) rest=1 ;;
            count|--jobs|--rounds|--model) skip=1 ;;
            plan) prev_plan=1; continue ;;
            [0-9]*)
                if [ "$bare" -eq 1 ] && [[ "$a" =~ ^[0-9]+$ ]] \
                    && ! sprintbias_task_path "$a" >/dev/null \
                    && sprintbias_find_plan "$a" >/dev/null; then
                    case "$cmd" in
                        work*) echo "No task $a. Did you mean: ./sprint.sh $cmd plan $a?" >&2 ;;
                        *)     echo "No task $a. Did you mean: ./sprint.sh $cmd plan:$a?" >&2 ;;
                    esac
                    exit 1
                fi ;;
        esac
        SPRINTBIAS_ARGS+=("$a")
    done
    [ "$prev_plan" -eq 1 ] && SPRINTBIAS_ARGS+=("plan")
    return 0
}

# sprintbias_plan_member_rollup PLAN_FILE -> "done/total" counts from live folders.
sprintbias_plan_member_rollup() {
    local f="$1" mid stage done=0 total=0
    [ -f "$f" ] || { printf '0/0'; return 0; }
    while IFS= read -r mid; do
        [ -n "$mid" ] || continue
        total=$((total + 1))
        stage=$(sprintbias_task_stage "$mid" 2>/dev/null || true)
        [ "$stage" = "done" ] && done=$((done + 1))
    done <<EOF
$(sprintbias_plan_member_ids "$f")
EOF
    printf '%s/%s' "$done" "$total"
}

# sprintbias_member_standing ID -> where a plan member stands:
# open (backlog/next/doing/blocked) · landed (review/ with proof) ·
# held (review/ with proof, a **Held**: fix not yet landed — show it with
# sprintbias_held_label) · unproven (review/ without proof, held or not —
# $SPRINTBIAS_UNPROVEN_LABEL) · signed-off (done/) · missing (no task file) ·
# human (the plan's human test or a person-only task, not yet in done/ — the
# person's turn, never agent work, so it never keeps a plan from review).
# The landed test is sprintbias_dep_landed, the one rule dependents use;
# nothing is stamped.
sprintbias_member_standing() {
    _sprintbias_standing "$1"
    printf '%s' "$_sb_standing"
}

# _sprintbias_standing ID -> sprintbias_member_standing without a subshell:
# sets _sb_standing, and _sb_spath to the task file (empty when missing).
_sprintbias_standing() {
    local path
    _sb_spath=""
    _sprintbias_locate "$1" || { _sb_standing="missing"; return 0; }
    path="$_sb_loc"; _sb_spath="$path"
    case "$path" in
        docs/tasks/done/*)   _sb_standing="signed-off"; return 0 ;;
    esac
    if sprintbias_is_human_task "$path"; then _sb_standing="human"; return 0; fi
    case "$path" in
        docs/tasks/review/*)
            if ! sprintbias_has_proof "$path"; then _sb_standing="unproven"
            elif sprintbias_dep_landed "$1"; then _sb_standing="landed"
            else _sb_standing="held"
            fi ;;
        *)                   _sb_standing="open" ;;
    esac
    return 0
}

# sprintbias_held_open_fixes ID -> the fix ids on ID's **Held**: line that
# have not landed yet, one per line. Empty when ID holds on nothing.
sprintbias_held_open_fixes() {
    local fix fixes
    _sprintbias_locate "$1" || return 0
    _sprintbias_held_ids "$_sb_loc"; fixes="$_sb_held"
    for fix in $fixes; do
        sprintbias_dep_landed "$fix" || printf '%s\n' "$fix"
    done
    return 0
}

# sprintbias_held_label ID -> how a held member reads everywhere (plan check,
# status, promote plan:N): 'held: fix #412', or 'held: fix #412, fix #415'.
sprintbias_held_label() {
    local fixes
    fixes=$(sprintbias_held_open_fixes "$1" | sed 's/^/fix #/' | paste -sd, - | sed 's/,/, /g')
    printf 'held: %s' "$fixes"
}

# sprintbias_plan_open_fixes PLAN_FILE -> "FIX_ID TARGET_ID" per open fix task:
# a task in backlog/next/doing/blocked carrying '**Fixes**: #N', where N or the
# fix task itself is a member of the plan. An open fix is open plan work.
sprintbias_plan_open_fixes() {
    _sprintbias_plan_read "$1"
    _sprintbias_open_fixes "$_sb_members"
    printf '%s' "$_sb_fixes"
}

# _sprintbias_open_fixes "MEMBER_IDS" -> sets _sb_fixes to the plan's open
# fix pairs, "FIX_ID TARGET_ID" one per line, and _sb_nfixes to their count.
# Reads the index's one fix list when built (no file read per plan), else
# scans the open folders.
_sprintbias_open_fixes() {
    local members=" $1 " pairs="" stage f fid target re='[0-9]+'
    _sb_fixes=""; _sb_nfixes=0
    if [ -n "${SPRINTBIAS_TASK_INDEXED:-}" ]; then
        pairs="${SPRINTBIAS_IDX_FIX_PAIRS:-}"
    else
        for stage in "${SPRINTBIAS_OPEN_STAGES[@]}"; do
            for f in docs/tasks/"$stage"/[0-9]*.md; do
                [ -f "$f" ] || continue
                target="$(sprintbias_meta_value "$f" "Fixes")"
                [[ "$target" =~ $re ]] || continue
                pairs="$pairs$(task_id "$f") ${BASH_REMATCH[0]}"$'\n'
            done
        done
    fi
    while IFS=' ' read -r fid target; do
        [ -n "$fid" ] || continue
        case "$members" in
            *" $target "*|*" $fid "*) _sb_fixes="$_sb_fixes$fid $target"$'\n'; _sb_nfixes=$((_sb_nfixes + 1)) ;;
        esac
    done <<EOF
$pairs
EOF
    return 0
}

# sprintbias_plan_counts PLAN_FILE -> one line of counts from live folders:
#   "open landed signed unproven missing total fixes moved held human"
# The plan's human test is not agent work: until it reaches done/ it counts
# only as human (an open human test), never in total.
# open/landed/signed are the three counts; unproven = review/ without
# proof; fixes = open fix tasks (sprintbias_plan_open_fixes); moved = members
# past next/ (doing/review/done, and a blocked/ task stamped budget: a run
# began it); held = review/ with proof and a fix not yet
# landed. held and human come last so readers of the first eight fields stay
# correct.
# _sprintbias_budget_stop ID -> exit 0 when the task sits in blocked/ stamped
# budget with no open question and no gate BLOCKED verdict: a budget stop,
# which leaves its plan reading doing (paused), never blocked (plan 38, P3).
# Once the gate stamps it BLOCKED (not fully defined), it reads blocked.
_sprintbias_budget_stop() {
    local path
    _sprintbias_locate "$1" || return 1
    path="$_sb_loc"
    case "$path" in docs/tasks/blocked/*) ;; *) return 1 ;; esac
    [ "$(sprintbias_outcome_result "$path")" = "budget" ] || return 1
    [ "$(sprintbias_review_verdict "$path")" != "BLOCKED" ] || return 1
    [ -z "$(sprintbias_open_questions "$path" | head -1)" ]
}

sprintbias_plan_counts() {
    local f="$1" mid members open=0 landed=0 signed=0 unproven=0 missing=0 total=0 moved=0 held=0 human=0
    _sprintbias_plan_read "$f"; members="$_sb_members"
    for mid in $members; do
        total=$((total + 1))
        _sprintbias_standing "$mid"
        case "$_sb_standing" in
            open)       open=$((open + 1))
                        case "$_sb_spath" in
                            docs/tasks/doing/*) moved=$((moved + 1)) ;;
                            docs/tasks/blocked/*) if _sprintbias_budget_stop "$mid"; then moved=$((moved + 1)); fi ;;
                        esac ;;
            landed)     landed=$((landed + 1)); moved=$((moved + 1)) ;;
            unproven)   unproven=$((unproven + 1)); moved=$((moved + 1)) ;;
            held)       held=$((held + 1)); moved=$((moved + 1)) ;;
            signed-off) signed=$((signed + 1)); moved=$((moved + 1)) ;;
            human)      total=$((total - 1)); human=$((human + 1)) ;;
            *)          missing=$((missing + 1)) ;;
        esac
    done
    _sprintbias_open_fixes "$members"
    printf '%s %s %s %s %s %s %s %s %s %s\n' "$open" "$landed" "$signed" "$unproven" \
        "$missing" "$total" "$_sb_nfixes" "$moved" "$held" "$human"
}

# sprintbias_plan_state PLAN_FILE -> the coarse plan state in the folder
# words, computed from the folders and never stamped into the file (the
# **Status:** line is plan start's record, not a state):
#   done     every member in done/ — plan done can retire it
#   review   every member landed or signed off, none open, no open fix —
#            ready for the full suite and sign-off (and the human test,
#            which stays open until the batch closes it)
#   open     work open; sprintbias_plan_summary splits it into next, doing
#            or blocked
#   backlog  plan start has not run and no member is past next/
#   empty    no members
# A member with no task file counts as open work ahead of the record: a plan
# that lists one reads open, never ready to start.
# A caller that already holds sprintbias_plan_counts' line passes it second.
sprintbias_plan_state() {
    local f="$1" open landed signed unproven missing total fixes moved held human latch
    read -r open landed signed unproven missing total fixes moved held human <<EOF
${2:-$(sprintbias_plan_counts "$f")}
EOF
    _sprintbias_plan_read "$f"; latch="$_sb_latch"
    if [ "$total" -eq 0 ]; then printf 'empty'
    elif [ "$signed" -eq "$total" ] && [ "$human" -eq 0 ]; then printf 'done'
    elif [ $((landed + signed)) -eq "$total" ] && [ "$fixes" -eq 0 ]; then printf 'review'
    elif [ "$latch" != "STARTED" ] && [ "$moved" -eq 0 ] && [ "$fixes" -eq 0 ] \
        && [ "${missing:-0}" -eq 0 ]; then printf 'backlog'
    else printf 'open'
    fi
}

# ── One plan line in the folder words ────────────────────────────────
# A plan reads in the lifecycle folder words (plan 38, P3), computed from its
# members' folders and never stamped:
#   backlog  scoped, not in the sprint; "(draft)" while the latch is DRAFT
#   next     started, nothing worked yet
#   doing    work begun, nothing wrong; "(K of T open, running)" while a live
#            run or session holds a member, else "(K of T open, paused)"
#   blocked  something went wrong; the note names the first cause; outranks
#            every other word
#   review   every member landed; "(ready to close)": plan check N lists the steps
#   done     every member signed off
# status and plan check print the same line through sprintbias_plan_summary;
# the causes come from sprintbias_plan_causes alone.

# sprintbias_outcome_field FILE FIELD -> FIELD's value inside the task's
# ## Outcome section (the stamp work writes), CR stripped; empty when the
# task has no stamp. A **Result**: line elsewhere (a test log) is not a stamp.
sprintbias_outcome_field() {
    awk -v k="**$2**:" '/^## Outcome[[:space:]\r]*$/ { cap = 1; next }
         cap && /^## / { cap = 0 }
         cap && index($0, k) == 1 { v = substr($0, length(k) + 1); sub(/^[[:space:]]+/, "", v); print v; exit }' \
        "$1" 2>/dev/null | tr -d '\r'
}

# sprintbias_outcome_result FILE -> the ## Outcome **Result**: value
# (failed|incomplete|budget|blocked|…), lowercase, or empty.
sprintbias_outcome_result() {
    if _sprintbias_idx_has "$1"; then printf '%s' "${SPRINTBIAS_IDX_RESULT[$_sb_id]:-}"; return 0; fi
    sprintbias_outcome_field "$1" Result | tr -d '[:space:]' | tr '[:upper:]' '[:lower:]'
}

# sprintbias_file_age_min FILE -> minutes since FILE last changed.
sprintbias_file_age_min() {
    local m=0
    # Probe first: GNU stat reads -f as "file system" and prints to stdout.
    if stat -f %m "$1" >/dev/null 2>&1; then m="$(stat -f %m "$1")"
    elif stat -c %Y "$1" >/dev/null 2>&1; then m="$(stat -c %Y "$1")"
    fi
    printf '%s' $(( ($(date +%s) - m) / 60 ))
}

# sprintbias_claim_age_min FILE -> minutes since the doing/ claim FILE was
# last touched: the later of its modified and changed times, because mv and
# git mv keep the modified time and only the changed time records the move.
# _SPRINTBIAS_CLAIM_MTIME=1 (tests only) reads the modified time alone, since
# touch -t can backdate it and nothing can backdate the changed time.
sprintbias_claim_age_min() {
    local m=0 c=0
    [ "${_SPRINTBIAS_CLAIM_MTIME:-}" = 1 ] && { sprintbias_file_age_min "$1"; return; }
    # Probe first, as sprintbias_file_age_min does.
    if stat -f %m "$1" >/dev/null 2>&1; then m="$(stat -f %m "$1")"; c="$(stat -f %c "$1")"
    elif stat -c %Y "$1" >/dev/null 2>&1; then m="$(stat -c %Y "$1")"; c="$(stat -c %Z "$1")"
    fi
    [ "$c" -gt "$m" ] 2>/dev/null && m="$c"
    printf '%s' $(( ($(date +%s) - m) / 60 ))
}

# sprintbias_first_rework FILE -> the last ## Rework section's **Why:** line,
# cut short; empty when the task was never sent back.
sprintbias_first_rework() {
    awk '/^## Rework/ { cap = 1; w = ""; next }
         cap && /^## / { cap = 0 }
         cap && /^\*\*Why:\*\*/ { sub(/^\*\*Why:\*\*[[:space:]]*/, ""); w = $0 }
         END { print w }' "$1" 2>/dev/null | tr -d '\r' | cut -c1-110
}

# sprintbias_crew_live NAME -> 0 when a live AI session named NAME runs in
# this project: the session registry ./sprint.sh agents reads
# ($CLAUDE_CONFIG_DIR or ~/.claude, sessions/*.json), its pid alive and its
# cwd this folder. No registry, no match.
sprintbias_crew_live() {
    local name="$1" dir f pid here
    [ -n "$name" ] || return 1
    dir="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/sessions"
    [ -d "$dir" ] || return 1
    here="$(pwd -P)"
    for f in "$dir"/*.json; do
        [ -f "$f" ] || continue
        grep -qF "\"name\":\"$name\"" "$f" 2>/dev/null || continue
        grep -qF "\"cwd\":\"$here\"" "$f" 2>/dev/null || continue
        pid="$(sed -n 's/.*"pid":\([0-9][0-9]*\).*/\1/p' "$f" | head -1)"
        [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null || continue
        # A registry file left by a crashed session whose pid a newer process
        # took is stale, as ./sprint.sh agents reads it (agents.py started_after).
        _sprintbias_pid_started_after "$pid" "$f" && continue
        return 0
    done
    return 1
}

# _sprintbias_pid_started_after PID FILE -> 0 when PID's process began after
# FILE last changed (the pid was reused). Unknown elapsed time reads 1.
_sprintbias_pid_started_after() {
    local et d=0 h=0 m=0 s=0 secs age
    et="$(ps -o etime= -p "$1" 2>/dev/null | tr -d '[:space:]')"
    [ -n "$et" ] || return 1
    case "$et" in *-*) d="${et%%-*}"; et="${et#*-}" ;; esac
    case "$et" in
        *:*:*) h="${et%%:*}"; et="${et#*:}"; m="${et%%:*}"; s="${et#*:}" ;;
        *:*)   m="${et%%:*}"; s="${et#*:}" ;;
        *)     return 1 ;;
    esac
    case "$d$h$m$s" in *[!0-9]*) return 1 ;; esac
    secs=$(( 10#$d * 86400 + 10#$h * 3600 + 10#$m * 60 + 10#$s ))
    age=$(( $(sprintbias_file_age_min "$2") * 60 ))
    # Minute-grained file age: a minute of slack before calling it reused.
    [ "$secs" -lt $((age - 60)) ]
}

# sprintbias_task_held_live FILE -> 0 when a live work run or a live session
# of its **Crew** member holds this doing/ task. OWN_PID: see sprintbias_run_live.
sprintbias_task_held_live() {
    local crew
    sprintbias_run_live "$(basename "$1")" "${2:-}" && return 0
    crew="$(sprintbias_meta_value "$1" Crew | tr -d '[:space:]')"
    case "$crew" in ""|none) return 1 ;; esac
    sprintbias_crew_live "$crew"
}

# A doing/ claim with no live run, no live session and no Outcome stamp reads
# stalled once its file has not changed for this many minutes: the STALL_MIN
# config key, SPRINTBIAS_STALL_MIN for one run, 15 when unset or not a number.
# Read as config is written (`30 # minutes`, "30", CRLF), as PROOF_RERUNS is.
SPRINTBIAS_STALL_MIN="${SPRINTBIAS_STALL_MIN:-$(sprintbias_cfg STALL_MIN)}"
SPRINTBIAS_STALL_MIN="${SPRINTBIAS_STALL_MIN%%#*}"
SPRINTBIAS_STALL_MIN="${SPRINTBIAS_STALL_MIN//[[:space:]\"\']/}"
case "$SPRINTBIAS_STALL_MIN" in ""|*[!0-9]*) SPRINTBIAS_STALL_MIN=15 ;; esac
# Past 9 digits `[ -ge ]` overflows and errors; that many minutes is never.
[ "${#SPRINTBIAS_STALL_MIN}" -le 9 ] || SPRINTBIAS_STALL_MIN=999999999

# sprintbias_task_stalled FILE [STALL_MIN] [OWN_PID] -> 0 when the doing/ task
# FILE is stalled: no Outcome stamp, no live run or session holds it
# (sprintbias_task_held_live; OWN_PID's journal does not count), and its claim
# untouched for STALL_MIN minutes (sprintbias_claim_age_min; default
# SPRINTBIAS_STALL_MIN). Sets _sb_stall_age to the claim's age in minutes. The one reading of "stalled":
# plan check (sprintbias_task_causes) and work's mid-run recovery share it.
sprintbias_task_stalled() {
    local stall="${2:-$SPRINTBIAS_STALL_MIN}"
    _sb_stall_age=0
    [ -f "$1" ] || return 1
    [ -z "$(sprintbias_outcome_result "$1")" ] || return 1
    sprintbias_task_held_live "$1" "${3:-}" && return 1
    _sb_stall_age="$(sprintbias_claim_age_min "$1")"
    [ "$_sb_stall_age" -ge "$stall" ]
}

# sprintbias_plan_causes PLAN_FILE [COUNTS] -> one record per finding that
# makes the plan read blocked, in member order:
#   plan|id|cause|evidence
# cause is one of: failed (its last run crashed), stalled (a doing/ claim no
# run or session holds, no stamp, untouched past SPRINTBIAS_STALL_MIN),
# sent-back (sent back twice or more), blocked (in blocked/, except a budget
# stop: see _sprintbias_budget_stop), missing (no task
# file), unproven (review/ with no **Proof**: line). Free text goes last, so
# IFS='|' read hands it whole. The one place causes are computed: plan check
# prints these records, the summary names the first, plan fix reads them.
# COUNTS (sprintbias_plan_counts' line) lets a plan with nothing open or
# missing skip the member walk.
sprintbias_plan_causes() {
    local f="$1" counts="${2:-}" pid id open unproven missing _x members
    [ -n "$counts" ] || counts="$(sprintbias_plan_counts "$f")"
    read -r open _x _x unproven missing _x <<EOF
$counts
EOF
    [ $((open + unproven + missing)) -gt 0 ] || return 0
    # plan_file_id strips leading zeros as a string; $((10#...)) would wrap.
    pid="$(sprintbias_plan_file_id "$f")"; pid="${pid:-0}"
    _sprintbias_plan_read "$f"; members="$_sb_members"
    for id in $members; do
        sprintbias_task_causes "$pid" "$id"
    done
    return 0
}

# sprintbias_task_causes PLAN_ID ID [STALL_MIN] -> one task's cause records,
# as sprintbias_plan_causes prints them (it calls this per member). PLAN_ID is
# empty for a task in no plan; STALL_MIN defaults to SPRINTBIAS_STALL_MIN.
# status <id> prints these for its one task.
sprintbias_task_causes() {
    local pid="$1" id="$2" stall="${3:-$SPRINTBIAS_STALL_MIN}" path stage standing q result reason crew rw
    _sprintbias_standing "$id"
    standing="$_sb_standing"; path="$_sb_spath"
    if [ "$standing" = "missing" ]; then
        printf '%s|%s|missing|listed in the plan, no task file on disk\n' "$pid" "$id"
        return 0
    fi
    case "$standing" in open|unproven) ;; *) return 0 ;; esac
    stage="${path#docs/tasks/}"; stage="${stage%%/*}"
    case "$stage" in
        blocked)
            # A budget stop is the plan paused, not blocked (P3).
            _sprintbias_budget_stop "$id" && return 0
            q="$(sprintbias_open_questions "$path" | head -1 | tr -d '\r' | cut -c1-110)"
            result="$(sprintbias_outcome_result "$path")"
            if [ -n "$q" ]; then
                printf '%s|%s|blocked|open question: %s\n' "$pid" "$id" "$q"
            elif [ -n "$result" ]; then
                printf '%s|%s|blocked|last run ended %s: %s\n' "$pid" "$id" "$result" \
                    "$(sprintbias_outcome_field "$path" Reason | cut -c1-90)"
            else
                printf '%s|%s|blocked|no open question and no stamp saying why\n' "$pid" "$id"
            fi ;;
        doing)
            result="$(sprintbias_outcome_result "$path")"
            if [ "$result" = "failed" ]; then
                reason="$(sprintbias_outcome_field "$path" Reason | cut -c1-90)"
                printf '%s|%s|failed|%s\n' "$pid" "$id" "${reason:-no reason recorded; see its run log}"
            elif sprintbias_task_stalled "$path" "$stall"; then
                crew="$(sprintbias_meta_value "$path" Crew | tr -d '[:space:]')"
                [ "$crew" = "none" ] && crew=""
                printf '%s|%s|stalled|no live run, no stamp, untouched for %sm%s\n' \
                    "$pid" "$id" "$_sb_stall_age" "${crew:+ (crew: $crew)}"
            fi ;;
        review)
            q="$(sprintbias_first_rework "$path")"
            printf '%s|%s|unproven|in review/ with no **Proof**: line%s\n' "$pid" "$id" "${q:+; last rework: $q}" ;;
    esac
    if _sprintbias_meta_cached "$path" Reworked; then rw="$_sb_meta"
    else rw="$(sprintbias_meta_value "$path" Reworked)"; fi
    # The leading count only: a hand note ("1 (2026-11-10)") adds no digits.
    rw="${rw#"${rw%%[0-9]*}"}"; rw="${rw%%[!0-9]*}"; rw="${rw#"${rw%%[!0]*}"}"
    if [ "${rw:-0}" -ge 2 ]; then
        q="$(sprintbias_first_rework "$path")"
        printf '%s|%s|sent-back|sent back %s times%s\n' "$pid" "$id" "$rw" "${q:+; last: $q}"
    fi
    return 0
}

# sprintbias_cause_cmd CAUSE ID [PLAN_ID] -> the command that clears one cause
# record. With no PLAN_ID (a task in no plan) the plan command falls back to
# the task form.
sprintbias_cause_cmd() {
    case "$1" in
        missing)           if [ -n "${3:-}" ]; then printf 'chat plan %s' "$3"; else printf 'chat %s' "$2"; fi ;;
        blocked|sent-back) printf 'chat %s' "$2" ;;
        *)                 printf 'work %s' "$2" ;;
    esac
}

# sprintbias_has_success_criteria FILE -> 0 when the task's ## Done when
# (automated) section (or an old ## Success criteria, see sprintbias_done_when)
# holds at least one checkbox with real text. Empty "- [ ]" placeholders from
# a fresh task template do not count.
sprintbias_has_success_criteria() {
    sprintbias_done_when "$1" | grep -qE '^-[[:space:]]*\[[ xX]\][[:space:]]*[^[:space:]]'
}

# sprintbias_dep_list IDS -> "#12 (doing/), #14 (next/)" for a space-separated
# id list; an id with no task file reads (missing/).
sprintbias_dep_list() {
    local id out="" st
    for id in $1; do
        st="$(sprintbias_task_stage "$id")" || st="missing"
        out="${out:+$out, }#$id ($st/)"
    done
    printf '%s' "$out"
}

# sprintbias_member_why ID STAGE FILE STANDING [PLAN_ID] -> sets
# SPRINTBIAS_WHY_TEXT (why a task with no cause record is not landed yet) and
# SPRINTBIAS_WHY_CMD (the command that clears it; empty while it waits on a
# prerequisite, whose own line carries the command, or while a run has it).
# Empty text = not stuck. A task with a cause record (sprintbias_task_causes)
# prints that record instead. With no PLAN_ID (a task in no plan) `work plan N`
# falls back to `work ID`. Call it directly, never in $(...): the globals
# carry the answer. Shared by plan check <id> and status <id>.
sprintbias_member_why() {
    local id="$1" stage="$2" file="$3" standing="$4" plan="${5:-}" deps result reason age crew q
    SPRINTBIAS_WHY_TEXT="" SPRINTBIAS_WHY_CMD=""
    case "$standing" in
        held)
            SPRINTBIAS_WHY_TEXT="landed, but waits on $(sprintbias_held_open_fixes "$id" | sed 's/^/fix #/' | paste -sd, - | sed 's/,/, /g')"
            # A fix with no task file (a hand edit) has nothing to work: chat it out.
            deps="$(sprintbias_held_open_fixes "$id" | head -1)"
            if [ -n "$(sprintbias_task_stage "$deps")" ]; then SPRINTBIAS_WHY_CMD="work $deps"
            else SPRINTBIAS_WHY_CMD="chat $id"; fi
            return 0 ;;
        open) ;;
        *) return 0 ;;
    esac
    case "$stage" in
        backlog)
            if sprintbias_has_open_questions "$file"; then
                SPRINTBIAS_WHY_TEXT="not defined: open question: $(sprintbias_open_questions "$file" | head -1 | cut -c1-100)"; SPRINTBIAS_WHY_CMD="chat $id"
            elif ! sprintbias_has_success_criteria "$file"; then
                SPRINTBIAS_WHY_TEXT="not defined: its Done when is still the placeholder"; SPRINTBIAS_WHY_CMD="chat $id"
            elif deps="$(sprintbias_deps_not_sprint_ready "$file")" && [ -n "$deps" ]; then
                SPRINTBIAS_WHY_TEXT="waits on $(sprintbias_dep_list "$deps")"
            else
                SPRINTBIAS_WHY_TEXT="defined, not yet in the sprint"
                if [ -n "$plan" ]; then SPRINTBIAS_WHY_CMD="work plan $plan"; else SPRINTBIAS_WHY_CMD="work $id"; fi
            fi ;;
        next)
            deps="$(sprintbias_unmet_deps "$file")"
            q="$(sprintbias_first_rework "$file")"
            if [ -n "$deps" ]; then
                SPRINTBIAS_WHY_TEXT="waits on $(sprintbias_dep_list "$deps")"
            elif [ -n "$q" ]; then
                SPRINTBIAS_WHY_TEXT="sent back: $q"; SPRINTBIAS_WHY_CMD="work $id"
            else
                SPRINTBIAS_WHY_TEXT="ready; no run has taken it yet"; SPRINTBIAS_WHY_CMD="work $id"
            fi ;;
        doing)
            result="$(sprintbias_outcome_result "$file")"
            crew="$(sprintbias_meta_value "$file" Crew | tr -d '[:space:]')"
            [ "$crew" = "none" ] && crew=""
            if sprintbias_task_held_live "$file"; then
                SPRINTBIAS_WHY_TEXT="in progress: a live run or session has it now"
            elif [ -n "$result" ]; then
                reason="$(sprintbias_outcome_field "$file" Reason | cut -c1-90)"
                SPRINTBIAS_WHY_TEXT="paused: last run ended $result${reason:+: $reason}"; SPRINTBIAS_WHY_CMD="work $id"
            else
                age="$(sprintbias_claim_age_min "$file")"
                # A subagent the registry never lists may still hold it: no command.
                SPRINTBIAS_WHY_TEXT="paused${crew:+ (crew: $crew)}, last change ${age}m ago"
            fi ;;
        blocked)
            # Only a budget stop reaches here; every other blocked/ task is a cause.
            reason="$(sprintbias_outcome_field "$file" Reason | cut -c1-90)"
            SPRINTBIAS_WHY_TEXT="paused: budget stop${reason:+: $reason}"; SPRINTBIAS_WHY_CMD="chat $id" ;;
    esac
    return 0
}

# sprintbias_cause_label CAUSE -> the few words a plan line's note uses.
sprintbias_cause_label() {
    case "$1" in
        failed)    printf 'run failed' ;;
        stalled)   printf 'claim stalled' ;;
        sent-back) printf 'sent back twice or more' ;;
        blocked)   printf 'in blocked/' ;;
        missing)   printf 'no task file' ;;
        unproven)  printf 'in review/ with no proof' ;;
        *)         printf '%s' "$1" ;;
    esac
}

# sprintbias_plan_summary PLAN_FILE -> prints one line,
#   plan N  <word>  <title>  (note)
# and sets, for the caller (call it directly, never inside $(...), which
# would lose them):
#   SPRINTBIAS_PLAN_ID     the plan id
#   SPRINTBIAS_PLAN_WORD   backlog | next | doing | blocked | review | done
#   SPRINTBIAS_PLAN_HOLD   running | paused (doing only), else empty
#   SPRINTBIAS_PLAN_NOTE   the line's note, without its parentheses
#   SPRINTBIAS_PLAN_OPEN   open members (backlog/next/doing/blocked)
#   SPRINTBIAS_PLAN_LIVE   open members a live run or session holds now
#                          (doing only; OPEN - LIVE is work nobody holds)
#   SPRINTBIAS_PLAN_LATCH  the **Status:** latch (DRAFT | READY | STARTED)
#   SPRINTBIAS_PLAN_CAUSES the cause records (sprintbias_plan_causes)
# The one summary: bare plan check and status both print it.
sprintbias_plan_summary() {
    local f="$1" counts state word note="" title latch first c_id c_cause n k parts="" members
    local open landed signed unproven missing total fixes moved held human mid mpath
    # plan_file_id strips leading zeros as a string; $((10#...)) would wrap an
    # oversized id onto another plan's number.
    SPRINTBIAS_PLAN_ID="$(sprintbias_plan_file_id "$f")"
    SPRINTBIAS_PLAN_ID="${SPRINTBIAS_PLAN_ID:-0}"
    _sprintbias_plan_read "$f"
    title="$_sb_title"; latch="$_sb_latch"; members="$_sb_members"
    counts="$(sprintbias_plan_counts "$f")"
    read -r open landed signed unproven missing total fixes moved held human <<EOF
$counts
EOF
    state="$(sprintbias_plan_state "$f" "$counts")"
    SPRINTBIAS_PLAN_LATCH="$latch"
    SPRINTBIAS_PLAN_OPEN="$open"
    SPRINTBIAS_PLAN_HOLD=""
    SPRINTBIAS_PLAN_LIVE=0
    SPRINTBIAS_PLAN_CAUSES="$(sprintbias_plan_causes "$f" "$counts")"
    if [ -n "$SPRINTBIAS_PLAN_CAUSES" ]; then
        word="blocked"
        first="${SPRINTBIAS_PLAN_CAUSES%%$'\n'*}"
        IFS='|' read -r _ c_id c_cause _ <<EOF
$first
EOF
        note="#$c_id $(sprintbias_cause_label "$c_cause")"
        n=0
        while IFS= read -r c_id; do [ -n "$c_id" ] && n=$((n + 1)); done <<EOF
$SPRINTBIAS_PLAN_CAUSES
EOF
        [ "$n" -gt 1 ] && note="$note, +$((n - 1)) more"
    else
        case "$state" in
            done)   word="done" ;;
            review) word="review"; note="ready to close" ;;
            empty)
                word="backlog"
                if [ "$human" -gt 0 ]; then note="only its human test"; else note="no members yet"; fi ;;
            backlog)
                word="backlog"
                [ "$latch" = "DRAFT" ] && note="draft" ;;
            *)
                if [ "$moved" -eq 0 ] && [ "$fixes" -eq 0 ] && [ "$held" -eq 0 ]; then
                    word="next"
                else
                    word="doing"
                    SPRINTBIAS_PLAN_HOLD="paused"
                    # A live run or session on a member, or on one of the
                    # plan's open fix tasks, is the plan running.
                    _sprintbias_open_fixes "$members"
                    k="$members"
                    while read -r c_id _; do [ -n "$c_id" ] && k="$k $c_id"; done <<EOF
$_sb_fixes
EOF
                    for mid in $k; do
                        _sprintbias_locate "$mid" || continue
                        mpath="$_sb_loc"
                        case "$mpath" in docs/tasks/doing/*) ;; *) continue ;; esac
                        sprintbias_task_held_live "$mpath" || continue
                        SPRINTBIAS_PLAN_HOLD="running"
                        case " $members " in *" $mid "*) SPRINTBIAS_PLAN_LIVE=$((SPRINTBIAS_PLAN_LIVE + 1)) ;; esac
                    done
                    k=$((open + held))
                    [ "$k" -gt 0 ] && parts="$k of $total open"
                    [ "$fixes" -gt 0 ] && parts="${parts:+$parts, }$fixes open fix"
                    note="${parts:+$parts, }$SPRINTBIAS_PLAN_HOLD"
                fi ;;
        esac
    fi
    SPRINTBIAS_PLAN_WORD="$word"
    SPRINTBIAS_PLAN_NOTE="$note"
    printf 'plan %-4s %-8s %s%s\n' "$SPRINTBIAS_PLAN_ID" "$word" "${title:-${f##*/}}" "${note:+  ($note)}"
}

# ── The human test: one per plan ─────────────────────────────────────
# Agents build a plan on reasonable assumptions and land each task in review/
# without waiting on a person. What only a person can check (real hardware,
# the live product, look and feel) gathers in ONE task per plan, the human
# test: **Owner**: human, listed last in the plan, parked in review/ (the
# human's folder). Agents never work it. Its ## Signoff (human) collects the
# plan's and every member's Signoff (human) items and each member's
# ### Assumptions; the human writes '- fail: <what you saw>' under ## Results,
# and promote plan:N turns each into a fix task the agents build. It moves to
# done/ with the plan's batch.

# sprintbias_is_human_task FILE -> exit 0 when the task is **Owner**: human:
# any case, the value in backticks or bold, or a note after it
# ("human (store account)").
sprintbias_is_human_task() {
    local v re='^[[:space:]]*([A-Za-z]*)'
    if _sprintbias_meta_cached "$1" Owner; then v="$_sb_meta"
    else v="$(sprintbias_meta_value "$1" "Owner")"; fi
    v="${v//[\`*]/}"
    [[ "$v" =~ $re ]] || return 1
    case "${BASH_REMATCH[1]}" in [Hh][Uu][Mm][Aa][Nn]) return 0 ;; esac
    return 1
}

# sprintbias_is_plan_human_test FILE -> exit 0 when the task is a plan's human
# test: **Owner**: human with a ## Results section (what
# sprintbias_plan_ensure_human_test writes).
sprintbias_is_plan_human_test() {
    sprintbias_is_human_task "$1" && grep -q '^## Results[[:space:]]*$' "$1" 2>/dev/null
}

# sprintbias_is_person_task FILE -> exit 0 when the task is person-only work:
# **Owner**: human and not a plan's human test (a store listing, a production
# switch, an approval). Agents never work one; it stays in its folder until the
# person closes it with ./sprint.sh promote --accept <id>.
sprintbias_is_person_task() {
    sprintbias_is_human_task "$1" && ! grep -q '^## Results[[:space:]]*$' "$1" 2>/dev/null
}

# sprintbias_is_safety_hold FILE -> exit 0 when person work carries a
# '**Safety hold**: <why>' line (any value but none): building its dependents
# before the person acts would risk security or safety (live secrets,
# production data, real money, real users, an irreversible step). Only such a
# task holds its dependents; every other person task holds nothing.
sprintbias_is_safety_hold() {
    local v
    v="$(sprintbias_meta_value "$1" "Safety hold")"
    v="${v//[\`*[:space:]]/}"
    case "$v" in ""|[Nn][Oo][Nn][Ee]) return 1 ;; esac
    return 0
}

# sprintbias_person_tasks DIR [all] -> the person-only task files in DIR, in id
# order. With "all", every **Owner**: human task (a plan's human test too): what
# agents skip in a queue.
sprintbias_person_tasks() {
    local f
    [ -d "$1" ] || return 0
    while IFS= read -r f; do
        [ -n "$f" ] || continue
        if [ "${2:-}" = "all" ]; then
            sprintbias_is_human_task "$1/$f" && printf '%s\n' "$1/$f"
        else
            sprintbias_is_person_task "$1/$f" && printf '%s\n' "$1/$f"
        fi
    done <<EOF
$(ls -1 "$1" 2>/dev/null | grep -E '^[0-9]+-.+\.md$' | sort -t- -k1,1n)
EOF
    return 0
}

# sprintbias_human_close FILE -> the command that closes an **Owner**: human
# task: promote plan:N for a plan's human test, promote --accept <id> otherwise
# (a deferred human test too: it closes on its own).
sprintbias_human_close() {
    local id plan
    id=$(basename "$1" | grep -oE '^[0-9]+' || true)
    if sprintbias_is_plan_human_test "$1" && ! sprintbias_is_deferred_human_test "$1"; then
        plan=$(sprintbias_meta_value "$1" "Plan" | tr -dc '0-9')
        printf './sprint.sh promote plan:%s' "${plan:-N}"
    else
        printf './sprint.sh promote --accept %s' "$id"
    fi
}

# sprintbias_plan_human_test PLAN_FILE -> path of the plan's human test (the
# first member that is one, see sprintbias_is_plan_human_test), or nothing. A
# person-only member is never the human test.
sprintbias_plan_human_test() {
    local mid path
    for mid in $(sprintbias_plan_member_ids "$1"); do
        path=$(sprintbias_task_path "$mid") || continue
        sprintbias_is_plan_human_test "$path" && { printf '%s' "$path"; return 0; }
    done
    return 0
}

# sprintbias_plan_close_steps PLAN_FILE [here] -> the numbered steps that
# close a plan that reads review, for the person: run the human test, do each
# open person-only task, read the calls that change the product, then approve.
# Testing waits for this point: nothing during the sprint stops for a person.
# With "here" (promote plan:N, at its prompt) the last step is the answer
# below instead of the command.
sprintbias_plan_close_steps() {
    local plan="$1" pid ht n=0 mid path checks people="" files=() calls
    pid=$(basename "$plan" | grep -oE '^[0-9]+' || true)
    ht=$(sprintbias_plan_human_test "$plan")
    case "$ht" in docs/tasks/done/*) ht="" ;; esac
    files=("$plan")
    for mid in $(sprintbias_plan_member_ids "$plan"); do
        path=$(sprintbias_task_path "$mid" 2>/dev/null) || continue
        # Signed-off members' calls were read at their own sign-off.
        case "$path" in docs/tasks/done/*) continue ;; esac
        files+=("$path")
        sprintbias_is_person_task "$path" \
            && people="$people       #$mid  $(task_title "$path")"$'\n'
    done
    if [ -n "$ht" ]; then
        n=$((n + 1))
        checks=$(grep -cE '^[[:space:]]*[-*] \[ \]' "$ht" 2>/dev/null || true)
        echo "  $n. Run the human test #$(task_id "$ht") (${checks:-0} open check(s)), top to bottom:"
        echo "       $ht"
        echo "     Write each failure as '- fail: <what you saw>' under its ## Results."
    fi
    if [ -n "$people" ]; then
        n=$((n + 1))
        echo "  $n. Do the step(s) only you can do; approving closes them with the plan:"
        printf '%s' "$people"
    fi
    calls=$(sprintbias_consequence_list "${files[@]}")
    if [ -n "$calls" ]; then
        n=$((n + 1))
        echo "  $n. Read what changes for people (each task's ### Decided says what it"
        echo "     replaces and why):"
        printf '%s\n' "$calls" | sprintbias_consequence_show "       "
        echo "     Change one: ./sprint.sh newtask \"<the change you want>\""
    fi
    n=$((n + 1))
    if [ "${2:-}" = "here" ]; then
        echo "  $n. Answer y below: every member moves to done/ and the plan retires into docs/history/."
    else
        echo "  $n. Approve:  ./sprint.sh promote plan:$pid"
        echo "     It runs the full suite once, asks once, and on y closes every member"
        echo "     to done/ and retires the plan into docs/history/."
    fi
    [ -n "$ht" ] && echo "  Can't test yet? ./sprint.sh promote plan:$pid --test-later closes it now and keeps the test."
    return 0
}

# _sprintbias_items FILE MODE -> one item per line, bullet and checkbox
# stripped, comments and trailing whitespace dropped; a wrapped bullet joins
# its first line.
#   MODE signoff  the ## Signoff (human) body
#   MODE assumed  the ### Assumptions body under ## Completed
_sprintbias_items() {
    awk -v mode="$2" '
        function flush() { if (cur != "") print cur; cur = "" }
        mode == "signoff" && /^## Signoff \(human\)[[:space:]]*$/ { cap = 1; next }
        mode == "assumed" && /^## Completed[[:space:]]*$/ { inc = 1; next }
        mode == "assumed" && inc && /^### Assumptions[[:space:]]*$/ { cap = 1; next }
        cap && /^#/ { flush(); exit }
        mode == "assumed" && /^## / { inc = 0 }
        !cap { next }
        incom { if (index($0, "-->")) incom = 0; next }
        {
            gsub(/<!--.*-->/, "")
            if (index($0, "<!--")) { sub(/<!--.*/, ""); incom = 1 }
            # Trailing spaces and a CRLF "\r" are dropped: an editor that
            # trims or converts on save must not make a check read as new.
            sub(/[[:space:]]+$/, "")
            if ($0 !~ /[^[:space:]]/) { flush(); next }
            # A bold line at the margin is a step line, never part of a check.
            if ($0 ~ /^\*\*[^*]/) { flush(); next }
            if ($0 ~ /^[[:space:]]*[-*][[:space:]]/) {
                flush(); line = $0
                sub(/^[[:space:]]*[-*][[:space:]]+(\[[ xX]\][[:space:]]*)?/, "", line)
                cur = line
            } else if (cur != "") {
                line = $0; sub(/^[[:space:]]+/, "", line); cur = cur " " line
            }
        }
        END { flush() }
    ' "$1" 2>/dev/null | { grep -E '[^[:space:]]' || true; }
}

# _sprintbias_plan_member_order PLAN_FILE -> every member id, prerequisites
# first: a member follows its in-plan **Depends on** ids, whatever their stage
# (landed members count, unlike sprintbias_plan_waves); ties keep the plan's
# member list order, and a cycle keeps it too rather than loop.
_sprintbias_plan_member_order() {
    local all=" " deps=" " id d kind tok remaining ready x waits
    for id in $(sprintbias_plan_member_ids "$1"); do all="$all$id "; done
    for id in $all; do
        d=""
        while read -r kind tok; do
            [ "$kind" = id ] && [ "$tok" != "$id" ] && case "$all" in *" $tok "*) d="$d$tok " ;; esac
        done <<EOF
$(sprintbias_iter_id_list "$(sprintbias_meta_value "$(sprintbias_task_path "$id" 2>/dev/null || true)" "Depends on")")
EOF
        deps="$deps$id:$d; "
    done
    remaining="$all"
    while [ -n "${remaining// /}" ]; do
        ready=""
        for id in $remaining; do
            d="${deps#* $id:}"; d="${d%%;*}"; waits=0
            for x in $d; do case "$remaining" in *" $x "*) waits=1 ;; esac; done
            [ "$waits" -eq 0 ] && ready="$ready$id "
        done
        [ -n "$ready" ] || ready="$remaining"
        for id in $ready; do echo "$id"; remaining="${remaining/ $id / }"; done
    done
}

# _sprintbias_check_tag LINE -> the '#ID' a check is tagged with ('#ID:' and
# '#ID assumed:' share it), or '-' for an untagged check (a plan-level item).
_sprintbias_check_tag() {
    local s="$1"
    s="${s#"${s%%[![:space:]]*}"}"; s="${s#[-*] }"; s="${s#\[[ xX]\] }"
    [[ "$s" =~ ^(#[0-9]+)(\ assumed)?: ]] && { printf '%s' "${BASH_REMATCH[1]}"; return 0; }
    printf '%s' "-"
}

# sprintbias_plan_human_checks PLAN_FILE -> the human test's checklist, one
# '- [ ] …' line per check, in walkthrough order: each agent member's
# Signoff (human) items, tagged '#ID:', then its assumptions, tagged
# '#ID assumed:', members prerequisites first; then the plan's own items.
sprintbias_plan_human_checks() {
    local plan="$1" mid path item
    for mid in $(_sprintbias_plan_member_order "$plan"); do
        path=$(sprintbias_task_path "$mid") || continue
        sprintbias_is_human_task "$path" && continue
        while IFS= read -r item; do
            [ -n "$item" ] && printf -- '- [ ] #%s: %s\n' "$mid" "$item"
        done <<EOT
$(_sprintbias_items "$path" signoff)
EOT
        # A Decided: line is a call the agent made, shown at the end of the run
        # with a newtask line to change it; it is not a check for the person.
        while IFS= read -r item; do
            case "$item" in ""|Decided:*|\*\*Decided:*) continue ;; esac
            printf -- '- [ ] #%s assumed: %s\n' "$mid" "$item"
        done <<EOT
$(_sprintbias_items "$path" assumed)
EOT
    done
    while IFS= read -r item; do
        [ -n "$item" ] && printf -- '- [ ] %s\n' "$item"
    done <<EOT
$(_sprintbias_items "$plan" signoff)
EOT
    return 0
}

# _sprintbias_human_test_walkthrough CHECKS -> the body of a new human test's
# ## Signoff (human): the opening line, the Before you start paragraph, then
# one numbered bold step per run of same-tagged checks, titled with the
# member task's title; the plan's own (untagged) checks close as The whole
# plan. Step lines sit between blank lines so they are never read as checks.
_sprintbias_human_test_walkthrough() {
    local line tag prev="" n=0 title
    printf '%s\n\n' 'Work top to bottom: each step sets up the next.'
    printf '%s\n' '**Before you start.** Work top to bottom and check each line that works; for'
    printf '%s\n' 'each one that does not, add one `- fail:` line under Results below.'
    while IFS= read -r line; do
        [ -n "$line" ] || continue
        tag=$(_sprintbias_check_tag "$line")
        if [ "$tag" != "$prev" ]; then
            n=$((n + 1)); prev="$tag"
            if [ "$tag" = "-" ]; then title="The whole plan"
            else title=$(task_title "$(sprintbias_task_path "${tag#\#}" 2>/dev/null || true)")
                 [ -n "$title" ] || title="Task ${tag#\#}"
            fi
            case "$title" in *[.!?]) ;; *) title="$title." ;; esac
            printf '\n**%s. %s**\n\n' "$n" "$title"
        fi
        printf '%s\n' "$line"
    done <<EOT
$1
EOT
}

# _sprintbias_human_test_place FILE -> add $SB_ADD ('- [ ] …' lines) to the
# human test's ## Signoff (human) without moving a line already there: each
# new check goes right after the last check with its tag (a wrapped check
# counts to its last line), the rest under a final **New since the last
# pass.** step (made once, then reused).
_sprintbias_human_test_place() {
    awk '
        function tag(s) {
            sub(/^[[:space:]]*[-*][[:space:]]+(\[[ xX]\][[:space:]]*)?/, "", s)
            if (match(s, /^#[0-9]+( assumed)?:/)) { s = substr(s, 1, RLENGTH); sub(/( assumed)?:$/, "", s); return s }
            return "-"
        }
        { buf[NR] = $0 }
        !head && /^## Signoff \(human\)[[:space:]]*$/ { head = NR; sec = 1; next }
        sec && /^#/ { sec = 0 }
        !sec { next }
        incom { if (index($0, "-->")) incom = 0; lastnb = NR; next }
        {
            line = $0
            gsub(/<!--.*-->/, "", line)
            if (index(line, "<!--")) { sub(/<!--.*/, "", line); incom = 1 }
            if ($0 ~ /[^[:space:]]/) lastnb = NR
            if (line !~ /[^[:space:]]/) { inb = 0; next }
            if (line ~ /^[[:space:]]*[-*][[:space:]]/) {
                cur = tag(line); inb = 1
            } else if (!inb || line ~ /^\*\*[^*]/) {
                inb = 0
                if (line ~ /^\*\*New since the last pass\.\*\*/) { newstep = NR; newlast = 0 }
                next
            }
            last[cur] = NR
            if (newstep) newlast = NR
        }
        END {
            n = split(ENVIRON["SB_ADD"], add, "\n")
            for (i = 1; i <= n; i++) {
                if (add[i] == "") continue
                t = tag(add[i])
                if (t in last) ins[last[t]] = ins[last[t]] add[i] "\n"
                else pend = pend add[i] "\n"
            }
            if (pend != "") {
                if (newstep && newlast) ins[newlast] = ins[newlast] pend
                else if (newstep) ins[newstep] = ins[newstep] "\n" pend
                else if (head) { a = lastnb ? lastnb : head; ins[a] = ins[a] "\n**New since the last pass.**\n\n" pend }
                else tail = "\n## Signoff (human)\n\n**New since the last pass.**\n\n" pend
            }
            for (i = 1; i <= NR; i++) { print buf[i]; if (i in ins) printf "%s", ins[i] }
            printf "%s", tail
        }
    ' "$1" > "$1.tmp" && mv "$1.tmp" "$1"
}

# _sprintbias_insert_after FILE HEADING_RE ITEM_RE -> insert $SB_ADD (lines,
# newline-terminated) after the last ITEM_RE line of the HEADING_RE section,
# or right under the heading when the section has none. With no such heading,
# after the file's last ITEM_RE line, else at the end.
_sprintbias_insert_after() {
    awk -v h="$2" -v it="$3" '
        { buf[NR] = $0 }
        $0 ~ it { any = NR }
        !head && $0 ~ h { head = NR; sec = 1; next }
        sec && /^## / { sec = 0 }
        sec && $0 ~ it { last = NR }
        END {
            at = last ? last : (head ? head : any)
            if (!at) { at = NR; print_blank = 1 }
            for (i = 1; i <= NR; i++) {
                print buf[i]
                if (i == at) { if (!last && (head || print_blank)) print ""; printf "%s", ENVIRON["SB_ADD"] }
            }
        }
    ' "$1" > "$1.tmp" && mv "$1.tmp" "$1"
}

# _sprintbias_human_test_refresh HT CHECKS -> bring the human test HT up to
# date with CHECKS ('- [ ] …' lines, as sprintbias_plan_human_checks prints).
# A check it already lists is left alone. A new check whose #ID tag matches a
# listed check that member no longer has, with most of the same words, is a
# rewording: it replaces that line in place, unchecked again. Every other new
# check is added (_sprintbias_human_test_place). Never reorders or drops a
# line, so a re-run that finds nothing new writes nothing.
_sprintbias_human_test_refresh() {
    local ht="$1" checks="$2" have new="" line kind a b tmp
    have=$(_sprintbias_items "$ht" signoff)
    while IFS= read -r line; do
        [ -n "$line" ] || continue
        grep -qxF -- "${line#- \[ \] }" <<<"$have" && continue
        new="$new$line
"
    done <<EOT
$checks
EOT
    [ -n "$new" ] || return 0
    # Pair each new tagged check with the closest stale one of its tag.
    local plan_out
    plan_out=$(SB_HAVE="$have" SB_CHECKS="$checks" SB_NEW="$new" awk '
        function tag(s) { return match(s, /^#[0-9]+( assumed)?:/) ? substr(s, 1, RLENGTH) : "" }
        function strip(s) { sub(/^- \[[ xX]\] /, "", s); return s }
        function words(s, set,   n, i, w, a) {
            s = tolower(s); gsub(/[^a-z0-9 ]/, " ", s); n = split(s, a, / +/)
            for (k in set) delete set[k]
            for (i = 1; i <= n; i++) if (a[i] != "") set[a[i]] = 1
        }
        function overlap(x, y,   A, B, k, both, any) {
            words(x, A); words(y, B); both = 0; any = 0
            for (k in A) { any++; if (k in B) both++ }
            for (k in B) if (!(k in A)) any++
            return any ? both / any : 0
        }
        BEGIN {
            n = split(ENVIRON["SB_CHECKS"], c, "\n"); for (i = 1; i <= n; i++) cur[strip(c[i])] = 1
            n = split(ENVIRON["SB_HAVE"], h, "\n")
            for (i = 1; i <= n; i++) if (h[i] != "" && !(h[i] in cur) && tag(h[i]) != "") stale[h[i]] = 1
            m = split(ENVIRON["SB_NEW"], w, "\n")
            for (j = 1; j <= m; j++) {
                if (w[j] == "") continue
                t = strip(w[j]); g = tag(t); best = ""; score = 0.5
                if (g != "") for (o in stale) if (tag(o) == g) {
                    v = overlap(substr(o, length(g) + 1), substr(t, length(g) + 1))
                    if (v >= score) { score = v; best = o }
                }
                if (best != "") { printf "swap\t%s\t%s\n", best, t; delete stale[best] }
                else printf "add\t%s\n", w[j]
            }
        }')
    new=""
    while IFS=$'\t' read -r kind a b; do
        case "$kind" in
            add) new="$new$a
" ;;
            swap)
                # Only a line the member's own task file once held is a stale
                # copy; one a person wrote in the test stays, and the new
                # wording is added beside it.
                _sprintbias_was_member_check "$a" || { new="$new- [ ] $b
"; continue; }
                tmp=$(SB_OLD="$a" SB_NEW="$b" awk '
                    BEGIN { o = ENVIRON["SB_OLD"]; nw = ENVIRON["SB_NEW"] }
                    /^## Signoff \(human\)[[:space:]]*$/ { sec = 1; print; next }
                    sec && /^## / { sec = 0 }
                    sec && !done { l = $0; sub(/^- \[[ xX]\] /, "", l); sub(/[[:space:]]+$/, "", l)
                        if (l == o) { print "- [ ] " nw; done = 1; next } }
                    { print }
                    END { if (!done) exit 3 }' "$ht") && printf '%s\n' "$tmp" > "$ht" \
                    || new="$new- [ ] $b
" ;;
        esac
    done <<EOT
$plan_out
EOT
    [ -n "$new" ] && SB_ADD="$new" _sprintbias_human_test_place "$ht"
    return 0
}

# _sprintbias_was_member_check "#ID: text" -> exit 0 when that check line once
# sat in task ID's own file (git history of docs/tasks/*/ID-*.md, any
# checkbox). Each diff carries the whole file, so both sides are rebuilt and a
# wrapped bullet joins its first line, as _sprintbias_items reads it. No git,
# or never there: exit 1, so the caller keeps the line.
# awk reads to the end: quitting early would SIGPIPE git under pipefail.
_sprintbias_was_member_check() {
    local id text
    [[ "$1" =~ ^#([0-9]+)(\ assumed)?:\ ?(.*)$ ]] || return 1
    id="${BASH_REMATCH[1]}"; text="${BASH_REMATCH[3]}"
    git rev-parse --git-dir >/dev/null 2>&1 || return 1
    git log -p -U100000 --format= -- ":(glob)docs/tasks/*/$id-*.md" 2>/dev/null | SB_T="$text" awk '
        function flush(s) { if (cur[s] == t) hit = 1; cur[s] = "" }
        function feed(s, l) {
            sub(/[[:space:]]+$/, "", l)
            if (l !~ /[^[:space:]]/ || l ~ /^#/ || l ~ /^\*\*[^*]/) { flush(s); return }
            if (l ~ /^[[:space:]]*[-*][[:space:]]/) {
                flush(s); sub(/^[[:space:]]*[-*][[:space:]]+(\[[ xX]\][[:space:]]*)?/, "", l); cur[s] = l
            } else if (cur[s] != "") { sub(/^[[:space:]]+/, "", l); cur[s] = cur[s] " " l }
        }
        BEGIN { t = ENVIRON["SB_T"] }
        /^diff --git / { flush("o"); flush("n"); hdr = 1; next }
        /^@@/ { flush("o"); flush("n"); hdr = 0; next }
        hdr || /^\\/ { next }
        { c = substr($0, 1, 1); l = substr($0, 2)
          if (c != "+") feed("o", l)
          if (c != "-") feed("n", l) }
        END { flush("o"); flush("n"); exit hit ? 0 : 1 }'
}

# sprintbias_is_deferred_human_test FILE -> exit 0 when FILE is a human test
# set aside to run later: **Owner**: human with ## Results, **Plan**: none and
# **From plan**: N. Its plan may close without it; it closes on its own with
# promote --accept <id>.
sprintbias_is_deferred_human_test() {
    local plan from
    sprintbias_is_plan_human_test "$1" || return 1
    plan=$(sprintbias_meta_value "$1" "Plan"); plan="${plan//[[:space:]#\`*]/}"
    case "$plan" in ""|none|None) ;; *) return 1 ;; esac
    from=$(sprintbias_meta_value "$1" "From plan"); from="${from//[[:space:]#\`*]/}"
    [[ "$from" =~ ^[0-9]+$ ]]
}

# sprintbias_plan_deferred_human_test PLAN_FILE -> path of the open deferred
# human test that came from this plan, or nothing.
sprintbias_plan_deferred_human_test() {
    local pid f from
    pid=$(sprintbias_plan_file_id "$1")
    [ -n "$pid" ] || return 0
    for f in $(grep -lE '^\*\*From plan\*\*:' docs/tasks/backlog/*.md docs/tasks/next/*.md \
                 docs/tasks/doing/*.md docs/tasks/blocked/*.md docs/tasks/review/*.md 2>/dev/null || true); do
        sprintbias_is_task_name "${f##*/}" || continue
        from=$(sprintbias_meta_value "$f" "From plan"); from="${from//[[:space:]#\`*]/}"
        from="${from#"${from%%[!0]*}"}"
        [ "$from" = "$pid" ] || continue
        sprintbias_is_deferred_human_test "$f" && { printf '%s' "$f"; return 0; }
    done
    return 0
}

# sprintbias_defer_human_test PLAN_FILE HT -> set the plan's human test aside
# to run later: drop it from the plan's ## Member tasks, set **Plan**: none and
# **From plan**: N, stamp **Deferred**: <date>, and park it in review/. The plan
# then closes without it; later refreshes add the plan's new checks to it.
# Prints the test's new path.
sprintbias_defer_human_test() {
    local plan="$1" ht="$2" pid hid today tmp f
    pid=$(sprintbias_plan_file_id "$plan"); hid=$(task_id "$ht")
    today="${SPRINTBIAS_TODAY:-$(date +%Y-%m-%d)}"
    tmp=$(mktemp "${TMPDIR:-/tmp}/sprintbias-defer.XXXXXX") || return 1
    awk -v id="$hid" '
        /^## Member tasks[[:space:]]*$/ { sec = 1; print; next }
        sec && /^## / { sec = 0 }
        sec { l = $0; sub(/^- (\[[ xX]\] )?#0*/, "", l)
              if (l != $0 && match(l, /^[0-9]+/) && substr(l, 1, RLENGTH) == id) next }
        { print }' "$plan" > "$tmp" && cat "$tmp" > "$plan"
    rm -f "$tmp"
    for f in "Plan:none" "From plan:$pid" "Deferred:$today — plan $pid closes without this test; run it later, then ./sprint.sh promote --accept $hid"; do
        _sprintbias_write_field "$ht" "${f%%:*}" "${f#*:}" || {
            tmp=$(mktemp "${TMPDIR:-/tmp}/sprintbias-defer.XXXXXX") || return 1
            awk -v line="**${f%%:*}**: ${f#*:}" 'NR == 1 { print; print ""; print line; next } { print }' "$ht" > "$tmp" \
                && cat "$tmp" > "$ht"; rm -f "$tmp"; }
    done
    case "$ht" in docs/tasks/review/*) ;; *)
        mkdir -p docs/tasks/review
        move_file "$ht" "docs/tasks/review/${ht##*/}"; ht="docs/tasks/review/${ht##*/}" ;;
    esac
    printf '%s' "$ht"
}

# sprintbias_plan_ensure_human_test PLAN_FILE -> create or refresh the plan's
# human test and print its path. Creates it (in review/, listed last in the
# plan) only when the plan has human checks, laid out as one walkthrough.
# Refreshing goes through _sprintbias_human_test_refresh. A plan whose test was
# deferred (sprintbias_defer_human_test) refreshes that test, never makes a
# second one, and prints nothing: the plan closes without it.
sprintbias_plan_ensure_human_test() {
    local plan="$1" pid title checks ht out fix fid today
    pid=$(sprintbias_plan_file_id "$plan")
    checks=$(sprintbias_plan_human_checks "$plan")
    ht=$(sprintbias_plan_human_test "$plan")
    if [ -n "$ht" ]; then
        _sprintbias_human_test_refresh "$ht" "$checks"
        printf '%s' "$ht"
        return 0
    fi
    ht=$(sprintbias_plan_deferred_human_test "$plan")
    if [ -n "$ht" ]; then
        _sprintbias_human_test_refresh "$ht" "$checks"
        return 0
    fi
    [ -n "$checks" ] || return 0

    title=$(grep -m1 '^# ' "$plan" 2>/dev/null | sed 's/^# *//; s/^Plan [0-9]*: *//')
    out=$(bash "$_SPRINTBIAS_LIB_DIR/scripts/create-task.sh" "Human test for plan $pid: $title" 2>&1) || {
        printf '%s\n' "$out" >&2; return 1; }
    fix=$(printf '%s\n' "$out" | grep -oE 'docs/tasks/backlog/[^ ]+\.md' | tail -1)
    [ -n "$fix" ] && [ -f "$fix" ] || { printf '%s\n' "$out" >&2; return 1; }
    fid=$(task_id "$fix")
    today="${SPRINTBIAS_TODAY:-$(date +%Y-%m-%d)}"
    cat > "$fix" <<EOT
# Task $fid: Human test for plan $pid: $title

**Owner**: human
**Created**: $today
**Plan**: $pid
**Depends on**: none
**Tests**: none

## Problem

Agents built plan $pid on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when \`./sprint.sh plan check $pid\` reads
review (earlier is fine; what you find feeds the agents sooner).

## Signoff (human)

$(_sprintbias_human_test_walkthrough "$checks")

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh promote plan:$pid files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
EOT
    move_file "$fix" "docs/tasks/review/${fix##*/}"
    fix="docs/tasks/review/${fix##*/}"
    SB_ADD="- #$fid — Human test for plan $pid
" _sprintbias_insert_after "$plan" '^## Member tasks[[:space:]]*$' '^- (\\[[ xX]\\] )?#[0-9]+'
    printf '%s' "$fix"
}

# sprintbias_human_test_failures HT -> the "- fail: …" lines under ## Results
# (comments skipped), one per line. Read-only; used by filing and --dry-run.
sprintbias_human_test_failures() {
    awk '/^## Results[[:space:]]*$/ { cap = 1; next } cap && /^## / { exit }
         !cap { next }
         incom { if (index($0, "-->")) incom = 0; next }
         index($0, "<!--") { if (!index($0, "-->")) incom = 1; next }
         /^[[:space:]]*[-*][[:space:]]*[Ff][Aa][Ii][Ll]:/ { print }' "$1" 2>/dev/null
}

# sprintbias_human_test_file_failures HT_FILE -> file one fix task per
# '- fail: …' line under the human test's ## Results and mark the line
# '- filed #N: …' so it is never filed twice. Prints how many it filed.
sprintbias_human_test_file_failures() {
    local ht="$1" hid line text n=0
    hid=$(task_id "$ht")
    while IFS= read -r line; do
        [ -n "$line" ] || continue
        text=$(printf '%s' "$line" | sed -E 's/^[[:space:]]*[-*][[:space:]]*[Ff][Aa][Ii][Ll]:[[:space:]]*//')
        sprintbias_file_fix_task "$hid" "$text" "Fix #$hid: $(printf '%s' "$text" | cut -c1-60)" >/dev/null || continue
        SB_OLD="$line" SB_NEW="- filed #$SPRINTBIAS_FIX_ID: $text" awk '
            BEGIN { o = ENVIRON["SB_OLD"]; nw = ENVIRON["SB_NEW"] }
            !d && $0 == o { print nw; d = 1; next } { print }
        ' "$ht" > "$ht.tmp" && mv "$ht.tmp" "$ht"
        echo "    fix #$SPRINTBIAS_FIX_ID ← $text" >&2
        n=$((n + 1))
    done <<EOT
$(sprintbias_human_test_failures "$ht")
EOT
    printf '%s' "$n"
}

# sprintbias_plan_files [ID] -> the plan files, one path per line, in numeric
# id order (2 before 10; one id's files by name). Skips templates and any file
# whose name has no numeric id (notes.md). Two files with one id both list, and
# one line on stderr names them, so neither plan's work disappears. With ID,
# only that id's files. The one plan listing: plan check, status and the
# pickers read plans through it.
sprintbias_plan_files() {
    local want="${1:-}" f id list="" dups="" names tab
    tab=$(printf '\t')
    # Ids compare as strings with leading zeros stripped: $((10#...)) wraps an
    # oversized id onto some other plan's number.
    want="${want#"${want%%[!0]*}"}"; [ -z "${1:-}" ] || want="${want:-0}"
    for f in "$SPRINTBIAS_PLANS_DIR"/*.md; do
        [ -f "$f" ] || continue
        case "${f##*/}" in .TEMPLATE-*|TEMPLATE-*) continue ;; esac
        id=$(sprintbias_plan_file_id "$f")
        [[ "$id" =~ ^[0-9]+$ ]] || continue
        id="${id#"${id%%[!0]*}"}"; id="${id:-0}"
        [ -z "$want" ] || [ "$id" = "$want" ] || continue
        list="$list$id$tab$f
"
    done
    [ -n "$list" ] || return 0
    list=$(printf '%s' "$list" | LC_ALL=C sort -t"$tab" -k1,1n -k2,2)
    # One warning per duplicated id, naming every file that carries it.
    dups=$(printf '%s\n' "$list" | awk -F'\t' '
        { n[$1]++; files[$1] = files[$1] (n[$1] > 1 ? " and " : "") $2; if (n[$1] == 1) order[++k] = $1 }
        END { for (i = 1; i <= k; i++) if (n[order[i]] > 1) print order[i] "\t" files[order[i]] }')
    if [ -n "$dups" ]; then
        while IFS="$tab" read -r id names; do
            echo "Plan id $id is on more than one file: $names. Give one a new id so each plan is named once." >&2
        done <<EOF
$dups
EOF
    fi
    printf '%s\n' "$list" | cut -f2-
}

# sprintbias_list_plans -> one line per plan for interactive pickers:
#   "  ID  Title  [STATUS]  done/total"
sprintbias_list_plans() {
    local f id title status rollup
    while IFS= read -r f; do
        [ -n "$f" ] || continue
        id=$(sprintbias_plan_file_id "$f")
        title=$(sprintbias_plan_title "$f")
        status=$(grep -m1 -E '^\*\*Status:\*\*' "$f" 2>/dev/null \
            | sed 's/.*\*\*Status:\*\*[[:space:]]*//' | tr -d '[:space:]')
        [ -n "$status" ] || status="(no status)"
        rollup=$(sprintbias_plan_member_rollup "$f")
        printf '  %s  %s  [%s]  %s done\n' "$id" "${title:-${f##*/}}" "$status" "$rollup"
    done <<EOF
$(sprintbias_plan_files)
EOF
}

# ── DOC_STATE (ID allocation) and templates ──────────────────────────

SPRINTBIAS_DOC_STATE="${SPRINTBIAS_DOC_STATE:-docs/sprintbias/DOC_STATE.md}"

# alloc_id KEY [GLOB...] -> prints the next ID for "**KEY**: N".
# Reconciles the DOC_STATE counter with the numeric prefixes of files matched
# by GLOB(s), so a file created by hand (which never bumped the counter) can
# never hand back a colliding ID: next = max(counter, highest-on-disk) + 1.
# With no GLOB it behaves exactly as before (counter + 1). Returns 1 if the
# state file or a valid counter is missing (caller prints the error).
alloc_id() {
    local key="$1"; shift
    local state="$SPRINTBIAS_DOC_STATE" highest disk=0 glob f base n
    [ -f "$state" ] || return 1
    highest=$(grep "^\*\*${key}\*\*:" "$state" | sed 's/.*: *//' | tr -d '[:space:]')
    [[ "$highest" =~ ^[0-9]+$ ]] || return 1
    for glob in "$@"; do
        for f in $glob; do
            [ -e "$f" ] || continue
            base=${f##*/}; n=${base%%-*}
            [[ "$n" =~ ^[0-9]+$ ]] && (( n > disk )) && disk=$n
        done
    done
    (( disk > highest )) && highest=$disk
    printf '%s' "$((highest + 1))"
}

# bump_doc_state KEY VALUE [STATE] -> set "**KEY**: VALUE" (append if missing).
bump_doc_state() {
    local key="$1" value="$2" state="${3:-$SPRINTBIAS_DOC_STATE}"
    if grep -q "^\*\*${key}\*\*:" "$state" 2>/dev/null; then
        sed_inplace "s|^\*\*${key}\*\*:.*|**${key}**: ${value}|" "$state"
    else
        printf '**%s**: %s\n' "$key" "$value" >> "$state"
    fi
}

# copy_template SRC DEST -> validate SRC exists, mkdir DEST's dir, copy.
# Prints a precise error to stderr and returns 1 on any failure, distinguishing
# a missing template from an unwritable destination (read-only tree, permission
# denied) — callers only need `|| exit 1`, no error message of their own.
copy_template() {
    local src="$1" dest="$2"
    if [ ! -f "$src" ]; then
        echo -e "${RED}ERROR: Template file not found: $src${NC}" >&2
        return 1
    fi
    if ! mkdir -p "$(dirname "$dest")" 2>/dev/null; then
        echo -e "${RED}ERROR: Cannot create $(dirname "$dest") — read-only tree or permission denied${NC}" >&2
        return 1
    fi
    if ! cp "$src" "$dest" 2>/dev/null; then
        echo -e "${RED}ERROR: Cannot write $dest — read-only tree or permission denied${NC}" >&2
        return 1
    fi
}

# ── ID-allocation lock ───────────────────────────────────────────────
# Portable advisory mutex via mkdir (an atomic create-or-fail on every POSIX
# filesystem). Serializes the alloc_id → create-file → bump_doc_state sequence
# so two concurrent `newtask`/`newbug` runs never draw the same ID. Best-effort
# by design: a lock we cannot create (read-only tree) or one held too long (a
# crashed run) never hangs the command — we proceed unlocked rather than block
# forever. Auto-released via an EXIT trap. sprintbias_unlock is idempotent.
SPRINTBIAS_LOCK_DIR=""
sprintbias_lock() {
    local lockdir tries=0 stole=0
    lockdir="$(dirname "$SPRINTBIAS_DOC_STATE")/.sprint-alloc.lock"
    while ! mkdir "$lockdir" 2>/dev/null; do
        # A failed mkdir means "already held" only if the dir now exists;
        # otherwise the tree is unwritable — give up and proceed unlocked.
        [ -d "$lockdir" ] || return 0
        tries=$((tries + 1))
        if [ "$tries" -ge 50 ]; then           # ~5s held: assume a stale lock
            [ "$stole" = 1 ] && return 0        # already stole once — proceed
            rmdir "$lockdir" 2>/dev/null
            stole=1; tries=0
            continue
        fi
        sleep 0.1
    done
    SPRINTBIAS_LOCK_DIR="$lockdir"
    trap 'sprintbias_unlock' EXIT
    return 0
}

sprintbias_unlock() {
    [ -n "$SPRINTBIAS_LOCK_DIR" ] && rmdir "$SPRINTBIAS_LOCK_DIR" 2>/dev/null
    SPRINTBIAS_LOCK_DIR=""
}

# ── Provider profile loader ──────────────────────────────────────────
# Sources the provider profile that defines sprintbias_provider_exec().
# Profiles live in docs/sprintbias/cli/<provider>.sh.
sprintbias_load_profile() {
    local cli="${1:-$SPRINTBIAS_CLI}"
    SPRINTBIAS_CLI="$cli"

    local cli_dir="${_SPRINTBIAS_LIB_DIR}/cli"
    local profile="${cli_dir}/${cli}.sh"
    if [ -f "$profile" ]; then
        # shellcheck source=/dev/null
        source "$profile"
    else
        # shellcheck source=/dev/null
        source "${cli_dir}/default.sh"
    fi
}

# ── AI capability tier ───────────────────────────────────────────────
# Prints the provider capability tier this install runs at:
#   claude-code | grok-build | cursor | openai | generic
# Precedence: config/env PROVIDER (written by setup.sh) > inference from
# the CLI binary name. The inference mirrors setup.sh's picker so an install
# that upgrades without re-running the picker still resolves a sane tier.
# Later scripts branch on this: full orchestration (subagents, JSON output)
# on claude-code and grok-build; graceful degradation elsewhere. See the
# capability matrix in docs/sprintbias/ai/provider-capabilities.md.
sprintbias_ai_tier() {
    if [ -n "${SPRINTBIAS_PROVIDER:-}" ]; then
        printf '%s' "$SPRINTBIAS_PROVIDER"
        return
    fi
    case "$SPRINTBIAS_CLI" in
        claude)              printf 'claude-code' ;;
        grok)                printf 'grok-build' ;;
        cursor-agent|cursor) printf 'cursor' ;;
        codex)               printf 'openai' ;;
        *)                   printf 'generic' ;;
    esac
}

# ── Orchestration-capable tiers ──────────────────────────────────────
# True when emit mode can fan out via native subagents (one fresh worker per
# task). Claude Code uses the Task tool; Grok Build uses spawn_subagent.
# Every multi-task emit gate (work, gate, polish, chat chain, plan start,
# next→blocked) should call this instead of hard-coding a single tier name.
sprintbias_orchestration_capable() {
    case "$(sprintbias_ai_tier)" in
        claude-code|grok-build) return 0 ;;
        *) return 1 ;;
    esac
}

# ── Budget-capable tiers ─────────────────────────────────────────────
# True when the provider CLI can enforce a per-run USD spending cap, so a
# `--budget` argument means something to it. Today only Claude Code has a
# verified flag (`--max-budget-usd`); Grok Build and the generic tiers have
# none, so the cap is omitted at the call site rather than handed over and
# dropped. A provider that gains a real USD cap becomes capable by adding its
# tier to this case — no new branch at any call site. Every place that builds
# `--budget` (work, polish, deps) asks this instead of naming a provider.
sprintbias_budget_capable() {
    case "$(sprintbias_ai_tier)" in
        claude-code) return 0 ;;
        *) return 1 ;;
    esac
}

# Grok subagent_type for an orchestration ROLE. The single seam that decides
# which native worker type each fan-out spawns. Every role currently resolves to
# general-purpose and here is why: gate must Edit/Write the task file AND `git mv`
# it (shell), but no restricted capability_mode grants both (read-write = edits,
# no shell; execute = shell, no edits), so explore/read-write/execute all break
# the gate contract; work implements product code; polish and chain read and
# rewrite/define task files. A future specialization (e.g. polish → read-write)
# is a one-line change here, not edits across the four wording helpers.
# Roles: work | gate | polish | chain. Grok-only — Claude has no type names.
sprintbias_subagent_type_for() {
    case "$1" in
        work|gate|polish|chain) printf 'general-purpose' ;;
        *)                      printf 'general-purpose' ;;
    esac
}

# Short name of the subagent mechanism for prompt wording only.
sprintbias_subagent_tool_name() {
    case "$(sprintbias_ai_tier)" in
        grok-build) printf 'spawn_subagent' ;;
        *)          printf 'Task tool' ;;
    esac
}

# "Launch a NEW subagent …" fragment. Optional $1 = purpose phrase
# (e.g. "the blocked dependency", "<next-id>"). Optional $2 = role for the Grok
# subagent_type (default: chain — its only current caller is the chat handoff).
sprintbias_subagent_spawn_phrase() {
    local purpose="${1:-}" role="${2:-chain}"
    case "$(sprintbias_ai_tier)" in
        grok-build)
            local type; type="$(sprintbias_subagent_type_for "$role")"
            if [ -n "$purpose" ]; then
                printf 'Launch a NEW subagent via spawn_subagent (subagent_type: %s) for %s' "$type" "$purpose"
            else
                printf 'Launch a NEW subagent via spawn_subagent (subagent_type: %s)' "$type"
            fi
            ;;
        *)
            if [ -n "$purpose" ]; then
                printf 'Launch a NEW subagent (Task tool) for %s' "$purpose"
            else
                printf 'Launch a NEW subagent (Task tool)'
            fi
            ;;
    esac
}

# "its OWN fresh subagent (…)" — used by work / polish multi-task prompts.
# $1 = role for the Grok subagent_type (work | polish); default work. work and
# polish share this helper today (both general-purpose); pass the role so a
# future split — e.g. polish → read-write — lands in sprintbias_subagent_type_for.
sprintbias_subagent_own_fresh() {
    local role="${1:-work}"
    case "$(sprintbias_ai_tier)" in
        grok-build)
            printf 'its OWN fresh subagent (spawn_subagent, subagent_type: %s)' "$(sprintbias_subagent_type_for "$role")"
            ;;
        *)
            printf 'its OWN fresh subagent (Task tool)'
            ;;
    esac
}

# One-line parallel dispatch instruction for gate-lib and similar fan-outs.
# $1 = role for the Grok subagent_type; default gate — its only current caller.
sprintbias_subagent_parallel_dispatch() {
    local role="${1:-gate}"
    case "$(sprintbias_ai_tier)" in
        grok-build)
            printf 'Dispatch ONE subagent per task file below, ALL IN PARALLEL (issue every spawn_subagent call in a single message; subagent_type: %s).' "$(sprintbias_subagent_type_for "$role")"
            ;;
        *)
            printf 'Dispatch ONE subagent per task file below, ALL IN PARALLEL (issue every Task tool call in a single message).'
            ;;
    esac
}

# No-nesting rule for a SPAWNED worker's own instruction. The orchestrator owns
# fan-out; a worker that re-spawns fails because native nesting depth is one
# (Grok Build; Claude Task subagents likewise cannot launch further subagents).
# Tier-worded so Claude says "Task tool" and Grok says "spawn_subagent". Belongs
# only inside a worker's instruction string, never in a standalone/exec prompt.
sprintbias_subagent_no_nest() {
    case "$(sprintbias_ai_tier)" in
        grok-build)
            printf 'You are a worker, not an orchestrator: do the work yourself and do NOT call spawn_subagent — nesting depth is one, so a worker that re-spawns fails.'
            ;;
        *)
            printf 'You are a worker, not an orchestrator: do the work yourself and do NOT launch further subagents (Task tool).'
            ;;
    esac
}

# ── AI execution mode ────────────────────────────────────────────────
# emit — print the prompt to stdout for the surrounding agent to execute
#        (used when already inside an AI session, or no CLI is installed).
# exec — spawn the configured CLI binary (standalone terminal, loops, CI).
#
# Precedence: SPRINTBIAS_MODE env > config MODE > auto-detect.
# Auto-detect: a coding-agent session → emit; else exec if the CLI exists,
# otherwise emit as a last resort (better to show the prompt than to fail).
# Resolved once and cached: nothing this depends on (env, config, CLI
# presence) changes within a single invocation, and sprintbias_run calls this on
# every AI request — the uncached path spawns awk+tail (via sprintbias_cfg) each
# time, which is hot in the audit/triage/work loops.
_SPRINTBIAS_MODE_CACHE=""
sprintbias_ai_mode() {
    [ -n "$_SPRINTBIAS_MODE_CACHE" ] && { printf '%s' "$_SPRINTBIAS_MODE_CACHE"; return; }

    local m="${SPRINTBIAS_MODE:-$(sprintbias_cfg MODE)}"
    if [ -z "$m" ]; then
        # Agent-session env vars: Claude Code, Cursor, Grok Build (GROK_AGENT=1).
        # Only vars confirmed in real sessions — do not invent markers.
        if [ -n "${CLAUDECODE:-}" ] || [ -n "${CLAUDE_CODE_SESSION_ID:-}" ] \
           || [ -n "${CURSOR_TRACE_ID:-}" ] || [ -n "${CURSOR_SESSION_ID:-}" ] \
           || [ -n "${GROK_AGENT:-}" ] \
           || [ -n "${AI_AGENT:-}" ] || [ -n "${SPRINTBIAS_IN_AGENT:-}" ]; then
            m="emit"
        elif command -v "$SPRINTBIAS_CLI" >/dev/null 2>&1; then
            m="exec"
        else
            m="emit"
        fi
    fi
    _SPRINTBIAS_MODE_CACHE="$m"
    printf '%s' "$m"
}

SPRINTBIAS_LAST_MODE=""
sprintbias_emitted() { [ "$SPRINTBIAS_LAST_MODE" = "emit" ]; }

# Print the prompt (system prompt + user prompt + trailing positionals) for
# the surrounding agent to act on. Provider-only flags are consumed/ignored.
sprintbias_emit_prompt() {
    local prompt="" system_prompt=""
    local -a rest=()
    while [ $# -gt 0 ]; do
        case "$1" in
            -p)                     prompt="$2";        shift 2 ;;
            --append-system-prompt) system_prompt="$2"; shift 2 ;;
            --model|--max-turns|--tools|--permissions|--output-format|--budget|--name)
                                    shift 2 ;;
            --skip-permissions)     shift ;;
            --)                     shift; rest+=("$@"); break ;;
            *)                      rest+=("$1"); shift ;;
        esac
    done

    printf '%s\n' "── SprintBias: run the following in this session ──────────────"
    [ -n "$system_prompt" ] && printf '%s\n\n' "$system_prompt"
    [ -n "$prompt" ] && printf '%s\n' "$prompt"
    [ ${#rest[@]} -gt 0 ] && printf '%s\n' "${rest[*]}"
    printf '%s\n' "─────────────────────────────────────────────────────────────"
}

# sprintbias_announce_provider — one-line banner so a leading -g/-c, env override,
# or config default is obvious before a long silent headless CLI run.
# Prints once per process (multi-task work/polish only announce on the first
# AI call). Always writes stderr; if stderr is not a TTY (common when callers
# do `sprintbias_run … 2>/dev/null | tee log`), also writes /dev/tty so the
# human still sees the line without double-printing on a normal terminal.
# Optional args: when called as sprintbias_announce_provider "$@" from
# sprintbias_run, peeks for --model <id> and appends · model: <id> so the
# pin the CLI will receive is visible before "session started (…)". Ends with
# · fast: on|off so the session's mode reads at a glance.
sprintbias_announce_provider() {
    [ -n "${_SPRINTBIAS_PROVIDER_ANNOUNCED:-}" ] && return 0
    _SPRINTBIAS_PROVIDER_ANNOUNCED=1
    local cli tier mode line model="" peek_next=0 a
    cli="${SPRINTBIAS_CLI:-?}"
    tier="$(sprintbias_ai_tier)"
    mode="$(sprintbias_ai_mode)"
    for a in "$@"; do
      if [ "$peek_next" -eq 1 ]; then
        model="$a"
        break
      fi
      case "$a" in
        --model) peek_next=1 ;;
      esac
    done
    if [ -n "$model" ]; then
      line=$(printf '▸ Provider: %s (%s) · mode: %s · model: %s' "$cli" "$tier" "$mode" "$model")
    else
      line=$(printf '▸ Provider: %s (%s) · mode: %s' "$cli" "$tier" "$mode")
    fi
    line="$line · fast: $(sprintbias_fast_state)"
    printf '%s\n' "$line" >&2
    if [ ! -t 2 ] && { true >/dev/tty; } 2>/dev/null; then
        printf '%s\n' "$line" >/dev/tty 2>/dev/null || true
    fi
}

# ── Context handoff for every session ────────────────────────────────
# Rule 9: a session hands off at half its context window. On Claude Code a
# hook can read the session's own count from the transcript its events name
# (transcript_path), so every session started here gets one note once it
# passes its mark (sprintbias_handoff_mark: half its model's window, or
# CREW_HANDOFF_TOKENS when set; 0 = off), with no watcher process. A caller
# names where its handoff goes with --handoff "STEPS"; without it the note
# says hand off as rule 9 says. Elsewhere (Grok, emit, no python3) the flag is
# dropped and the session judges its own window. A call that already passes
# --settings (crew, which counts its subagents too) keeps its own hook.
#
# sprintbias_handoff_settings MARK LIMIT STEPS [SOURCE] -> the inline --settings JSON
# whose PostToolUse and UserPromptSubmit hooks run agents.py --hook-handoff.
# The shell test keeps each tool call to a builtin once the note is sent.
sprintbias_handoff_settings() {
    python3 - "$1" "$2" "$3" "${4:-CREW_HANDOFF_TOKENS}" "$_SPRINTBIAS_LIB_DIR/scripts/agents.py" <<'PY' 2>/dev/null
import json, shlex, sys
mark, limit, steps, source, helper = sys.argv[1:6]
q = shlex.quote
cmd = "[ -f %s ] && exit 0; python3 %s --hook-handoff %s %s %s %s; exit 0" % (
    q(mark), q(helper), q(mark), q(limit), q(steps), q(source))
hooks = [{"type": "command", "command": cmd}]
print(json.dumps({"hooks": {"PostToolUse": [{"matcher": "*", "hooks": hooks}],
                            "UserPromptSubmit": [{"hooks": hooks}]}}))
PY
}

# sprintbias_handoff_limit VALUE -> the token mark as config people write it
# (100000, "100000", 0 # off, CRLF): digits only, 0 = off, capped at nine
# digits so a shell compare never overflows. Empty or junk prints nothing: the
# value is unset, so the mark follows the window (sprintbias_handoff_mark).
sprintbias_handoff_limit() {
    local v="$1"
    v="${v//$'\r'/}"; v="${v%%#*}"
    v="${v#"${v%%[![:space:]]*}"}"; v="${v%"${v##*[![:space:]]}"}"
    v="${v#[\"\']}"; v="${v%[\"\']}"
    case "$v" in ""|*[!0-9]*) return 0 ;; esac
    v="${v#"${v%%[!0]*}"}"
    [ "${#v}" -le 9 ] || v=999999999
    printf '%s' "${v:-0}"
}

# sprintbias_context_window MODEL -> the context window, in tokens, of the
# model a session runs: 1000000 for a [1m] suffix or a model the table lists
# at 1M, else 200000 (empty and unknown included). The table holds what a run
# proved (docs/guides/provider-reality.md): add an id only with that proof.
sprintbias_context_window() {
    case "$1" in
        *\[1m\]|*\[1M\]) printf 1000000 ;;
        opus|Opus|OPUS|claude-opus-5|claude-opus-5-*) printf 1000000 ;;
        *) printf 200000 ;;
    esac
}

# sprintbias_handoff_mark MODEL -> "LIMIT<tab>SOURCE": the handoff mark of a
# session running MODEL and where it came from. A number in CREW_HANDOFF_TOKENS
# (env, then config.local, then config) wins and 0 is off; empty or junk
# follows the window: half of sprintbias_context_window. Every counted
# session and crew (orcha and subagents) read their mark here.
sprintbias_handoff_mark() {
    local model="$1" limit win
    limit="$(sprintbias_handoff_limit "${CREW_HANDOFF_TOKENS:-$(sprintbias_cfg CREW_HANDOFF_TOKENS)}")"
    if [ -n "$limit" ]; then
        printf '%s\t%s' "$limit" "CREW_HANDOFF_TOKENS"
        return 0
    fi
    win="$(sprintbias_context_window "$model")"
    printf '%s\t%s' "$(( win / 2 ))" "half the ${win}-token context window of ${model:-the default model}"
}

# sprintbias_handoff_counted -> true when the session about to start can be
# counted: the Claude Code tier running the claude profile (a per-run
# SPRINTBIAS_CLI=grok under a pinned PROVIDER=claude-code would otherwise hand
# --settings to grok), with agents.py and python3 present.
sprintbias_handoff_counted() {
    [ "$(sprintbias_ai_tier)" = "claude-code" ] && [ "${SPRINTBIAS_CLI:-}" = claude ] \
        && [ -f "$_SPRINTBIAS_LIB_DIR/scripts/agents.py" ] && command -v python3 >/dev/null 2>&1
}

# _sprintbias_handoff_prep ARGS... -> sets _SB_HANDOFF_ARGS (ARGS without
# --handoff, led by --settings JSON when counted) and _SB_HANDOFF_MARK (the
# per-launch sent mark: a unique name the hook creates only when it delivers,
# so a session that never reaches the mark leaves nothing, even when killed;
# the caller removes it). Parallel sessions never share a mark.
_SB_HANDOFF_ARGS=(); _SB_HANDOFF_MARK=""
_sprintbias_handoff_prep() {
    local steps="" own=0 model="" limit src json
    _SB_HANDOFF_ARGS=(); _SB_HANDOFF_MARK=""
    while [ $# -gt 0 ]; do
        case "$1" in
            --handoff)  steps="${2:-}"; shift 2 || shift ;;
            --model)    model="${2:-}"; _SB_HANDOFF_ARGS+=("${@:1:2}"); shift 2 || shift ;;
            --settings) own=1; _SB_HANDOFF_ARGS+=("$1"); shift ;;
            --)         _SB_HANDOFF_ARGS+=("$@"); break ;;
            *)          _SB_HANDOFF_ARGS+=("$1"); shift ;;
        esac
    done
    [ "$own" -eq 0 ] && [ "$SPRINTBIAS_LAST_MODE" = "exec" ] || return 0
    sprintbias_handoff_counted || return 0
    IFS=$'\t' read -r limit src <<<"$(sprintbias_handoff_mark "$model")"
    [ "${limit:-0}" -gt 0 ] || return 0
    [ -n "$steps" ] || steps="stop at a safe point, write what is done, the next step and the open calls where the next session reads first, then name the command that starts the fresh session (DOCUMENTATION.md, rule 9)."
    _SB_HANDOFF_MARK="$(mktemp -u "${TMPDIR:-/tmp}/sprintbias-handoff.XXXXXXXX" 2>/dev/null)" || _SB_HANDOFF_MARK=""
    [ -n "$_SB_HANDOFF_MARK" ] || return 0
    json="$(sprintbias_handoff_settings "$_SB_HANDOFF_MARK" "$limit" "$steps" "$src")" || json=""
    if [ -z "$json" ]; then _SB_HANDOFF_MARK=""; return 0; fi
    _SB_HANDOFF_ARGS=(--settings "$json" ${_SB_HANDOFF_ARGS[@]+"${_SB_HANDOFF_ARGS[@]}"})
}

# sprintbias_handoff_steps KIND FILE CMD -> the --handoff STEPS for a session:
# where its handoff goes (FILE) and the command that starts the fresh one.
#   work — a work run on task FILE: open Done when items split off as a
#   follow-on task (sprintbias_split_rule); task — a polish run on task FILE;
#   chat — a chat on task FILE;
#   plan — a plan think on plan FILE.
sprintbias_handoff_steps() {
    case "$1" in
        chat) printf "stop at a safe point and write what this conversation decided, the next step and the open calls under ## Notes in %s as a blockquote starting exactly '> **Context from chat (task %s):**' (replace an earlier one), then tell the person in one line to run %s in a fresh window." "$2" "$(task_id "$2")" "$3" ;;
        plan) printf "stop at a safe point and write what is done, the next step and the open calls into the plan file %s, where the next session reads first, then end your reply with one line naming the command that starts the fresh session: %s" "$2" "$3" ;;
        work) printf "stop at a safe point. With ## Done when items still open, split the task: finish the current item, keep **Tests** to what proves the finished items, run ./sprint.sh proof %s \"<targeted test command>\", then file the rest with ./sprint.sh newtask \"<what is left>\", give it **Parent**: %s, **Depends on**: %s, this task's **Plan**, the open Done when items word for word, this task's ## Grounding and **Status: READY** under ## Questions, move it to next/, land this task in review/ and end. With nothing finished yet, write what is done, the next step and the open calls under ## Notes in %s and leave it in doing/, then end your reply with one line naming the command that starts the fresh session: %s" "$(task_id "$2")" "$(task_id "$2")" "$(task_id "$2")" "$2" "$3" ;;
        *)    printf "stop at a safe point; land the task if it is done, otherwise write what is done, the next step and the open calls under ## Notes in %s and leave it in doing/, then end your reply with one line naming the command that starts the fresh session: %s" "$2" "$3" ;;
    esac
}

# _sprintbias_handoff_launch FN ARGS... -> run FN with the prepared args, then
# remove the launch's sent mark; returns FN's status.
_sprintbias_handoff_launch() {
    local fn="$1" rc=0 mark; shift
    _sprintbias_handoff_prep "$@"
    mark="$_SB_HANDOFF_MARK"
    "$fn" ${_SB_HANDOFF_ARGS[@]+"${_SB_HANDOFF_ARGS[@]}"} || rc=$?
    [ -n "$mark" ] && rm -f "$mark" 2>/dev/null
    return "$rc"
}

# sprintbias_run — route an AI request to emit or exec based on the mode.
# Same argument surface as the provider profiles, plus --handoff STEPS (above).
# In fast mode the run skips the CLI's permission prompts: --skip-permissions
# leads the args, and every profile lets it win over the call site's
# --permissions. Human-owned actions stay walled by rule, not by prompt.
sprintbias_run() {
    sprintbias_announce_provider "$@"
    sprintbias_fast_on && set -- --skip-permissions "$@"
    SPRINTBIAS_LAST_MODE="$(sprintbias_ai_mode)"
    if [ "$SPRINTBIAS_LAST_MODE" = "emit" ]; then
        _sprintbias_handoff_launch sprintbias_emit_prompt "$@"
        return 0
    fi
    _sprintbias_handoff_launch sprintbias_provider_exec "$@"
}

# sprintbias_stream_filter — render stream-json events as one readable line per
# step so a live run is visible on the terminal. Reads NDJSON on stdin (the
# provider-neutral stream-json contract) and prints:
#   -> tool_use    · assistant text    == result summary    ! non-JSON line
# Non-JSON lines (e.g. CLI errors on stderr) pass through prefixed with '!'.
# Shared by every command that streams a live run (work, plan think, …); the
# raw stream is captured upstream via `tee` before this filter, so log capture
# is independent of it. When python3 is absent, falls back to `cat` so the run
# still shows the raw stream rather than nothing.
sprintbias_stream_filter() {
    if command -v python3 >/dev/null 2>&1; then
        python3 -u -c '
import json, sys
def hint(inp):
    for k in ("file_path", "command", "pattern", "description", "path"):
        if inp.get(k):
            return " ".join(str(inp[k]).split())[:100]
    return ""
for line in sys.stdin:
    line = line.rstrip("\n")
    if not line:
        continue
    try:
        e = json.loads(line)
    except ValueError:
        print("  ! " + line)
        continue
    t = e.get("type")
    if t == "assistant":
        for b in e.get("message", {}).get("content", []):
            if b.get("type") == "tool_use":
                print("  -> %s %s" % (b.get("name", "?"), hint(b.get("input", {}))))
            elif b.get("type") == "text" and b.get("text", "").strip():
                txt = " ".join(b["text"].split())
                print("   · " + (txt[:200] + "..." if len(txt) > 200 else txt))
    elif t == "result":
        secs = int(e.get("duration_ms", 0) / 1000)
        print("  == %s: %s turns, %dm %02ds, $%.2f" % (
            e.get("subtype", "?"), e.get("num_turns", "?"),
            secs // 60, secs % 60, e.get("total_cost_usd") or 0))
' || cat
    else
        cat
    fi
}

# sprintbias_stream_last_step LOG — the latest step in a stream-json log that is
# still being written, as one short line ("Edit app/src/x.tsx", "Bash pnpm run
# lint", or the agent's last words). Reads only the log's tail, so it stays
# cheap on a long run. Prints nothing when the log has no step yet. Used by
# work's parallel runner to sample each running task's progress.
sprintbias_stream_last_step() {
    [ -s "$1" ] && command -v python3 >/dev/null 2>&1 || return 0
    python3 - "$1" <<'PY' 2>/dev/null || true
import json, os, sys
with open(sys.argv[1], "rb") as f:
    f.seek(max(0, os.path.getsize(sys.argv[1]) - 65536))
    lines = f.read().decode("utf-8", "replace").splitlines()
def hint(inp):
    for k in ("file_path", "command", "pattern", "description", "path"):
        if inp.get(k):
            return " ".join(str(inp[k]).split())
    return ""
for line in reversed(lines):
    try:
        e = json.loads(line)
    except ValueError:
        continue
    if not isinstance(e, dict) or e.get("type") != "assistant":
        continue
    step = ""
    for b in (e.get("message") or {}).get("content") or []:
        if b.get("type") == "tool_use":
            step = ("%s %s" % (b.get("name", "?"), hint(b.get("input") or {}))).strip()
        elif b.get("type") == "text" and b.get("text", "").strip():
            step = " ".join(b["text"].split())
    if step:
        print(step[:90] + "..." if len(step) > 90 else step)
        break
PY
}

# sprintbias_interactive_ok — true when a live back-and-forth session is actually
# possible right now. The single source of truth for that decision, consulted
# both by sprintbias_run_interactive (to route the run) and by callers like
# chat.sh (to decide whether to warn about a degraded single pass) — so the
# warning and the behaviour can never drift apart. All three conditions must
# hold:
#   1. exec mode        — in emit mode the surrounding agent is the session.
#   2. provider opt-in  — the loaded profile sets SPRINTBIAS_PROVIDER_INTERACTIVE=1
#                         and defines sprintbias_provider_interactive (claude does;
#                         others don't, so they degrade to one-shot).
#   3. a real terminal  — both stdin and stdout are TTYs; a REPL on a pipe or in
#                         CI would just block on input that never arrives.
# Adding interactive support to another provider is one line in its profile —
# no edits here or in callers.
sprintbias_interactive_ok() {
    [ "$(sprintbias_ai_mode)" = "exec" ]                        || return 1
    [ "${SPRINTBIAS_PROVIDER_INTERACTIVE:-0}" = 1 ]             || return 1
    declare -F sprintbias_provider_interactive >/dev/null 2>&1 || return 1
    [ -t 0 ] && [ -t 1 ]
}

# sprintbias_tty — real pty slave path for nested interactive CLI handoffs.
# Prints e.g. /dev/ttys009 (macOS) or /dev/pts/0 (Linux). Falls back to /dev/tty
# only when the real path cannot be resolved.
#
# Why this exists: Claude Code and Grok Build TUIs need stdin on the *actual*
# pty slave (lsof shows healthy sessions as `0u /dev/ttysNN`). Opening
# `<>/dev/tty` is read-write but still attaches device 2,0 — and both TUIs
# wedge after the first turn under that shape (O_RDONLY was
# necessary but not sufficient; the device path matters too). Callers that
# launch a nested interactive session from a menu (chat-folder [d], chat-bugs
# [t]) should open stdin with:  … <>"$(sprintbias_tty)"
sprintbias_tty() {
    local t
    if t=$(tty 2>/dev/null) && [ -n "$t" ] && [ -c "$t" ]; then
        printf '%s' "$t"
        return 0
    fi
    # stdin may already be non-tty (redirected or drained by an earlier
    # headless CLI). Resolve via this process's controlling terminal — ps
    # reports ttysNN / pts/N without the /dev/ prefix on macOS and Linux.
    t=$(ps -p $$ -o tty= 2>/dev/null | tr -d ' ')
    case "$t" in
        ""|\?) printf '%s' /dev/tty ;;
        /*)
            if [ -c "$t" ]; then printf '%s' "$t"
            else printf '%s' /dev/tty
            fi
            ;;
        *)
            if [ -c "/dev/$t" ]; then printf '%s' "/dev/$t"
            else printf '%s' /dev/tty
            fi
            ;;
    esac
}

# sprintbias_run_interactive — like sprintbias_run, but opens a LIVE conversation the
# user can reply to turn by turn instead of a one-shot run. Routing:
#   emit — identical to sprintbias_run. The surrounding agent already gives the
#          user an interactive session, so we just hand it the prompt to run.
#   exec — when sprintbias_interactive_ok, call sprintbias_provider_interactive, which
#          inherits the terminal (no stdout capture, no -p/JSON) so the CLI
#          stays in its REPL. Otherwise degrade to the one-shot exec path.
# Used by the conversational commands: chat.sh, chat-plan.sh, create-idea.sh, start.sh.
# Fast mode adds --skip-permissions here too, as in sprintbias_run.
sprintbias_run_interactive() {
    sprintbias_announce_provider "$@"
    sprintbias_fast_on && set -- --skip-permissions "$@"
    SPRINTBIAS_LAST_MODE="$(sprintbias_ai_mode)"
    if [ "$SPRINTBIAS_LAST_MODE" = "emit" ]; then
        _sprintbias_handoff_launch sprintbias_emit_prompt "$@"
        return 0
    fi
    if sprintbias_interactive_ok; then
        _sprintbias_handoff_launch sprintbias_provider_interactive "$@"
    else
        _sprintbias_handoff_launch sprintbias_provider_exec "$@"
    fi
}

# ── Audit helpers ────────────────────────────────────────────────────
# Shared by polish.sh code-audit and deep-judge modes. Extracted so a fix
# to the manifest priority chain or the summary parser lands in both.

# sprintbias_currency_block TASK_FILE CHANGED_FILES -> stdout, a CURRENCY block
# that tells a judge or fixer whether the task still describes today's code:
#   - its plan: the state, and whether the plan still lists the task;
#   - later tasks (landed after it, in any open or done folder) whose
#     ### Files changed overlap its own, with their - Decided: and
#     - Consequence: lines. These
#     are the decision record, committed or not;
#   - commits since it landed that touched its files.
# Shared files every task edits (CHANGELOG.md, task files) never count as
# overlap. Prints a block even when nothing is known, so a prompt always reads
# the same way.
sprintbias_currency_block() {
    local task_file="$1" changed="$2" id plan pfile since files log
    id="$(task_id "$task_file")"
    plan="$(sprintbias_meta_value "$task_file" Plan | tr -d '`*#[:space:]')"
    echo "CURRENCY:"
    if [ -z "$plan" ] || [ "$plan" = "none" ]; then
        echo "- Plan: none"
    elif pfile="$(sprintbias_find_plan "$plan" 2>/dev/null)"; then
        # The folder word status and plan check print (never the coarse
        # "open"); called directly so its globals survive.
        sprintbias_plan_summary "$pfile" >/dev/null
        if sprintbias_plan_member_ids "$pfile" | grep -qx -- "$id"; then
            echo "- Plan: $plan (reads $SPRINTBIAS_PLAN_WORD), lists this task — $pfile"
        else
            echo "- Plan: $plan (reads $SPRINTBIAS_PLAN_WORD), NO LONGER lists this task — $pfile"
        fi
    else
        echo "- Plan: $plan (plan file not found)"
    fi
    since="$(grep -m1 -oiE '^(- )?\*\*proof(\*\*:|:\*\*)[[:space:]]*[0-9]{4}-[0-9]{2}-[0-9]{2}' "$task_file" | grep -oE '[0-9-]{10}' || true)"
    [ -z "$since" ] && since="$(sprintbias_meta_value "$task_file" Created | grep -oE '[0-9-]{10}' || true)"
    files="$(printf '%s\n' "$changed" | grep -vE '^$|^docs/tasks/|(^|/)CHANGELOG\.md$' || true)"
    python3 - "$task_file" "$id" "$since" "$files" <<'PY' || true
import glob, os, re, sys
me, my_id, since, files = sys.argv[1], sys.argv[2], sys.argv[3], set(sys.argv[4].split())
if not files:
    print("- Later tasks on its files: unknown (no file list)"); sys.exit(0)
def changed(text):
    m = re.search(r"(?ms)^### Files changed\s*\n(.*?)(?=^#{2,3} |^\*\*Proof\*\*|\Z)", text)
    out = set()
    for line in (m.group(1).splitlines() if m else []):
        line = re.sub(r"^[-*]\s*", "", line.strip()).strip("`")
        line = re.split(r"\s+[(—-]", line)[0].strip("`")
        if line: out.add(line)
    return out
hits = []
for path in glob.glob("docs/tasks/*/*.md"):
    if os.path.samefile(path, me) or "/.TEMPLATE" in path: continue
    text = open(path, encoding="utf-8", errors="replace").read()
    pm = re.search(r"(?mi)^(?:- )?\*\*proof(?:\*\*:|:\*\*)[ \t]*(\d{4}-\d{2}-\d{2})", text)
    tid = re.match(r"\d+", os.path.basename(path))
    if not tid: continue
    tid = tid.group(0)
    when = pm.group(1) if pm else ""
    later = (when and since and when > since) or (when == since and int(tid) > int(my_id or 0)) \
        or (not when and int(tid) > int(my_id or 0) and "/doing/" in path)
    if not later: continue
    both = sorted(files & changed(text))
    if not both: continue
    title = re.search(r"(?m)^# (?:Task \d+: )?(.*)$", text)
    # A Decided or Consequence bullet may wrap; join its continuation lines.
    decided = [k + ": " + re.sub(r"\s+", " ", d).strip() for k, d in
               re.findall(r"(?m)^\s*-\s*(Decided|Consequence):\s*(.+(?:\n[ \t]+\S.*)*)", text)]
    hits.append((when or "in progress", tid, path.split("/")[2], title.group(1) if title else path, both, decided[:3]))
# A hub file (the manual, a command catalog) is touched by most later tasks;
# overlap there says little. Files 4+ later tasks touched count as hubs.
count = {}
for h in hits:
    for f in h[4]: count[f] = count.get(f, 0) + 1
hubs = {f for f, n in count.items() if n >= 4}
real = [h for h in hits if set(h[4]) - hubs]
if not real:
    print("- Later tasks on its own files: none — no later task changed the code it built.")
else:
    real.sort(reverse=True)
    print("- Later tasks that changed its files (newest first; their decisions are current):")
    for when, tid, folder, title, both, decided in real[:6]:
        print(f"  #{tid} ({folder}, {when}) {title} — {', '.join(f for f in both if f not in hubs)}")
        for d in decided: print(f"    - {d[:240]}")
if hubs:
    print(f"- Shared files many later tasks edited (normal churn, not a reversal): {', '.join(sorted(hubs))}")
PY
    if [ -n "$since" ] && [ -n "$files" ]; then
        # shellcheck disable=SC2086
        log="$(git log --since="$since" --date=short --format='  %h %ad %s' -- $files 2>/dev/null | head -10 || true)"
        if [ -n "$log" ]; then
            echo "- Commits since $since that touched its files (newest first):"
            echo "$log"
        fi
    fi
}

# sprintbias_change_manifest TASK_FILE [EXPLICIT_FILE…]
# Build the change manifest an audit runs against. Priority:
#   AUDIT_MANIFEST env > explicit file list > task ## Completed > git diff.
# Pass TASK_FILE ("" if none) as the first arg and any explicit files after
# it; callers must keep the bash-3.2 empty-array guard when forwarding an
# array (sprintbias_change_manifest "$TASK_FILE" ${FILES[@]+"${FILES[@]}"}).
# Sets two output variables rather than printing (the result is multi-line
# and $(...) runs in a subshell):
#   SPRINTBIAS_CHANGED_FILES  — newline-separated changed-file list (may be empty)
#   SPRINTBIAS_CONTEXT_SOURCE — human label of where the list came from
# shellcheck disable=SC2034  # output vars, read by callers
sprintbias_change_manifest() {
    local task_file="$1"; shift
    local -a explicit=("$@")
    SPRINTBIAS_CHANGED_FILES=""
    SPRINTBIAS_CONTEXT_SOURCE=""

    # 1. Manifest file from work.sh (most reliable — exact before/after snapshot)
    if [ -n "${AUDIT_MANIFEST:-}" ] && [ -f "${AUDIT_MANIFEST}" ]; then
        SPRINTBIAS_CHANGED_FILES=$(grep -v '^$' "$AUDIT_MANIFEST" || true)
        SPRINTBIAS_CONTEXT_SOURCE="manifest from work.sh"

    # 2. Explicit file list from CLI args
    elif [ ${#explicit[@]} -gt 0 ]; then
        SPRINTBIAS_CHANGED_FILES=$(printf '%s\n' "${explicit[@]}")
        SPRINTBIAS_CONTEXT_SOURCE="explicit file list"

    # 3. Task file's ## Completed section
    elif [ -n "$task_file" ] && grep -q '^## Completed' "$task_file"; then
        local completed files_sub
        completed=$(sed -n '/^## Completed/,/^## /{ /^## /d; p; }' "$task_file")
        # Prefer the author's own "### Files changed" list — the positively
        # scoped answer to "what did this task touch." Scanning the whole
        # Completed prose misreads a path merely MENTIONED in passing (e.g. a
        # script named as out-of-scope) as a change; the explicit list can't.
        # Fall back to the full prose only when the subsection is absent
        # (older tasks that predate the convention).
        files_sub=$(printf '%s\n' "$completed" \
            | sed -n '/^### Files changed/,/^#/{ /^#/d; p; }')
        [ -n "$(printf '%s' "$files_sub" | tr -d '[:space:]')" ] && completed="$files_sub"
        SPRINTBIAS_CHANGED_FILES=$(printf '%s\n' "$completed" \
            | grep -oE '[a-zA-Z0-9_/./-]+\.[a-zA-Z]{1,5}' \
            | sort -u \
            | while read -r f; do [ -f "$f" ] && echo "$f"; done || true)
        SPRINTBIAS_CONTEXT_SOURCE="task ## Completed section"

    # 4. Fallback: git working tree diff
    else
        local staged
        SPRINTBIAS_CHANGED_FILES=$(git diff --name-only 2>/dev/null || true)
        staged=$(git diff --cached --name-only 2>/dev/null || true)
        SPRINTBIAS_CHANGED_FILES=$(printf '%s\n%s' "$SPRINTBIAS_CHANGED_FILES" "$staged" | sort -u | grep -v '^$' || true)
        SPRINTBIAS_CONTEXT_SOURCE="git working tree diff"
    fi
}

# ── Excellence judge — shared bits ───────────────────────────────────
# The excellence deep-judge (polish <id>, plan polish) has one home:
# polish-judge.sh. These two helpers are what its callers share so the guard and
# the rules live in exactly one place each.

# True when a task file already carries a judged ## Excellence section — the
# idempotency signal. A finished piece is judged once; a re-run skips it unless
# --force, so it never stacks a second section or re-files the same enhancements.
# polish-judge.sh enforces this per file; plan-polish.sh pre-filters members with
# it before it builds any prompt.
#
# Matches the exact '## Excellence' heading ONLY — an aborted run writes a
# '## Excellence (aborted — no verdict)' note that is deliberately NOT a judged
# section, so a plain re-run (after raising the turn budget) judges the task
# instead of skipping it as already done.
sprintbias_excellence_has_section() {
    grep -qE '^## Excellence$' "$1" 2>/dev/null
}

# True when a task file carries a completed (non-aborted) '## Audit' section —
# the marker `polish --code` writes on a finished code audit. Mirrors
# sprintbias_excellence_has_section: matches the exact '## Audit' heading ONLY,
# so the '## Audit (aborted …)' notes never count as a real audit. Presence
# alone is NOT proof of correctness — a FAIL/BLOCKED/UNCLEAR audit also writes
# this heading; read the recorded verdict with sprintbias_correctness_state.
sprintbias_audit_has_section() {
    grep -qE '^## Audit$' "$1" 2>/dev/null
}

# The correctness state of a finished task, derived from the '## Audit' marker
# `polish --code` writes (polish.sh, `**Final verdict**:`). The excellence
# deep-judge gates its "presumed correct" posture on this: correctness is
# presented as established ONLY when a code audit actually ran AND passed.
# Echoes exactly one token:
#   audited     a plain '## Audit' block records a PASS or FIXED **Final verdict**
#   failed      a plain '## Audit' block records FAIL/BLOCKED/UNCLEAR — worse
#               than unverified: an audit ran and did NOT clear the work
#   unverified  no '## Audit' block (or only an aborted note) — never audited
sprintbias_correctness_state() {
    local file="$1" verdict
    [ -n "$file" ] && [ -f "$file" ] || { echo "unverified"; return; }
    if ! sprintbias_audit_has_section "$file"; then
        echo "unverified"; return
    fi
    verdict=$(grep -E '^- \*\*Final verdict\*\*:' "$file" 2>/dev/null | tail -1 \
        | sed -E 's/^- \*\*Final verdict\*\*:[[:space:]]*//' | tr -d '[:space:]')
    case "$verdict" in
        PASS|FIXED) echo "audited" ;;
        *)          echo "failed" ;;
    esac
}

# The ONE source of truth for the '## Excellence' section's field set. Both run
# paths render THIS: polish-judge.sh's headless appender passes real values, and
# its emit-mode APPEND_STEP prompt passes placeholders the judging agent fills.
# Keeping the field list here means a new field lands once and cannot drift
# between paths. Args, in order:
#   date verdict correctness tasks_filed routing files_reviewed context_source code_state summary
# `routing` records where the filed tasks went — the warm-route split, e.g.
# "1 → next/, 2 → backlog/" (or "—" when nothing was filed). `code_state` is the
# content hash of the audited files at judgment time (sprintbias_manifest_state_hash)
# — the idempotency guard re-judges when it no longer matches the current tree.
sprintbias_excellence_block() {
    printf '\n## Excellence\n\n'
    printf -- '- **Date**: %s\n' "$1"
    printf -- '- **Verdict**: %s\n' "$2"
    printf -- '- **Correctness**: %s\n' "$3"
    printf -- '- **Tasks filed**: %s\n' "$4"
    printf -- '- **Routing**: %s\n' "$5"
    printf -- '- **Files reviewed**: %s\n' "$6"
    printf -- '- **Context source**: %s\n' "$7"
    printf -- '- **Code state**: %s\n' "$8"
    printf '\n%s\n' "$9"
}

# sprintbias_manifest_state_hash CHANGED_FILES  -> print a content hash (or "").
# The idempotency state key: a hash over the CURRENT contents of the audited
# files (the resolved change manifest), not the git-diff text — the diff churns
# on line numbers, the contents are what actually moved. Each file is streamed
# behind a path header so a rename that preserves bytes still changes the hash.
# Missing files contribute only their header. Empty input yields the empty
# string, which the guard reads as "no state to compare" (skip, not re-judge).
sprintbias_manifest_state_hash() {
    local files="$1" f
    [ -n "$(printf '%s' "$files" | tr -d '[:space:]')" ] || { echo ""; return; }
    {
        printf '%s\n' "$files" | while IFS= read -r f; do
            [ -n "$f" ] || continue
            printf '::%s::\n' "$f"
            [ -f "$f" ] && cat "$f"
        done
    } | sprintbias_hash_stdin
}

# sprintbias_hash_stdin  (reads stdin) -> print a short, stable content hash.
# git is a hard dependency of sprintbias, so git hash-object is the primary
# hasher (stable blob SHA-1, machine-independent); shasum/cksum are fallbacks so
# the guard degrades rather than errors if git is somehow absent. Truncated to
# 16 chars for a readable stamp — both write and compare truncate identically.
sprintbias_hash_stdin() {
    local h=""
    if command -v git >/dev/null 2>&1; then
        h="$(git hash-object --stdin 2>/dev/null || true)"
    fi
    if [ -z "$h" ] && command -v shasum >/dev/null 2>&1; then
        h="$(shasum -a 256 | cut -d' ' -f1)"
    fi
    [ -z "$h" ] && h="$(cksum | tr -d ' ')"
    printf '%s\n' "${h:0:16}"
}

# sprintbias_change_snapshot take SNAP [ROOT…]  -> record ROOTs into dir SNAP.
# sprintbias_change_snapshot diff SNAP          -> what changed since `take`.
# A before/after view of the working tree that a script takes itself, so it can
# report what an agent pass touched without trusting the agent's say-so and
# without git (new files are untracked; already-dirty files would show old
# edits). ROOTs default to docs/tasks docs/plans. `take` writes SNAP/index
# (hash<TAB>path per file: one batched git hash-object, sprintbias_hash_stdin
# per file as the fallback), SNAP/roots, and
# a copy of each file under SNAP/tree/ for the line counts. `diff` re-hashes the
# same roots and prints one TSV line per changed file, sorted by path:
#   STATUS<TAB>PATH<TAB>FROM<TAB>ADDED<TAB>REMOVED
# STATUS is new | edited | moved | deleted. FROM is the old path for moved
# (a path gone and a path new with the same basename pair up as one move),
# "-" otherwise (a placeholder `read` will not collapse). ADDED/REMOVED are
# diff line counts. A file already dirty before `take` appears only if it
# changed again. Always returns 0.
sprintbias_change_snapshot() {
    local mode="${1:-}" snap="${2:-}" root f
    [ -n "$snap" ] || return 0
    _snap_index() {  # _snap_index ROOT… -> hash<TAB>path per file, sorted by path
        local list hashes
        list="$(for root in "$@"; do
                    [ -d "$root" ] && find "$root" -type f ! -name '.DS_Store' 2>/dev/null
                done | LC_ALL=C sort)"
        [ -n "$list" ] || return 0
        # One git process for every file; sprintbias_hash_stdin per file if not.
        hashes="$(printf '%s\n' "$list" | git hash-object --stdin-paths 2>/dev/null || true)"
        if [ "$(printf '%s\n' "$hashes" | grep -c .)" = "$(printf '%s\n' "$list" | grep -c .)" ]; then
            paste <(printf '%s\n' "$hashes" | cut -c1-16) <(printf '%s\n' "$list")
        else
            printf '%s\n' "$list" | while IFS= read -r f; do
                printf '%s\t%s\n' "$(sprintbias_hash_stdin < "$f")" "$f"
            done
        fi
    }
    _snap_count() {  # ADDED<TAB>REMOVED between two files (either may be absent)
        local a="${1:-/dev/null}" b="${2:-/dev/null}" out
        [ -f "$a" ] || a=/dev/null
        [ -f "$b" ] || b=/dev/null
        out="$(diff "$a" "$b" 2>/dev/null || true)"
        printf '%s\t%s' \
            "$(printf '%s\n' "$out" | grep -c '^>' || true)" \
            "$(printf '%s\n' "$out" | grep -c '^<' || true)"
    }
    case "$mode" in
        take)
            shift 2
            [ "$#" -gt 0 ] || set -- docs/tasks docs/plans
            mkdir -p "$snap/tree"
            printf '%s\n' "$@" > "$snap/roots"
            _snap_index "$@" > "$snap/index"
            [ -s "$snap/index" ] && cut -f2 "$snap/index" | tar -cf - -T - 2>/dev/null \
                | tar -xf - -C "$snap/tree" 2>/dev/null || true
            ;;
        diff)
            [ -f "$snap/index" ] || return 0
            local now edited gone added paired="" path from base roots=()
            while IFS= read -r root; do [ -n "$root" ] && roots+=("$root"); done < "$snap/roots"
            now="$(_snap_index ${roots[@]+"${roots[@]}"})"
            # One join: E<TAB>path (hash moved), G<TAB>path (gone), A<TAB>path (added).
            local joined
            joined="$(awk -F'\t' '
                NR == FNR { old[$2] = $1; next }
                $2 == "" { next }
                ($2 in old) { if (old[$2] != $1) print "E\t" $2; seen[$2] = 1; next }
                { print "A\t" $2 }
                END { for (p in old) if (!(p in seen)) print "G\t" p }
            ' "$snap/index" <(printf '%s\n' "$now") | LC_ALL=C sort)"
            edited="$(printf '%s\n' "$joined" | sed -n 's/^E\t//p')"
            gone="$(printf '%s\n' "$joined" | sed -n 's/^G\t//p')"
            added="$(printf '%s\n' "$joined" | sed -n 's/^A\t//p')"
            {
                while IFS= read -r path; do
                    [ -n "$path" ] || continue
                    printf 'edited\t%s\t-\t%s\n' "$path" "$(_snap_count "$snap/tree/$path" "$path")"
                done <<< "$edited"
                while IFS= read -r path; do
                    [ -n "$path" ] || continue
                    base="${path##*/}" from=""
                    while IFS= read -r f; do
                        [ -n "$f" ] || continue
                        [ "${f##*/}" = "$base" ] || continue
                        case $'\n'"$paired"$'\n' in *$'\n'"$f"$'\n'*) continue ;; esac
                        from="$f"; break
                    done <<< "$gone"
                    if [ -n "$from" ]; then
                        paired="${paired}${from}"$'\n'
                        printf 'moved\t%s\t%s\t%s\n' "$path" "$from" "$(_snap_count "$snap/tree/$from" "$path")"
                    else
                        printf 'new\t%s\t-\t%s\n' "$path" "$(_snap_count "" "$path")"
                    fi
                done <<< "$added"
                while IFS= read -r f; do
                    [ -n "$f" ] || continue
                    case $'\n'"$paired"$'\n' in *$'\n'"$f"$'\n'*) continue ;; esac
                    printf 'deleted\t%s\t-\t%s\n' "$f" "$(_snap_count "$snap/tree/$f" "")"
                done <<< "$gone"
            } | LC_ALL=C sort -t$'\t' -k2,2
            ;;
    esac
    unset -f _snap_index _snap_count
    return 0
}

# sprintbias_excellence_state_key TASK_FILE -> print the stamped Code state hash.
# Reads the `- **Code state**:` field from the EXACT '## Excellence' block only
# (an aborted note or another heading is skipped), so the guard compares like
# with like. Empty when the field is absent — a section written before code-state
# stamping — which the guard treats as "nothing to compare" (skip, not re-judge).
sprintbias_excellence_state_key() {
    awk '
        /^## Excellence$/ { inblk=1; next }
        inblk && /^## / { inblk=0 }
        inblk && /^- \*\*Code state\*\*:/ {
            sub(/^- \*\*Code state\*\*:[[:space:]]*/, "")
            gsub(/[[:space:]]/, "")
            print; exit
        }
    ' "$1" 2>/dev/null
}

# sprintbias_excellence_is_stale TASK_FILE [CURRENT_STATE_KEY] -> exit 0 when the
# task carries a '## Excellence' verdict that no longer matches the current code
# state (re-judge), exit 1 otherwise (never judged, still matches, or can't tell
# → skip). This is the ONE staleness test both entry points share — the
# single-piece guard (polish-judge.sh) and the plan-scoped pre-filter
# (plan-polish.sh) — so "was this judged as it currently stands" is decided in one
# place and the two guards cannot drift apart. Pass the current-state hash when
# the caller already resolved it (the single-piece guard needs it for stamping);
# omit it and the predicate resolves it from the task's own change manifest (the
# pre-filter's per-member case). Degrade rule preserved: an unstamped section
# (written before code-state stamping) or an unresolvable manifest counts as NOT
# stale — never re-judge blindly. Resolving the manifest clobbers the
# SPRINTBIAS_CHANGED_FILES/_CONTEXT_SOURCE globals, so callers that need those
# must read them before calling, or pass the hash in to avoid the resolve.
sprintbias_excellence_is_stale() {
    local f="$1" current stamped
    sprintbias_excellence_has_section "$f" || return 1
    stamped="$(sprintbias_excellence_state_key "$f")"
    if [ "$#" -ge 2 ]; then
        current="$2"
    else
        sprintbias_change_manifest "$f"
        current="$(sprintbias_manifest_state_hash "$SPRINTBIAS_CHANGED_FILES")"
    fi
    [ -n "$current" ] && [ -n "$stamped" ] && [ "$current" != "$stamped" ]
}

# sprintbias_excellence_strip_section TASK_FILE — remove the single '## Excellence'
# block in place so a re-judge REPLACES it rather than stacking a second one.
# Scoped to the exact '## Excellence' heading through the next '## ' heading (or
# EOF): Success criteria, ## Completed, ## Audit, and any '## Excellence (aborted
# …)' note are untouched. Trailing blank lines are collapsed so the re-appended
# block keeps one clean separator.
sprintbias_excellence_strip_section() {
    local f="$1"
    awk '
        /^## Excellence$/ { skip=1; next }
        skip && /^## / { skip=0 }
        !skip {
            if ($0 ~ /^[[:space:]]*$/) { blank++; next }
            while (blank-- > 0) print ""
            blank=0; print
        }
    ' "$f" > "$f.tmp" && mv "$f.tmp" "$f" || rm -f "$f.tmp"
}

# The excellence judge's rules + verdict contract, as a prompt fragment. The
# single-piece judge (polish-judge.sh) inlines the full protocol directly; the
# plan-scoped orchestrator (plan-polish.sh) hands this compact fragment to each
# fan-out subagent so both paths state the same rules and the same VERDICT line
# every caller parses. The full method lives in docs/sprintbias/ai/audit-excellence.md.
#
# SPRINTBIAS_WARM_ROUTE_CAP is the most filed tasks one excellence run may
# warm-route into next/. Every prompt reads it; polish-judge.sh and plan-polish.sh
# warn (never fail) when a run goes over it. The static prose in
# ai/audit-excellence.md and help/polish.md states the same number.
SPRINTBIAS_WARM_ROUTE_CAP=2
sprintbias_excellence_rules() {
    cat <<EOF
Follow docs/sprintbias/ai/audit-excellence.md. You make exactly two kinds of
write: a new task for each enhancement you find (./sprint.sh newtask "<desc>",
plus --from-plan <id> when the audited task names a **Plan**), and the
'## Excellence' section appended to the audited task file, written as the
pre-rendered block you are given with only its placeholders filled (verdict,
tasks filed, routing, Summary); every other field stays as given. Everything
else is read-only: the task's ## Done when, its ## Completed, its folder and all
product code. An enhancement is filed, not built, and the task stays where it
is. Filed tasks go to backlog/; move at most $SPRINTBIAS_WARM_ROUTE_CAP that a senior engineer would
act on now into next/ through the shared gate (promote-to-sprint.sh). Record
the split as routing (e.g. "1 → next/, 2 → backlog/").
Correctness: stamp audited only when a passing code audit is on record (a plain
'## Audit' section, not an 'aborted' note, whose **Final verdict** is PASS or
FIXED). Otherwise stamp unverified (no ## Audit) or failed (an ## Audit that
records FAIL/BLOCKED/UNCLEAR), and file any defect you find as a DEFECT finding
that recommends ./sprint.sh polish --code.
End with: VERDICT: EXCELLENT | FILED — <n> enhancement task(s) (<x> → next/, <y> → backlog/) | BLOCKER — <reason>.
EOF
}

# sprintbias_parse_verdict TOKENS  (reads stdin) -> print the last verdict token.
# TOKENS is a |-separated list of accepted UPPERCASE tokens, e.g.
#   printf '%s' "$OUTPUT" | sprintbias_parse_verdict 'PASS|FIXED|FAIL|BLOCKED'
# The audit scripts pin the verdict to a "VERDICT: <TOKEN>" last line, but a
# model that writes "Verdict — pass" or "**VERDICT: PASS**" would silently
# degrade to UNCLEAR under an exact-uppercase grep. This tolerates case, any
# run of whitespace/punctuation between VERDICT and the token (colon, em/en
# dash, hyphen), and surrounding markdown emphasis. Returns the matched token
# uppercased, or nothing (caller maps empty -> UNCLEAR). Always exits 0 so it
# is safe under set -e in a command substitution.
sprintbias_parse_verdict() {
    local tokens="$1"
    grep -oiE "VERDICT[[:space:][:punct:]]*($tokens)" \
        | tail -1 \
        | grep -oiE "($tokens)" \
        | tr '[:lower:]' '[:upper:]' \
        || true
}

# sprintbias_interpret_run LOG [rc] -> read a run's result exactly once.
# Answers "what happened to this run?" in one place, so every audit stops
# reading the same log three times (grep for a verdict, parse is_error, parse a
# summary) and stops re-deriving the failure kind from a human-readable string.
# Sets these globals (the normalized record):
#   SPRINTBIAS_RUN_OUTCOME      finished | max_turns | budget | no_start | error
#   SPRINTBIAS_RUN_VERDICT_TEXT the run's result text (caller greps its own
#                               VERDICT token set from this on outcome=finished)
#   SPRINTBIAS_RUN_TURNS        turns spent (best-effort; may be empty)
#   SPRINTBIAS_RUN_COST         USD spent  (best-effort; may be empty)
#   SPRINTBIAS_RUN_SUMMARY      the run's summary text (best-effort)
# Dispatches to the active profile's profile_interpret_run when defined. Every
# shipped profile now implements its own — claude (Claude result JSON), grok
# (Grok's native "text"/"stopReason" shape), and default (the no-JSON plain-log
# case). The fallback below stays only as a defensive bridge for any profile
# that defines sprintbias_provider_exec but no profile_interpret_run.
# The optional rc is accepted for future use — the record is derived from the
# log file, not stderr (every call site runs the CLI as `... 2>/dev/null`, so
# the profile's own dropped-flag / retry warnings are already silenced).
sprintbias_interpret_run() {
    local log="$1"
    if declare -F profile_interpret_run >/dev/null 2>&1; then
        profile_interpret_run "$log" "${2:-}"
    else
        _sprintbias_interpret_run_fallback "$log" "${2:-}"
    fi
}

# Bridge interpreter for any profile that defines sprintbias_provider_exec but
# no profile_interpret_run. All shipped profiles (claude/grok/default) now own
# their own reader, so this is a defensive fallback only. It reproduces the
# Claude-shaped is_error/subtype reading. Not the permanent home of shape
# knowledge — each profile owns its own shape in cli/<name>.sh.
_sprintbias_interpret_run_fallback() {
    local log="$1"
    SPRINTBIAS_RUN_OUTCOME="" SPRINTBIAS_RUN_TURNS="" SPRINTBIAS_RUN_COST=""
    SPRINTBIAS_RUN_VERDICT_TEXT="" SPRINTBIAS_RUN_SUMMARY=""
    if [ ! -s "$log" ]; then
        SPRINTBIAS_RUN_OUTCOME="no_start"
        return 0
    fi
    # One pass: outcome + the verdict text + the summary. The summary is derived
    # inline here so no site reads the log a second time — the profiles already
    # do their own summary, and this bridge is the only other reader.
    {
        IFS= read -r -d '' SPRINTBIAS_RUN_OUTCOME
        IFS= read -r -d '' SPRINTBIAS_RUN_VERDICT_TEXT
        IFS= read -r -d '' SPRINTBIAS_RUN_SUMMARY
    } < <(python3 -c "$_SPRINTBIAS_RESULT_PICK_PY
$_SPRINTBIAS_FALLBACK_INTERPRET_PY" "$log")
    : "${SPRINTBIAS_RUN_OUTCOME:=finished}"
    return 0
}

# The one rule for "which object is this run's result", shared by every run
# reader (cli/claude.sh, cli/grok.sh, the fallback below) and Claude's retry
# parse. Each reader runs as python3 -c "$_SPRINTBIAS_RESULT_PICK_PY<its code>".
#   last_result(raw) -> (event, stream)
#     a stream log (NDJSON, one event per line, as work writes it): the LAST
#       "type":"result" event, so a retried run reads its final attempt;
#     a buffered log (one object, single-line or pretty-printed): that object;
#     a stream with no result event (the run died mid-stream): (None, True);
#     plain text: (None, False), so the caller greps the raw text.
#   error_outcome(event) -> the outcome of an is_error result, from its subtype:
#     error_max_turns -> max_turns; error_max_budget* -> budget (a spent
#     --max-budget-usd cap; live shape error_max_budget_usd, 2026-10-27);
#     anything else -> error.
# No single quotes in this code: callers embed it in one.
_SPRINTBIAS_RESULT_PICK_PY="$(cat <<'PY'
import json
def last_result(raw):
    result = None
    stream = False
    for line in raw.splitlines():
        line = line.strip()
        if not line.startswith("{"):
            continue
        try:
            ev = json.loads(line)
        except ValueError:
            continue
        if isinstance(ev, dict) and "type" in ev:
            stream = True
            if ev.get("type") == "result":
                result = ev
    if result is not None:
        return result, True
    try:
        ev = json.loads(raw)
    except ValueError:
        ev = None
    if isinstance(ev, dict):
        return ev, False
    return None, stream
def error_outcome(ev):
    subtype = str(ev.get("subtype") or "error")
    if subtype == "error_max_turns":
        return "max_turns"
    if subtype.startswith("error_max_budget"):
        return "budget"
    return "error"
PY
)"

# The fallback interpreter's single-pass reader (see above). Kept in a variable
# so the here-string parser never has to nest a heredoc inside <(…). Emits three
# NUL-terminated fields: outcome, verdict text, summary. Runs after
# _SPRINTBIAS_RESULT_PICK_PY.
_SPRINTBIAS_FALLBACK_INTERPRET_PY="$(cat <<'PY'
import json, sys, re
def summarize(text):
    m = re.search(r'## Summary\n(.*?)(?=\nVERDICT:|\Z)', text, re.DOTALL)
    if m:
        return m.group(1).strip()
    lines = text.strip().split('\n')
    vi = None
    for i, l in enumerate(lines):
        if 'VERDICT:' in l:
            vi = i
    if vi is not None and vi > 0:
        return '\n'.join(lines[max(0, vi - 30):vi]).strip()
    if text:
        return text[-2000:] if len(text) > 2000 else text
    return '(no output captured)'
def emit(outcome, verdict_text, summary):
    sys.stdout.write('\0'.join([outcome, verdict_text, summary]) + '\0')
try:
    raw = open(sys.argv[1]).read()
except Exception:
    raw = ''
d, stream = last_result(raw)
if d is None:
    if stream:
        # A stream with no result event: the run died mid-stream.
        emit('error', '', ''); sys.exit(0)
    # non-JSON log: caller greps the raw text for a verdict
    emit('finished', raw, summarize(raw)); sys.exit(0)
if not d.get('is_error'):
    result = d.get('result', '') or ''
    emit('finished', result, summarize(result)); sys.exit(0)
emit(error_outcome(d), '', '')
PY
)"

# sprintbias_run_hint OUTCOME [lever] -> one honest, actionable line for a run
# that did not produce a usable verdict. Shared so every audit speaks the same
# run-mechanics vocabulary; only the verdict tokens stay caller-owned. OUTCOME
# is an interpreter outcome (max_turns | budget | no_start | error) or the pseudo-token
# no_verdict (the run finished but its final line held no VERDICT token). The
# optional lever overrides the default next-step copy, so a caller with its own
# recovery flow (e.g. polish --code salvage) supplies its own lever
# rather than inheriting a hard-coded one.
sprintbias_run_hint() {
    local outcome="$1" lever="${2:-}"
    case "$outcome" in
        max_turns)
            printf 'hit its turn limit before finishing — %s' \
                "${lever:-raise --max-turns or narrow scope}" ;;
        budget)
            printf 'spent its budget cap before finishing — %s' \
                "${lever:-raise the budget or narrow scope}" ;;
        no_start)
            printf "produced no output, so the '%s' CLI likely failed to start — %s" \
                "$SPRINTBIAS_CLI" "${lever:-check its install/auth}" ;;
        error)
            printf 'errored partway through — %s' \
                "${lever:-inspect the log}" ;;
        no_verdict)
            printf 'finished but wrote no VERDICT token — %s' \
                "${lever:-a formatting slip, not a crash; re-run}" ;;
        *)
            printf 'did not finish — %s' "${lever:-inspect the log}" ;;
    esac
}

# ── Auto-load on source ─────────────────────────────────────────────
# Populate shell variables from config, with env overrides and defaults.
# Back-compat: the pre-rebrand env vars SPRINTMD_CLI / SPRINTMD_PROVIDER still
# override, so anyone who already exported them keeps working. Precedence:
# new SPRINTBIAS_* env → legacy SPRINTMD_* env → config file → built-in default.
SPRINTBIAS_CLI="${SPRINTBIAS_CLI:-${SPRINTMD_CLI:-$(sprintbias_cfg CLI)}}"
: "${SPRINTBIAS_CLI:=claude}"

# Capability tier. Empty is fine — sprintbias_ai_tier infers it from the CLI.
SPRINTBIAS_PROVIDER="${SPRINTBIAS_PROVIDER:-${SPRINTMD_PROVIDER:-$(sprintbias_cfg PROVIDER)}}"

# Budgets: empty = no cap, so agents finish the work. A project that wants a
# ceiling sets one (BUDGET_WORK=5.00 keeps each task under $5).
# _sprintbias_budget NAME VALUE — sets SPRINTBIAS_NAME to the USD amount the
# CLI's cap flag accepts. Takes the forms people write (5, 5.00, "5.00", $5,
# $ 5, 5.00 # note, CRLF); 0 or empty is no cap. Anything else warns once per
# run (child scripts re-source this file) and runs uncapped, so a typo never
# fails every run at the CLI.
_sprintbias_budget() {
    local name="$1" v="$2"
    v="${v//$'\r'/}"
    v="${v%%#*}"
    v="${v#"${v%%[![:space:]]*}"}"; v="${v%"${v##*[![:space:]]}"}"
    v="${v#[\"\']}"; v="${v%[\"\']}"
    v="${v#\$}"; v="${v#"${v%%[![:space:]]*}"}"
    if [ -z "$v" ] || [[ "$v" =~ ^0*(\.0*)?$ ]]; then
        v=""
    elif ! [[ "$v" =~ ^([0-9]+\.?[0-9]*|\.[0-9]+)$ ]]; then
        case " ${_SPRINTBIAS_BUDGET_WARNED:-} " in
            *" $name "*) ;;
            *) echo "⚠ $name=$2 is not a dollar amount (e.g. $name=5.00); running with no cap" >&2
               export _SPRINTBIAS_BUDGET_WARNED="${_SPRINTBIAS_BUDGET_WARNED:-} $name" ;;
        esac
        v=""
    fi
    printf -v "SPRINTBIAS_$name" '%s' "$v"
}
_sprintbias_budget BUDGET_WORK "${SPRINTBIAS_BUDGET_WORK-$(sprintbias_cfg BUDGET_WORK)}"
_sprintbias_budget BUDGET_AUDIT "${SPRINTBIAS_BUDGET_AUDIT-$(sprintbias_cfg BUDGET_AUDIT)}"
_sprintbias_budget BUDGET_BREAK "${SPRINTBIAS_BUDGET_BREAK-$(sprintbias_cfg BUDGET_BREAK)}"

# _sprintbias_break_cap VALUE DEFAULT MIN — VALUE when it is a whole number
# >= MIN, else DEFAULT: a malformed cap (abc, -5, blank) never reaches the CLI
# or the watchdog. Reads the forms config takes for budgets: a trailing
# comment, quotes, spaces, CRLF.
_sprintbias_break_cap() {
    local v="${1%%#*}"
    v="$(printf '%s' "$v" | tr -d "\"' \t\r")"
    case "$v" in ''|*[!0-9]*) printf '%s' "$2"; return 0 ;; esac
    v="$(printf '%s' "$v" | sed 's/^0*//')"; v="${v:-0}"
    [ "${#v}" -le 9 ] && [ "$v" -ge "$3" ] && { printf '%s' "$v"; return 0; }
    printf '%s' "$2"
}
SPRINTBIAS_BREAK_MAX_TURNS="$(_sprintbias_break_cap "${SPRINTBIAS_BREAK_MAX_TURNS:-$(sprintbias_cfg BREAK_MAX_TURNS)}" 50 1)"
SPRINTBIAS_BREAK_TIMEOUT="$(_sprintbias_break_cap "${SPRINTBIAS_BREAK_TIMEOUT:-$(sprintbias_cfg BREAK_TIMEOUT)}" 2400 0)"

SPRINTBIAS_AUDIT_MAX_PASSES="${SPRINTBIAS_AUDIT_MAX_PASSES:-$(sprintbias_cfg AUDIT_MAX_PASSES)}"
: "${SPRINTBIAS_AUDIT_MAX_PASSES:=2}"

# Load provider profile (defines sprintbias_provider_exec)
sprintbias_load_profile "$SPRINTBIAS_CLI"
