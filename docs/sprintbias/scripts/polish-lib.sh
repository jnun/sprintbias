#!/usr/bin/env bash
# polish-lib.sh — the polish pass, sourced by polish.sh and ship.sh (which
# reads only its stamp). Not a command. See: ./sprint.sh help polish
#
# One polish pass over a scope (a plan, or the landed tasks in no plan), run
# once no worker is live: the full suite, then one fixing run per lane (tasks
# that share a code file share a lane), then the suite again. Each lane audits
# the change, breaks it and fixes the suite failures it owns, in place; each
# fix re-runs its test and becomes a "- Decided: fixed …" line in its task. A
# finding still failing after 2 repair rounds has its lane's change reverted
# (kept, and said so, when that cannot be undone cleanly) and is filed as one
# task; a person's step joins its task's Signoff (human), and so the plan's
# human test. --safe changes no code and files
# each finding instead. A green pass stamps docs/tmp/polish-<scope>.pass with
# the code fingerprint; ship plan:N signs off only on that stamp.
#
# Inside a work run (SB_POLISH_DEFER, from _SPRINTBIAS_POLISH_DEFER_SUITE) a
# pass runs its lanes with no suite and no stamp, and adds its scope to the
# run's list; sprintbias_polish_finish then runs the suite once for every scope.

# Flaky-test bugs (sprintbias_flaky_bug, sprintbias_flaky_run_bug).
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/flaky-lib.sh"
# Fix tasks and the plan's human test.
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/signoff-lib.sh"

# The words polish, work and ship print for a pass with no full suite.
SB_NO_SUITE="no full suite ran"
SB_NO_SUITE_HINT="set TEST_SUITE in docs/sprintbias.conf"

# sprintbias_suite_cmd — the full-suite command as a shell runs it: TEST_SUITE,
# else the map's ## Commands **Test:** command (sprintbias_map_suite_cmd);
# empty when neither names one. Every suite caller reads this one command.
sprintbias_suite_cmd() {
  local v
  v="$(_sb_conf_suite_cmd)"
  [ -n "$v" ] || v="$(sprintbias_map_suite_cmd)"
  printf '%s' "$v"
}

# sprintbias_suite_source — where sprintbias_suite_cmd found it: conf, map or none.
sprintbias_suite_source() {
  if [ -n "$(_sb_conf_suite_cmd)" ]; then echo conf
  elif [ -n "$(sprintbias_map_suite_cmd)" ]; then echo map
  else echo none; fi
}

# sprintbias_map_suite_cmd — the first backticked value of the **Test:** line
# under the map's ## Commands; a `...` placeholder or a .md path (a guide, as
# the ## Policy **Test:** line holds) is no command, so prints nothing.
sprintbias_map_suite_cmd() {
  local map="${SPRINTBIAS_PROJECT_MAP:-docs/project.md}" v
  [ -f "$map" ] || return 0
  v="$(tr -d '\r' < "$map" | awk '
    /^## / { on = ($0 ~ /^## Commands[ \t]*$/); next }
    on && /^\*\*Test:\*\*/ { if (match($0, /`[^`]+`/)) print substr($0, RSTART + 1, RLENGTH - 2); exit }')"
  case "$v" in ''|*...*|*.md) return 0 ;; esac
  printf '%s' "$v"
}

# _sb_conf_suite_cmd — TEST_SUITE as a shell runs it: a CR from a Windows
# editor and one pair of quotes around the whole value dropped.
_sb_conf_suite_cmd() {
  local v q
  v=$(sprintbias_cfg TEST_SUITE | tr -d '\r')
  v="${v#"${v%%[![:space:]]*}"}"; v="${v%"${v##*[![:space:]]}"}"
  for q in '"' "'"; do
    case "$v" in
      "$q"*"$q") case "${v:1:${#v}-2}" in *"$q"*) ;; *) v="${v:1:${#v}-2}"; break ;; esac ;;
    esac
  done
  printf '%s' "$v"
}

# sprintbias_tree_list [code] — the files on disk the suite sees, NUL-separated:
# tracked and untracked, non-ignored, docs/tmp/ left out. With "code", the
# work-item folders (docs/tasks, docs/plans, docs/bugs) and the id counters
# (docs/sprintbias.state, bumped by every new task) are left out too. git only
# lists the work tree here; prints nothing outside a git work tree.
sprintbias_tree_list() {
  local p ex=(':(exclude)docs/tmp')
  [ "${1:-}" = code ] && ex+=(':(exclude)docs/tasks' ':(exclude)docs/plans' ':(exclude)docs/bugs' \
    ':(exclude)docs/sprintbias.state')
  command -v git >/dev/null 2>&1 || return 0
  git rev-parse --is-inside-work-tree >/dev/null 2>&1 || return 0
  git ls-files -z -co --exclude-standard -- . "${ex[@]}" 2>/dev/null \
    | while IFS= read -r -d '' p; do [ -f "$p" ] && printf '%s\0' "$p"; done
  return 0
}

# sprintbias_tree_fingerprint SUITE [code] — one hash of the files
# sprintbias_tree_list names (their bytes and executable bit) and the SUITE
# command. Prints nothing when git cannot take it.
sprintbias_tree_fingerprint() {
  local list p
  command -v git >/dev/null 2>&1 || return 0
  git rev-parse --is-inside-work-tree >/dev/null 2>&1 || return 0
  list=$(mktemp "${TMPDIR:-/tmp}/sprintbias-fp.XXXXXX")
  sprintbias_tree_list "${2:-}" | while IFS= read -r -d '' p; do
      if [ -x "$p" ]; then printf 'x %s\n' "$p"; else printf -- '- %s\n' "$p"; fi
    done | LC_ALL=C sort -k2 > "$list"
  {
    printf 'suite %s\n' "$1"
    cut -c3- "$list" | git hash-object --stdin-paths 2>/dev/null | paste -d' ' "$list" -
  } | git hash-object --stdin 2>/dev/null || true
  rm -f "$list"
}

# sprintbias_failing_tests SUITE LOG — the **Tests** value for a suite fix:
# each script the log names as 'script FAIL (<name>)' under docs/tests/, else
# SUITE itself when it is a docs/tests/ path, else none.
sprintbias_failing_tests() {
  local out="" n s
  while IFS= read -r n; do
    [ -n "$n" ] && [ -f "docs/tests/$n" ] && out="${out:+$out, }docs/tests/$n"
  done <<EOF
$(sed -nE 's/.*script FAIL \(([^)/]+)\).*/\1/p' "$2" 2>/dev/null | awk '!seen[$0]++')
EOF
  if [ -z "$out" ]; then
    for s in $1; do
      s="${s#./}"
      case "$s" in docs/tests/*) [ -f "$s" ] && { out="$s"; break; } ;; esac
    done
  fi
  printf '%s' "${out:-none}"
}

# sprintbias_member_paths FILE — the paths a task says it touched: ### Files
# changed, its **Touching:** line and its **Tests** paths.
sprintbias_member_paths() {
  {
    awk '/^### Files changed[[:space:]]*$/ { cap = 1; next } cap && /^#/ { cap = 0 } cap { print }' "$1"
    { grep -m1 -E '^\*\*Touching:?\*\*:?' "$1" || true; } | sed -E 's/\([^)]*\)//g'
    sprintbias_task_tests "$1"; echo
  } | tr ',`' '  ' | tr ' \t' '\n\n' \
    | { grep -E '^[A-Za-z0-9_.][A-Za-z0-9_./-]*\.[A-Za-z0-9]+$' || true; } | awk '!seen[$0]++'
}

# sprintbias_member_hit FILE LINES_FILE — 0 when the lines name one of FILE's
# paths (full path, or a basename of 4+ characters), or a "package <path>"
# line (_sb_suite_files) ends in one of their directories.
sprintbias_member_hit() {
  local p b d
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    grep -qF -- "$p" "$2" && return 0
    b="${p##*/}"
    [ "${#b}" -ge 4 ] && grep -qF -- "$b" "$2" && return 0
    case "$p" in */*) d="${p%/*}" ;; *) continue ;; esac
    LC_ALL=C awk -v d="$d" 'index($0, "package ") == 1 { k = substr($0, 9)
      if (k == d || (length(k) > length(d) && substr(k, length(k) - length(d)) == "/" d)) { f = 1; exit } }
      END { exit !f }' "$2" && return 0
  done <<EOF
$(sprintbias_member_paths "$1")
EOF
  return 1
}

# sprintbias_break_areas FILE… — the lanes of sprintbias_break_lanes with
# their area: "IDX IDX…<TAB>AREA".
sprintbias_break_areas() {
  local i=0 f
  SB_AREAS=1 sprintbias_break_lanes "$@" | grep . && return 0
  for f in "$@"; do printf '%s\tlane %s\n' "$i" "$((i + 1))"; i=$((i + 1)); done
}

# sprintbias_plan_live_member PLAN_FILE — the first member a live work run
# still holds; 1 when none.
sprintbias_plan_live_member() {
  local mid f
  for mid in $(sprintbias_plan_member_ids "$1"); do
    f=$(sprintbias_task_path "$mid" 2>/dev/null) || continue
    sprintbias_run_live "$(basename "$f")" && { printf '%s' "$mid"; return 0; }
  done
  return 1
}

# sprintbias_polish_members PLAN_FILE — the members a plan's pass covers:
# landed (review/ or done/ with a proof line), no human task. One per line.
sprintbias_polish_members() {
  local mid p
  for mid in $(sprintbias_plan_member_ids "$1"); do
    p="$(sprintbias_task_path "$mid" 2>/dev/null || true)"
    case "$p" in docs/tasks/review/*|docs/tasks/done/*) ;; *) continue ;; esac
    sprintbias_is_human_task "$p" && continue
    sprintbias_has_proof "$p" && printf '%s\n' "$p"
  done
  return 0
}

# sprintbias_polish_key PLAN_FILE|"" — the scope's stamp name: plan-N, or tasks.
sprintbias_polish_key() {
  if [ -n "$1" ]; then printf 'plan-%s' "$(sprintbias_plan_file_id "$1")"; else printf 'tasks'; fi
}

# sprintbias_polish_fresh KEY — 0 when the scope's green stamp matches the code
# as it stands (a tree git cannot fingerprint keeps any stamp).
sprintbias_polish_fresh() {
  local stamp="docs/tmp/polish-$1.pass" sfp fp
  [ -f "$stamp" ] || return 1
  read -r sfp _ < "$stamp" || true
  fp=$(sprintbias_tree_fingerprint "$(sprintbias_suite_cmd)" code)
  [ -z "$fp" ] || [ "$sfp" = "$fp" ]
}

# sprintbias_polish_rule LABEL AREA REPORT SAFE BREAK SUITE_FAIL FILE… — one
# lane's instruction. SUITE_FAIL is the failing suite output this lane owns.
sprintbias_polish_rule() {
  local label="$1" area="$2" report="$3" safe="$4" brk="$5" fail="$6" f list=""
  shift 6
  for f in "$@"; do list="$list
  $f"; done
  cat <<EOF
You are polishing one area ($area) of $label before a person signs it off:
a fresh pair of eyes that finds what the change gets wrong$([ "$safe" = 1 ] && echo " and reports it" || echo " and fixes it").
$(sprintbias_policy test)
$(sprintbias_policy audit)
Task files:$list
Read each one's ## Done when and ### Files changed, then the changed code as
one change: read them.
- Audit the change against each audit rule it touches.
EOF
  [ -n "$fail" ] && printf -- '- The full suite fails; find the cause in this area. Its failing output:\n%s\n' \
    "$(printf '%s\n' "$fail" | head -40 | sed 's/^/    /')"
  [ "$brk" = 1 ] && sprintbias_break_attack
  if [ "$safe" = 1 ]; then
    echo "- Change no file except the report: each defect is an open line."
  else
    cat <<'EOF'
- Fix each real defect in place: change the code and run the touched task's
  targeted tests. Your fixed line becomes the task's - Decided: line.
- A step only a person can take (access, credentials, hardware, a call on the
  goal) stays theirs: report it as a person line. A step the task's
  ## Signoff (human) already holds is covered: report only a new one.
- Leave each **Proof**: line as it is, and file nothing yourself.
EOF
  fi
  cat <<EOF
Report file: $report — write it last, one line per finding, in exactly this form:
cases: <N cases you tried>
fixed #<task id>: <what you fixed> because <why> | test: <command> | files: <paths>
open #<task id>: <what still fails> | test: <command that fails> | files: <paths>
person #<task id>: <the step> — <why only a person can take it>
The task id is none when a finding belongs to no task.
EOF
}

# _sb_polish_field LINE KEY — the "| KEY: value" part of a report line.
_sb_polish_field() {
  printf '%s' "$1" | awk -v k="$2" '{
    if (!match($0, "\\|[[:space:]]*" k ":[[:space:]]*")) next
    v = substr($0, RSTART + RLENGTH)
    if (match(v, /[[:space:]]*\|[[:space:]]*(test|files):/)) v = substr(v, 1, RSTART - 1)
    print v }' | sed -E 's/[[:space:]]+$//; s/^`(.*)`$/\1/'
}
# _sb_polish_text LINE — a report line's finding, its kind, id and fields cut.
# Only a "| test:" or "| files:" field ends it, so a pipe inside the text stays.
_sb_polish_text() {
  printf '%s' "$1" | sed -E 's/^[a-z]+ #?[^:]*:[[:space:]]*//' \
    | awk '{ if (match($0, /[[:space:]]*\|[[:space:]]*(test|files):/)) $0 = substr($0, 1, RSTART - 1); print }'
}

# sprintbias_polish_decided FILE TEXT — add "- Decided: TEXT" under the task's
# ### Decided in ## Completed (the heading made when missing), once.
sprintbias_polish_decided() {
  [ -f "$1" ] || return 0
  grep -qF -- "- Decided: $2" "$1" && return 0
  SB_LINE="- Decided: $2" python3 - "$1" <<'PY' || true
import os, re, sys
p = sys.argv[1]; line = os.environ["SB_LINE"]
t = open(p).read()
c = re.search(r"^## Completed[ \t]*$", t, re.M)
if not c:
    t = t.rstrip("\n") + "\n\n## Completed\n\n### Decided\n" + line + "\n"
else:
    end = re.search(r"^## ", t[c.end():], re.M)
    stop = c.end() + end.start() if end else len(t)
    d = re.search(r"^### Decided[ \t]*\n", t[c.end():stop], re.M)
    if d:
        at = c.end() + d.end()
        t = t[:at] + line + "\n" + t[at:]
    else:
        body = t[:stop].rstrip("\n") + "\n\n### Decided\n" + line + "\n"
        t = body + ("\n" + t[stop:] if stop < len(t) else "")
open(p, "w").write(t)
PY
}

# _sb_suite_files LOG — the files a failing suite's output names, one per
# line, for routing: "path.ext::" and "path.ext:N" (pytest, go test, most
# runners), "FAIL path" (jest), and "package <path>" for go's "FAIL<TAB>path".
_sb_suite_files() {
  LC_ALL=C tr -d '\r' < "$1" 2>/dev/null | LC_ALL=C awk '
    /^FAIL\t[^\t ]/ { k = substr($0, 6); sub(/[\t ].*/, "", k); print "package " k; next }
    /^[[:space:]]*FAIL[[:space:]]+[A-Za-z0-9_.\/-]+\.[A-Za-z]/ { k = $0; sub(/^[[:space:]]*FAIL[[:space:]]+/, "", k); sub(/[[:space:]].*/, "", k); print k }
    { s = $0
      while (match(s, /[A-Za-z0-9_.\/-]+\.[A-Za-z][A-Za-z0-9]*(::|:[0-9]+)/)) {
        k = substr(s, RSTART, RLENGTH); sub(/:[^:]*$/, "", k); sub(/:$/, "", k); print k
        s = substr(s, RSTART + RLENGTH) } }' | awk '!seen[$0]++' | head -50
}

# _sb_runall_summary LOG — the last run-all.sh summary in LOG: "F <failed>",
# then "failed <name>" and "flaky <name>" for each script it lists under
# Failed and Flaky. Prints nothing when LOG carries no run-all summary.
_sb_runall_summary() {
  LC_ALL=C awk '
    /^▸ Suite: [0-9]+ passed, [0-9]+ failed \(of [0-9]+ scripts\)/ {
      s = $0; sub(/^▸ Suite: [0-9]+ passed, /, "", s); sub(/ failed.*/, "", s)
      out = "F " s "\n"; sum = 1; on = ""; next }
    sum && /^  [^ ]/ { on = ""; if (index($0, "  Failed:") == 1) on = "failed"; else if (index($0, "  Flaky (") == 1) on = "flaky"; next }
    sum && on != "" && /^    - / { n = substr($0, 7); sub(/ \(timed out\)$/, "", n); out = out on " " n "\n" }
    END { printf "%s", out }' "$1" 2>/dev/null
}

# _sb_runall_block LOG NAME — NAME's own block in a run-all.sh log: its
# "── …/NAME ──" header through its first result line.
_sb_runall_block() {
  LC_ALL=C awk -v n="$2" '
    !on && /^── / && index($0, "/" n " ──") { on = 1 }
    on { print }
    on && index($0, "▸ script ") && index($0, "(" n ")") { exit }' "$1" 2>/dev/null
}

# _sb_runall_path LOG NAME — the path of a script a run-all summary names: its
# "── PATH ──" block header when that file exists, else the first test root
# holding NAME; empty when neither does (the fix then reruns the whole suite).
_sb_runall_path() {
  local p r
  p="$(LC_ALL=C awk -v n="$2" '/^── / && index($0, "/" n " ──") { s = $0; sub(/^── /, "", s); sub(/ ──.*/, "", s); print s; exit }' "$1" 2>/dev/null)"
  [ -n "$p" ] && [ -f "$p" ] && { printf '%s' "$p"; return 0; }
  for r in $(sprintbias_test_roots); do [ -f "$r$2" ] && { printf '%s' "$r$2"; return 0; }; done
  return 0
}

# _sb_polish_flaky_add LOG NAME RC — queue NAME as flaky in this run, with its
# command, its own block's failure lines and its own exit code (or "timed out
# after Ns"); a LOG with no "── …/NAME ──" header (a custom suite) gives the
# whole log's failure lines and the suite's RC.
_sb_polish_flaky_add() {
  local log="$1" n="$2" rc="$3" blk how="" p
  blk="$(mktemp "${TMPDIR:-/tmp}/sprintbias-block.XXXXXX")"
  _sb_runall_block "$log" "$n" > "$blk"
  if [ -s "$blk" ]; then
    how="$({ grep -F "script FAIL ($n) " "$blk" || true; } | head -1 \
      | sed -nE 's/.*\) exit=([0-9]+).*/\1/p; s/.*\) (timed out after [0-9]+s).*/\1/p')"
  else
    cp "$log" "$blk"
  fi
  p="$(_sb_runall_path "$log" "$n")"
  SB_FL_CMD+=("$(sprintbias_test_cmd "${p:-docs/tests/$n}")"); SB_FL_NAME+=("$n")
  SB_FL_RC+=("${how:-$rc}"); SB_FL_TAIL+=("$(sprintbias_tail_block "$blk")")
  rm -f "$blk"
}

# _sb_polish_flaky_file COUNT — file the run's queued flaky scripts (COUNT
# scripts failed in the run): one script → its own 'Flaky test:' bug; two or
# more → one 'Flaky suite run:' bug, since they failed together as one event.
_sb_polish_flaky_file() {
  local SB_RUN_FAILED="$1" i list="" how first
  [ "${#SB_FL_CMD[@]}" -gt 0 ] || return 0
  SB_RUNS=2 SB_FAILS=1
  if [ "${#SB_FL_CMD[@]}" -eq 1 ]; then
    SB_FAIL_RC="${SB_FL_RC[0]}"
    sprintbias_flaky_bug "${SB_FL_CMD[0]}" "polish" "${SB_FL_TAIL[0]}" || true
  else
    for i in "${!SB_FL_CMD[@]}"; do
      case "${SB_FL_RC[$i]}" in ''|*[!0-9]*) how="${SB_FL_RC[$i]:-failed}" ;; *) how="exited ${SB_FL_RC[$i]}" ;; esac
      first="$(printf '%s\n' "${SB_FL_TAIL[$i]}" | sed 's/^[[:space:]]*//' | grep -m1 . || true)"
      list="${list:+$list
}\`${SB_FL_CMD[$i]}\` · $how · ${first:-(output not kept)}"
    done
    sprintbias_flaky_run_bug "polish" "$list" || true
  fi
  for i in "${!SB_FL_NAME[@]}"; do
    echo "  ⚠ Flaky: ${SB_FL_NAME[$i]} failed in the suite, then passed alone (${SB_FLAKY_BUG:-no bug filed})"
  done
}

# _sb_polish_runall SUITE LOG RC SUMMARY — a log with the run-all summary:
# the exit code is the verdict (0 with nothing under Failed is green; any
# other exit, or a script under Failed, is red). Each script under Failed goes
# to the fix, else the log's failure lines; the scripts under Flaky file one
# flaky-test bug (_sb_polish_flaky_file); nothing reruns.
_sb_polish_runall() {
  local suite="$1" log="$2" rc="$3" sum="$4" k n p tests="" ran=0 nf=0 nr=0
  local SB_FL_CMD=() SB_FL_NAME=() SB_FL_RC=() SB_FL_TAIL=()
  while read -r k n; do
    case "$k" in failed) ran=$((ran + 1)) ;; flaky) ran=$((ran + 1)); _sb_polish_flaky_add "$log" "$n" 1 ;; esac
  done <<EOF
$sum
EOF
  _sb_polish_flaky_file "$ran"
  while read -r k n; do
    [ "$k" = failed ] || continue
    nf=$((nf + 1)); p="$(_sb_runall_path "$log" "$n")"
    [ -z "$p" ] || { tests="${tests:+$tests, }$p"; nr=$((nr + 1)); }
  done <<EOF
$sum
EOF
  # A script polish cannot find leaves the fix to rerun the whole suite.
  [ "$nr" -eq "$nf" ] || tests=""
  if [ "$nf" -eq 0 ] && [ "$rc" -eq 0 ]; then
    echo "  ✓ Suite green (exit 0, nothing under Failed)"; return 0
  fi
  SB_SUITE_RC=$rc; [ "$SB_SUITE_RC" -ne 0 ] || SB_SUITE_RC=1
  SB_SUITE_TESTS="${tests:-$(sprintbias_failing_tests "$suite" /dev/null)}"
  SB_SUITE_FAIL=""
  [ "$nf" -eq 0 ] || SB_SUITE_FAIL="$(LC_ALL=C awk '
    /^▸ Suite: [0-9]+ passed, [0-9]+ failed/ { buf = ""; sum = 1; on = 0; next }
    sum && /^  [^ ]/ { on = (index($0, "  Failed:") == 1) }
    sum && on { buf = buf "    " $0 "\n" }
    END { printf "%s", buf }' "$log")"
  [ -n "$SB_SUITE_FAIL" ] || SB_SUITE_FAIL="$(sprintbias_tail_block "$log")"
  echo "  ✗ Suite red (exit $rc). Output: $log"
}

# _sb_polish_suite LOG — the full suite once; its exit code is the verdict.
# A log with the run-all summary names its scripts (_sb_polish_runall). Another suite on red:
# each script its log names ('script FAIL (<name>)') reruns once, alone: a
# pass files a flaky-test bug, a second fail is real; a timed-out script is
# real with no rerun. Every named script passing counts green; a log with no
# names gets no rerun. The whole suite stops after TEST_TIMEOUT s: red, with
# 'test hung: <suite> (<N>m)' in SB_SUITE_FAIL. Sets SB_SUITE_RC (0 green or no suite), SB_SUITE_FAIL
# (the real failing lines), SB_SUITE_TESTS (their paths) and SB_SUITE_FILES
# (the files the output names, for routing: _sb_suite_files).
_sb_polish_suite() {
  local suite log="$1" rc tail p n cmd rl sum to real="" fail="" flaky=0 names
  local SB_FL_CMD=() SB_FL_NAME=() SB_FL_RC=() SB_FL_TAIL=()
  suite="$(sprintbias_suite_cmd)"
  SB_SUITE_RC=0; SB_SUITE_FAIL=""; SB_SUITE_TESTS=none; SB_SUITE_FILES=""
  if [ -z "$suite" ]; then echo "  Suite: none — $SB_NO_SUITE ($SB_NO_SUITE_HINT)"; return 0; fi
  if [ "$(sprintbias_suite_source)" = map ]; then
    echo "  Suite: $suite (from ${SPRINTBIAS_PROJECT_MAP:-docs/project.md}; set TEST_SUITE to keep it)"
  else echo "  Suite: $suite"; fi
  sprintbias_run_reruns "$suite" "$log" 0
  rc=$SB_RC
  [ "$rc" -eq 0 ] || SB_SUITE_FILES="$(_sb_suite_files "$log")"
  if [ -n "$SB_HUNG" ]; then
    # A hung suite is red with its cause and no reruns: the repair round gets the hang.
    SB_SUITE_RC=$rc; SB_SUITE_TESTS="$(sprintbias_failing_tests "$suite" "$log")"
    SB_SUITE_FAIL="      $SB_HUNG"$'\n'"$(sprintbias_tail_block "$log")"
    echo "  ✗ Suite red ($SB_HUNG). Output: $log"; return 0
  fi
  sum="$(_sb_runall_summary "$log" || true)"
  if [ -n "$sum" ]; then _sb_polish_runall "$suite" "$log" "$rc" "$sum"; return 0; fi
  [ "$rc" -eq 0 ] && { echo "  ✓ Suite green"; return 0; }
  tail="$(sprintbias_tail_block "$log")"
  names="$(sprintbias_failing_tests "" "$log" | tr ',' '\n' | sed 's/^ *//' | grep -v '^none$' || true)"
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    n="$(basename "$p")"
    to="$({ grep -m1 -F "script FAIL ($n) timed out after" "$log" || true; } | sed 's/^[[:space:]]*//')"
    if [ -n "$to" ]; then
      echo "  ✗ $n timed out in the suite; no rerun"
      real="${real:+$real, }$p"
      fail="${fail:+$fail
}      $to (no rerun)"
      continue
    fi
    cmd="$(sprintbias_test_cmd "$p")"; rl="${log%.log}-rerun-$n.log"
    echo "  ↻ $n failed; rerun alone: $cmd"
    sprintbias_run_reruns "$cmd" "$rl" 0
    if [ "$SB_RC" -eq 0 ]; then
      _sb_polish_flaky_add "$log" "$n" "$rc"
      flaky=$((flaky + 1))
    else
      real="${real:+$real, }$p"
      fail="${fail:+$fail
}      script FAIL ($n) again alone: $cmd
$(sprintbias_tail_block "$rl")"
    fi
  done <<EOF
$names
EOF
  _sb_polish_flaky_file "$(printf '%s\n' "$names" | grep -c . || true)"
  if [ "$flaky" -gt 0 ] && [ -z "$real" ]; then echo "  ✓ Suite green (every failed script passed alone)"; return 0; fi
  SB_SUITE_RC=$rc
  if [ -n "$real" ]; then
    SB_SUITE_FAIL="$fail"; SB_SUITE_TESTS="$real"
  else
    SB_SUITE_FAIL="$tail"; SB_SUITE_TESTS="$(sprintbias_failing_tests "$suite" "$log")"
  fi
  [ -n "$SB_SUITE_FAIL" ] || SB_SUITE_FAIL="\`$suite\` exited $rc with no output"
  echo "  ✗ Suite red (exit $rc). Output: $log"
}

# _sb_polish_file ID REPORT TITLE — file ONE task for a finding: on member ID
# (in review/), else on the scope's plan, else on the scope's first task.
_sb_polish_file() {
  local id="$1" rep="$2" title="$3"
  case " $SB_POLISH_IDS " in *" $id "*) ;; *) id="" ;; esac
  if [ -z "$id" ] && [ -n "$SB_POLISH_PLAN" ]; then
    SPRINTBIAS_FIX_FOUND_BY=agent sprintbias_file_fix_task "" "$rep" "$title" "$SB_POLISH_PLAN" "${4:-none}" >/dev/null || return 1
  else
    SPRINTBIAS_FIX_FOUND_BY=agent sprintbias_file_fix_task "${id:-${SB_POLISH_IDS%% *}}" "$rep" "$title" >/dev/null || return 1
  fi
  echo "    filed #$SPRINTBIAS_FIX_ID → $SPRINTBIAS_FIX_TASK"
  [ -z "${SPRINTBIAS_POLISH_FILED_LIST:-}" ] || echo "$SPRINTBIAS_FIX_TASK" >> "$SPRINTBIAS_POLISH_FILED_LIST"
  SB_POLISH_FILED=$((SB_POLISH_FILED + 1))
}

# _sb_polish_signoff FILE TEXT — TEXT as a check under FILE's ## Signoff
# (human), the section added before ## Notes (else at the end) when missing;
# a check already there is left as it is.
_sb_polish_signoff() {
  [ -f "$1" ] || return 0
  SB_T="$2" awk '
    BEGIN { t = ENVIRON["SB_T"] }
    { buf[NR] = $0; l = $0; sub(/^- \[[ xX]\] /, "", l); sub(/[[:space:]]+$/, "", l)
      if (sec && /^## /) sec = 0
      if (/^## Signoff \(human\)[[:space:]]*$/) { sec = 1; head = NR; at = NR }
      else if (sec && /^- \[[ xX]\] /) { at = NR; if (l == t) have = 1 }
      if (!head && !notes && /^## (Notes|References|Completed)[[:space:]]*$/) notes = NR }
    END {
      for (i = 1; i <= NR; i++) {
        if (!have && !head && i == notes) printf "## Signoff (human)\n\n- [ ] %s\n\n", t
        print buf[i]
        if (!have && head && i == at) { if (at == head) print ""; printf "- [ ] %s\n", t }
      }
      if (!have && !head && !notes) printf "\n## Signoff (human)\n\n- [ ] %s\n", t
    }' "$1" > "$1.tmp" && cat "$1.tmp" > "$1"
  rm -f "$1.tmp"
}

# _sb_polish_where ID — the task file of member ID, else the plan file.
_sb_polish_where() {
  case " $SB_POLISH_IDS " in *" $1 "*) sprintbias_task_path "$1" 2>/dev/null && return 0 ;; esac
  printf '%s' "$SB_POLISH_PLAN"
}

# _sb_polish_repair PROMPT LOG REPORT CMD — up to 2 repair rounds: an AI run
# on one open finding, then its test. 0 once the test passes (or the run
# reports it fixed when there is no test).
_sb_polish_repair() {
  local prompt="$1" log="$2" rep="$3" cmd="$4" round
  local SPRINTBIAS_SESSION_STEP=repair
  for round in 1 2; do
    echo "    ↻ repair round $round of 2"
    rm -f "$rep"
    _sprintbias_break_exec "$log.$round" "$(sprintbias_orient)

$prompt
Report file: $rep — write it last: fixed: <what> because <why>, or open: <why it still fails>." </dev/null >/dev/null 2>&1 || true
    if [ -n "$cmd" ]; then
      sprintbias_run_reruns "$cmd" "$log.rerun" 0
      [ "$SB_RC" -eq 0 ] && return 0
    else
      grep -q '^fixed:' "$rep" 2>/dev/null && return 0
    fi
  done
  return 1
}

# _sb_polish_snapshot DIR — a copy of every file sprintbias_tree_list code
# names, so a fix that never holds goes back. SB_POLISH_SNAP_OK=1 only when
# every file copied; a partial copy still reverts, but removes nothing.
_sb_polish_snapshot() {
  SB_POLISH_SNAP_OK=0
  local st
  mkdir -p "$1" || return 1
  # One tar pipe, not a cp per file: a missing file fails the copy and the
  # rest still land; -h copies a link's content, as cp -p did.
  sprintbias_tree_list code | tar -c -h --null -T - -f - 2>/dev/null | (cd "$1" && tar -x -p -f -) 2>/dev/null
  st="${PIPESTATUS[1]}${PIPESTATUS[2]}"
  [ "$st" = 00 ] && SB_POLISH_SNAP_OK=1
  [ "$SB_POLISH_SNAP_OK" = 1 ]
}

# _sb_polish_path PATH — PATH relative to the project; status 1 for a path a
# revert leaves alone: outside the project, or a task, plan, bug, tmp or
# id-counter path.
_sb_polish_path() {
  local p="${1#"$PWD"/}"
  while [ "${p#./}" != "$p" ]; do p="${p#./}"; done
  while case "$p" in *//*) true ;; *) false ;; esac; do p="${p%%//*}/${p#*//}"; done
  case "$p" in docs/tasks/*|docs/plans/*|docs/bugs/*|docs/tmp/*|docs/sprintbias.state|""|/*|..|../*|*/../*|*/./*) return 1 ;; esac
  printf '%s' "$p"
}

# _sb_polish_same A B — both absent, or both files with the same bytes and
# executable bit.
_sb_polish_same() {
  if [ -f "$1" ]; then
    [ -f "$2" ] && cmp -s "$1" "$2" || return 1
    { [ -x "$1" ] && [ -x "$2" ]; } || { [ ! -x "$1" ] && [ ! -x "$2" ]; }
  else [ ! -f "$2" ]; fi
}

# _sb_polish_restore PATH — undo one change to PATH: from SB_POLISH_SNAP (the
# copy before it) to SB_POLISH_END (the copy after it; the file as it is now
# when unset). Untouched since: the before copy comes back, or a file the
# change added is removed (absent from a whole copy, and named byte for byte
# by sprintbias_tree_list code now). Changed since: the change's diff is
# reversed on a scratch copy, hunks matched exactly, and the result written
# back. Status 2 with the reason in SB_POLISH_WHY when that cannot apply; the
# file is then kept as it is.
_sb_polish_restore() {
  local p s e w
  SB_POLISH_WHY=""
  [ -n "${SB_POLISH_SNAP:-}" ] && [ -d "$SB_POLISH_SNAP" ] || return 0
  p="$(_sb_polish_path "$1")" || return 0
  s="$SB_POLISH_SNAP/$p"; e="./$p"; [ -z "${SB_POLISH_END:-}" ] || e="$SB_POLISH_END/$p"
  _sb_polish_same "$s" "$e" && return 0
  if _sb_polish_same "$e" "./$p"; then
    if [ -f "$s" ]; then
      mkdir -p "$(dirname "./$p")" && cp -p "$s" "./$p" && echo "    reverted $p"
    elif [ "${SB_POLISH_SNAP_OK:-0}" = 1 ] && [ -f "./$p" ] \
      && sprintbias_tree_list code | { n=1; while IFS= read -r -d '' q; do [ "$q" = "$p" ] && n=0; done; exit "$n"; }; then
      rm -f -- "./$p" && echo "    removed $p (new in the reverted fix)"
    fi
    return 0
  fi
  if [ -f "$s" ] && [ -f "$e" ] && [ -f "./$p" ]; then
    w="$(mktemp -d "${TMPDIR:-/tmp}/sb-polish-undo.XXXXXX")"
    cp -p "./$p" "$w/f"
    if cmp -s "$s" "$e" || { diff -u "$s" "$e" > "$w/d"; (cd "$w" && patch -R -f -s -F 0 f < d) >/dev/null 2>&1; }; then
      if [ -x "$s" ] && [ ! -x "$e" ]; then chmod +x "$w/f"; elif [ ! -x "$s" ] && [ -x "$e" ]; then chmod -x "$w/f"; fi
      cp -p "$w/f" "./$p" && echo "    reverted $p (its own change; later edits kept)"
      rm -rf "$w"; return 0
    fi
    rm -rf "$w"
    SB_POLISH_WHY="its change to $p overlaps a later edit"
  else
    SB_POLISH_WHY="$p was added or deleted by it and changed again after"
  fi
  return 2
}

# _sb_polish_files FILES WHERE — a finding's paths, one per line: its files:
# field, else its task's member paths.
_sb_polish_files() {
  local f="$1"
  [ -n "$f" ] || { [ -f "$2" ] && f="$(sprintbias_member_paths "$2")"; }
  printf '%s' "$f" | tr ', `\t' '\n\n\n\n' | while IFS= read -r p || [ -n "$p" ]; do
    p="$(_sb_polish_path "$p")" && printf '%s\n' "$p"; done
  return 0
}

# _sb_polish_lane_ids N — the task ids of lane N ("#11 #12").
_sb_polish_lane_ids() { cat "$SB_POLISH_COPIES/lane-$1/ids" 2>/dev/null; }

# _sb_polish_undo PATHS — reverse lane SB_POLISH_LANE's change to each path
# (its start copy to its end copy). A path another lane changed while this
# one ran (its copies differ, and its tasks or its report name the path), or
# whose reverse does not apply, is kept; SB_POLISH_KEPT gathers
# why, SB_POLISH_OTHERS those lanes' task ids, SB_POLISH_REVERTED the count
# reverted here, and SB_POLISH_UNDONE every path reverted in the lane.
_sb_polish_undo() {
  local d="$SB_POLISH_COPIES/lane-$SB_POLISH_LANE" p m md hit rc
  SB_POLISH_KEPT=""; SB_POLISH_OTHERS=""; SB_POLISH_REVERTED=0
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    if [ ! -f "$d/end.ok" ]; then
      SB_POLISH_KEPT="$SB_POLISH_KEPT; the lane's end copy of $p is incomplete"; continue
    fi
    hit=""
    for m in $(cat "$d/overlap" 2>/dev/null); do
      md="$SB_POLISH_COPIES/lane-$m"
      _sb_polish_same "$md/start/$p" "$md/end/$p" || ! grep -qxF -- "$p" "$md/names" 2>/dev/null \
        || hit="$hit $(_sb_polish_lane_ids "$m")"
    done
    if [ -n "$hit" ]; then
      echo "    kept $p: the lane of$hit changed it while this lane ran"
      SB_POLISH_KEPT="$SB_POLISH_KEPT; the lane of$hit changed $p while this lane ran"
      SB_POLISH_OTHERS="$SB_POLISH_OTHERS$hit"; continue
    fi
    rc=0
    SB_POLISH_SNAP="$d/start" SB_POLISH_END="$d/end" \
      SB_POLISH_SNAP_OK="$([ -f "$d/start.ok" ] && echo 1 || echo 0)" _sb_polish_restore "$p" || rc=$?
    if [ "$rc" -eq 2 ]; then
      for m in "$SB_POLISH_COPIES"/lane-*; do
        [ "$m" = "$d" ] || _sb_polish_same "$m/start/$p" "$m/end/$p" || hit="$hit $(cat "$m/ids" 2>/dev/null)"
      done
      echo "    kept $p: $SB_POLISH_WHY"
      SB_POLISH_KEPT="$SB_POLISH_KEPT; $SB_POLISH_WHY${hit:+ (the lane of$hit)}"
      SB_POLISH_OTHERS="$SB_POLISH_OTHERS$hit"
    else
      SB_POLISH_UNDONE="$SB_POLISH_UNDONE$p
"; SB_POLISH_REVERTED=$((SB_POLISH_REVERTED + 1))
    fi
  done
  SB_POLISH_KEPT="${SB_POLISH_KEPT#; }"
  return 0
}

# _sb_polish_undone FILES WHERE — 0 when one of the finding's paths was
# reverted already in this lane.
_sb_polish_undone() {
  local p
  [ -n "${SB_POLISH_UNDONE:-}" ] || return 1
  while IFS= read -r p; do
    [ -n "$p" ] && printf '%s' "$SB_POLISH_UNDONE" | grep -qxF -- "$p" && return 0
  done <<<"$(_sb_polish_files "$1" "$2")"
  return 1
}

# _sb_polish_finding KIND ID TEXT CMD FILES — settle one report line.
_sb_polish_finding() {
  local kind="$1" id="$2" text="$3" cmd="$4" files="$5" where why p paths fix note line also=""
  where="$(_sb_polish_where "$id")"
  if [ "$kind" = person ]; then
    # The step joins the person's checks: the task's (else the plan's) Signoff
    # (human), gathered into the plan's one human test. Nothing waits on it.
    echo "  ▸ for the person: $text"
    _sb_polish_signoff "$where" "$text"
    [ -z "$SB_POLISH_PLAN" ] || sprintbias_plan_ensure_human_test "$SB_POLISH_PLAN" >/dev/null 2>&1 || true
    return 0
  fi
  if [ "$kind" = fixed ]; then
    # A fix whose file went back with a failed finding of its lane is gone too.
    if _sb_polish_undone "$files" "$where"; then
      echo "  ↺ undone with its lane's reverted change${id:+ #$id}: $text"
      return 0
    fi
    if [ -n "$cmd" ]; then sprintbias_run_reruns "$cmd" "$SB_POLISH_LOG.rerun" 0; else SB_RC=0; fi
    if [ "$SB_RC" -eq 0 ]; then
      why="${text#* because }"; [ "$why" = "$text" ] && why="polish found it" || text="${text%% because *}"
      sprintbias_polish_decided "$where" "fixed $text, because $why"
      echo "  ✓ fixed${id:+ #$id}: $text"
      SB_POLISH_FIXED=$((SB_POLISH_FIXED + 1))
      return 0
    fi
    text="$text (its test still fails: $cmd)"
  fi
  if [ "$SB_POLISH_SAFE" -eq 1 ] || [ "$(sprintbias_ai_mode)" = emit ]; then
    echo "  ▸ open${id:+ #$id}: $text"
    [ -z "${SB_POLISH_DEFER:-}" ] || printf '%s %s\n' "$files" "$cmd" >> "$SB_POLISH_DEFER.filed"
    _sb_polish_file "$id" "- $text${cmd:+ — fails: \`$cmd\`}" "Fix${id:+ #$id}: $(printf '%s' "$text" | cut -c1-60)" || true
    return 0
  fi
  echo "  ▸ open${id:+ #$id}: $text"
  # The finding's files before its repair rounds (they run one at a time), so
  # a failed repair goes back exactly.
  [ -n "$files" ] || { [ -f "$where" ] && files="$(sprintbias_member_paths "$where")"; }
  paths="$(_sb_polish_files "$files" "$where")"
  fix="$SB_POLISH_COPIES/fix"; rm -rf "$fix"; mkdir -p "$fix"
  while IFS= read -r p; do
    [ -n "$p" ] && [ -f "./$p" ] && mkdir -p "$fix/$(dirname "./$p")" && cp -p "./$p" "$fix/$p"
  done <<<"$paths"
  if _sb_polish_repair "One finding from the polish pass of $SB_POLISH_LABEL is still open.
Task file: $where
Finding: $text${cmd:+
Its test: $cmd}
Fix the code so it holds and run the test; your fixed: line becomes the task's
- Decided: line." "$SB_POLISH_LOG.fix" "$SB_POLISH_LOG.fix.report" "$cmd"; then
    why="$(sed -nE 's/^fixed:[[:space:]]*//p' "$SB_POLISH_LOG.fix.report" 2>/dev/null | head -1)"
    why="${why#* because }"; [ -n "$why" ] || why="a repair round fixed it and its test passes"
    sprintbias_polish_decided "$where" "fixed $text, because $why"
    echo "  ✓ fixed on repair${id:+ #$id}: $text"
    SB_POLISH_FIXED=$((SB_POLISH_FIXED + 1))
    return 0
  fi
  # Still failing: the repair rounds' change goes back, then this lane's own
  # change to the finding's files (another lane's fix in them stays); one task.
  while IFS= read -r p; do
    [ -n "$p" ] && SB_POLISH_SNAP="$fix" SB_POLISH_END="" SB_POLISH_SNAP_OK=1 _sb_polish_restore "$p" >/dev/null || true
  done <<<"$paths"
  rm -rf "$fix"
  _sb_polish_undo <<<"$paths"
  # A fixed finding of this lane in a reverted file went back with it.
  while IFS= read -r line; do
    [ "${line%% *}" = fixed ] || continue
    _sb_polish_undone "$(_sb_polish_field "$line" files)" "$(_sb_polish_where "$(printf '%s' "$line" | sed -nE 's/^[a-z]+ #?([0-9]+):.*/\1/p')")" \
      && also="$also; $(_sb_polish_text "$line")"
  done < "${SB_POLISH_REP:-/dev/null}"
  if [ -n "$SB_POLISH_KEPT" ]; then
    note="kept, could not be undone cleanly: $SB_POLISH_KEPT; this finding's lane: ${SB_POLISH_LANE_IDS:-none}"
    [ -z "$SB_POLISH_OTHERS" ] || note="$note; the other lane: $(printf '%s\n' $SB_POLISH_OTHERS | sort -u | tr '\n' ' ' | sed 's/ $//')"
    [ "$SB_POLISH_REVERTED" -eq 0 ] || note="its lane's change to the other files was reverted; $note"
  else
    note="its lane's change was reverted"
  fi
  [ -z "$also" ] || note="$note; this also undid the lane's fix: ${also#; }"
  [ -z "${SB_POLISH_DEFER:-}" ] || printf '%s %s\n' "$files" "$cmd" >> "$SB_POLISH_DEFER.filed"
  _sb_polish_file "$id" "- $text${cmd:+ — fails: \`$cmd\`} (still failing after 2 repair rounds; $note)" \
    "Fix${id:+ #$id}: $(printf '%s' "$text" | cut -c1-60)" || true
}

# _sb_polish_route LANES LINES_FILE FILE… — the number of the lane (1-based,
# "IDX IDX…<TAB>AREA" per line) whose task files the lines name
# (sprintbias_member_hit); 1, the shared lane, when none does.
_sb_polish_route() {
  local lanes="$1" lines="$2" lane area k f n=0
  shift 2
  while IFS="$(printf '\t')" read -r lane area; do
    [ -n "$lane" ] || continue; n=$((n + 1))
    for k in $lane; do eval "f=\${$((k + 1))}"; sprintbias_member_hit "$f" "$lines" && { echo "$n"; return 0; }; done
  done <<<"$lanes"
  echo 1
}

# sprintbias_polish_pass LABEL PLAN_FILE|"" JOBS SAFE FILE… — the pass over one
# scope (see the header). Returns 0 when it ends green with nothing left to
# build, 1 otherwise, 3 when a live work run holds a member (nothing ran).
sprintbias_polish_pass() {
  local label="$1" plan="$2" jobs="${3:-1}" safe="${4:-0}" key lanes lane area k n=0 brk f id
  local tmp pids=() held=() lanepids=() slot rep fail line kind cmd files l fp before after out="" ann ld sweep
  local at="${SPRINTBIAS_TODAY:-$(date +%Y-%m-%d)}"
  local SPRINTBIAS_SESSION_STEP="polish lane"
  shift 4
  [ $# -gt 0 ] || return 0
  SB_POLISH_LABEL="$label"; SB_POLISH_PLAN="$plan"; SB_POLISH_SAFE="$safe"
  SB_POLISH_FIXED=0; SB_POLISH_FILED=0; SB_POLISH_IDS=""
  for f in "$@"; do SB_POLISH_IDS="$SB_POLISH_IDS$(task_id "$f") "; done
  for f in "$@"; do
    sprintbias_run_live "$(basename "$f")" || continue
    echo "  Held — #$(task_id "$f") is still in a live work run. Nothing ran; polish runs once it ends."
    return 3
  done
  key="$(sprintbias_polish_key "$plan")"
  mkdir -p docs/tmp
  SB_POLISH_LOG="docs/tmp/polish-$key"
  rm -f "docs/tmp/polish-$key.pass"
  echo "▸ Polish $label: $# task(s)$([ "$safe" -eq 1 ] && echo " (--safe: report, change nothing)")"
  # Inside a work run the suite waits for the run's end (sprintbias_polish_finish).
  SB_SUITE_RC=0; SB_SUITE_FAIL=""; SB_SUITE_TESTS=none
  [ -n "${SB_POLISH_DEFER:-}" ] || _sb_polish_suite "$SB_POLISH_LOG-suite.log"
  # Each lane copies the tree as it starts and as it ends, so a fix that never
  # holds undoes only its own lane's change.
  SB_POLISH_COPIES="$(mktemp -d "${TMPDIR:-/tmp}/sb-polish.XXXXXX")"
  brk=0; sprintbias_break_on && brk=1
  lanes=$(sprintbias_break_areas "$@")
  tmp="$(mktemp -d "${TMPDIR:-/tmp}/sb-polish-rc.XXXXXX")"
  printf '%s\n%s\n' "$SB_SUITE_FAIL" "${SB_SUITE_FILES:-}" > "$tmp/fail"
  ann=1; [ -z "$SB_SUITE_FAIL" ] || ann=$(_sb_polish_route "$lanes" "$tmp/fail" "$@")
  n=0
  before=$(sprintbias_tree_fingerprint "" code)
  while IFS="$(printf '\t')" read -r lane area; do
    [ -n "$lane" ] || continue
    n=$((n + 1)); rep="$SB_POLISH_LOG-lane-$n.report"
    local lf=(); for k in $lane; do eval "lf+=(\"\${$((k + 1))}\")"; done
    fail=""; [ "$n" -eq "$ann" ] && [ -z "${SB_POLISH_SUITE_FILED:-}" ] && fail="$SB_SUITE_FAIL"
    if [ "$(sprintbias_ai_mode)" = emit ]; then
      [ -f "$rep" ] && continue
      sprintbias_run -p "$(sprintbias_orient)

$(sprintbias_polish_rule "$label" "$area" "$rep" "$safe" "$brk" "$fail" "${lf[@]}")

When the report is written, run ./sprint.sh polish again to record it."
      out=emit; continue
    fi
    rm -f "$rep"
    # The lanes still running overlap this one (each lane's window ends after its end copy).
    ld="$SB_POLISH_COPIES/lane-$n"; mkdir -p "$ld"
    for k in $lane; do eval "f=\${$((k + 1))}"; printf '#%s ' "$(task_id "$f")"; done | sed 's/ $//' > "$ld/ids"
    for k in $lane; do eval "f=\${$((k + 1))}"; _sb_polish_files "" "$f"; done > "$ld/names"
    for k in ${lanepids[@]+"${lanepids[@]}"}; do
      kill -0 "${k#*:}" 2>/dev/null || continue
      echo "${k%%:*}" >> "$ld/overlap"; echo "$n" >> "$SB_POLISH_COPIES/lane-${k%%:*}/overlap"
    done
    slot=$(sprintbias_lane_slot "$jobs" ${held[@]+"${held[@]}"})
    ( if [ -n "$slot" ]; then export SPRINTBIAS_SLOT="$slot"; else unset SPRINTBIAS_SLOT; fi
      [ "$safe" -eq 1 ] || { _sb_polish_snapshot "$ld/start" && : > "$ld/start.ok"; }
      rc=0; _sprintbias_break_exec "$SB_POLISH_LOG-lane-$n.log" "$(sprintbias_orient)

$(sprintbias_polish_rule "$label" "$area" "$rep" "$safe" "$brk" "$fail" "${lf[@]}")" </dev/null >/dev/null 2>&1 || rc=$?
      [ "$safe" -eq 1 ] || { _sb_polish_snapshot "$ld/end" && : > "$ld/end.ok"; }
      while IFS= read -r l; do _sb_polish_files "$(_sb_polish_field "$l" files)" ""; done < "$rep" >> "$ld/names" 2>/dev/null
      echo "$rc" > "$tmp/$n" ) &
    pids+=("$!"); held+=("$!:$slot"); lanepids+=("$n:$!")
    while :; do
      l=0; for k in "${pids[@]}"; do kill -0 "$k" 2>/dev/null && l=$((l + 1)); done
      [ "$l" -lt "$jobs" ] && break
      sleep 0.2
    done
  done <<<"$lanes"
  [ "$out" = emit ] && { rm -rf "$tmp" "$SB_POLISH_COPIES"; return 1; }
  wait
  # Settle each lane's findings, one at a time (repairs run in turn).
  n=0; local _ann_filed=0 _ann_id=""
  while IFS="$(printf '\t')" read -r lane area; do
    [ -n "$lane" ] || continue
    n=$((n + 1)); rep="$SB_POLISH_LOG-lane-$n.report"
    if [ ! -f "$rep" ]; then
      echo "  ⚠ $area: the lane did not finish (log: $SB_POLISH_LOG-lane-$n.log)"
      out="$out- $area: did not finish
"; continue
    fi
    local f0=$SB_POLISH_FIXED f1=$SB_POLISH_FILED
    [ "$safe" -eq 1 ] || [ -f "$SB_POLISH_COPIES/lane-$n/start.ok" ] \
      || echo "  ⚠ $area: some files could not be copied; a failed fix is reverted, but files it added stay."
    SB_POLISH_LANE="$n"; SB_POLISH_LANE_IDS="$(_sb_polish_lane_ids "$n")"; SB_POLISH_REP="$rep"; SB_POLISH_UNDONE=""
    # Open findings first, so a fix in a file their revert takes back is not recorded as fixed.
    for sweep in open fixed; do
      while IFS= read -r line; do
        kind="${line%% *}"
        case "$sweep:$kind" in open:open|open:person|fixed:fixed) ;; *) continue ;; esac
        id="$(printf '%s' "$line" | sed -nE 's/^[a-z]+ #?([0-9]+):.*/\1/p')"
        cmd="$(_sb_polish_field "$line" test)"; files="$(_sb_polish_field "$line" files)"
        _sb_polish_finding "$kind" "$id" "$(_sb_polish_text "$line")" "$cmd" "$files"
      done < "$rep"
    done
    for k in $lane; do
      eval "f=\${$((k + 1))}"
      [ -n "$(sprintbias_break_line "$f")" ] || [ "$brk" -eq 0 ] \
        || printf '\n**Breaker**: %s cases tried · polish\n' "$(sed -nE 's/^cases:[[:space:]]*([0-9]+).*/\1/p' "$rep" | head -1)" >> "$f"
    done
    [ "$n" -eq "$ann" ] && _ann_filed=$((SB_POLISH_FILED - f1)) && _ann_id="#${SPRINTBIAS_FIX_ID:-}"
    out="$out- $area: $((SB_POLISH_FIXED - f0)) fixed · $((SB_POLISH_FILED - f1)) filed
"
    rm -f "$rep"
  done <<<"$lanes"
  rm -rf "$tmp"
  if [ -n "${SB_POLISH_DEFER:-}" ]; then
    rm -rf "$SB_POLISH_COPIES"
    _sb_polish_mark "$@"
    [ -n "$plan" ] && _sb_polish_section "$plan" "$at" "$out- suite: $SB_POLISH_PENDING
"
    echo "  Polish $label: $SB_POLISH_FIXED fixed · $SB_POLISH_FILED filed · suite once at the end of the run"
    printf '%s|%s|%s|%s\n' "$key" "$plan" "$SB_POLISH_FILED" "$*" >> "$SB_POLISH_DEFER"
    [ "$SB_POLISH_FILED" -eq 0 ]; return
  fi
  after=$(sprintbias_tree_fingerprint "" code)
  # The suite again once the lanes changed code; still red: repair rounds,
  # then one task for the whole failure (one per polish run).
  { [ -z "$before" ] || [ "$before" != "$after" ]; } && _sb_polish_suite "$SB_POLISH_LOG-suite.log"
  if [ "$SB_SUITE_RC" -ne 0 ] && [ "$_ann_filed" -eq 0 ] && [ -z "${SB_POLISH_SUITE_FILED:-}" ]; then
    if [ "$safe" -eq 0 ] && _sb_polish_repair "The full suite fails after the polish pass of $SB_POLISH_LABEL.
Task files: $*
Its failing output:
$SB_SUITE_FAIL
Fix the cause and run the suite: $(sprintbias_suite_cmd). Add under the task's ### Decided: - Decided: fixed <what>, because <why>." \
        "$SB_POLISH_LOG.suite" "$SB_POLISH_LOG.suite.report" "$(sprintbias_suite_cmd)"; then
      SB_SUITE_RC=0; SB_POLISH_FIXED=$((SB_POLISH_FIXED + 1)); echo "  ✓ Suite green after repair"
    fi
    if [ "$SB_SUITE_RC" -ne 0 ]; then
      _sb_polish_file "" "Full suite \`$(sprintbias_suite_cmd)\` fails after polish:
$(printf '%s\n' "$SB_SUITE_FAIL" | sed 's/^/> /')" "Fix ${plan:+plan $(sprintbias_plan_file_id "$plan"): }full suite fails after polish" \
        "$SB_SUITE_TESTS" \
        && SB_POLISH_SUITE_FILED="#$SPRINTBIAS_FIX_ID" || true
    fi
  elif [ "$SB_SUITE_RC" -ne 0 ]; then
    # One task per finding: the failure is filed already, in this scope or an earlier one.
    [ "$_ann_filed" -gt 0 ] && SB_POLISH_SUITE_FILED="${SB_POLISH_SUITE_FILED:-$_ann_id}"
    echo "  The suite failure is filed already (${SB_POLISH_SUITE_FILED})."
    [ "$_ann_filed" -gt 0 ] || SB_POLISH_FILED=$((SB_POLISH_FILED + 1))
  fi
  rm -rf "$SB_POLISH_COPIES"
  _sb_polish_mark "$@"
  local state="suite red"; [ "$SB_SUITE_RC" -eq 0 ] && state="suite green"
  [ -n "$(sprintbias_suite_cmd)" ] || state="$SB_NO_SUITE"
  [ -n "$plan" ] && _sb_polish_section "$plan" "$at" "$out- suite: ${state#suite }
"
  echo "  Polish $label: $SB_POLISH_FIXED fixed · $SB_POLISH_FILED filed · $state"
  [ "$SB_SUITE_RC" -eq 0 ] && [ "$SB_POLISH_FILED" -eq 0 ] || return 1
  fp=$(sprintbias_tree_fingerprint "$(sprintbias_suite_cmd)" code)
  printf '%s %s%s\n' "${fp:--}" "$at" "$(_sb_nosuite_mark)" > "docs/tmp/polish-$key.pass"
  return 0
}

# _sb_polish_mark FILE… — each task's **Polished**: line from this pass's counts.
_sb_polish_mark() {
  local f
  for f in "$@"; do
    [ -f "$f" ] && _sprintbias_set_polished "$f" "$at · $SB_POLISH_FIXED fixed · $SB_POLISH_FILED filed$([ -n "$(sprintbias_suite_cmd)" ] || echo " · $SB_NO_SUITE")"
  done
  return 0
}

# _sb_nosuite_mark — " nosuite" for a pass stamp when no full suite ran, else nothing.
_sb_nosuite_mark() { [ -n "$(sprintbias_suite_cmd)" ] || printf ' nosuite'; }

# sprintbias_polish_suite_note KEY — how a fresh stamp reads in work's sign-off
# list and ship plan:N: "suite green", or "no full suite ran (set TEST_SUITE …)".
sprintbias_polish_suite_note() {
  local l=""
  read -r l < "docs/tmp/polish-$1.pass" 2>/dev/null || true
  if [ "${l% nosuite}" != "$l" ]; then printf '%s (%s)' "$SB_NO_SUITE" "$SB_NO_SUITE_HINT"; else printf 'suite green'; fi
}

SB_POLISH_PENDING="once at the end of the work run"

# _sb_polish_filed_already FAIL_FILE LIST — 0 when the failing output names a
# file or test of a finding this run filed (LIST.filed): one task per failure.
_sb_polish_filed_already() {
  local t b
  [ -s "$2.filed" ] || return 1
  for t in $(tr ',`|' '   ' < "$2.filed"); do
    t="${t#"$PWD"/}"; b="${t##*/}"
    case "$t" in */*|*.*) ;; *) continue ;; esac
    # A whole file name: lib.sh never matches polish-lib.sh.
    b="$(printf '%s' "$b" | sed 's/[][\.*^$()+?{}|]/\\&/g')"
    [ "${#b}" -ge 4 ] && grep -qE -- "(^|[^A-Za-z0-9._-])$b([^A-Za-z0-9_-]|$)" "$1" && return 0
  done
  return 1
}

# sprintbias_polish_finish LIST SAFE — the one full suite of a work run, after
# every scope's pass (each wrote one LIST line: KEY|PLAN_FILE|FILED|FILE…). Red: the failing scripts go to repair, each to the polished task
# whose files they name (sprintbias_member_hit), else to one shared repair;
# each round reruns only those scripts, then the suite runs once more. Still
# red: one task, unless a finding this run filed already names the failure.
# Green: each scope that filed nothing is stamped from this suite run's
# fingerprint. Returns 0 when green.
sprintbias_polish_finish() {
  local list="$1" safe="${2:-0}" key plan filed files f t log tmp all="" routes tgt tests cmd ok=1 why state fp
  local at="${SPRINTBIAS_TODAY:-$(date +%Y-%m-%d)}" tab
  tab="$(printf '\t')"
  [ -s "$list" ] || return 0
  log="docs/tmp/polish-run-suite.log"
  echo "▸ Full suite, once for the run"
  _sb_polish_suite "$log"
  if [ "$SB_SUITE_RC" -ne 0 ]; then
    tmp="$(mktemp "${TMPDIR:-/tmp}/sb-polish-fail.XXXXXX")"
    printf '%s\n' "$SB_SUITE_FAIL" > "$tmp"
    while IFS="|" read -r key plan filed files; do all="$all $files"; done < "$list"
    if _sb_polish_filed_already "$tmp" "$list"; then
      echo "  The suite failure is filed already (a polish finding names it)."
    elif [ "$safe" -eq 0 ]; then
      # Each failing script to the task whose files it names: TARGET<TAB>SCRIPT
      # ("-" for no task, or no script named).
      routes=""
      for t in $(printf '%s' "$SB_SUITE_TESTS" | tr ',' ' '); do
        [ "$t" = none ] && t=""
        tgt=-
        if [ -n "$t" ]; then
          { printf '%s\n' "$t"; grep -F -- "${t##*/}" "$tmp" || true; } > "$tmp.hit"
        else
          printf '%s\n' "${SB_SUITE_FILES:-}" > "$tmp.hit"
        fi
        [ -s "$tmp.hit" ] && for f in $all; do [ -f "$f" ] && sprintbias_member_hit "$f" "$tmp.hit" && { tgt="$f"; break; }; done
        routes="$routes$tgt$tab${t:--}
"
      done
      [ -n "$routes" ] || routes="-$tab-
"
      for tgt in $(printf '%s' "$routes" | cut -f1 | awk '!seen[$0]++'); do
        tests="$(printf '%s' "$routes" | awk -F"$tab" -v k="$tgt" '$1 == k && $2 != "-" { print $2 }')"
        cmd=""; for t in $tests; do cmd="${cmd:+$cmd && }$(sprintbias_test_cmd "$t")"; done
        [ -n "$cmd" ] || cmd="$(sprintbias_suite_cmd)"
        echo "  ▸ repair: $cmd$([ "$tgt" = - ] || echo " (#$(task_id "$tgt"))")"
        if _sb_polish_repair "The full suite fails after the polish pass of this work run.
$([ "$tgt" = - ] && echo "Task files:$all" || echo "Task file: $tgt")
Its failing output:
$SB_SUITE_FAIL
Fix the cause and run: $cmd$([ "$tgt" = - ] && echo "
Add under the task's ### Decided: - Decided: fixed <what>, because <why>.")" \
            "docs/tmp/polish-run.suite" "docs/tmp/polish-run.suite.report" "$cmd"; then
          if [ "$tgt" != - ]; then
            why="$(sed -nE 's/^fixed:[[:space:]]*//p' docs/tmp/polish-run.suite.report 2>/dev/null | head -1)"
            why="${why#* because }"
            sprintbias_polish_decided "$tgt" "fixed the suite failure in $(printf '%s' "$tests" | tr '\n' ' ' | sed 's/ $//'), because ${why:-a repair round fixed it and its scripts pass}"
          fi
          echo "  ✓ fixed on repair: $cmd"
        else ok=0; fi
      done
      if [ "$ok" -eq 1 ]; then
        # A repair that reran the whole suite proved it; else the suite once more.
        if [ "$SB_SUITE_TESTS" = none ]; then SB_SUITE_RC=0; echo "  ✓ Suite green after repair"
        else _sb_polish_suite "$log"; fi
      fi
    fi
    if [ "$SB_SUITE_RC" -ne 0 ] && ! _sb_polish_filed_already "$tmp" "$list"; then
      # Still red: one task for the whole failure, on the first polished plan
      # (else its first task).
      IFS="|" read -r key plan filed files < "$list"
      SB_POLISH_PLAN="$plan"; SB_POLISH_IDS=""; SB_POLISH_FILED=0
      for f in $files; do SB_POLISH_IDS="$SB_POLISH_IDS$(task_id "$f") "; done
      _sb_polish_file "" "Full suite \`$(sprintbias_suite_cmd)\` fails after polish:
$(printf '%s\n' "$SB_SUITE_FAIL" | sed 's/^/> /')" "Fix ${plan:+plan $(sprintbias_plan_file_id "$plan"): }full suite fails after polish" \
        "$SB_SUITE_TESTS" || true
    fi
    rm -f "$tmp" "$tmp.hit"
  fi
  state=red; [ "$SB_SUITE_RC" -eq 0 ] && state=green
  local word="$state" nos=""
  [ -n "$(sprintbias_suite_cmd)" ] || { word="$SB_NO_SUITE"; nos=" nosuite"; }
  fp=""; [ "$state" = green ] && fp=$(sprintbias_tree_fingerprint "$(sprintbias_suite_cmd)" code)
  while IFS="|" read -r key plan filed files; do
    [ -n "$key" ] || continue
    if [ -n "$plan" ] && [ -f "$plan" ]; then
      SB_FROM="- suite: $SB_POLISH_PENDING" SB_TO="- suite: $word" python3 - "$plan" <<'PYEOF' || true
import os, sys
p = sys.argv[1]; t = open(p).read()
open(p, "w").write(t.replace(os.environ["SB_FROM"], os.environ["SB_TO"], 1))
PYEOF
    fi
    [ "$state" = green ] && [ "$filed" = 0 ] || continue
    printf '%s %s%s\n' "${fp:--}" "$at" "$nos" > "docs/tmp/polish-$key.pass"
  done < "$list"
  if [ -n "$nos" ]; then echo "  No full suite ran at the end of the run ($SB_NO_SUITE_HINT)"
  else echo "  Suite $state at the end of the run"; fi
  [ "$state" = green ]
}

# _sprintbias_set_polished FILE TEXT — the task's **Polished**: line, rewritten.
_sprintbias_set_polished() {
  grep -v '^\*\*Polished\*\*:' "$1" > "$1.tmp" && printf '\n**Polished**: %s\n' "$2" >> "$1.tmp" && mv "$1.tmp" "$1"
}

# _sb_polish_section PLAN_FILE DATE LINES — the plan's ## Polish section, in
# place of any earlier one (else at the end).
_sb_polish_section() {
  SB_BODY="$3" SB_DATE="$2" python3 - "$1" <<'PYEOF' || true
import os, re, sys
p = sys.argv[1]
text = open(p).read()
body = "## Polish\n\nPolished " + os.environ["SB_DATE"] + ", one fixing run per area.\n\n" + os.environ["SB_BODY"].rstrip("\n") + "\n"
m = re.search(r"^## Polish[ \t]*\n.*?(?=^## |\Z)", text, re.M | re.S)
if m:
    rest = text[m.end():]
    text = text[:m.start()] + body + ("\n" if rest else "") + rest
else:
    text = text.rstrip("\n") + "\n\n" + body
open(p, "w").write(text)
PYEOF
}
