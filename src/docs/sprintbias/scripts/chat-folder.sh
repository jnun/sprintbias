#!/usr/bin/env bash
# shellcheck disable=SC2207
set -euo pipefail

# chat-folder.sh — Express one-at-a-time sweep of a single stage folder
# (next/ or backlog/). Reached via `./sprint.sh chat <stage>` —
# chat.sh's dispatcher validates the stage name and routes here. This is the
# THIRD case of chat's grammar, completing `chat [target]`:
#   chat <id>       → chat one task through (chat.sh)
#   chat <folder>   → this: a fast verdict-first sweep of one stage folder
#   chat            → this over next/ (also `chat sprint`), with the sprint
#                     preflight first: structural findings, walked one at a time
#
# It absorbs the retired `triage` verb: auto-assess each task, you decide per
# task (commit-to-sprint/define/kill/skip/quit), moving briskly through the queue.
# Commit-to-sprint ([w] from backlog/) always runs the shared
# workability gate before next/ — never a raw move.
#
# TWO-TIER by model to keep triage's fast tempo: the per-task verdict runs on
# the cheap TRIAGE model (single-shot card: STATUS, alignment, relevance,
# solves, impact, workable, recommendation), fetched one card ahead in the
# background while the person reads the current card; only
# escalating a task to "define it" hands it to chat.sh, whose full conversation
# runs on the strongest TALK model. Fast cheap sort by default, full depth only
# where you ask for it.
#
# Dependency resolution is INTRINSIC to chat and runs on every file the sweep
# analyzes, exactly as it does for `chat <id>`: whenever a
# swept next/ task's `Depends on` points into backlog/, the sweep defines
# that dependency (via its _next_dep_resolution block and
# chat's own fresh-context chain) so the dependent task can actually be worked.
# The folder argument only selects WHICH files are swept.  See: help chat

# ── Config ───────────────────────────────────────────────────────────
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib.sh"
# Promote into next/ only via the shared gate (never raw mv).
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/gate-lib.sh"

# sprintbias_run_bounded_dots SECS CMD [ARGS…] — sprintbias_run_bounded with a
# fresh mark and a progress ticker, so a long headless AI call never looks
# hung. Dots go to /dev/tty (or stderr) so they stay visible under
# out=$(sprintbias_run_bounded_dots …). CMD's stdout is captured (in PF_DIR,
# the sweep's temp folder, when set) and replayed on this call's stdout when
# it finishes, so callers parse the real result; its stderr is dropped. The ticker is a loop in this call, so the dots pace
# with the watched run.
sprintbias_run_bounded_dots() {
    local secs="$1"; shift
    local tmp pid ret n=0 out
    # This call owns the ticker: a provider heartbeat nested in "$@" skips.
    local _SPRINTBIAS_HEARTBEAT_ON=1
    tmp=$(mktemp "${PF_DIR:-${TMPDIR:-/tmp}}/sprintbias-wait.XXXXXX") || return 1
    sprintbias_run_bounded "$secs" - "$@" >"$tmp" 2>/dev/null &
    pid=$!
    out=/dev/tty
    { true >"$out"; } 2>/dev/null || out=/dev/stderr
    while kill -0 "$pid" 2>/dev/null; do
        printf '.' >"$out" 2>/dev/null || true
        n=$((n + 1))
        [ $((n % 48)) -eq 0 ] && { printf '\n' >"$out" 2>/dev/null || true; }
        sleep 1
    done
    wait "$pid" 2>/dev/null
    ret=$?
    [ "$n" -gt 0 ] && { printf '\n' >"$out" 2>/dev/null || true; }
    cat "$tmp"
    rm -f "$tmp"
    return "$ret"
}

# sprintbias_has_lead -> true when a member file in docs/crew/ is the lead.
sprintbias_has_lead() {
    local f
    for f in docs/crew/*.md; do
        [ -f "$f" ] || continue
        case "${f##*/}" in .TEMPLATE-*|TEMPLATE-*) continue ;; esac
        sprintbias_is_lead "$f" && return 0
    done
    return 1
}

STAGE="${1:-}"
case "$STAGE" in
  next|backlog) : ;;
  *)
    echo "Usage: chat <folder>   (folder must be one of: next, backlog)"
    exit 1 ;;
esac
DIR="docs/tasks/$STAGE"

# Colours (RED/YELLOW/BLUE/CYAN/DIM/BOLD/NC) come from lib.sh.
timeout_sec=120
# The per-task verdict is a single-shot classification (three lines out). Cap
# turns so a misbehaving model can't burn a long session before the wall-clock
# timeout fires — same guard triage/define/split use.
MAX_TURNS=15
AI_MODE="$(sprintbias_ai_mode)"

# Cheap model for the fast verdict pass (as the old triage did). The deep
# "define it" path shells to chat.sh, which picks the strong TALK model itself.
# Coerce foreign pins; empty → provider strong default (grok-4.5 / opus).
_triage_model="$(sprintbias_tier_model TRIAGE)"
_model_args=()
[ -n "$_triage_model" ] && _model_args=(--model "$_triage_model")

# One-ahead prefetch: the next card's verdict runs silently in the background
# while the person reads this one. Its files live in PF_DIR; the EXIT trap (hit
# by [q], Ctrl-C and the end of the sweep alike) stops it and removes them.
PF_DIR=""
pf_pid=""
pf_file=""
pf_sum=""

stop_prefetch() {
  if [ -n "$pf_pid" ]; then
    { sprintbias_kill_tree "$pf_pid"; wait "$pf_pid" 2>/dev/null; } 2>/dev/null || true
  fi
  pf_pid=""; pf_file=""; pf_sum=""
  [ -n "$PF_DIR" ] && rm -f "$PF_DIR/verdict" "$PF_DIR/rc" 2>/dev/null
  return 0
}

# The cleanup ignores further signals: a lost terminal can send HUP twice.
# It writes nowhere, and drains what a write to a lost terminal left in the
# shell's output buffer (echo -n to /dev/null), because bash 3.2 replays that
# text into every later $(echo …) and stop_prefetch's process walk never ends.
trap 'trap "" HUP INT TERM; exec >/dev/null 2>&1; echo -n; stop_prefetch; [ -n "$PF_DIR" ] && rm -rf "$PF_DIR"' EXIT
trap 'echo ""; echo "Sweep interrupted."; exit 130' INT TERM
# A lost terminal (window closed) sends HUP: exit through the EXIT cleanup.
trap 'exit 129' HUP

# ── Sprint preflight (next/ only): structural health before the cards ─
# A shell pass over next/ finds broken dependency edges, dependents waiting
# on backlog/, stale markers, open questions, orphaned parents and
# cycles, plus the workable frontier. The AI is spent discussing problems, not
# finding them, so a clean board costs no tokens. Distinct from `plan think`
# (a planning critique of a plan).
SP_FINDINGS_RENDERED=""
SP_FINDING_COUNT=0
SP_RUNNABLE=""
SP_WAITING=""

# sp_field FILE LABEL -> the text after "**LABEL**:" on its first matching line.
sp_field() {
  { grep -m1 -iE "^[[:space:]]*\*\*$2\*\*[[:space:]]*:" "$1" 2>/dev/null || true; } \
    | sed -E 's/^[^:]*:[[:space:]]*//'
}

# sp_ids "1, #3-5, none" -> "1 3 4 5". Expands N-M ranges; drops none/n-a/blank.
sp_ids() {
  local raw="$1" tok lo hi n ids=""
  case "$(printf '%s' "$raw" | tr '[:upper:]' '[:lower:]')" in
    none*|n/a*|-*|'') return 0 ;;
  esac
  for tok in $(printf '%s' "$raw" | tr ',' ' '); do
    tok="${tok#\#}"
    if [[ "$tok" =~ ^([0-9]+)-([0-9]+)$ ]]; then
      lo="${BASH_REMATCH[1]}"; hi="${BASH_REMATCH[2]}"
      [ "$lo" -le "$hi" ] || continue
      for ((n=lo; n<=hi; n++)); do ids="$ids $n"; done
    elif [[ "$tok" =~ ^[0-9]+$ ]]; then
      ids="$ids $tok"
    fi
  done
  printf '%s' "${ids# }"
}

sprint_preflight() {
  local open_stages="backlog next doing"
  local index findings="" stage dir f id file deps blocks parent verdict d b p q qshort df dbl u ustage unmet
  local explored="" cycle_seen="" sorted

  # One "ID<TAB>STAGE<TAB>FILE" line per task; bash 3.2 has no associative arrays.
  index="$(
    for stage in "${SPRINTBIAS_STAGES[@]}"; do
      dir="docs/tasks/$stage"
      [ -d "$dir" ] || continue
      for f in "$dir"/*.md; do
        [ -f "$f" ] || continue
        sprintbias_is_task_name "${f##*/}" || continue
        id="$(task_id "$f")"
        [[ "$id" =~ ^[0-9]+$ ]] || continue
        printf '%s\t%s\t%s\n' "$id" "$stage" "$f"
      done
    done
  )"
  sp_stage_of() { printf '%s\n' "$index" | awk -F'\t' -v id="$1" '$1==id{print $2; exit}'; }
  sp_file_of()  { printf '%s\n' "$index" | awk -F'\t' -v id="$1" '$1==id{print $3; exit}'; }
  sp_is_open()  { case " $open_stages " in *" $1 "*) return 0 ;; *) return 1 ;; esac; }
  # One line per finding: SEV<TAB>CATEGORY<TAB>ID<TAB>FILE<TAB>SUMMARY<TAB>FIX.
  # Severities: 1 BLOCKER  2 INTEGRITY  3 ORDERING  4 HYGIENE.
  sp_add() { findings="${findings}$(printf '%s\t%s\t%s\t%s\t%s\t%s' "$@")
"; }
  sp_short() { if [ "${#1}" -gt 140 ]; then printf '%s…' "${1:0:140}"; else printf '%s' "$1"; fi; }

  local board
  board="$(printf '%s\n' "$index" | awk -F'\t' '$2=="next" { print $1 }' | sort -n)"

  for id in $board; do
    file="$(sp_file_of "$id")"
    stage="$(sp_stage_of "$id")"
    deps="$(sp_ids "$(sp_field "$file" 'Depends on')")"
    blocks="$(sp_ids "$(sprintbias_reverse_edge_value "$file")")"
    parent="$(sp_ids "$(sp_field "$file" 'Parent')")"
    verdict="$(sprintbias_review_verdict "$file")"

    # Dangling edges: a dep/dependent id with no file anywhere on disk.
    for d in $deps; do
      [ -n "$(sp_stage_of "$d")" ] && continue
      sp_add 2 INTEGRITY "$id" "$file" \
        "declares 'Depends on: $d' but task $d exists in no stage (broken edge)" \
        "if $d was folded/renumbered, rewrite the edge through the helper (source docs/sprintbias/lib.sh && sprintbias_rewrite_dep_id $d <new-id>); drop $d only when it was a false prerequisite all along"
    done
    for b in $blocks; do
      [ -n "$(sp_stage_of "$b")" ] && continue
      sp_add 2 INTEGRITY "$id" "$file" \
        "declares 'Dependents: $b' but task $b exists in no stage (broken edge)" \
        "if $b was folded/renumbered, rewrite the edge through the helper (source docs/sprintbias/lib.sh && sprintbias_rewrite_dep_id $b <new-id>); drop $b only when nothing still waits on this task"
    done

    # One-way edges: A depends on open B, but B's Dependents omits A.
    for d in $deps; do
      df="$(sp_file_of "$d")"; [ -n "$df" ] || continue
      sp_is_open "$(sp_stage_of "$d")" || continue
      dbl="$(sp_ids "$(sprintbias_reverse_edge_value "$df")")"
      case " $dbl " in *" $id "*) : ;; *)
        sp_add 4 HYGIENE "$id" "$file" \
          "depends on $d, but task $d's 'Dependents' does not list $id (one-way edge)" \
          "heal the edge through the helper: source docs/sprintbias/lib.sh && sprintbias_ensure_reciprocal $d $id  (adds $id to task $d's Dependents)" ;;
      esac
    done

    # Orphaned parent.
    for p in $parent; do
      [ -n "$(sp_stage_of "$p")" ] && continue
      sp_add 4 HYGIENE "$id" "$file" \
        "names 'Parent: $p' but task $p exists in no stage (orphaned parent)" \
        "point Parent at the real plan, or set it to none"
    done

    # Open questions, one finding each.
    {
      while IFS= read -r q; do
        [ -n "$q" ] || continue
        qshort="$(sp_short "$q")"
        if [ "$stage" = "next" ] && [ "$verdict" = "READY" ]; then
          sp_add 2 INTEGRITY "$id" "$file" \
            "is marked READY but still has an open question: \"$qshort\"" \
            "answer it, write the answer as instruction in the body, delete the question, or ./sprint.sh chat $id"
        else
          sp_add 3 ORDERING "$id" "$file" \
            "has an open question: \"$qshort\"" \
            "answer it, write the answer as instruction in the body, delete the question, or ./sprint.sh chat $id"
        fi
      done <<SP_Q
$(sprintbias_open_questions "$file")
SP_Q
    }

    if [ "$stage" = "next" ]; then
      if [ "$verdict" != "READY" ]; then
        sp_add 4 HYGIENE "$id" "$file" \
          "sits in next/ without a '**Status: READY**' stamp (work will skip it)" \
          "work gates it: ./sprint.sh work $id, or define it: ./sprint.sh chat $id"
      fi
      for u in $(sprintbias_unmet_deps "$file"); do
        ustage="$(sp_stage_of "$u")"
        # A decision or step only the person takes is expected to hold it.
        [ "$ustage" = "backlog" ] || continue
        sprintbias_is_person_task "$(sp_file_of "$u")" && continue
        sp_add 1 BLOCKER "$id" "$file" \
          "is dependent (on hold): depends on $u, still in backlog/ (not in next/)" \
          "PATH A: define $u so it enters next/ (hands off to 'chat $u'); or PATH B: move this dependent task to backlog/ so next/ holds no work waiting on $u"
      done
    fi

  done

  # Dependency cycles: 3-colour DFS over Depends-on among open tasks, O(V+E).
  # Each distinct cycle is reported once, on its lowest member id.
  sp_dfs() {
    local node="$1" path="$2" d df members key lo
    case " $explored " in *" $node "*) return 0 ;; esac
    case " $path " in
      *" $node "*)
        # shellcheck disable=SC2086
        members="$(printf '%s\n' $node ${path##* "$node"} | sort -un | tr '\n' ' ')"
        members="${members% }"
        key="$(printf '%s' "$members" | tr -d ' ')"
        case " $cycle_seen " in *" $key "*) return 0 ;; esac
        cycle_seen="$cycle_seen $key"
        lo="${members%% *}"
        sp_add 2 INTEGRITY "$lo" "$(sp_file_of "$lo")" \
          "is part of a dependency cycle (tasks: $members)" \
          "break the loop — one of these tasks must not depend on the next"
        return 0 ;;
    esac
    df="$(sp_file_of "$node")"
    if [ -n "$df" ] && sp_is_open "$(sp_stage_of "$node")"; then
      for d in $(sp_ids "$(sp_field "$df" 'Depends on')"); do
        sp_dfs "$d" "$path $node"
      done
    fi
    explored="$explored $node"
  }
  for id in $board; do sp_dfs "$id" ""; done

  # Workable frontier: work.sh's own gate (READY + deps met).
  for id in $(printf '%s\n' "$index" | awk -F'\t' '$2=="next"{print $1}' | sort -n); do
    file="$(sp_file_of "$id")"
    [ "$(sprintbias_review_verdict "$file")" = "READY" ] || continue
    unmet="$(sprintbias_unmet_deps "$file")"
    if [ -n "$unmet" ]; then
      SP_WAITING="${SP_WAITING}  - $id waits on: ${unmet}
"
    else
      SP_RUNNABLE="$SP_RUNNABLE $id"
    fi
  done
  SP_RUNNABLE="${SP_RUNNABLE# }"

  sorted="$(printf '%s' "$findings" | grep -v '^$' | sort -t"$(printf '\t')" -k1,1n -k3,3n || true)"
  [ -n "$sorted" ] && SP_FINDING_COUNT="$(printf '%s\n' "$sorted" | grep -c '^')"
  SP_FINDINGS_RENDERED="$(printf '%s\n' "$sorted" | awk -F'\t' '
    NF >= 6 {
      n++
      printf "%d. [%s] Task %s: %s\n", n, $2, $3, $5
      printf "     fix:  %s\n", $6
      printf "     file: %s\n", $4
    }')"
}

# sprint_walk_rules -> how the AI walks the preflight findings with the person.
sprint_walk_rules() {
  cat <<SP_RULES
STRUCTURAL FINDINGS (a shell preflight already found these, most-blocking first; use them as given):
$SP_FINDINGS_RENDERED

Walk them one at a time, in order, before the cards. For each:
1. VERIFY against the named task file first; if already resolved, say so in one line and move on.
2. STATE in one or two sentences the problem and what it costs a run of next/.
3. RECOMMEND the finding's fix and OFFER TO ACT, inside the task pipeline only:
   - fix a metadata edge (Depends on / Dependents / Parent) through the lib helpers so both ends stay reciprocal (source docs/sprintbias/lib.sh; sprintbias_ensure_reciprocal DEP DEPENDENT for a one-way edge, sprintbias_rewrite_dep_id FROM TO for a folded or renumbered id);
   - stamp or correct a '**Status:**' marker;
   - a next/ task waiting on a task in backlog/: the two-path choice below, keeping its Depends on;
   - a task not defined yet: chain out to './sprint.sh chat <id>' in a fresh window.
4. MOVE ON: note what is settled, then the next finding.
An open question: let the person answer, write the answer into the task body as instruction (Done when (automated) when a test proves it, Signoff (human) when a person checks it, otherwise Notes), delete the question, and when the list is empty set it to 'None — task is fully defined.' and '**Status:**' to READY when the brief is workable.
$(sprintbias_task_rules)
SP_RULES
}

# ── Collect tasks in this folder, numerically ─────────────────────────
all_files=()
if [ -d "$DIR" ]; then
  IFS=$'\n' all_files=($(
    find "$DIR" -maxdepth 1 -type f -name '*.md' -exec basename {} \; \
      | awk -F- '/^[0-9]+-/ { print $0 }' \
      | sort -t- -k1,1n \
      | sed "s|^|$DIR/|"
  )) || true
  unset IFS
fi

total=${#all_files[@]}
if [ "$total" -eq 0 ]; then
  echo "▸ Sweep $STAGE/"
  if [ "$STAGE" = "next" ]; then
    echo "  next/ is empty — no sprint to walk. Queue one first:  ./sprint.sh plan"
  else
    echo "  $DIR/ is empty — nothing to walk."
  fi
  exit 0
fi

echo -e "${CYAN}=== Sweep $STAGE/: $total task(s), one at a time ===${NC}"

if [ "$STAGE" = "next" ]; then
  sprint_preflight
  _wait_n=0; [ -n "$SP_WAITING" ] && _wait_n="$(printf '%s' "$SP_WAITING" | grep -c '^')"
  echo "  Sprint: $total queued  ·  $(printf '%s' "$SP_RUNNABLE" | wc -w | tr -d ' ') runnable now  ·  $_wait_n waiting  ·  $SP_FINDING_COUNT finding(s)"
  [ -n "$SP_RUNNABLE" ] && echo "  Frontier (what 'work' would run now): $SP_RUNNABLE"
  [ -n "$SP_WAITING" ] && printf '  Waiting on in-sprint prerequisites:\n%s' "$SP_WAITING"
  echo ""
  if [ "$SP_FINDING_COUNT" -eq 0 ]; then
    echo "✓ No structural issues — dependency edges, stages, and markers are consistent."
  else
    echo "$SP_FINDING_COUNT structural finding(s), most-blocking first:"
    echo ""
    printf '%s\n' "$SP_FINDINGS_RENDERED"
  fi
  echo ""
fi

# ── Dependency-resolution block: a dependent in next/ waiting on a task in backlog/ ──
# The prompt for walking one next/→backlog/ edge (define it, or move the dependent back).
_next_dep_resolution() {
    local path_a
    if sprintbias_is_worker; then
        path_a="Resolve nothing inline: report the most-upstream dependency still in backlog/ back to the session that spawned you; it launches the next link."
    elif [ "$(sprintbias_ai_mode)" = "emit" ] && sprintbias_orchestration_capable; then
        path_a="Hand it to a fresh context; resolve nothing inline. $(sprintbias_subagent_spawn_phrase "the most-upstream dependency still in backlog/ (the one whose own **Depends on** has no backlog deps left; lowest id breaks ties)" chain). Its whole instruction: '$(sprintbias_subagent_no_nest) Run SPRINTBIAS_WORKER=1 ./sprint.sh chat <dep-id> and carry that task as far toward READY as you can: read any *Context from chat* note in its file, refine it, decide each open question by the finishing rule, write the pick into the body as - Decided: X, because Y, and report those calls back and the next id it names.' Tell the user in one line which task the fresh agent picked up. Launch each reported id the same way."
    else
        path_a="Hand it off; resolve nothing inline. Give the user the command to run in a fresh window:  ./sprint.sh chat <dep-id>  (the most-upstream dependency still in backlog/). Each session stays small that way."
    fi
    printf '%s' "─── DEPENDENT ON HOLD: <D> in next/ depends on <B> in backlog/ ───
<D> is dependent (waiting on its prerequisite); <B> is not in next/ yet. work holds <D> in next/ until every **Depends on** prerequisite is in review (review/ with a **Proof**: line) or is in done/. Close the loop: pick the path best practice supports (A when the dependency is real and still needed, B when <D> should leave next/), say which and why in one line, and act; the user can redirect with one keystroke.

PATH A — define <B> (the dependency is real and still needed):
${path_a}
chat <B> enters next/ through the shared gate (bash docs/sprintbias/scripts/gate-to-next.sh <B-file>): READY goes to next/ and releases <D>.

PATH B — move <D> back to backlog/ (pull it out of next/), inline:
  git mv docs/tasks/next/<D-file> docs/tasks/backlog/<D-file> || mv docs/tasks/next/<D-file> docs/tasks/backlog/<D-file>
Other next/ tasks that depend on <B> are already separate findings in this list (same id <B>); name them and offer A or B for each. Say 'next/ no longer holds work waiting on <B>' only when none remain.

DROP THE EDGE — only for a stale or spurious dependency, and only after a quick read-only audit: read what <D>'s Problem and Done when need from <B>, and check whether that need is already met elsewhere or gone. Only then remove <B> from <D>'s **Depends on** line. A need that still stands is a real dependency: take A or B."
}
NEXT_DEP_RESOLUTION="$(_next_dep_resolution)"

# ── The card: one shape for exec and emit (doc-style.md → Terminal Cards) ──
# Created and its age are shell facts (read_created); the model judges the rest.
CARD_FIELDS="ALIGNMENT: <a whole number 1-10: how closely the task still matches the code; 10 = its paths, names and assumptions all hold, 1 = almost none do>
RELEVANCE: <RELEVANT or OUTDATED>
SOLVES: <one sentence: what the task does or fixes>
IMPACT: <one sentence: what landing it changes today, naming the files or behavior it touches>
WORKABLE: <WORKABLE, or NEEDS UPDATE: the one thing to change before it can be worked>"

CARD_RULES="- OUTDATED: the work is already done, the problem is not real in the code, or another task or decision superseded it. A task that is still relevant but drifted is RELEVANT with NEEDS UPDATE.
- Judge alignment and OUTDATED against these sources: the code the task names (read it); $SPRINTBIAS_PROJECT_MAP when present; and the '- Decided:' lines in docs/tasks/review/ and docs/tasks/done/ that touch the same files. Search those lines (grep -rn -- '- Decided:' docs/tasks/review docs/tasks/done, then keep the ones naming the task's files); do not load those folders whole. A task that would undo a settled Decided call reads OUTDATED or NEEDS UPDATE and names the call."

CARD_SUGGEST="Mark one key (suggested): STATUS COMPLETE on backlog/ suggests [w] (the readiness check files it to review/); otherwise OUTDATED suggests [k], NEEDS UPDATE suggests [d], and WORKABLE suggests [w]."

# record_decided FILE RECOMMENDATION -> when the sweep decided an open choice
# ('- Decided: X, because Y' in its RECOMMENDATION), write that line at the end
# of the task's ## Notes, so the call is in the file before [w] gates it.
record_decided() {
  python3 - "$1" "$2" <<'PY_DECIDED' || true
import re, sys
path, rec = sys.argv[1], sys.argv[2]
m = re.search(r"Decided:\s*(.+?,\s*because\s+.+?)['\u2019`]?(?:\s+to record\b.*)?\.?\s*$", rec)
if not m:
    sys.exit(0)
line = "- Decided: " + m.group(1).strip().rstrip(".")
text = open(path, encoding="utf-8").read()
if line in text:
    sys.exit(0)
nm = re.search(r"(?m)^## Notes\s*$", text)
if nm:
    nxt = re.search(r"(?m)^## ", text[nm.end():])
    at = nm.end() + nxt.start() if nxt else len(text)
    text = text[:at].rstrip() + "\n" + line + "\n\n" + text[at:].lstrip("\n")
else:
    q = list(re.finditer(r"(?m)^## Questions\s*$", text))
    at = q[-1].start() if q else len(text)
    text = text[:at].rstrip() + "\n\n## Notes\n\n" + line + "\n\n" + text[at:]
open(path, "w", encoding="utf-8").write(text.rstrip("\n") + "\n")
print("  ▸ Recorded in ## Notes: " + line)
PY_DECIDED
}

# backlog_deps FILE -> space-separated ids of FILE's prerequisites still in
# backlog/ (not in the sprint yet), person work excepted. The sweep defines
# them via the shared resolution above.
backlog_deps() {
  local file="$1" u p out=""
  for u in $(sprintbias_unmet_deps "$file"); do
    p="$(sprintbias_find_task "$u" docs/tasks/backlog 2>/dev/null)" || continue
    sprintbias_is_person_task "${p%%$'\t'*}" || out="$out $u"
  done
  printf '%s' "${out# }"
}

# ── Plans: [p] files a task into a plan; the sweep never starts one ───
# open_plans -> plan files, lowest id first, that still have work: no members,
# or a member outside done/ (a member id with no task file counts as not done).
open_plans() {
  local f id st open
  for f in "$SPRINTBIAS_PLANS_DIR"/[0-9]*-*.md; do
    [ -f "$f" ] || continue
    open=1
    for id in $(sprintbias_plan_member_ids "$f"); do
      open=1
      st="$(sprintbias_task_stage "$id" 2>/dev/null || true)"
      [ "$st" = "done" ] || break
      open=0
    done
    if [ "$open" -eq 1 ]; then printf '%s\t%s\n' "$(sprintbias_plan_file_id "$f")" "$f"; fi
  done | sort -n | cut -f2
}

# plan_status PLAN_FILE -> started (a member past backlog/), backlog (members,
# none past backlog/) or empty, read from the members' folders.
plan_status() {
  local mid n=0
  _sprintbias_plan_read "$1"
  for mid in $_sb_members; do
    n=$((n + 1))
    _sprintbias_standing "$mid"
    case "$_sb_standing" in missing|human) continue ;; esac
    case "$_sb_spath" in docs/tasks/backlog/*) ;; *) printf 'started'; return 0 ;; esac
  done
  if [ "$n" -gt 0 ]; then printf 'backlog'; else printf 'empty'; fi
}
plan_name() { task_title "$1" | sed 's/^Plan [0-9]*: *//'; }

# plan_list -> one line per open plan, "N  title  STATUS", then "n  new plan".
plan_list() {
  local f
  for f in $(open_plans); do
    printf '    %s  %s  %s\n' "$(sprintbias_plan_file_id "$f")" "$(plan_name "$f")" "$(plan_status "$f")"
  done
  echo "    n  new plan"
}

# plan_next PLAN_FILE -> the full next command for a plan the sweep touched.
plan_next() {
  local pid; pid="$(sprintbias_plan_file_id "$1")"
  if [ "$(plan_status "$1")" = "started" ]; then
    # work plan N gates the members still in backlog/, the new one too, and works them.
    printf './sprint.sh work plan %s' "$pid"
  elif sprintbias_has_lead; then
    printf './sprint.sh plan think %s, then ./sprint.sh crew up plan:%s' "$pid" "$pid"
  else
    printf './sprint.sh plan think %s, then ./sprint.sh work plan %s' "$pid" "$pid"
  fi
}

# ── Emit mode: hand the whole sweep to the surrounding agent ──────────
# The agent IS the model here, so there is no separate cheap/strong split to
# make — instead the tempo is a prompt contract: fast verdict first, go deep
# ONLY on request. Dependency resolution rides along on every file.
if [ "$AI_MODE" = "emit" ]; then
  _file_list=$(printf '%s\n' "${all_files[@]}")
  _walk=""
  [ "$SP_FINDING_COUNT" -gt 0 ] && _walk="
$(sprint_walk_rules)
"
  _plan_list="$(plan_list)"
  if sprintbias_has_lead; then _after_think="./sprint.sh crew up plan:<N> (a docs/crew/ member is the lead)"
  else _after_think="./sprint.sh plan start <N>"; fi
  sprintbias_run -p "You are sweeping the $STAGE/ task folder with the developer, one task at a time — a fast verdict-first sort that keeps each file brief. Rip through the queue; go deep only where asked.

$(sprintbias_orient session)

Tasks to sweep, in order:
$_file_list
$_walk

For EACH task in order:
1. Read the task file and do a QUICK check of the current codebase — a fast size-up, not a deep review.
2. Show the task as one card, in this order (keep it tight; this is the cheap sort pass):
   [n/total] task name ($STAGE/)
   Created YYYY-MM-DD (N days), alignment N/10, RELEVANT or OUTDATED   (Created from the task header; age in days to today; 'Created ?' when missing, malformed or in the future)
   Solves: <one sentence>
   Impact: <one sentence>
   WORKABLE, or NEEDS UPDATE: <the one thing to change>
   Status: COMPLETE/UNDEFINED/READY/STALE
   <one-sentence recommendation>
   the [w]/[d]/[p]/[k]/[s]/[q] keys, one marked (suggested)
   A value you cannot judge prints '?' (alignment ?/10, Solves: ?), so every line holds a value.
   The card's model fields mean:
$CARD_FIELDS
$CARD_RULES
   $CARD_SUGGEST
   COMPLETE = work already in the codebase (not 'file is in done/').
   READY = clear enough to work. A task with open **Depends on** is still READY — it is dependent (on hold); work holds ordered tasks until deps finish. An open choice with a reasonable pick is READY: decide it and record it in the task's ## Notes as '- Decided: X, because Y'. Access or credentials only the person holds: build to a stub and file the person's step as an **Owner**: human task.
   UNDEFINED = too thin to act on yet, or no reasonable reading of it; name the next step: ./sprint.sh chat <id>.
3. Offer the developer the choice:
   [w] work it   — depends on stage:
                   next/ → start it (git mv next/ → doing/)
                   backlog → COMMIT TO SPRINT via the shared gate only:
                     bash docs/sprintbias/scripts/gate-to-next.sh <file>
                     That runs the workability gate: READY → next/, COMPLETE → review/,
                     Done when with no test stays in backlog/. Entry into next/ is the gate.
   [d] define it — go DEEP: run './sprint.sh chat <id>' so the full chat conversation (strongest model) refines the task and closes the loop. This is the only step that escalates past the fast verdict.
   [p] add to plan — file the task into a plan; it stays in its folder. Show the open plans, one line each, then 'n  new plan':
$_plan_list
                   A number adds it to that plan with exactly this shell line (the shell line keeps the member list in step):
                     bash -c 'source docs/sprintbias/lib.sh && sprintbias_plan_add_member \"\$(sprintbias_find_plan <N>)\" <id>'
                   It refuses a task already in a plan and says which; report that and move on.
                   n asks for a name, refuses a task already in a plan the same way, then runs: ./sprint.sh newplan \"<name>\" <id>
                   An empty answer, an empty name or a number not in the list cancels with nothing written; a failed newplan: show its error and move on.
                   Never run plan start: the sweep files tasks, the person starts plans.
                   After a [d] session on a task, offer [p] for it before moving on.
   [k] kill it   — delete after confirming: git rm -f PATH || rm -f PATH
   [s] skip      — leave it where it is
   [q] quit      — stop the sweep
4. Act on the choice within the task pipeline. Entry into next/ is ONLY via gate-to-next.sh (gate). Other moves: git mv SRC DEST || mv SRC DEST. Always delete with: git rm -f PATH || rm -f PATH. Then continue to the next task.

DEPENDENCY RESOLUTION — for a next/ task whose '**Depends on**:' names a task still in backlog/:
That prerequisite is not in next/ yet; resolve the edge per the shared rule below. A dep in next/ or doing/ is normal ordering, and a dep that is the person's decision (an **Owner**: human task) holds the dependent as intended: leave both as they are.

$NEXT_DEP_RESOLUTION

Recording calls:
$(sprintbias_consequence_rule)

END SUMMARY: the counts, then each plan [p] touched, listed once, with its member count and its next command in full: a started plan (a member past backlog/) reads ./sprint.sh plan start <N> (the re-run gates the new member); any other plan reads ./sprint.sh plan think <N>, then $_after_think.

Be concise and move briskly. One task at a time; wait for the developer between tasks." \
    ${_model_args[@]+"${_model_args[@]}"} \
    --tools "Read,Edit,Write,Bash,Grep,Glob"
  exit 0
fi

# ── Exec mode: walk the preflight findings, then the cards ───────────
# One conversation on the strong CHAT model settles the structural findings;
# the card sweep then runs over whatever is still in next/.
if [ "$SP_FINDING_COUNT" -gt 0 ]; then
  _walk_model="$(sprintbias_tier_model CHAT)"
  _walk_args=()
  [ -n "$_walk_model" ] && _walk_args=(--model "$_walk_model")
  _METHOD="$(sprintbias_conversation_method)" || exit 1
  if ! sprintbias_interactive_ok; then
    echo -e "${YELLOW}Note: a live walkthrough needs an interactive-capable AI CLI (claude or grok) in a real terminal; doing a single pass over the findings.${NC}"
  fi
  echo -e "${DIM}When finished, type /quit (or quit) to go on to the cards.${NC}"
  sprintbias_run_interactive \
    --append-system-prompt "You are a senior engineer running a structural-health stand-up over a queued sprint: are dependencies sound and is every task in the right condition (READY, not defined yet, or dependent on hold)? The planning critique belongs to './sprint.sh plan think'.

$_METHOD

SPRINT STATE
$total tasks queued in $DIR/. Runnable now: ${SP_RUNNABLE:-none}
${SP_WAITING:+Waiting on in-sprint prerequisites:
$SP_WAITING}
$(sprint_walk_rules)

$NEXT_DEP_RESOLUTION

RULES
- One finding at a time; wait between findings.
- What and why, not how. No code snippets.
- WRITES: task files under docs/tasks/ and stage moves only (git mv SRC DEST || mv SRC DEST). Read anything.
- Recap when done: fixed, chained to './sprint.sh chat <id>', final frontier. Then the per-task cards follow." \
    ${_walk_args[@]+"${_walk_args[@]}"} \
    --tools "Read,Edit,Write,Bash,Grep,Glob" \
    --permissions "auto" \
    --name "sprint-walk" \
    "Walk this sprint's structural findings: open with at most three lines (queued count, runnable frontier, finding count), then take the findings one at a time, most-blocking first — verify each against its file, then fix it or chain into 'chat <id>'." || true
  echo ""
fi

# ── Exec mode: interactive loop ──────────────────────────────────────
worked=0
defined=0
killed=0
skipped=0
planned=0
touched=" "   # plan ids [p] wrote to, in order, each once

# add_to_plan ID -> the [p] flow: list the open plans, read one key, and file
# task ID into the chosen plan (sprintbias_plan_add_member) or a new one
# (newplan). An empty answer, an empty name or an unlisted answer cancels with
# nothing written. Never touches a plan's **Status:** line.
add_to_plan() {
  local id="$1" ans name f p out in pid
  echo ""
  echo "  Add #$id to plan:"
  plan_list
  printf "  Plan (Enter cancels): "
  read -r ans </dev/tty 2>/dev/null || ans=""
  ans="$(printf '%s' "$ans" | tr -d '[:space:]')"
  case "$ans" in
    "")
      echo -e "  ${DIM}-> Cancelled, nothing written${NC}"; return 0 ;;
    n|N)
      in="$(sprintbias_primary_plan_of "$id")"
      if [ -n "$in" ]; then
        echo -e "  ${YELLOW}Task $id is already in plan $in ($(sprintbias_find_plan "$in" || true)); move it by editing the plan files.${NC}"
        return 0
      fi
      printf "  New plan name (Enter cancels): "
      read -r name </dev/tty 2>/dev/null || name=""
      if [ -z "${name//[[:space:]]/}" ]; then
        echo -e "  ${DIM}-> Cancelled, nothing written${NC}"; return 0
      fi
      if out="$(./sprint.sh newplan "$name" "$id" 2>&1)"; then
        pid="$(sprintbias_primary_plan_of "$id")"
      else
        pid=""
      fi
      if [ -z "$pid" ]; then
        echo -e "  ${RED}newplan failed:${NC}"
        printf '%s\n' "$out" | sed 's/^/    /'
        return 0
      fi ;;
    *)
      f=""
      if [[ "$ans" =~ ^[0-9]+$ ]]; then
        # Leading zeros stripped as a string: $((10#...)) wraps an oversized id.
        ans="${ans#"${ans%%[!0]*}"}"; ans="${ans:-0}"
        for p in $(open_plans); do
          if [ "$(sprintbias_plan_file_id "$p")" = "$ans" ]; then f="$p"; fi
        done
      fi
      if [ -z "$f" ]; then
        echo -e "  ${DIM}-> $ans is not a plan in the list; nothing written${NC}"; return 0
      fi
      if ! out="$(sprintbias_plan_add_member "$f" "$id" 2>&1)"; then
        echo -e "  ${YELLOW}$out${NC}"; return 0
      fi
      pid="$(sprintbias_plan_file_id "$f")" ;;
  esac
  case "$touched" in *" $pid "*) ;; *) touched="$touched$pid " ;; esac
  planned=$((planned + 1))
  echo -e "  ${CYAN}-> Added #$id to plan $pid: $(plan_name "$(sprintbias_find_plan "$pid")")${NC}"
}

mkdir -p docs/tasks/next docs/tasks/doing docs/tasks/review

# verdict_prompt FILE -> the single-shot card prompt for one task.
verdict_prompt() {
  printf '%s' "You are sweeping a task file from $STAGE/.

$(sprintbias_orient)
Read the task file at: $1

Then do a quick check of the current codebase to assess the task's status.

Output EXACTLY these lines in this format:

STATUS: <one of: COMPLETE, UNDEFINED, READY, STALE>
$CARD_FIELDS
RECOMMENDATION: <one sentence telling the user what to do with it>

Status definitions:
- COMPLETE: Work has already been completed on this task (already present in the codebase). Not the same as the done/ folder — the file may still sit in $STAGE/ until the developer moves it.
- UNDEFINED: Too thin to act on yet — lacks a clear problem statement or actionable success criteria, or has no reasonable reading. Missing access is built to a stub: READY.
- An open choice, open question or contradiction with a reasonable pick: decide it and say READY, with the RECOMMENDATION naming the pick as '- Decided: X, because Y' to record in the task's ## Notes.
- READY: The task is well-defined, relevant, and ready to be worked. Unfinished prerequisites listed under **Depends on** mean the task is dependent (on hold) — normal pipeline ordering; ./sprint.sh work holds it until those deps finish. Still say READY.
- STALE: The task is still right but low priority now; a task other work replaced reads OUTDATED

Card fields:
$CARD_RULES

Rules:
- Be conservative: if in doubt, say READY
- Say READY for a task whose only gap is an open **Depends on**
- Keep SOLVES, IMPACT and RECOMMENDATION each to ONE sentence
- Do not output anything else"
}

# sweep_dir -> make PF_DIR, the sweep's temp folder, once. Every temp file the
# sweep writes lives in it, so the EXIT cleanup removes them all, even when a
# closed window kills a verdict fetch mid-run.
sweep_dir() {
  [ -n "$PF_DIR" ] && return 0
  PF_DIR="$(mktemp -d "${TMPDIR:-/tmp}/sprintbias-sweep.XXXXXX")" || { PF_DIR=""; return 1; }
}

# start_prefetch FILE -> fetch FILE's verdict in the background into PF_DIR,
# silently: no dots, no banner, stdin and output off the terminal (a nested
# [d] session may own it). sprintbias_run_bounded, not _dots, which writes the tty.
start_prefetch() {
  stop_prefetch
  [ -f "$1" ] || return 0
  sweep_dir || return 0
  pf_file="$1"
  pf_sum="$(cksum <"$1")"
  (
    _SPRINTBIAS_HEARTBEAT_ON=1
    _SPRINTBIAS_PROVIDER_ANNOUNCED=1
    rc=0
    SPRINTBIAS_SESSION_TASK="${pf_file##*/}" sprintbias_run_bounded "$timeout_sec" - sprintbias_run -p "$(verdict_prompt "$pf_file")" \
      ${_model_args[@]+"${_model_args[@]}"} --max-turns "$MAX_TURNS" --skip-permissions \
      >"$PF_DIR/verdict" 2>/dev/null || rc=$?
    echo "$rc" >"$PF_DIR/rc"
  ) </dev/null >/dev/null 2>&1 &
  pf_pid=$!
}

# take_prefetch FILE -> set $verdict from the prefetch and return 0 when it is
# FILE's, finished cleanly, and FILE is unchanged since it started ([d] on the
# card before can rewrite this one). Otherwise return 1: fetch in the foreground.
take_prefetch() {
  local ok=1
  if [ -n "$pf_pid" ] && [ "$pf_file" = "$1" ]; then
    if kill -0 "$pf_pid" 2>/dev/null; then
      echo ""
      echo -e "${DIM}[$idx/$total] $taskname — thinking, wait just a minute…${NC}"
    fi
    wait "$pf_pid" 2>/dev/null || true
    if [ "$(cat "$PF_DIR/rc" 2>/dev/null)" = "0" ] && [ -s "$PF_DIR/verdict" ] \
       && [ "$(cksum <"$1")" = "$pf_sum" ]; then
      verdict="$(cat "$PF_DIR/verdict")"
      ok=0
    fi
  fi
  stop_prefetch
  return "$ok"
}

# read_created FILE -> "Created YYYY-MM-DD (N days)" from the header; a missing,
# malformed or future date reads "Created ?" (a shell fact, never a model guess).
read_created() {
  python3 - "$1" <<'PY_CREATED' 2>/dev/null || echo "Created ?"
import datetime, re, sys
head = open(sys.argv[1], encoding="utf-8", errors="replace").read(4000)
m = re.search(r"(?mi)^\s*\*\*Created(?:\*\*\s*:|:\*\*)\s*(\d{4}-\d{2}-\d{2})\s*$", head)
try:
    d = datetime.datetime.strptime(m.group(1), "%Y-%m-%d").date() if m else None
except ValueError:
    d = None
age = (datetime.date.today() - d).days if d else -1
print("Created %s (%d day%s)" % (d, age, "" if age == 1 else "s") if age >= 0 else "Created ?")
PY_CREATED
}

# card_field NAME -> NAME's value from $verdict (tolerates bold, indent and a
# leading '- ' bullet).
card_field() {
  printf '%s\n' "$verdict" | tr -d '\r' \
    | sed -n "s/^[[:space:]*-]*$1[*]*:[*]*[[:space:]]*//p" | head -1 | sed 's/[[:space:]*]*$//' || true
}

for i in "${!all_files[@]}"; do
  file="${all_files[$i]}"
  idx=$((i + 1))

  # A prior define action may have moved the file out of this folder.
  if [ ! -f "$file" ]; then
    echo -e "\n${DIM}[$idx/$total] (moved or deleted, skipping)${NC}"
    continue
  fi

  taskname=$(basename "$file")

  # ── Fast verdict — cheap TRIAGE model, single shot, one card ahead ─
  verdict=""
  _have=0
  take_prefetch "$file" && _have=1
  # The next card's verdict fetches while this one is fetched and read.
  if [ "$idx" -lt "$total" ]; then
    start_prefetch "${all_files[$idx]}"
  fi
  if [ "$_have" -eq 0 ]; then
    # Headless one-shot can take a while with no CLI output until it returns.
    echo ""
    echo -e "${DIM}[$idx/$total] $taskname — thinking, wait just a minute…${NC}"
    sweep_dir || true
    verdict=$(SPRINTBIAS_SESSION_TASK="${file##*/}" sprintbias_run_bounded_dots "$timeout_sec" sprintbias_run -p "$(verdict_prompt "$file")" \
      ${_model_args[@]+"${_model_args[@]}"} --max-turns "$MAX_TURNS" --skip-permissions) || true
  fi

  status=$(card_field STATUS | grep -oE '^(COMPLETE|DONE|BLOCKED|UNDEFINED|READY|STALE)' | head -1 || true)
  if [ -z "$status" ]; then
    # A bare status word, outside the card's free-text fields (a SOLVES line
    # that says "marks a task COMPLETE" is not a status).
    status=$(printf '%s\n' "$verdict" \
      | grep -vE '^[[:space:]*-]*(ALIGNMENT|RELEVANCE|SOLVES|IMPACT|WORKABLE|NEEDS UPDATE|RECOMMENDATION)[*]*:' \
      | grep -oE '\b(COMPLETE|DONE|BLOCKED|UNDEFINED|READY|STALE)\b' | head -1 || true)
  fi
  # Legacy model slips: older prompts used DONE and BLOCKED.
  [ "$status" = "DONE" ] && status="COMPLETE"
  [ "$status" = "BLOCKED" ] && status="UNDEFINED"
  [ -z "$status" ] && status="UNKNOWN"

  recommendation=$(card_field RECOMMENDATION)

  # Card fields fail soft: a missing or malformed value prints '?'.
  created="$(read_created "$file")"
  align="$(card_field ALIGNMENT | grep -oE '^[0-9]+' || true)"
  if [ -n "$align" ] && [ "$align" -ge 1 ] 2>/dev/null && [ "$align" -le 10 ]; then
    align="$align/10"
  else
    align="?/10"
  fi
  relevance="$(card_field RELEVANCE | grep -oE 'RELEVANT|OUTDATED' | head -1 || true)"
  [ -z "$relevance" ] && relevance="?"
  solves="$(card_field SOLVES)";  [ -z "$solves" ] && solves="?"
  impact="$(card_field IMPACT)";  [ -z "$impact" ] && impact="?"
  workable="$(card_field WORKABLE)"
  [ -z "$workable" ] && workable="$(card_field 'NEEDS UPDATE' | sed 's/^/NEEDS UPDATE: /')"
  case "$workable" in
    "NEEDS UPDATE"*)
      _change="$(printf '%s' "${workable#NEEDS UPDATE}" | sed 's/^[[:space:]:—-]*//')"
      workable="NEEDS UPDATE: ${_change:-?}" ;;
    WORKABLE*) workable="WORKABLE" ;;
    *) workable="" ;;
  esac

  # One suggested key. COMPLETE on backlog/ goes to [w]: the gate
  # files finished work to review/, where [k] would erase the record. No field
  # → no mark; a hint the model never gave misleads.
  suggest=""
  if [ "$status" = "COMPLETE" ] && [ "$STAGE" != "next" ]; then suggest=w
  elif [ "$relevance" = "OUTDATED" ]; then suggest=k
  elif [ "${workable%%:*}" = "NEEDS UPDATE" ]; then suggest=d
  elif [ "$workable" = "WORKABLE" ]; then suggest=w
  fi

  # Dependency awareness — a next/ task's prerequisites still in backlog/;
  # [d] defines them (chat.sh's chain takes the most-upstream one first).
  bdeps=""
  [ "$STAGE" = "next" ] && bdeps="$(backlog_deps "$file")"

  # ── Display: one card (doc-style.md → Terminal Cards) ──────────────
  echo ""
  echo -e "${BOLD}[$idx/$total] $taskname${NC}  ${BLUE}$STAGE/${NC}"
  case "$relevance" in
    RELEVANT) _rel="${GREEN}RELEVANT${NC}" ;;
    OUTDATED) _rel="${YELLOW}OUTDATED${NC}" ;;
    *)        _rel="?" ;;
  esac
  echo -e "  $created, alignment $align, $_rel"
  echo "  Solves: $solves"
  echo "  Impact: $impact"
  case "$workable" in
    WORKABLE) echo -e "  ${GREEN}WORKABLE${NC}" ;;
    "")       echo "  Workable: ?" ;;
    *)        printf '  %bNEEDS UPDATE%b: %s\n' "$YELLOW" "$NC" "${workable#NEEDS UPDATE: }" ;;
  esac
  if [ "$status" = "UNKNOWN" ]; then
    echo -e "  Status: ${DIM}(timed out)${NC}"
  elif [ "$status" = "COMPLETE" ]; then
    echo -e "  Status: ${CYAN}COMPLETE${NC} — work already completed on this task"
  elif [ "$status" = "UNDEFINED" ]; then
    echo -e "  Status: ${RED}UNDEFINED${NC} — too thin; needs definition before it can be worked"
  elif [ "$status" = "STALE" ]; then
    echo -e "  Status: ${YELLOW}$status${NC}"
  elif [ "$status" = "READY" ]; then
    echo -e "  Status: ${GREEN}READY${NC}"
  else
    echo -e "  Status: $status"
  fi
  if [ -n "$recommendation" ]; then
    printf '  %b%s%b\n' "$DIM" "$recommendation" "$NC"
  else
    echo "  Recommendation: ?"
  fi
  if [ -n "$bdeps" ]; then
    echo -e "  ${RED}⚠ depends on $bdeps (still in backlog/, not in next/); [d] defines it${NC}"
  fi
  echo ""
  case "$STAGE" in
    next) _w_label="Start it" ;;
    *)    _w_label="Commit to sprint (readiness check)" ;;
  esac
  _row=""
  for _k in "w:$_w_label" "d:Define it (go deep)" "p:Add to plan" "k:Kill it" "s:Skip" "q:Quit"; do
    _mark=""
    [ "${_k%%:*}" = "$suggest" ] && _mark=" (suggested)"
    _row="$_row  ${BOLD}[${_k%%:*}]${NC} ${_k#*:}$_mark"
  done
  echo -e "$_row"
  printf "  > "
  # End of input (Ctrl-D, a closed terminal) ends the sweep as [q] does: no
  # one is left to answer. A partial line before EOF still counts as its key.
  choice=""
  if ! read -r choice </dev/tty 2>/dev/null && [ -z "$choice" ]; then
    echo ""
    echo -e "  ${DIM}-> Input closed, ending the sweep${NC}"
    break
  fi

  # ── Act ────────────────────────────────────────────────────────────
  case "$choice" in
    w|W)
      record_decided "$file" "$recommendation"
      case "$STAGE" in
        backlog)
          # Invariant: nothing enters next/ without the shared workability gate.
          # Triage STATUS is advisory only — the gate decides.
          echo -e "  ${BLUE}-> Gating before next/…${NC}"
          sprintbias_promote_to_sprint "$file" "chat-${STAGE}"
          echo -e "  ${CYAN}$(sprintbias_promote_summary "$taskname")${NC}"
          [ -n "${SPRINTBIAS_GATE_LOG:-}" ] && [ "${SPRINTBIAS_GATE_VERDICT:-}" = "FAILED" ] \
            && echo -e "  ${DIM}log: $SPRINTBIAS_GATE_LOG${NC}"
          ;;
        next)
          move_file "$file" "docs/tasks/doing/$taskname"
          echo -e "  ${CYAN}-> Moved to doing/${NC}"
          ;;
      esac
      worked=$((worked + 1))
      ;;
    d|D)
      task_id=$(echo "$taskname" | grep -oE '^[0-9]+' || true)
      if [ -n "$task_id" ]; then
        echo -e "  ${BLUE}-> Going deep: launching chat on $task_id...${NC}"
        # Nested TUI owns the terminal until the user leaves it. The conversation
        # can finish while the process is still running — without an exit cue the
        # sweep looks stuck. /quit (or quit / /exit) ends the TUI; then we resume.
        echo -e "  ${DIM}When finished, type /quit (or quit) to return to the sweep.${NC}"
        # chat.sh runs the full conversation on the strong TALK model AND, being
        # chat, defines this task's backlog/ dependencies via its own fresh-
        # context chain — the intrinsic dep resolution, not reimplemented here.
        # Open the REAL pty slave READ-WRITE (not the /dev/tty alias, not
        # O_RDONLY): Claude and Grok TUIs need `0u /dev/ttysNN` — `<>/dev/tty`
        # is rw but still wedges after turn 1 (device 2,0). sprintbias_tty
        # resolves the slave path; `<>` re-opens it so a drained parent stdin
        # cannot break the nested chat. Child `read -r … </dev/tty` prompts
        # reopen the tty themselves and are unaffected.
        bash "$(dirname "${BASH_SOURCE[0]}")/chat.sh" "$task_id" <>"$(sprintbias_tty)" || true
        echo ""
        echo -e "  ${DIM}Chat session complete.${NC}"
        defined=$((defined + 1))
        # The task is clear now: offer to file it into a plan before moving on.
        if sprintbias_task_path "$task_id" >/dev/null 2>&1; then
          echo -e "  ${BOLD}[p]${NC} Add to plan  ${BOLD}[s]${NC} Move on"
          printf "  > "
          read -r _after </dev/tty 2>/dev/null || _after="s"
          case "$_after" in p|P) add_to_plan "$task_id" ;; esac
        fi
      else
        echo -e "  ${YELLOW}Could not extract task ID. Skipping define.${NC}"
        skipped=$((skipped + 1))
      fi
      ;;
    p|P)
      # The task stays in its folder; a plan only lists it.
      add_to_plan "$(task_id "$file")"
      ;;
    k|K)
      printf "  Delete %s? [y/N]: " "$taskname"
      read -r confirm </dev/tty 2>/dev/null || confirm="n"
      if [[ "$confirm" =~ ^[Yy]$ ]]; then
        git rm "$file" 2>/dev/null || rm "$file"
        echo -e "  ${RED}-> Deleted${NC}"
        killed=$((killed + 1))
      else
        echo -e "  ${DIM}-> Kept${NC}"
        skipped=$((skipped + 1))
      fi
      ;;
    q|Q)
      echo -e "  ${DIM}-> Quitting sweep${NC}"
      break
      ;;
    *)
      skipped=$((skipped + 1))
      ;;
  esac
done

# ── Summary ──────────────────────────────────────────────────────────
stop_prefetch
echo ""
echo -e "${CYAN}=== Sweep complete ===${NC}"
echo "  Worked:   $worked"
echo "  Defined:  $defined"
echo "  Killed:   $killed"
echo "  Skipped:  $skipped"
echo "  Planned:  $planned"
# Each plan [p] touched, once, with the next command in full (doc-style.md →
# Terminal Cards). The sweep files tasks; the person starts the plan.
if [ "$touched" != " " ]; then
  echo ""
  echo "Plans:"
  for _pid in $(printf "%s\n" $touched | sort -n); do
    _pf="$(sprintbias_find_plan "$_pid" || true)"
    [ -n "$_pf" ] || continue
    _n="$(sprintbias_plan_member_ids "$_pf" | grep -c . || true)"
    _t="tasks"; [ "$_n" = "1" ] && _t="task"
    echo "  Plan $_pid  $(plan_name "$_pf")  $(plan_status "$_pf"), $_n $_t"
    echo "    Next: $(plan_next "$_pf")"
  done
fi
