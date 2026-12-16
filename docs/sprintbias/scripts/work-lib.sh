#!/usr/bin/env bash
# work-lib.sh — helpers work.sh sources: the end-of-run reports, crew routing,
# the Files landing step and the named-task resolve (work N M …). They read
# work's run state (TASK_FILES, TASK_IDS, STATE, BATCHOF, PLAN_ID, NEXT_DIR,
# WORKING_DIR) and call its _run_task, _step_line and _queue_files at call
# time, so they run only inside work.sh.

# _routed_to FILE -> the crew member its **Crew** names: the lead routed it to
# that member, so work leaves it. Fails for an empty or none **Crew**.
_routed_to() {
  local crew _sb_meta _sb_meta_found
  sprintbias_meta_get "$1" Crew; crew="${_sb_meta//[[:space:]]/}"
  case "$crew" in ""|[Nn]one) return 1 ;; esac
  printf '%s' "$crew"
}

# Once, at the end of the run: each person-only task left in next/, with the
# command that closes it.
_report_person() {
  local f id
  [ ${#PERSON_FILES[@]} -gt 0 ] || { _report_routed; return 0; }
  echo ""
  echo "▸ Yours — ${#PERSON_FILES[@]} task(s) in $NEXT_DIR/ only a person can do (**Owner**: human), left for you:"
  for f in "${PERSON_FILES[@]}"; do
    id=$(task_id "$f")
    echo "    #$id  $(sed -n '1s/^# Task [0-9]*: *//p' "$f" 2>/dev/null)"
    echo "      Done it? → $(sprintbias_human_close "$f")"
  done
  echo ""
  _report_routed
}
# Once, at the end of a queue run: each next/ task routed to a crew member
# (read now), named with its member, who takes it once its Depends on land.
_report_routed() {
  local f routed=()
  [ "$_SINGLE" -eq 0 ] || return 0
  while IFS= read -r f; do [ -n "$f" ] && routed+=("$f"); done < <(_queue_files routed)
  [ ${#routed[@]} -gt 0 ] || return 0
  echo ""
  echo "▸ Routed — ${#routed[@]} task(s) in $NEXT_DIR/ left to the crew member each names:"
  for f in "${routed[@]}"; do
    echo "    #$(task_id "$f")  $(sed -n '1s/^# Task [0-9]*: *//p' "$f" 2>/dev/null)  (crew: $(_routed_to "$f"))"
  done
  echo ""
}

# After the queue: one numbered checklist per task waiting on the human —
# check the decisions, try the change, close it (or send it back).
_report_human_review() {
  local name path tests id step c
  local present=0
  for name in ${TO_REVIEW[@]+"${TO_REVIEW[@]}"}; do
    [ -f "$REVIEW_DIR/$name" ] && present=$((present + 1))
  done
  [ "$present" -eq 0 ] && return 0
  echo ""
  echo "▸ Your turn — $present task(s) built and waiting for you in $REVIEW_DIR/"
  # Calls that change the product for people come first: the landed tasks'
  # Consequence lines and their plans'.
  local -a cfiles=()
  local pid pf _sb_meta _sb_meta_found _sb_tests
  for name in "${TO_REVIEW[@]}"; do
    path="$REVIEW_DIR/$name"
    [ -f "$path" ] || continue
    cfiles+=("$path")
    sprintbias_meta_get "$path" Plan; pid="${_sb_meta//[\`*#[:space:]]/}"
    case "$pid" in ''|none) continue ;; esac
    pf="$(sprintbias_find_plan "$pid" 2>/dev/null)" || continue
    case " ${cfiles[*]} " in *" $pf "*) ;; *) cfiles+=("$pf") ;; esac
  done
  c="$(sprintbias_consequence_list "${cfiles[@]}")"
  if [ -n "$c" ]; then
    echo ""
    echo "  What changes for people (each task's ### Decided says what it replaces and why):"
    printf '%s\n' "$c" | sprintbias_consequence_show "    "
    echo "    Change one: ./sprint.sh newtask \"<the change you want>\""
  fi
  for name in "${TO_REVIEW[@]}"; do
    path="$REVIEW_DIR/$name"
    [ -f "$path" ] || continue
    id="${name%%[!0-9]*}"
    sprintbias_tests_get "$path"; tests="$_sb_tests"
    case "$tests" in [Nn][Oo][Nn][Ee]) tests="" ;; esac
    step=1
    echo ""
    echo "  #${id:-?}  $(task_title "$path")"
    c="$(_task_calls "$path")"
    if [ -n "$c" ]; then
      echo "    $step. Check the $(printf '%s\n' "$c" | grep -c .) call(s) the AI made for you:"
      printf '%s\n' "$c" | sed 's/^/         /'
      echo "       Want one changed? → ./sprint.sh newtask \"<the change you want>\""
      step=$((step + 1))
    fi
    c="$(_unfiled_gaps "$path")"
    if [ -n "$c" ]; then
      echo "    $step. Out of scope but not filed — file each gap as a task:"
      while IFS= read -r g; do
        [ -n "$g" ] && echo "         Unfiled gap: $g → ./sprint.sh newtask \"$g\""
      done <<< "$c"
      step=$((step + 1))
    fi
    if ! sprintbias_has_proof "$path"; then
      echo "    $step. Its tests have not passed yet — read ## Test log in $path"
      echo "       → ./sprint.sh work ${id:-$name}   # try again once you know why"
      step=$((step + 1))
    fi
    echo "    $step. Try the change. Something wrong?"
    echo "       → ./sprint.sh ship --reject ${id:-$name} \"what is wrong\""
    step=$((step + 1))
    if [ -n "$tests" ]; then
      echo "    $step. Happy with it? Sign it off (the breaker checks it, then its tests):"
      echo "       → ./sprint.sh ship ${id:-$name}"
    else
      echo "    $step. Happy with it? Sign it off (the breaker checks it first):"
      echo "       → ./sprint.sh ship --accept ${id:-$name}"
    fi
  done
  echo ""
}

# _waits_on_crew FILE -> 0 in a plan run while a prerequisite routed to a crew
# member sits in next/ or doing/; prints "<id> <member>". The run keeps polling
# and starts FILE once that task lands, as it waits on its own running tasks.
_waits_on_crew() {
  local id path crew
  [ -n "$PLAN_ID" ] || return 1
  for id in $(sprintbias_unmet_deps "$1"); do
    case "$(sprintbias_task_stage "$id" 2>/dev/null || true)" in next|doing) ;; *) continue ;; esac
    path="$(sprintbias_task_path "$id" 2>/dev/null || true)"
    [ -n "$path" ] && crew="$(_routed_to "$path")" && { printf '%s %s' "$id" "$crew"; return 0; }
  done
  return 1
}

# ── Files: the changed files against the declared ones ──
# _files_extra FILE -> each ### Files changed path no Touching, Uses or Tests path covers
# (sprintbias_paths_overlap: a folder or partial path covers what it holds), one per line.
# Shared files and the task's own file never count. 1 when the check does not apply:
# no ### Files changed list, or nothing declared.
_files_extra() {
  local f="$1" all decl p
  [ -f "$f" ] && grep -q '^### Files changed[[:space:]]*$' "$f" || return 1
  all="$(sprintbias_declared_files "$f" all)"
  decl="$(printf '%s\n' "$all" | sed -n 's/^T	//p'; sprintbias_declared_files "$f" uses
    sprintbias_tests_entries "$(sprintbias_task_tests "$f")" | awk -F'\t' '$1 == "check" { print $2 }')"
  [ -n "${decl//[[:space:]]/}" ] || return 1
  while IFS= read -r p; do
    [ -n "$p" ] && [ "${p##*/}" != "${f##*/}" ] || continue
    sprintbias_files_overlap "$p" "$decl" > /dev/null || printf '%s\n' "$p"
  done <<EOF
$(printf '%s\n' "$all" | sed -n 's/^F	//p')
EOF
  return 0
}

# _files_held NAME EXTRA -> "path<TAB>id" per EXTRA path that another task's **Touching:**
# names: one this run is running or landing (outside NAME's batch), or a doing/ task a
# live crew member holds.
_files_held() {
  local name="$1" extra="$2" k me=-1 cur ct p crew
  local -a others=()
  [ -n "$extra" ] || return 0
  for ((k=0; k<${NTASK:-0}; k++)); do [ "${TASK_FILES[$k]##*/}" = "$name" ] && me=$k; done
  for ((k=0; k<${NTASK:-0}; k++)); do
    case "${STATE[$k]:-}" in 1|3) ;; *) continue ;; esac
    [ "$k" -ne "$me" ] || continue
    [ "$me" -ge 0 ] && [ "${BATCHOF[$k]:--1}" -ge 0 ] && [ "${BATCHOF[$k]:--1}" = "${BATCHOF[$me]:--1}" ] && continue
    cur="$(_task_where "${TASK_FILES[$k]##*/}")"; [ -n "$cur" ] && others+=("$cur")
  done
  for cur in "$WORKING_DIR"/*.md; do
    [ -f "$cur" ] && [ "${cur##*/}" != "$name" ] || continue
    case " ${others[*]-} " in *" $cur "*) continue ;; esac
    crew="$(sprintbias_meta_value "$cur" Crew | tr -d '[:space:]')"
    case "$crew" in ""|none) continue ;; esac
    sprintbias_crew_live "$crew" && others+=("$cur")
  done
  for cur in ${others[@]+"${others[@]}"}; do
    ct="$(_declared_files "$cur")"; [ -n "$ct" ] || continue
    while IFS= read -r p; do
      [ -n "$p" ] && sprintbias_files_overlap "$p" "$ct" > /dev/null && printf '%s\t%s\n' "$p" "$(task_id "$cur")"
    done <<EOF
$extra
EOF
  done
  return 0
}

# _files_line EXTRA HELD -> the one Files result line.
_files_line() {
  local p ids list=""
  if [ -z "$1" ]; then _step_line "✓" Files pass "every changed file is declared"; return 0; fi
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    ids="$(printf '%s\n' "$2" | awk -F'\t' -v p="$p" '$1 == p { printf "%s#%s", (n++ ? " " : ""), $2 }')"
    list="${list:+$list, }$p${ids:+ ($ids Touching)}"
  done <<EOF
$1
EOF
  _step_line "⚠" Files findings "not declared: $list"
}

_files_nudge() {
  printf "Your ### Files changed lists files your task does not declare, and another
running task declares them under **Touching:**:
%s
For each file: keep your change only when your Done when needs it, and then add
the file to your **Touching:** line; otherwise restore your own edits to that
file and drop it from ### Files changed. Leave the other task's edits as they are." \
    "$(printf '%s\n' "$1" | awk -F'\t' 'NF { print "- " $1 " (#" $2 ")" }')"
}

# _files_step NAME LOG — the Files landing step: one line, and one repair round
# when an undeclared file is one another running task declares.
_files_step() {
  local name="$1" log="$2" extra held
  extra="$(_files_extra "$(_task_where "$name")")" || return 0
  held="$(_files_held "$name" "$extra")"
  _files_line "$extra" "$held"
  [ -n "$held" ] || return 0
  echo "  ↻ Files: repair round 1 of 1:"
  printf '%s\n' "$held" | awk -F'\t' 'NF { print "    " $1 " — #" $2 " declares it" }'
  _run_task "$name" 0 "$log" "$(_files_nudge "$held")" repair || true
  extra="$(_files_extra "$(_task_where "$name")")" || return 0
  _files_line "$extra" "$(_files_held "$name" "$extra")"
}

# ── New files: a file the session added outside docs/tmp/ is named, or held ──
# _new_list -> the untracked files, sorted (git lists them in path order); 1 outside git.
_new_list() { git ls-files --others --exclude-standard 2>/dev/null; }
# _new_snap NAME — keep the untracked list from before NAME's first session (.untracked-NAME,
# removed when it lands), so a resume or a held task's next run compares with the same start.
# Outside git no snapshot is kept, and the New files step reads skipped.
_new_snap() {
  local snap="$LOG_DIR/.untracked-${1%.md}"
  [ ! -f "$snap" ] || return 0
  _new_list > "$snap" || rm -f "$snap"
  return 0
}
# _new_named FILE -> FILE's **Tests**, **Touching:**, ## Done when and ### Files changed text,
# one line, each path between spaces (backticks, commas, brackets and a leading ./ dropped).
_new_named() {
  awk '/^\*\*(Tests|Touching:?)\*\*/ { b = b $0 "\n"; next }
       /^## Done when/ || /^### Files changed/ { in_s = 1; b = b $0 "\n"; next }
       /^#/ { in_s = 0 } in_s { b = b $0 "\n" }
       END { gsub(/[][`,()\t\n]/, " ", b); gsub(/ +\.\//, " ", b); printf "  %s ", b }' "$1" 2>/dev/null
}
# _new_added NAME — true when the untracked list differs from .untracked-NAME; sets _NEW_NOW
# to the list, in this shell with no fork, so an unchanged tree costs one git call.
_new_added() {
  local old="" now="$LOG_DIR/.untracked-${1%.md}.now"
  _new_list > "$now"; IFS= read -rd '' _NEW_NOW < "$now" || true
  IFS= read -rd '' old < "$LOG_DIR/.untracked-${1%.md}" || true
  [ "$_NEW_NOW" != "$old" ]
}
# _new_strays NAME -> each file in _NEW_NOW and not in .untracked-NAME, outside docs/tmp/ and
# docs/tasks/, that NAME's file does not name (a path or a folder above it) nor another doing/
# or review/ task file holds (a neighbor's own work).
_new_strays() {
  local snap="$LOG_DIR/.untracked-${1%.md}" f named p d hit
  f="$(_task_where "$1")" && [ -n "$f" ] || return 0
  named="$(_new_named "$f")"
  printf '%s' "$_NEW_NOW" | LC_ALL=C comm -13 "$snap" - | while IFS= read -r p; do
    case "$p" in ""|docs/tmp/*|docs/tasks/*) continue ;; esac
    hit=0; d="$p"
    while :; do
      case "$named" in *" $d "*|*" $d/ "*) hit=1; break ;; esac
      case "$d" in */*) d="${d%/*}" ;; *) break ;; esac
    done
    [ "$hit" -eq 1 ] && continue
    for d in "$WORKING_DIR"/*.md "$REVIEW_DIR"/*.md; do
      [ -f "$d" ] && [ "${d##*/}" != "${f##*/}" ] && grep -qF -- "$p" "$d" && { hit=1; break; }
    done
    [ "$hit" -eq 1 ] || printf '%s\n' "$p"
  done
}
_new_nudge() {
  printf "You added files that your task does not name:
%s
For each file: when it is kept work, list it under ### Files changed; when it is
a trial, probe or throwaway, move it to %s. End with the JSON result." \
    "$(printf '%s\n' "$1" | sed '/^$/d; s/^/- /')" "${2:-docs/tmp/scratch/}"
}
# _new_step NAME LOG — the New files landing step: one line, one repair round, and the paths
# still unnamed in .strays-NAME, which holds NAME in doing/ (_hold_strays). No snapshot, skipped.
_new_step() {
  local name="$1" log="$2" strays id
  id="${name%%-*}"; [ ! -f "$LOG_DIR/.strays-${name%.md}" ] || rm -f "$LOG_DIR/.strays-${name%.md}"
  if [ ! -f "$LOG_DIR/.untracked-${name%.md}" ]; then _step_line "·" "New files" skipped "outside git"; return 0; fi
  strays=""; ! _new_added "$name" || strays="$(_new_strays "$name")"
  if [ -n "$strays" ]; then
    _step_line "⚠" "New files" findings "not named: $(printf '%s\n' "$strays" | paste -sd ' ' - | sed 's/ /, /g')"
    echo "  ↻ New files: repair round 1 of 1"
    _run_task "$name" 0 "$log" "$(_new_nudge "$strays" "docs/tmp/scratch/$id/")" repair || true
    strays=""; ! _new_added "$name" || strays="$(_new_strays "$name")"
  fi
  if [ -z "$strays" ]; then _step_line "✓" "New files" pass "every new file is named"; return 0; fi
  printf '%s\n' "$strays" > "$LOG_DIR/.strays-${name%.md}"
  _step_line "✗" "New files" held "still not named: $(paste -sd ' ' "$LOG_DIR/.strays-${name%.md}" | sed 's/ /, /g')"
}

# ── Test runs: how often the session ran its tests ──
# The reader behind _test_runs_step (python3 -c LOG ROOT HEADS; no single quotes). It reads
# each shell tool call in LOG (Claude stream-json and Grok's Messages stream: tool_use blocks
# named Bash or bash, once per id), splits each command at && || ; | & and newlines (heredoc
# bodies skipped, $(…) and `…` kept in one word, bash -c read inside), and prints one
# "KIND<TAB>SCRIPT<TAB>NARGS<TAB>CMD" per run: script (bash X, ./X), loop (a script or pytest
# word that still holds an unexpanded $: script "(script loop)", or its basename when only the
# folder holds the $, so $PWD/…/run-all.sh still reads whole), pytest, proof (sprint.sh proof), or cmd
# (a command whose first word is in HEADS, for the suite match). Exit 3 when LOG holds no tool calls at all.
IFS= read -r -d '' _TEST_RUNS_PY <<'PY' || true
import json, os, re, shlex, sys
SHELLS = ("Bash", "bash", "run_terminal_command", "run_terminal_cmd")
SH = ("bash", "sh", "zsh", "dash")
SKIP = ("!", "{", "if", "then", "do", "else", "elif", "while", "until", "time", "command", "exec", "nohup", "env")
HD = re.compile(r"(?<!<)<<(?!<)-?\s*([\x27\x22]?)([A-Za-z_][A-Za-z0-9_]*)\1")
ASSIGN = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*=")
LOOP = "(script loop)"
path, root, heads = sys.argv[1], sys.argv[2].rstrip("/") + "/", set(sys.argv[3].split())
def rel(p):
    p = p[len(root):] if p.startswith(root) else p
    while p.startswith("./"):
        p = p[2:]
    return p
def lines(cmd):
    end = None
    for l in cmd.replace("\\\n", " ").split("\n"):
        if end is not None:
            if l.strip() == end:
                end = None
            continue
        m = HD.search(l)
        if m:
            end = m.group(2)
        yield l
def subst(line):
    out, i, n, dq = [], 0, len(line), False
    while i < n:
        c, j = line[i], -1
        if c == "\\":
            out.append(line[i:i + 2])
            i += 2
            continue
        if c == "\x22":
            dq = not dq
        elif c == "\x27" and not dq:
            k = line.find(c, i + 1)
            k = n if k < 0 else k + 1
            out.append(line[i:k])
            i = k
            continue
        elif c == "`":
            k = line.find("`", i + 1)
            j = k + 1 if k > 0 else -1
        elif line.startswith("$(", i):
            k, depth = i + 1, 0
            while k < n:
                depth += {"(": 1, ")": -1}.get(line[k], 0)
                k += 1
                if depth == 0:
                    j = k
                    break
        if j > 0:
            out.append("$_")
            i = j
        else:
            out.append(c)
            i += 1
    return "".join(out)
def segments(line):
    line = subst(line)
    try:
        lex = shlex.shlex(line, posix=True, punctuation_chars=True)
        lex.whitespace_split = True
        toks = list(lex)
    except ValueError:
        toks = line.split()
    seg = []
    for t in toks:
        if t and all(c in "();|&" for c in t):
            if seg:
                yield seg
            seg = []
        else:
            seg.append(t)
    if seg:
        yield seg
def clean(seg):
    out, i = [], 0
    while i < len(seg):
        t = seg[i]
        if t and any(c in "<>" for c in t) and all(c in "<>&" for c in t):
            if out and out[-1].isdigit():
                out.pop()
            i += 2
            continue
        out.append(t)
        i += 1
    while out:
        if out[0] in SKIP or ASSIGN.match(out[0]):
            out.pop(0)
        elif os.path.basename(out[0]) in ("timeout", "gtimeout"):
            out.pop(0)
            while out and out[0].startswith("-"):
                out.pop(0)
            out = out[1:]
        else:
            break
    return out
def runs(cmd):
    for l in lines(cmd):
        for seg in segments(l):
            for r in run(clean(seg)):
                yield r
def run(toks):
    for r in run1(toks):
        if r[0] in ("script", "pytest") and "$" in r[1]:
            b = os.path.basename(r[1])
            r = ("loop", LOOP if "$" in b else b, r[2], r[3])
        yield r
def run1(toks):
    if not toks:
        return
    t0, b = toks[0], os.path.basename(toks[0])
    if b in SH:
        rest = toks[1:]
        while rest and rest[0].startswith("-"):
            if rest[0] == "-c" and len(rest) > 1:
                for r in runs(rest[1]):
                    yield r
                return
            rest = rest[1:]
        if rest:
            s = rel(rest[0])
            yield "script", s, len(rest) - 1, " ".join(["bash", s] + rest[1:])
    elif b == "sprint.sh":
        if toks[1:2] == ["proof"]:
            yield "proof", "./sprint.sh proof", 0, " ".join(toks)
    elif b == "pytest" or (b in ("python", "python3") and toks[1:3] == ["-m", "pytest"]):
        args = toks[1:] if b == "pytest" else toks[3:]
        files = [a for a in args if not a.startswith("-")]
        if files:
            n = len(args) - 1 + (1 if "::" in files[0] else 0)
            yield "pytest", rel(files[0].split("::")[0]), n, " ".join(toks)
        elif b in heads:
            yield "cmd", "", len(args), " ".join(toks)
    elif b in ("python", "python3") and len(toks) > 1 and toks[1].endswith(".py"):
        yield "script", rel(toks[1]), len(toks) - 2, " ".join(toks)
    elif "/" in t0 or t0.endswith((".sh", ".py")):
        s = rel(t0)
        yield "script", s, len(toks) - 1, " ".join([s] + toks[1:])
    elif t0 in heads:
        yield "cmd", "", len(toks) - 1, " ".join(toks)
seen, tools, out = set(), 0, []
try:
    f = open(path, encoding="utf-8", errors="replace")
except OSError:
    sys.exit(3)
for line in f:
    line = line.strip()
    if not line.startswith("{"):
        continue
    try:
        stack = [json.loads(line)]
    except ValueError:
        continue
    while stack:
        o = stack.pop()
        if isinstance(o, list):
            stack.extend(o)
        elif isinstance(o, dict):
            if o.get("type") != "tool_use":
                stack.extend(o.values())
                continue
            i = o.get("id")
            if i and i in seen:
                continue
            seen.add(i)
            tools += 1
            inp = o.get("input")
            if o.get("name") in SHELLS and isinstance(inp, dict) and isinstance(inp.get("command"), str):
                for r in runs(inp["command"]):
                    out.append("\t".join(str(x).replace("\t", " ") for x in r))
if not tools:
    sys.exit(3)
if out:
    print("\n".join(out))
PY

# _test_runs_marked -> " basename … " of the scripts that run the whole codebase with no filter:
# the map's **Test one:** script (run without its filter), and, when **Test one:** reads none,
# each backticked script on a ## Known edges line that says it takes no filter (any run).
# Sets _TR_ONE (the first) and _TR_NONE (the second).
_test_runs_marked() {
  local map="${SPRINTBIAS_PROJECT_MAP:-docs/project.md}" one w _sb_mapc
  local -a words=()
  _TR_ONE=""; _TR_NONE=" "
  sprintbias_map_command_v 'Test one'; one="$_sb_mapc"
  read -r -a words <<< "$one" || true
  for w in ${words[@]+"${words[@]}"}; do
    case "$w" in bash|sh|zsh|*=*) continue ;; esac
    case "$w" in *'<'*|*'>'*) ;; *) _TR_ONE="${w##*/}" ;; esac
    break
  done
  [ -f "$map" ] && grep -qiE '^\*\*Test one:\*\*[[:space:]]*`?none' "$map" || return 0
  for w in $(tr -d '\r' < "$map" | awk '/^## /{on=($0 ~ /^## Known edges/); next} on && /no filter/' \
             | grep -oE '`[^` ]+`' | tr -d '`'); do
    _TR_NONE="$_TR_NONE${w##*/} "
  done
}

# _test_runs_step NAME LOG — the Test runs landing step: one line counting the session's test
# runs in LOG, targeted (a test script, a **Tests** entry, a single test file, pytest, or
# ./sprint.sh proof) and whole-codebase (sprintbias_is_suite on TEST_SUITE or the map's
# **Test:**, run-all.sh, a script _test_runs_marked names, or one sprintbias_suite_parts lists
# run with no filter arguments), a (script loop) key for a script
# word with an unexpanded $ (in neither total: the scripts it ran are unknown), and one
# test_runs journal event.
# Any whole-codebase run in a plan member is a finding; nothing holds the task.
_test_runs_step() {
  local name="$1" log="$2" file k1 k2 runs kind script nargs cmd b cls i found tests="" detail wl=""
  local targeted=0 whole=0 loops=0 _sb_tests _sb_suite _sb_mapc _sb_key _sb_parts
  local -a keys=() counts=() wkeys=() wcounts=() pairs=()
  if ! command -v python3 >/dev/null 2>&1 || [ ! -f "$log" ]; then
    _step_line "·" "Test runs" skipped "not counted"; return 0
  fi
  sprintbias_suite_v; _sprintbias_cmd_key_v "$_sb_suite"; k1="$_sb_key"
  sprintbias_map_command_v Test; _sprintbias_cmd_key_v "$_sb_mapc"; k2="$_sb_key"
  if ! runs="$(python3 -c "$_TEST_RUNS_PY" "$log" "$PWD" "${k1%% *} ${k2%% *}" 2>/dev/null)"; then
    _step_line "·" "Test runs" skipped "not counted"; return 0
  fi
  file="$WORKING_DIR/$name"; [ -f "$file" ] || file="$(_task_where "$name")"
  if [ -f "$file" ]; then
    sprintbias_tests_get "$file"
    tests=" $(sprintbias_tests_entries "$_sb_tests" | awk -F'\t' '$1 == "check" { printf "%s ", $2 }')"
  fi
  _test_runs_marked
  sprintbias_suite_parts_v
  while IFS=$'\t' read -r kind script nargs cmd; do
    [ -n "$kind" ] || continue
    b="${script##*/}"; cls=""
    if [ "$kind" = loop ] && [ "$script" = "(script loop)" ]; then cls=loop
    elif sprintbias_is_suite "$cmd" "$k1" || { [ -n "$k2" ] && sprintbias_is_suite "$cmd" "$k2"; } \
       || [ "$b" = run-all.sh ] || case "$_TR_NONE" in *" $b "*) [ -n "$b" ] ;; *) false ;; esac \
       || { [ -n "$_TR_ONE" ] && [ "$b" = "$_TR_ONE" ] && [ "$nargs" -eq 0 ]; } \
       || { [ "$kind" = script ] && [ "$nargs" -eq 0 ] && case "$_sb_parts" in *" $script "*) true ;; *) false ;; esac; }; then
      cls=whole
    elif [ "$kind" = loop ]; then cls=loop; script="(script loop)"
    elif [ "$kind" = proof ] || [ "$kind" = pytest ]; then cls=targeted
    elif [ "$kind" = script ]; then
      if sprintbias_test_in_root "$script"; then cls=targeted
      else
        case "$tests" in *" $script "*) cls=targeted ;; esac
        case "$b" in test[-_.]*|*[-_.]test.*|*[-_.]spec.*|*_test|*-test) cls=targeted ;; esac
      fi
    fi
    [ -n "$cls" ] || continue
    [ -n "$script" ] || script="$cmd"
    found=-1
    for ((i = 0; i < ${#keys[@]}; i++)); do [ "${keys[$i]}" = "$script" ] && found=$i; done
    if [ "$found" -ge 0 ]; then counts[$found]=$((counts[found] + 1)); else keys+=("$script"); counts+=(1); fi
    if [ "$cls" = loop ]; then loops=$((loops + 1))
    elif [ "$cls" = whole ]; then
      whole=$((whole + 1)); b="${b:-$cmd}"; found=-1
      for ((i = 0; i < ${#wkeys[@]}; i++)); do [ "${wkeys[$i]}" = "$b" ] && found=$i; done
      if [ "$found" -ge 0 ]; then wcounts[$found]=$((wcounts[found] + 1)); else wkeys+=("$b"); wcounts+=(1); fi
    else
      targeted=$((targeted + 1))
    fi
  done <<< "$runs"
  for ((i = 0; i < ${#keys[@]}; i++)); do pairs+=("${keys[$i]}" "${counts[$i]}"); done
  [ -z "${RUN_JOURNAL:-}" ] || sprintbias_journal test_runs task "$name" targeted "$targeted" whole "$whole" \
    ${pairs[@]+"${pairs[@]}"}
  if [ $((targeted + whole + loops)) -eq 0 ]; then _step_line "·" "Test runs" counted "none"; return 0; fi
  for ((i = 0; i < ${#wkeys[@]}; i++)); do wl="${wl:+$wl, }${wkeys[$i]} ×${wcounts[$i]}"; done
  detail="$targeted targeted · $whole whole-codebase${wl:+ ($wl)}"
  [ "$loops" -eq 0 ] || detail="$detail · (script loop) ×$loops"
  if [ "$whole" -gt 0 ] && [ -f "$file" ] && sprintbias_in_open_plan "$file"; then
    _step_line "⚠" "Test runs" findings "$detail"
  else
    _step_line "·" "Test runs" counted "$detail"
  fi
}

# _work_deny_forms CMD -> add to _WORK_DENY, once each, every spelling of CMD a worker might type:
# as written (bash and ./ dropped), with a leading bash, and for a script path also as ./path and
# bash ./path.
_work_deny_forms() {
  local k f _sb_key
  _sprintbias_cmd_key_v "$1"; k="$_sb_key"
  [ -n "$k" ] || return 0
  for f in "$k" "bash $k"; do _work_deny_add "$f"; done
  case "${k%% *}" in */*) for f in "./$k" "bash ./$k"; do _work_deny_add "$f"; done ;; esac
}
_work_deny_add() {
  case $'\n'"$_WORK_DENY"$'\n' in *$'\n'"$1"$'\n'*) ;; *) _WORK_DENY="${_WORK_DENY:+$_WORK_DENY$'\n'}$1" ;; esac
}

# _work_deny PATH... -> set _WORK_DENY to the whole-codebase commands a worker session leaves to the
# harness, one per line, for sprintbias_run --deny-commands: TEST_SUITE, the map's **Test:**,
# run-all.sh, and each **Tests** script of PATH... with no filter that _test_runs_marked marks
# run-everything. Sets variables only, so a run spends no process on it.
_work_deny() {
  local p kind path args _sb_tests _sb_suite _sb_mapc
  _WORK_DENY=""
  sprintbias_suite_v; sprintbias_map_command_v Test
  _work_deny_forms "$_sb_suite"
  _work_deny_forms "$_sb_mapc"
  _work_deny_forms docs/tests/run-all.sh
  _test_runs_marked
  [ "$_TR_NONE" != " " ] || return 0
  for p; do
    [ -f "$p" ] || continue
    sprintbias_tests_get "$p"
    [ -n "$_sb_tests" ] || continue
    while IFS=$'\t' read -r kind path args; do
      [ "$kind" = check ] && [ -z "$args" ] || continue
      case "$_TR_NONE" in *" ${path##*/} "*) _work_deny_forms "$(sprintbias_test_cmd "$path")" ;; esac
    done <<< "$(sprintbias_tests_entries "$_sb_tests")"
  done
}

# _work_runs_line PATH -> the work prompt's one line naming what the harness runs for the task:
# its **Tests** as the proof at landing, and the whole suite on its own.
_work_runs_line() {
  local tests="" suite kind path args _sb_tests _sb_suite
  sprintbias_tests_get "$1"
  [ -z "$_sb_tests" ] || while IFS=$'\t' read -r kind path args; do
    [ "$kind" = check ] || continue
    tests="${tests:+$tests, }$(sprintbias_test_cmd "$path")${args:+ $args}"
  done <<< "$(sprintbias_tests_entries "$_sb_tests")"
  sprintbias_suite_v; suite="$_sb_suite"
  printf 'The harness runs this task'"'"'s proof (%s) when it lands, and the whole suite%s runs on its own; your session runs the targeted checks one script at a time.\n' \
    "${tests:-its **Tests**}" "${suite:+ ($suite)}"
}

# ── Named tasks (work N, work N M …): see work.sh ──────────────────────
# _named_resolve ID -> sets _ONE_RC (0 worked, 1 error, 2 not worked, with
# its reason in _ONE_WHY) and appends its files to _NAMED_FILES. It sets and
# returns instead of exiting, so the run's set -e still holds inside it.
_named_note() { _NAMED_NOTES+=("$1$FAIL_DELIM$2"); }
# _named_next CMD — the one-id run ends on its Next: line; a list notes it per id.
_named_next() {
  if [ ${#TASK_IDS[@]} -eq 1 ]; then echo "Next: $1"; else echo "  → $1"; fi
}
# _named_claim NAME -> journal that this run holds doing/ task NAME, before it
# moves or resumes it, so another run reads it live (sprintbias_run_live).
_named_claim() {
  [ -n "${RUN_JOURNAL:-}" ] && sprintbias_journal task_claimed task "$1"
  return 0
}
_named_resolve() {
  local TASK_ID="$1" _stage _path _name _todo _seen _id _ppath _pname _left _keep _d
  local _CHAIN="" _CHAIN_UNPROVEN="" _CHAIN_RESUME="" _emitted=0 _pre _held_bits _f
  local -a _CHAIN_HOLD _CHAIN_FILES _ONE
  _CHAIN_HOLD=(); _CHAIN_FILES=(); _ONE=()
  _ONE_RC=2; _ONE_WHY=""
  _stage="$(sprintbias_task_stage "$TASK_ID" 2>/dev/null || true)"
  _path="$(sprintbias_task_path "$TASK_ID" 2>/dev/null || true)"
  if [ -z "$_stage" ] || [ -z "$_path" ]; then
    echo "✗ No task $TASK_ID found in any lifecycle folder."
    echo "  Checked backlog/, next/, doing/, review/, done/."
    _ONE_RC=1; _ONE_WHY="no such task"; return 0
  fi
  _name="${_path##*/}"

  # Person work is refused with the command that closes it.
  if sprintbias_is_person_task "$_path"; then
    echo "⊘ #$TASK_ID is yours: **Owner**: human marks work only a person can do, so agents leave it."
    echo "  Done it? Close it:  ./sprint.sh ship --accept $TASK_ID"
    _named_next "./sprint.sh ship --accept $TASK_ID"
    _ONE_WHY="yours (**Owner**: human): ./sprint.sh ship --accept $TASK_ID"; return 0
  fi
  if sprintbias_is_human_task "$_path"; then
    _pre=$(sprintbias_meta_value "$_path" "Plan" | tr -dc '0-9')
    echo "⊘ #$TASK_ID is the human test for plan ${_pre:-?}: its checks are yours, agents leave it."
    _named_next "./sprint.sh ship plan:${_pre:-N}"
    _ONE_WHY="the human test for plan ${_pre:-?}: ./sprint.sh ship plan:${_pre:-N}"; return 0
  fi
  # Emit mode's test-task command (_SPRINTBIAS_PLAN_TESTS=1, work-emit.sh) runs the plan's
  # test task alone: no chain, no gate, so no AI session; the launch rule holds it on members.
  if [ -n "${_SPRINTBIAS_PLAN_TESTS:-}" ]; then
    if ! sprintbias_is_plan_test_task "$_path"; then
      echo "✗ #$TASK_ID is not a plan's test task; run it with ./sprint.sh work $TASK_ID"
      _ONE_RC=1; _ONE_WHY="not a plan's test task"; return 0
    fi
    case "$_stage" in
      next) _named_add "$_path"; _ONE_RC=0 ;;
      doing)
        # Same rule as work <id>: a test task another live run holds stays with that run.
        if sprintbias_run_live "$_name" "$$" && [ "$FORCE" -ne 1 ]; then
          echo "✗ #$TASK_ID is in flight: another work run is running the plan's tests right now."
          echo "  Let that run finish; its sign-off names the result."
          _ONE_RC=1; _ONE_WHY="in flight in another work run"
        else
          _named_claim "$_name"; _named_add "$_path"; _ONE_RC=0
        fi ;;
      review|done) echo "▸ #$TASK_ID is in $_stage/: the plan's tests already passed."
         _ONE_WHY="in $_stage/" ;;
      *) _pre="$(_test_task_plan "$_path")"
         echo "▸ #$TASK_ID is in $_stage/: the plan's tests have not run. Bring it in: ./sprint.sh work plan ${_pre:-N}"
         _ONE_WHY="in $_stage/" ;;
    esac
    return 0
  fi
  # The prerequisite chain, walked through each one's own prerequisites:
  # backlog/ and next/ come in ahead of N (_CHAIN), doing/ resumes; one only
  # the person can move holds N (_CHAIN_HOLD).
  _todo="$(sprintbias_unmet_deps "$_path")"
  _seen=" $TASK_ID "
  while set -- $_todo && [ "$#" -gt 0 ]; do
    _id="$1"; shift; _todo="$*"
    case "$_seen" in *" $_id "*) continue ;; esac
    _seen="$_seen$_id "
    _ppath="$(sprintbias_task_path "$_id" 2>/dev/null || true)"
    if [ -n "$_ppath" ] && sprintbias_is_person_task "$_ppath"; then
      _CHAIN_HOLD+=("$_id (yours, held for safety by its **Safety hold**; done it? ./sprint.sh ship --accept $_id)")
      continue
    fi
    case "$(sprintbias_task_stage "$_id" 2>/dev/null || true)" in
      review)  _CHAIN_HOLD+=("$_id ($SPRINTBIAS_UNPROVEN_LABEL)"); _CHAIN_UNPROVEN="$_CHAIN_UNPROVEN $_id"; continue ;;
      backlog|next) _CHAIN="$_CHAIN $_id" ;;
      doing) _CHAIN_RESUME="$_CHAIN_RESUME $_id" ;;
    esac
    _todo="$_todo $(sprintbias_unmet_deps "$_ppath")"
  done
  _CHAIN="$(printf '%s\n' $_CHAIN | sort -n | tr '\n' ' ' | sed 's/ *$//')"
  # A cycle (A needs B, B needs A) never drains: peel off every task whose
  # chain prerequisites are already peeled; whatever is left is the cycle.
  _left="$_CHAIN $TASK_ID"
  while :; do
    _keep=""
    for _id in $_left; do
      for _d in $(sprintbias_unmet_deps "$(sprintbias_task_path "$_id")"); do
        case " $_left " in *" $_d "*) _keep="$_keep $_id"; continue 2 ;; esac
      done
    done
    [ "$(echo $_keep)" = "$(echo $_left)" ] && break
    _left="$_keep"
  done
  # Then drop tasks that merely wait on the cycle (nothing left needs them).
  while :; do
    _keep=""
    for _id in $_left; do
      for _d in $_left; do
        case " $(sprintbias_unmet_deps "$(sprintbias_task_path "$_d")") " in
          *" $_id "*) _keep="$_keep $_id"; continue 2 ;;
        esac
      done
    done
    [ "$(echo $_keep)" = "$(echo $_left)" ] && break
    _left="$_keep"
  done
  [ -n "$(echo $_left)" ] && _CHAIN_HOLD+=("a cycle: $(echo $_left | sed 's/ / ↔ /g'); fix **Depends on** in one of them")

  if [ "$DRY_RUN" -eq 1 ]; then
    if [ ${#_CHAIN_HOLD[@]} -gt 0 ]; then
      echo "▸ Dry run: #$TASK_ID would be held, waiting on: ${_CHAIN_HOLD[*]} (nothing moved)."
      _ONE_WHY="held: waiting on ${_CHAIN_HOLD[*]}"; return 0
    elif [ -n "$_CHAIN$_CHAIN_RESUME" ]; then
      _pre="$(echo $_CHAIN_RESUME $_CHAIN | tr ' ' '\n' | sort -n | tr '\n' ' ' | sed 's/ *$//; s/ /, /g')"
      echo "▸ Dry run: would work prerequisites $_pre, then #$TASK_ID (nothing moved)."
    else
      echo "▸ Dry run: would work #$TASK_ID from $_stage/ (nothing moved)."
    fi
    # The launch order preview reads each file where it lies.
    for _id in $_CHAIN_RESUME $_CHAIN; do _named_add "$(sprintbias_task_path "$_id")"; done
    _named_add "$_path"
    _ONE_RC=0; return 0
  fi

  # doing/: resume a task whose run is over; a live one needs --force.
  if [ "$_stage" = "doing" ]; then
    if ! sprintbias_run_live "$_name" "$$" && sprintbias_proven_complete "$_path"; then
      echo "▸ $TASK_ID is in doing/, complete and proven — landing it with no session."
      echo ""
      _named_claim "$_name"
      _ONE=("$_path")
    elif ! sprintbias_run_live "$_name" "$$"; then
      echo "▸ $TASK_ID is in doing/ and its last run is over — resuming it in place."
      echo ""
      _named_claim "$_name"
      _ONE=("$_path")
    elif [ "$FORCE" -eq 1 ]; then
      echo "▸ $TASK_ID is in doing/ with a live run — resuming it in place anyway (--force)."
      echo ""
      _named_claim "$_name"
      _ONE=("$_path")
    else
      echo "✗ $TASK_ID is in flight: another work run has it in doing/ right now."
      echo "  Let that run finish. To take it over anyway:"
      echo "    ./sprint.sh work $TASK_ID --force"
      _ONE_RC=1; _ONE_WHY="in flight in another work run (take it over: ./sprint.sh work $TASK_ID --force)"; return 0
    fi
  fi

  # Check dependencies BEFORE any move into next/. A prerequisite only the person can
  # move holds the task and changes nothing: no move up, no move back, no work.
  if [ ${#_CHAIN_HOLD[@]} -gt 0 ]; then
    _held_bits="$(printf '%s, ' "${_CHAIN_HOLD[@]}")"
    echo "⏳ held: waiting on ${_held_bits%, }"
    echo "   $TASK_ID depends on work only you can move forward. Left in $_stage/ untouched."
    _unproven_note $_CHAIN_UNPROVEN
    _ONE_WHY="held: waiting on ${_held_bits%, }"; return 0
  fi

  # A doing/ prerequisite whose run is over resumes in this run: claim it now.
  for _id in $_CHAIN_RESUME; do
    _pname="$(basename "$(sprintbias_task_path "$_id")")"
    sprintbias_run_live "$_pname" "$$" || _named_claim "$_pname"
  done

  # The chain comes in through the gate and runs in dependency order, N last;
  # a prerequisite that does not grade READY stops the run.
  if [ -n "$_CHAIN" ]; then
    echo "▸ #$TASK_ID depends on ${_CHAIN// /, } — bringing that work in first."
    echo ""
  fi
  for _id in $_CHAIN; do
    _ppath="$(sprintbias_task_path "$_id")"
    _pname="${_ppath##*/}"
    case "$(sprintbias_task_stage "$_id")" in
      next)
        if [ "$FORCE" -eq 1 ] || [ "$(sprintbias_review_verdict "$_ppath")" = "READY" ]; then
          _CHAIN_FILES+=("$_ppath")
          continue
        fi
        sprintbias_gate_init gate "$NEXT_DIR"
        sprintbias_gate_review "$_ppath"
        ;;
      *)
        sprintbias_promote_to_sprint "$_ppath" work
        ;;
    esac
    case "${SPRINTBIAS_GATE_VERDICT:-}" in
      READY)    sprintbias_promote_summary "$_pname"; _CHAIN_FILES+=("$NEXT_DIR/$_pname") ;;
      COMPLETE) sprintbias_promote_summary "$_pname" ;;
      EMIT)     _emitted=1 ;;
      *)
        sprintbias_promote_summary "$_pname"
        echo ""
        echo "  #$TASK_ID not worked: its prerequisite #$_id did not grade READY."
        echo "  Resolve #$_id, then re-run: ./sprint.sh work $TASK_ID"
        _ONE_WHY="not worked: its prerequisite #$_id did not grade READY"; return 0
        ;;
    esac
  done
  if [ "$_emitted" -eq 1 ]; then
    echo ""
    echo "▸ Readiness check emitted for the prerequisites — run the prompt(s) above."
    echo "  When they land READY in next/, run: ./sprint.sh work $TASK_ID"
    _ONE_WHY="readiness check emitted for its prerequisites"; return 0
  fi
  [ -n "$_CHAIN" ] && echo ""

  case "$_stage" in
    next)
      # In the sprint: worked as the queue would, unless open (no --force). An
      # unvetted task goes through the shared gate first, as a prerequisite
      # and plan start do; READY stays in next/.
      if [ "$FORCE" -ne 1 ]; then
        if [ "$(sprintbias_review_verdict "$_path")" != "READY" ]; then
          echo "▸ $TASK_ID is in next/ with no READY stamp — screening it through the readiness check first…"
          echo ""
          sprintbias_gate_init gate "$NEXT_DIR"
          sprintbias_gate_review "$_path"
          _named_gate_route "$TASK_ID" "$_name"
          [ "$_ONE_RC" -eq 0 ] || return 0
        fi
        # Suggested answers are taken; a question with none is the person's
        # decision: filed as their task, which this one waits on in next/.
        if sprintbias_has_open_questions "$_path" \
             && sprintbias_hold_open_questions "$_path"; then
          _pre="$(sprintbias_decision_holds "$_path" | head -1 | cut -d'|' -f1)"
          echo ""
          echo "  Not worked — it waits on your decision; answer it, then:"
          echo "    ./sprint.sh ship --accept $_pre"
          echo "    ./sprint.sh work $TASK_ID"
          _ONE_RC=2; _ONE_WHY="waits on your decision #$_pre: answer it, then ./sprint.sh ship --accept $_pre"; return 0
        fi
      fi
      _ONE=("$_path")
      ;;
    backlog)
      # Through the shared gate: READY → worked, COMPLETE → review/, a Done
      # when with no test stays in backlog/.
      echo "▸ $TASK_ID is in $_stage/ — screening it through the readiness check before working…"
      echo ""
      sprintbias_promote_to_sprint "$_path" work
      _named_gate_route "$TASK_ID" "$_name"
      [ "$_ONE_RC" -eq 0 ] || return 0
      _ONE=("$NEXT_DIR/$_name")
      ;;
    review|done)
      # Re-run: pull it back to doing/, reset the old ## Completed audit block
      # so the router doesn't short-circuit, rework it, and re-route to review/.
      echo "▸ $TASK_ID is in $_stage/ — re-running it (reset audit block + rework)."
      echo ""
      _named_claim "$_name"
      move_file "$_path" "$WORKING_DIR/$_name"
      _strip_section "$WORKING_DIR/$_name" Completed
      _ONE=("$WORKING_DIR/$_name")
      ;;
  esac

  # The chain runs ahead of N; the prereq pass below adds any doing/ resumes.
  # A file another named id already brought in joins once.
  for _f in ${_CHAIN_FILES[@]+"${_CHAIN_FILES[@]}"} "${_ONE[@]}"; do _named_add "$_f"; done
  _ONE_RC=0
}
_named_add() {
  case " ${_NAMED_FILES[*]-} " in *" $1 "*) ;; *) _NAMED_FILES+=("$1") ;; esac
}

# _named_gate_route ID NAME — after the shared gate reviews a named task:
# READY goes on to be worked (_ONE_RC 0); any other verdict says its next step.
_named_gate_route() {
  sprintbias_promote_summary "$2"
  _ONE_RC=2
  case "${SPRINTBIAS_GATE_VERDICT:-}" in
    READY)    echo ""; _ONE_RC=0 ;;
    PERSON)   _named_next "./sprint.sh ship --accept $1"; _ONE_WHY="the gate made it yours: ./sprint.sh ship --accept $1" ;;
    EMIT)     echo "  When it lands READY in next/, run: ./sprint.sh work $1"; _ONE_WHY="readiness check emitted" ;;
    COMPLETE) echo ""; echo "  Not worked — resolve the above, then re-run: ./sprint.sh work $1"; _ONE_WHY="already in the codebase (COMPLETE)" ;;
    *)        echo ""; echo "  Not worked — resolve the above, then re-run: ./sprint.sh work $1"; _ONE_WHY="not worked: the readiness check graded it ${SPRINTBIAS_GATE_VERDICT:-no verdict}" ;;
  esac
}

# _named_recap — with several ids, one result line per id (where it stands,
# and why when short of review/), then the tally; _NAMED_LEFT counts the ids
# short of review/ (the run then exits non-zero, as ship's several ids do).
_named_recap() {
  [ ${#TASK_IDS[@]} -gt 1 ] || return 0
  local id st why rec path
  local -a ok left
  ok=(); left=()
  echo "▸ Named tasks:"
  for id in "${TASK_IDS[@]}"; do
    why=""
    for rec in ${_NAMED_NOTES[@]+"${_NAMED_NOTES[@]}"}; do
      [ "${rec%%"$FAIL_DELIM"*}" = "$id" ] && why="${rec#*"$FAIL_DELIM"}"
    done
    st="$(sprintbias_task_stage "$id" 2>/dev/null || true)"
    path="$(sprintbias_task_path "$id" 2>/dev/null || true)"
    if [ "$DRY_RUN" -eq 1 ]; then
      if [ -z "$why" ]; then echo "    #$id would work"; ok+=("$id")
      else echo "    #$id would not work — $why"; left+=("$id"); fi
      continue
    fi
    case "$st" in
      review|done) echo "    #$id → $st/${why:+ — $why}"; ok+=("$id"); continue ;;
    esac
    if [ -z "$why" ] && [ -n "$path" ]; then
      case "$st" in
        doing) why="$(_outcome_brief "$path")"; why="${why:-unfinished}" ;;
        next)
          if declare -F _needs_clause >/dev/null && [ -n "$(sprintbias_unmet_deps "$path")" ]; then
            why="waits on $(_needs_clause "$path")"
          else
            why="not launched this run"
          fi ;;
      esac
    fi
    echo "    #$id → ${st:-missing}/${why:+ — $why}"
    left+=("$id")
  done
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "▸ Would work: ${ok[*]:-none} · Would not: ${left[*]:-none}"
  elif [ -z "${_IN_PIPELINE:-${_SPRINTBIAS_PIPELINE:-}}" ]; then
    # Inside the pipeline (work), its sign-off list ends on the tally.
    echo "▸ In review: ${ok[*]:-none} · Not in review: ${left[*]:-none}"
    [ ${#left[@]} -eq 0 ] || echo "✗ Not in review/: ${left[*]}" >&2
  fi
  _NAMED_LEFT=${#left[@]}
}

# ── The wait (task 920): a session that ended its turn on its own command ──
# The waits a session gets: each ended its turn while its own tool command ran, and the run
# resumed it with the command's result. One more holds the task in doing/, incomplete.
_WAIT_LIMIT=3
# _wait_file NAME — where a wait leaves its command's result (sprintbias_run_bounded);
# _waits_file NAME — how many waits NAME's sessions had this run, for the router's stamp.
_wait_file() { printf '%s/.wait-%s-%s' "$LOG_DIR" "${1%.md}" "$$"; }
_waits_file() { printf '%s/.waits-%s-%s' "$LOG_DIR" "${1%.md}" "$$"; }

# _wait_prompt FILE -> the resume after a wait: each command, its exit code and output tail.
_wait_prompt() {
  printf 'Your last run on this task ended its turn while a command it started was still running.
Ending the turn ends the session, so the run waited for the command to finish. Its result:
%s
Go on from this result by the rules in your system prompt, and end with the JSON result they ask for.
%s' "$(tail -n +2 "$1" 2>/dev/null)" "$(sprintbias_wait_rule)"
}

# _note_wait_end NAME FILE N — journal wait N of NAME (proof_waiting) and count it; returns 1
# once N passes _WAIT_LIMIT (the router stamps it incomplete, naming the waits).
_note_wait_end() {
  local tag secs exits
  read -r tag secs exits < "$2" 2>/dev/null || true
  sprintbias_journal proof_waiting task "$1" exit "${exits:-?}" seconds "${secs:-0}" wait "$3"
  printf '%s\n' "$3" > "$(_waits_file "$1")"
  if [ "$3" -gt "$_WAIT_LIMIT" ]; then
    echo "  ⚠ #$(task_id "$1") ended its turn to wait on its own command again (wait $3, after $_WAIT_LIMIT resumes) — holding it in doing/."
    return 1
  fi
  echo "  ⏳ #$(task_id "$1") ended its turn while its command ran; the run waited ${secs:-0}s for it (exit ${exits:-?}) — resuming it with the result (wait $3 of $_WAIT_LIMIT)."
}

# _work_sessions NAME DISPLAY LOG [NUDGE STEP WAITS] — NAME's sessions into LOG, from one with NUDGE
# (none: the first worker session). A wait (_note_wait_end) resumes it with its command's result,
# up to _WAIT_LIMIT times, apart from the one _NUDGE resume for an end with no JSON result.
# Returns the last session's exit code.
_work_sessions() {
  local name="$1" display="$2" log="$3" nudge="${4:-}" step="${5:-worker}" waits="${6:-0}" rc wf nudged=0
  [ "$nudge" = "$_NUDGE" ] && nudged=1
  wf="$(_wait_file "$name")"
  while :; do
    rc=0
    _run_task "$name" "$display" "$log" "$nudge" "$step" || rc=$?
    _take_result "$name" "$rc" "$log"
    step=resume
    # Its write-up is whole: the Proof step decides, not a resume.
    if [ -f "$WORKING_DIR/$name" ] && sprintbias_completed_ticked "$WORKING_DIR/$name"; then
      rm -f "$wf"; return "$rc"
    fi
    if [ -s "$wf" ] && [ -f "$WORKING_DIR/$name" ]; then
      waits=$((waits + 1))
      _note_wait_end "$name" "$wf" "$waits" || { rm -f "$wf"; return "$rc"; }
      nudge="$(_wait_prompt "$wf")"; rm -f "$wf"
      continue
    fi
    rm -f "$wf"
    [ "$(_result_of "$name")" = none ] && [ -f "$WORKING_DIR/$name" ] && [ "$nudged" -eq 0 ] || return "$rc"
    echo "  ↻ #$(task_id "$name") ended without its JSON result — resuming it once to finish."
    nudge="$_NUDGE"; nudged=1
  done
}

# ── The plan's test task in a work run (work.sh calls these) ─────────
# _plan_test_task NAME LOG — run the plan's test task NAME (sprintbias_plan_test_run in
# signoff-lib.sh), its output in LOG. Green: it carries ## Completed and its Proof line, and
# lands. Red: it is back in next/ and .plan-test-NAME-PID names the fix tasks that join this
# run ("fix PATH") and any research task that ends it ("research IDS"); _plan_test_joined reads it.
_plan_test_task() {
  local name="$1" log="$2" rc=0 j="$LOG_DIR/.plan-test-${1%.md}-$$" p out
  echo "  ▸ #$(task_id "$name") is the plan's test task: the harness runs its tests, no AI session."
  out="$(mktemp "${TMPDIR:-/tmp}/sprintbias-plantest.XXXXXX")"
  sprintbias_plan_test_run "$WORKING_DIR/$name" > "$out" 2>&1 || rc=$?
  cat "$out" >> "$log"; cat "$out"; rm -f "$out"
  [ "$rc" -eq 1 ] || [ "$rc" -eq 3 ] || return 0
  : > "$j"
  for p in $SB_PT_FIXES; do printf 'fix %s\n' "$p" >> "$j"; done
  [ -z "$SB_PT_RESEARCH" ] || printf 'research %s\n' "$SB_PT_RESEARCH" >> "$j"
  printf 'failed %s\n' "$SB_PT_FAILED" >> "$j"
  return 0
}

# _test_task_plan FILE -> the plan number in a test task's title (Tests for plan N: …).
_test_task_plan() { sed -n '1s/^# Task [0-9]*: Tests for plan \([0-9]*\):.*/\1/p' "$1" 2>/dev/null; }

# _plan_test_joined NAME LOG — after the test task NAME's job: 1 when it went green (it lands as
# any task does). Red: each fix task it filed joins the pool, and NAME rejoins, launching once
# they land; a research task (the fix pass passed round 10) stops the run.
_plan_test_joined() {
  local name="$1" j="$LOG_DIR/.plan-test-${1%.md}-$$" k v ids="" added=0 res="" nf=0 id k2
  [ -f "$j" ] || return 1
  _no_session_mark "$2"; rm -f "$_NSM"
  id="$(task_id "$name")"
  while read -r k v; do
    case "$k" in
      fix)
        ids="${ids:+$ids, }#$(task_id "$v")"
        for ((k2=0; k2<NTASK; k2++)); do
          case "${STATE[$k2]}" in 0|1|3) [ "${TASK_FILES[$k2]##*/}" = "${v##*/}" ] && continue 2 ;; esac
        done
        [ -n "${_SPRINTBIAS_PLAN_TESTS:-}" ] || _pool_add "$v"; added=$((added + 1)) ;;
      research) res="$v" ;;
      failed) nf="$v" ;;
    esac
  done < "$j"
  rm -f "$j"
  sprintbias_journal plan_tests_failed task "$name" failed "$nf" fixes "${ids:-none}" ${res:+research "$res"}
  if [ -n "$res" ]; then
    HARD_FAIL=1
    INCOMPLETE=$((INCOMPLETE + 1))
    _note_fail "$name" incomplete "$NEXT_DIR" "still failing after 10 fix rounds: research #${res// /, #}"
    echo "  ✗ #$id: $nf command(s) still fail after 10 fix rounds. Research task(s): #${res// /, #} (backlog/)."
    echo "    The run stops here; #$id waits in $NEXT_DIR/ on the research."
    return 0
  fi
  if [ -n "${_SPRINTBIAS_PLAN_TESTS:-}" ]; then
    # Emit mode's command: the agent's next emit run builds the fixes, each in a fresh subagent.
    INCOMPLETE=$((INCOMPLETE + 1))
    _note_fail "$name" incomplete "$NEXT_DIR" "$nf command(s) failed; it waits on ${ids:-its open fix tasks}"
    echo "  ↻ #$id: $nf command(s) failed. Fix task(s) ${ids:-already open} are filed, and #$id waits in $NEXT_DIR/."
    echo "    Build them and run the plan's tests again: ./sprint.sh work plan $(_test_task_plan "$(_task_where "$name")")"
    return 0
  fi
  if [ "$added" -gt 0 ]; then
    # The rejoin is a second entry for one task: the Done line counts the task once.
    _pool_add "$NEXT_DIR/$name"; _REJOINED=$((${_REJOINED:-0} + 1))
    COUNT=$((COUNT + added + 1))
    echo "  ↻ #$id: $nf command(s) failed. Fix task(s) $ids join this run;"
    echo "    the plan's tests run again once they land, starting with what failed."
  else
    INCOMPLETE=$((INCOMPLETE + 1))
    _note_fail "$name" incomplete "$NEXT_DIR" "$nf command(s) failed; it waits on ${ids:-its open fix tasks}"
    echo "  ⚠ #$id: $nf command(s) failed; it waits in $NEXT_DIR/ on ${ids:-its open fix tasks}."
  fi
  return 0
}

# _alone_hold IDX -> 0 (and says so once) while IDX must wait so a plan's test task runs alone:
# it is one and a job still runs, or a running job is one.
_alone_hold() {
  local k f="${TASK_FILES[$1]}"
  if sprintbias_is_plan_test_task "$f"; then
    [ "$RUNNING" -gt 0 ] || return 1
    [ "${WAIT_NOTE[$1]}" = alone ] || { WAIT_NOTE[$1]=alone
      echo "  ⏸ #$(task_id "$f") waits: a plan's tests run alone, once the running tasks finish"; }
    return 0
  fi
  for ((k=0; k<NTASK; k++)); do
    case "${STATE[$k]}" in 1|3) ;; *) continue ;; esac
    sprintbias_is_plan_test_task "$(_task_where "${TASK_FILES[$k]##*/}")" || continue
    [ "${WAIT_NOTE[$1]}" = alone ] || { WAIT_NOTE[$1]=alone
      echo "  ⏸ #$(task_id "$f") waits: #$(task_id "${TASK_FILES[$k]}") runs the plan's tests alone"; }
    return 0
  done
  return 1
}

# _plan_test_hold IDX -> 0 (and names the members once per change) while IDX is a plan's test
# task with another member not landed, read from the plan's member list now, so a member that
# joined mid-run (a follow-on, a fix) or has no task file holds it too.
_plan_test_hold() {
  local f="${TASK_FILES[$1]}" w
  sprintbias_is_plan_test_task "$f" || return 1
  w="$(sprintbias_plan_test_waits "$f")"
  [ -n "$w" ] || return 1
  [ "${WAIT_NOTE[$1]}" = "members $w" ] || { WAIT_NOTE[$1]="members $w"
    echo "  ⏸ #$(task_id "$f") waits: the plan's tests run once every member lands — $(sprintbias_dep_list "$w")"; }
  return 0
}

# _take_plan_fixes -> in a plan run, each fix the fix pass filed from a landing step (the
# breaker, the proof) on a member of the run's plan joins the pool, as the test task's fixes do
# (sprintbias_fix_to_next): a plan member that joined since the run started, in backlog/, with
# **Found by** and **Fixes** naming a member. The member it holds releases its dependents once
# the fix lands with a proof. Prints one line per fix that joins.
_take_plan_fixes() {
  local pf id path fx
  [ -n "$PLAN_ID" ] && [ -z "${_SPRINTBIAS_PLAN_TESTS:-}" ] || return 0
  pf="$(sprintbias_find_plan "$PLAN_ID" 2>/dev/null)" || return 0
  for id in $(sprintbias_plan_member_ids "$pf"); do
    case "$_PLAN_MEMBERS" in *" $id "*) continue ;; esac
    [ "$(sprintbias_task_stage "$id" 2>/dev/null || true)" = backlog ] || continue
    path="$(sprintbias_task_path "$id" 2>/dev/null)" || continue
    [ -n "$(sprintbias_meta_value "$path" "Found by")" ] || continue
    fx="$(sprintbias_meta_value "$path" Fixes)"; fx="${fx#\#}"; fx="${fx%%[!0-9]*}"
    [ -n "$fx" ] || continue
    case "$_PLAN_MEMBERS" in *" $fx "*) ;; *) continue ;; esac
    path="$(sprintbias_fix_to_next "$path")"
    _PLAN_MEMBERS="$_PLAN_MEMBERS$id "
    _STALL_SCOPE="${_STALL_SCOPE:- }$id "
    _pool_add "$path"; COUNT=$((COUNT + 1))
    echo "  ↳ fix #$id on #$fx joins this run (#$fx's dependents wait on it)"
  done
  return 0
}

# ── Follow-ons a worker filed (work.sh) ────────────────────────────────
# _take_follow_ons NAME -> say each follow-on NAME's run filed; fill _JOIN with
# those that join this run (added to the plan's members when missing).
_take_follow_ons() {
  local f n id m plan where pf key pkey=""
  _JOIN=()
  id="$(task_id "$1")"
  sprintbias_id "$id" || true; key="$_sb_tid"
  [ -z "$PLAN_ID" ] || { sprintbias_id "$PLAN_ID" || true; pkey="$_sb_tid"; }
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    n="${f##*/}"; m="$(task_id "$n")"
    _FOLLOW_SEEN="$_FOLLOW_SEEN$n "
    if ! grep -q '^\*\*Status: READY\*\*' "$f"; then
      # A follow-on is gated here, as every path into next/ is, so it joins
      # this run instead of waiting for the next one. A person's step stays.
      if [ "$(sprintbias_meta_value "$f" Owner | tr -d '[:space:]')" = "human" ]; then
        echo "  ↳ #$id continued as #$m (a person's step: left in ${f%/*}/)"
        sprintbias_journal follow_on task "$n" parent "$id" joined no reason person
        continue
      fi
      echo "  ↳ #$id continued as #$m — gating it to join this run…"
      sprintbias_promote_to_sprint "$f" work || true
      sprintbias_promote_summary "$n"
      if [ "${SPRINTBIAS_GATE_VERDICT:-}" != "READY" ]; then
        sprintbias_journal follow_on task "$n" parent "$id" joined no \
          reason "gate-${SPRINTBIAS_GATE_VERDICT:-failed}"
        continue
      fi
      f="$NEXT_DIR/$n"
    fi
    if [ "$f" != "$NEXT_DIR/$n" ]; then move_file "$f" "$NEXT_DIR/$n"; f="$NEXT_DIR/$n"; fi
    plan="$(sprintbias_meta_value "$f" Plan | tr -d '[:space:]')"
    plan="${plan#\#}"; plan="${plan%%[!0-9]*}"
    if [ -n "$pkey" ] && sprintbias_id "$plan" && [ "$_sb_tid" = "$pkey" ]; then
      sprintbias_id "$m" || true
      case "$_PLAN_MEMBERS" in *" $_sb_tid "*|*" $m "*) ;; *)
        pf="$(sprintbias_find_plan "$PLAN_ID" 2>/dev/null)" \
          && sprintbias_plan_add_member "$pf" "$m" "follow-on of #$id" || true
        _PLAN_MEMBERS="$_PLAN_MEMBERS$m "
        _STALL_SCOPE="${_STALL_SCOPE:- }$m " ;;
      esac
      _JOIN+=("$f")
      COUNT=$((COUNT + 1))
      echo "  ↳ #$id continued as #$m (joins this run; starts once #$id lands)"
      sprintbias_journal follow_on task "$n" parent "$id" joined yes
    else
      where="waits in next/ for the next ./sprint.sh work"
      [ -n "$PLAN_ID" ] && where="plan ${plan:-none}, not this run's: left out of plan $PLAN_ID, $where"
      echo "  ↳ #$id continued as #$m ($where)"
      sprintbias_journal follow_on task "$n" parent "$id" joined no
    fi
  done <<FEOF
$(_follow_ons "$1")
FEOF
  return 0
}
