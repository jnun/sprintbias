#!/usr/bin/env bash
# polish-lib.sh — the polish pass, sourced by polish.sh and ship.sh (which
# reads only its stamp). Not a command. See: ./sprint.sh help polish
#
# One polish pass over a scope (a plan, or the landed tasks in no plan), run
# once no worker is live: the full suite, then one fixing run per lane (tasks
# that share a code file share a lane), then the suite again. Each lane audits
# the change, breaks it and fixes the suite failures it owns, in place; each
# fix re-runs its test and becomes a "- Decided: fixed …" line in its task. A
# finding still failing after 2 repair rounds is reverted and filed as one
# task; a person's step joins its task's Signoff (human), and so the plan's
# human test. --safe changes no code and files
# each finding instead. A green pass stamps docs/tmp/polish-<scope>.pass with
# the code fingerprint; ship plan:N signs off only on that stamp.

# sprintbias_suite_cmd — the TEST_SUITE command as a shell runs it: a CR from a
# Windows editor and one pair of quotes around the whole value dropped.
sprintbias_suite_cmd() {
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
# paths (full path, or a basename of 4+ characters).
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
_sb_polish_field() { printf '%s' "$1" | sed -nE "s/.*\\| *$2:[[:space:]]*([^|]*).*/\\1/p" | sed -E 's/[[:space:]]+$//; s/^`(.*)`$/\1/'; }
# _sb_polish_text LINE — a report line's finding, its kind, id and fields cut.
_sb_polish_text() { printf '%s' "$1" | sed -E 's/^[a-z]+ #?[^:]*:[[:space:]]*//; s/[[:space:]]*\|.*$//'; }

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

# _sb_polish_suite LOG — the full suite once. On red, each script its log
# names ('script FAIL (<name>)') reruns once, alone: a pass files a flaky-test
# bug, a second fail is real. Every named script passing counts green; a log
# with no names gets no rerun. Sets SB_SUITE_RC (0 green or no suite),
# SB_SUITE_FAIL (the real failing lines) and SB_SUITE_TESTS (their paths).
_sb_polish_suite() {
  local suite log="$1" rc tail p cmd rl real="" fail="" flaky=0
  suite="$(sprintbias_suite_cmd)"
  SB_SUITE_RC=0; SB_SUITE_FAIL=""; SB_SUITE_TESTS=none
  if [ -z "$suite" ]; then echo "  Suite: none (TEST_SUITE is empty in docs/sprintbias.conf)"; return 0; fi
  echo "  Suite: $suite"
  sprintbias_run_reruns "$suite" "$log" 0
  rc=$SB_RC
  [ "$rc" -eq 0 ] && { echo "  ✓ Suite green"; return 0; }
  tail="$(sprintbias_tail_block "$log")"
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    cmd="$(sprintbias_test_cmd "$p")"; rl="${log%.log}-rerun-$(basename "$p").log"
    echo "  ↻ $(basename "$p") failed; rerun alone: $cmd"
    sprintbias_run_reruns "$cmd" "$rl" 0
    if [ "$SB_RC" -eq 0 ]; then
      SB_RUNS=2 SB_FAILS=1 SB_FAIL_RC=$rc
      sprintbias_flaky_bug "$cmd" "polish" "$tail" || true
      echo "  ⚠ Flaky: $(basename "$p") failed in the suite, then passed alone (${SB_FLAKY_BUG:-no bug filed})"
      flaky=$((flaky + 1))
    else
      real="${real:+$real, }$p"
      fail="${fail:+$fail
}      script FAIL ($(basename "$p")) again alone: $cmd
$(sprintbias_tail_block "$rl")"
    fi
  done <<EOF
$(sprintbias_failing_tests "" "$log" | tr ',' '\n' | sed 's/^ *//' | grep -v '^none$')
EOF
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
    sprintbias_file_fix_task "" "$rep" "$title" "$SB_POLISH_PLAN" "${4:-none}" >/dev/null || return 1
  else
    sprintbias_file_fix_task "${id:-${SB_POLISH_IDS%% *}}" "$rep" "$title" >/dev/null || return 1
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
  sprintbias_tree_list code | {
    bad=0
    while IFS= read -r -d '' p; do
      mkdir -p "$1/$(dirname "./$p")" && cp -p "./$p" "$1/$p" || bad=1
    done
    exit "$bad"
  } && SB_POLISH_SNAP_OK=1
  [ "$SB_POLISH_SNAP_OK" = 1 ]
}

# _sb_polish_restore PATH — PATH as it stood when the pass began, from the
# snapshot copy alone: copied back when its bytes or executable bit differ or
# it is gone, removed when the fix added it (absent from a whole copy, and
# named byte for byte by sprintbias_tree_list code now).
_sb_polish_restore() {
  local p="$1" s
  [ -n "${SB_POLISH_SNAP:-}" ] && [ -d "$SB_POLISH_SNAP" ] || return 0
  while [ "${p#./}" != "$p" ]; do p="${p#./}"; done
  while case "$p" in *//*) true ;; *) false ;; esac; do p="${p%%//*}/${p#*//}"; done
  # Only a path inside the project: a reported /abs or ../ path is left alone.
  case "$p" in docs/tasks/*|docs/plans/*|docs/bugs/*|docs/tmp/*|docs/sprintbias.state|""|/*|..|../*|*/../*|*/./*) return 0 ;; esac
  s="$SB_POLISH_SNAP/$p"
  if [ -f "$s" ]; then
    if ! cmp -s "$s" "./$p" 2>/dev/null || { [ -x "$s" ] && [ ! -x "./$p" ]; } || { [ ! -x "$s" ] && [ -x "./$p" ]; }; then
      mkdir -p "$(dirname "./$p")" && cp -p "$s" "./$p" && echo "    reverted $p"
    fi
  elif [ "${SB_POLISH_SNAP_OK:-0}" = 1 ] && [ -f "./$p" ] \
    && sprintbias_tree_list code | { n=1; while IFS= read -r -d '' q; do [ "$q" = "$p" ] && n=0; done; exit "$n"; }; then
    rm -f -- "./$p" && echo "    removed $p (new in the reverted fix)"
  fi
  return 0
}

# _sb_polish_finding KIND ID TEXT CMD FILES — settle one report line.
_sb_polish_finding() {
  local kind="$1" id="$2" text="$3" cmd="$4" files="$5" where why p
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
    _sb_polish_file "$id" "- $text${cmd:+ — fails: \`$cmd\`}" "Fix${id:+ #$id}: $(printf '%s' "$text" | cut -c1-60)" || true
    return 0
  fi
  echo "  ▸ open${id:+ #$id}: $text"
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
  # Still failing: put back what this finding's fix touched (its files, else
  # its task's), file one task.
  [ -n "$files" ] || { [ -f "$where" ] && files="$(sprintbias_member_paths "$where")"; }
  while IFS= read -r p; do
    p="${p#"$PWD"/}"; _sb_polish_restore "${p#./}"
  done <<<"$(printf '%s' "$files" | tr ', `\t' '\n\n\n\n')"
  _sb_polish_file "$id" "- $text${cmd:+ — fails: \`$cmd\`} (still failing after 2 repair rounds; the change was reverted)" \
    "Fix${id:+ #$id}: $(printf '%s' "$text" | cut -c1-60)" || true
}

# sprintbias_polish_pass LABEL PLAN_FILE|"" JOBS SAFE FILE… — the pass over one
# scope (see the header). Returns 0 when it ends green with nothing left to
# build, 1 otherwise, 3 when a live work run holds a member (nothing ran).
sprintbias_polish_pass() {
  local label="$1" plan="$2" jobs="${3:-1}" safe="${4:-0}" key lanes lane area k n=0 brk f id
  local tmp pids=() held=() slot rep fail line kind cmd files l at fp before after out="" ann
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
  _sb_polish_suite "$SB_POLISH_LOG-suite.log"
  # Snapshot the tree as files, so a fix that never holds goes back.
  SB_POLISH_SNAP="$(mktemp -d "${TMPDIR:-/tmp}/sb-polish.XXXXXX")"
  _sb_polish_snapshot "$SB_POLISH_SNAP" \
    || echo "  ⚠ Some files could not be copied; a failed fix is reverted, but files it added stay."
  brk=0; sprintbias_break_on && brk=1
  lanes=$(sprintbias_break_areas "$@")
  tmp="$(mktemp -d "${TMPDIR:-/tmp}/sb-polish-rc.XXXXXX")"
  printf '%s\n' "$SB_SUITE_FAIL" > "$tmp/fail"
  # The suite failure goes to the lane whose files it names, else the first.
  ann=1
  if [ -n "$SB_SUITE_FAIL" ]; then
    while IFS="$(printf '\t')" read -r lane area; do
      [ -n "$lane" ] || continue; n=$((n + 1))
      for k in $lane; do eval "f=\${$((k + 1))}"; sprintbias_member_hit "$f" "$tmp/fail" && { ann=$n; break 2; }; done
    done <<<"$lanes"
  fi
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
    slot=$(sprintbias_lane_slot "$jobs" ${held[@]+"${held[@]}"})
    ( if [ -n "$slot" ]; then export SPRINTBIAS_SLOT="$slot"; else unset SPRINTBIAS_SLOT; fi
      rc=0; _sprintbias_break_exec "$SB_POLISH_LOG-lane-$n.log" "$(sprintbias_orient)

$(sprintbias_polish_rule "$label" "$area" "$rep" "$safe" "$brk" "$fail" "${lf[@]}")" </dev/null >/dev/null 2>&1 || rc=$?
      echo "$rc" > "$tmp/$n" ) &
    pids+=("$!"); held+=("$!:$slot")
    while :; do
      l=0; for k in "${pids[@]}"; do kill -0 "$k" 2>/dev/null && l=$((l + 1)); done
      [ "$l" -lt "$jobs" ] && break
      sleep 1
    done
  done <<<"$lanes"
  [ "$out" = emit ] && { rm -rf "$tmp" "$SB_POLISH_SNAP"; return 1; }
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
    while IFS= read -r line; do
      kind="${line%% *}"
      case "$kind" in fixed|open|person) ;; *) continue ;; esac
      id="$(printf '%s' "$line" | sed -nE 's/^[a-z]+ #?([0-9]+):.*/\1/p')"
      cmd="$(_sb_polish_field "$line" test)"; files="$(_sb_polish_field "$line" files)"
      _sb_polish_finding "$kind" "$id" "$(_sb_polish_text "$line")" "$cmd" "$files"
    done < "$rep"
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
  rm -rf "$SB_POLISH_SNAP"
  at="${SPRINTBIAS_TODAY:-$(date +%Y-%m-%d)}"
  for f in "$@"; do
    [ -f "$f" ] && _sprintbias_set_polished "$f" "$at · $SB_POLISH_FIXED fixed · $SB_POLISH_FILED filed"
  done
  [ -n "$plan" ] && _sb_polish_section "$plan" "$at" "$out- suite: $([ "$SB_SUITE_RC" -eq 0 ] && echo green || echo red)
"
  echo "  Polish $label: $SB_POLISH_FIXED fixed · $SB_POLISH_FILED filed · suite $([ "$SB_SUITE_RC" -eq 0 ] && echo green || echo red)"
  [ "$SB_SUITE_RC" -eq 0 ] && [ "$SB_POLISH_FILED" -eq 0 ] || return 1
  fp=$(sprintbias_tree_fingerprint "$(sprintbias_suite_cmd)" code)
  printf '%s %s\n' "${fp:--}" "$at" > "docs/tmp/polish-$key.pass"
  return 0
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
