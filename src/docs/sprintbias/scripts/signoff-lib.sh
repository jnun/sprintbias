# shellcheck shell=bash
# signoff-lib.sh — the fix pass, fix tasks, the suite runner, the plan's human test and its
# test task, sourced after lib.sh by gate-lib.sh, ship.sh, pipeline.sh, plan-check.sh and proof.sh.
# Not a command.

# Reruns, failure lines and section appends (sprintbias_tail_block, _sprintbias_section_append).
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/flaky-lib.sh"

# ── Fix tasks ────────────────────────────────────────────────────────
# sprintbias_file_fix_task ORIGINAL_ID REPORT [TITLE] -> file a fix task for a rejected review/ task, hold it
# (**Held**: fix #NEW), set SPRINTBIAS_FIX_ID/_TASK and **Found by** ($SPRINTBIAS_FIX_FOUND_BY, default person);
# 1 on failure. With '' ORIGINAL_ID: REPORT TITLE PLAN_FILE [TESTS] [PROBLEM] files the plan's full-suite fix.
# The fix pass sets SPRINTBIAS_FIX_CMD (the failing command: the fix's **Tests**, and an owner in
# doing/ is held like one in review/), SPRINTBIAS_FIX_DONE (its Done when lines),
# SPRINTBIAS_FIX_PROBLEM, SPRINTBIAS_FIX_LOG (the ## Test log heading line) and SPRINTBIAS_FIX_SUMMARY.
sprintbias_file_fix_task() {
    local orig_id="$1" report="$2" orig title fix fid today
    local crew plan tests held items item first testable="" human="" proofcmd=""
    local dep dpath stage p kind signed=0 summary fence plan_file="${4:-}" unattr=0 report_items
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
        # A command the fix pass files on a task still landing (a flaky test at its proof).
        docs/tasks/doing/*) [ -n "${SPRINTBIAS_FIX_CMD:-}" ] || {
            echo "✗ #$orig_id is in ${orig#docs/tasks/}; reject works on work in review (review/ or done/)." >&2
            echo "  It is not in review/ yet — finish it first:  ./sprint.sh work $orig_id" >&2
            return 1; } ;;
        *)  echo "✗ #$orig_id is in ${orig#docs/tasks/}; reject works on work in review (review/ or done/)." >&2
            echo "  It is not in review/ yet — finish it first:  ./sprint.sh work $orig_id" >&2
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
    [ -z "${SPRINTBIAS_FIX_SUMMARY:-}" ] || summary="$SPRINTBIAS_FIX_SUMMARY"
    # The report is kept verbatim in a code fence one backtick longer than any
    # backtick run inside it, so a pasted ``` block cannot close it early.
    fence=$(printf '%s\n' "$report" | awk '{ while (match($0, /`+/)) { if (RLENGTH > m) m = RLENGTH; $0 = substr($0, RSTART + RLENGTH) } }
        END { n = (m >= 3) ? m + 1 : 3; while (n-- > 0) printf "`" }')
    if [ "$unattr" -eq 1 ]; then first="${3:-$title}"; else first="${3:-Fix #$orig_id: $title}"; fi
    fix=$(sprintbias_new_task "$first") || return 1
    fid=$(task_id "$fix")

    if [ "$unattr" -eq 1 ]; then
        crew=""; tests="${5:-}"
        _sprintbias_write_field "$fix" "Fixes" "none" || true
    else
        crew=$(sprintbias_meta_value "$orig" "Crew")
        plan=$(sprintbias_meta_value "$orig" "Plan")
        tests=$(sprintbias_task_tests "$orig")
        # The fix is proven by the command that failed.
        # SPRINTBIAS_FIX_TESTS, when set, replaces it (empty: the fix worker names it).
        [ -z "${SPRINTBIAS_FIX_CMD:-}" ] || tests="${SPRINTBIAS_FIX_TESTS-$SPRINTBIAS_FIX_CMD}"
        _sprintbias_write_field "$fix" "Fixes" "#$orig_id" || true
    fi
    # Who found it: person by default; the fix pass and work's checks set agent.
    _sprintbias_write_field "$fix" "Found by" "${SPRINTBIAS_FIX_FOUND_BY:-person}" || true
    [ -n "$crew" ] && _sprintbias_write_field "$fix" "Crew" "$crew"
    [ -n "$tests" ] && _sprintbias_write_field "$fix" "Tests" "$tests"
    local _k _a
    while IFS=$'\t' read -r _k p _a; do
        [ "$_k" = check ] || continue
        proofcmd="${proofcmd:+$proofcmd, }\`$(sprintbias_test_cmd "$p")${_a:+ $_a}\`"
    done <<EOT
$(sprintbias_tests_entries "$tests")
EOT

    # Each reported item → a test to add, or a human check. A failing command's
    # fix takes the fix pass's Done when lines in their place.
    [ -n "${SPRINTBIAS_FIX_CMD:-}" ] && report_items="" || report_items="$report"
    items=$(awk '
        function emit() { if (cur != "") print cur; cur = "" }
        /^[[:space:]]*$/ { emit(); next }
        /^[[:space:]]*([-*]|[0-9]+[.)])[[:space:]]+/ {
            emit(); sub(/^[[:space:]]*([-*]|[0-9]+[.)])[[:space:]]+/, ""); cur = $0; bul = 1; next }
        { sub(/^[[:space:]]+/, ""); cur = (cur == "") ? $0 : cur " " $0 }
        END { emit() }' <<<"$report_items")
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
    if [ -n "${SPRINTBIAS_FIX_CMD:-}" ]; then
        testable="${SPRINTBIAS_FIX_DONE%$'\n'}
"
    elif [ -n "$proofcmd" ]; then
        if [ "$unattr" -eq 1 ]; then first="The failing tests pass"; else first="The original's tests still pass"; fi
        testable="$testable- [ ] $first: $proofcmd
"
    fi
    if [ "$unattr" -eq 1 ]; then first="the full suite of plan $plan"; else first="#$orig_id"; fi
    [ -n "$testable" ] || testable="- [ ] Name the test that proves $first is fixed, in backticks.
"

    SB_DW="$testable" SB_SO="$human" SB_REP="$report" SB_TITLE="$title" SB_PATH="$orig" \
    SB_PROB="${6:-${SPRINTBIAS_FIX_PROBLEM:-}}" SB_LOG="${SPRINTBIAS_FIX_LOG:-}" \
    awk -v oid="$orig_id" -v today="$today" -v signed="$signed" -v fence="$fence" \
        -v unattr="$unattr" -v pid="$plan" '
        BEGIN { dw = ENVIRON["SB_DW"]; so = ENVIRON["SB_SO"]; rep = ENVIRON["SB_REP"]
                otitle = ENVIRON["SB_TITLE"]; opath = ENVIRON["SB_PATH"] }
        /^## Problem[[:space:]]*$/ {
            print; print ""
            if (ENVIRON["SB_PROB"] != "") {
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
            if (ENVIRON["SB_LOG"] != "") print "- " today " · " ENVIRON["SB_LOG"] ":"
            else if (unattr && ENVIRON["SB_PROB"] != "") print "- " today " · break pass at plan " pid " sign-off (no member named):"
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
        sprintbias_plan_add_member "$plan_file" "$fid" "fix for the full suite" >&2 || true
        SPRINTBIAS_FIX_ID="$fid"; SPRINTBIAS_FIX_TASK="$fix"
        echo "✓ Filed fix task #$fid → $fix"
        echo "  **Fixes**: none · **Crew**: none · **Plan**: $plan · **Tests**: ${tests:-none}"
        echo "  The failure matches no member's work, so no member is held; the lead routes the fix."
        return 0
    fi
    # **Plan**: list the fix on the original's plan (the plan file is the
    # membership authority), right under the original's member line.
    case "$plan" in ""|none|None) ;; *)
        p=$(sprintbias_find_plan "$plan" 2>/dev/null || true)
        if [ -n "$p" ] && [ -f "$p" ]; then
            # Right under the original's member line; not listed: at the end.
            sprintbias_plan_add_member "$p" "$fid" "fix for #$orig_id" "$orig_id" >&2 || true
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

# ── The fix pass ─────────────────────────────────────────────────────
# Every failure found after a task lands goes through sprintbias_fix_pass: a
# failing test command at a plan's close, a flaky test at a task's landing,
# the human test's '- fail:' lines and ship --reject. Fix if fixable is the
# rule; the owner only decides where the fix task points.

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

# _sprintbias_fail_files LINES -> the file paths failure lines name, one per line: the runner
# forms _sb_suite_files reads, and any word that is a path with a folder and an extension.
_sprintbias_fail_files() {
    local tmp
    tmp=$(mktemp "${TMPDIR:-/tmp}/sprintbias-failfiles.XXXXXX") || return 0
    printf '%s\n' "$1" > "$tmp"
    { _sb_suite_files "$tmp" | sed 's/^package //'
      LC_ALL=C grep -oE '[A-Za-z0-9_.-]*[A-Za-z0-9_-]/[A-Za-z0-9_./-]*\.[A-Za-z][A-Za-z0-9]*' "$tmp" || true
    } | sed 's#^\./##' | awk 'NF && !seen[$0]++'
    rm -f "$tmp"
}

# _sprintbias_files_overlap A B -> how many paths in list A (one per line) match one in list B:
# the same path, or one a folder-suffix of the other (src/a.swift matches App/src/a.swift).
_sprintbias_files_overlap() {
    SB_A="$1" SB_B="$2" awk 'BEGIN {
        na = split(ENVIRON["SB_A"], a, "\n"); nb = split(ENVIRON["SB_B"], b, "\n")
        for (i = 1; i <= na; i++) for (j = 1; j <= nb; j++) {
            if (a[i] == "" || b[j] == "") continue
            if (a[i] == b[j] || substr(a[i], length(a[i]) - length(b[j])) == "/" b[j] \
                || substr(b[j], length(b[j]) - length(a[i])) == "/" a[i]) { n++; break }
        }
        print n + 0 }'
}

# _sprintbias_changed_files FILE -> the paths FILE's ### Files changed lists, one per line.
_sprintbias_changed_files() {
    sprintbias_declared_files "$1" all | awk -F'\t' '$1 == "F" { print $2 }'
}

# _sprintbias_files_owner LINES IDS -> "ID<TAB>reason" for the member of IDS whose ### Files
# changed share the most files with what LINES name (ties: list order); nothing when none does.
# The files half of _sprintbias_fix_owner; work's proof step blames by this alone.
_sprintbias_files_owner() {
    local named id path files n best="" bestn=0
    named=$(_sprintbias_fail_files "$1")
    [ -n "$named" ] || return 0
    for id in $2; do
        path=$(sprintbias_task_path "$id" 2>/dev/null) || continue
        files=$(_sprintbias_changed_files "$path")
        [ -n "$files" ] || continue
        n=$(_sprintbias_files_overlap "$named" "$files")
        [ "$n" -gt "$bestn" ] && { best="$id"; bestn="$n"; }
    done
    [ -n "$best" ] && printf '%s\tthe failure names files it changed' "$best"
    return 0
}

# _sprintbias_fix_owner CMD LINES IDS -> "ID<TAB>reason" for the member that owns a failing
# command: the first whose **Tests** runs CMD, else _sprintbias_files_owner; nothing when none does.
_sprintbias_fix_owner() {
    local cmd="$1" id path k p a c key _sb_key
    _sprintbias_cmd_key_v "$cmd"; key="$_sb_key"
    for id in $3; do
        path=$(sprintbias_task_path "$id" 2>/dev/null) || continue
        while IFS=$'\t' read -r k p a; do
            [ "$k" = check ] || continue
            c="$(sprintbias_test_cmd "$p")${a:+ $a}"
            _sprintbias_cmd_key_v "$c"
            [ "$_sb_key" = "$key" ] && { printf '%s\tits **Tests** runs it' "$id"; return 0; }
        done <<EOT
$(sprintbias_tests_entries "$(sprintbias_task_tests "$path")")
EOT
    done
    _sprintbias_files_owner "$2" "$3"
}

# sprintbias_proof_blame FILE PROOF_FAIL -> when the failure in PROOF_FAIL ("Failing command:
# CMD (exit N)", then its lines) names files another member of FILE's plan, in review/ or done/,
# changed (### Files changed) and FILE changed none of them, file the fix on that member
# (sprintbias_fix_pass --among, so the plan's round cap holds) and add it to FILE's **Depends on**
# (and FILE to its **Dependents**). Blamed by files alone: members often share a test script.
# Sets SPRINTBIAS_BLAME_OWNER and SPRINTBIAS_FIX_ID; 0 filed, 1 not filed, 2 no such owner.
sprintbias_proof_blame() {
    local file="$1" plan pfile id self ids="" named own lines cmd how deps
    SPRINTBIAS_BLAME_OWNER=""
    plan=$(sprintbias_meta_value "$file" Plan); plan="${plan//[^0-9]/}"
    [ -n "$plan" ] && pfile=$(sprintbias_find_plan "$plan" 2>/dev/null) && [ -f "$pfile" ] || return 2
    # The harness's own rerun lines (↻ rerun …: CMD, ■ same failure) name the test, not the code.
    lines=$(tail -n +2 "$2" 2>/dev/null | grep -vE '^[[:space:]]*(↻|■) ' || true)
    named=$(_sprintbias_fail_files "$lines"); [ -n "$named" ] || return 2
    own=$(_sprintbias_changed_files "$file")
    [ -z "$own" ] || [ "$(_sprintbias_files_overlap "$named" "$own")" -eq 0 ] || return 2
    self=$(task_id "$file"); self=$((10#$self))
    for id in $(sprintbias_plan_member_ids "$pfile"); do
        [ "$id" = "$self" ] && continue
        case "$(sprintbias_task_stage "$id" 2>/dev/null)" in review|done) ids="$ids $id" ;; esac
    done
    SPRINTBIAS_BLAME_OWNER=$(_sprintbias_files_owner "$lines" "$ids")
    SPRINTBIAS_BLAME_OWNER="${SPRINTBIAS_BLAME_OWNER%%$'\t'*}"
    [ -n "$SPRINTBIAS_BLAME_OWNER" ] || return 2
    cmd=$(head -n 1 "$2" | sed -E 's/^Failing command: //; s/ \(exit [0-9]+\)$//')
    how=$(head -n 1 "$2" | sed -nE 's/.* \(exit ([0-9]+)\)$/\1/p')
    # FILE is itself the open fix for CMD: the fix pass would note on it, and it would wait on itself.
    [ "$(_sprintbias_open_fix_for "$cmd")" != "$file" ] || return 2
    sprintbias_fix_pass --plan "$pfile" --among "$SPRINTBIAS_BLAME_OWNER" -- "$cmd" "${how:-1}" \
        "$(tail -n +2 "$2")" || return 1
    [ -n "$SPRINTBIAS_FIX_ID" ] || return 1
    deps=$(sprintbias_meta_value "$file" "Depends on" | tr -d '\r')
    case "$deps" in ""|[Nn][Oo][Nn][Ee]) deps="$SPRINTBIAS_FIX_ID" ;; *) deps="$deps, $SPRINTBIAS_FIX_ID" ;; esac
    _sprintbias_write_field "$file" "Depends on" "$deps" || true
    sprintbias_ensure_reciprocal "$SPRINTBIAS_FIX_ID" "$self" > /dev/null || true
    return 0
}

# _sprintbias_open_fix_for CMD -> the path of an open fix task (outside done/, with a **Found by**
# line) whose **Tests** is CMD; nothing when none is.
_sprintbias_open_fix_for() {
    local f key _sb_key
    _sprintbias_cmd_key_v "$1"; key="$_sb_key"
    for f in docs/tasks/backlog/*.md docs/tasks/next/*.md docs/tasks/doing/*.md \
             docs/tasks/review/*.md; do
        [ -f "$f" ] && sprintbias_is_task_name "${f##*/}" || continue
        [ -n "$(sprintbias_meta_value "$f" "Found by")" ] || continue
        _sprintbias_cmd_key_v "$(sprintbias_task_tests "$f")"
        [ "$_sb_key" = "$key" ] && { printf '%s' "$f"; return 0; }
    done
    return 0
}

# _sprintbias_open_task_titled TITLE -> the path of an open task (outside done/) with TITLE.
_sprintbias_open_task_titled() {
    local f
    for f in docs/tasks/backlog/*.md docs/tasks/next/*.md docs/tasks/doing/*.md \
             docs/tasks/review/*.md; do
        [ -f "$f" ] && sprintbias_is_task_name "${f##*/}" || continue
        [ "$(task_title "$f")" = "$1" ] && { printf '%s' "$f"; return 0; }
    done
    return 0
}

# _sprintbias_fix_rounds PLAN_FILE -> how many '- Round N' lines its ## Fix pass holds.
_sprintbias_fix_rounds() {
    awk '/^## Fix pass[[:space:]]*$/ { on = 1; next } on && /^## / { on = 0 }
         on && /^- Round [0-9]+ / { n++ } END { print n + 0 }' "$1" 2>/dev/null || echo 0
}

# _sprintbias_fill_task FILE -> rewrite FILE's ## Problem with $SB_PROB, its Done when with $SB_DW,
# empty its Signoff (human), and open a ## Test log with $SB_LOG after its References.
_sprintbias_fill_task() {
    awk '
        /^## Problem[[:space:]]*$/ { print; print ""; print ENVIRON["SB_PROB"]; print ""; skip = 1; next }
        /^## Done when \(automated\)[[:space:]]*$/ { print; print ""; printf "%s", ENVIRON["SB_DW"]; print ""; skip = 1; next }
        /^## Signoff \(human\)[[:space:]]*$/ { print; print ""; skip = 1; next }
        /^## References[[:space:]]*$/ { print; print ""; print "## Test log"; print ""; print ENVIRON["SB_LOG"]; print ""; skip = 1; next }
        /^## / { skip = 0 }
        /^<!-- sb:hint  After work only/ || /^<!-- sb:hint[[:space:]]*$/ { skip = 0 }
        skip { next }
        { print }' "$1" > "$1.tmp" && mv "$1.tmp" "$1"
}

# _sprintbias_fix_bug CMD HOW LINES FIX_ID [PLAN_ID] [SPAN] -> a bug report for a failure no member
# owns, carrying '**Fix task**: #FIX_ID'; proof.sh removes it once that fix lands. SPAN is CMD as a
# code span (default `CMD`). Prints its path.
_sprintbias_fix_bug() {
    local out path what
    case "$2" in flaky*) what="Flaky test" ;; *) what="Failing test" ;; esac
    local where="no plan"; [ -z "$5" ] || where="plan $5"
    out="$(bash "$_SPRINTBIAS_LIB_DIR/scripts/create-bug.sh" "$what: ${1//\`/} ($where)" 2>&1 </dev/null)" || true
    where="the fix pass, and no task owns it"
    [ -z "$5" ] || where="plan $5's fix pass, and no member of the plan owns it"
    path="$(printf '%s\n' "$out" | LC_ALL=C tr -d '\033' | grep -o 'docs/bugs/[^[:space:]]*\.md' | tail -1)" || true
    if [ -z "$path" ] || [ ! -f "$path" ]; then
        echo "⚠ Could not file the bug report for ${6:-\`$1\`} (./sprint.sh newbug: $(printf '%s' "$out" | LC_ALL=C tr -d '\033' | sed 's/\[[0-9;]*m//g' | head -1)); fix task #$4 tracks it." >&2
        return 0
    fi
    SB_CMD="${6:-\`$1\`}" SB_HOW="$2" SB_LINES="$3" SB_FID="$4" SB_WHERE="$where" LC_ALL=C awk '
        BEGIN { c = ENVIRON["SB_CMD"]
            w = ENVIRON["SB_WHERE"]
            body["## Problem"] = c " " ENVIRON["SB_HOW"] " at " w ". Fix task #" ENVIRON["SB_FID"] " fixes it; this report stays open until that fix lands.\n\nIts failure lines:\n\n" ENVIRON["SB_LINES"]
            body["## Steps to reproduce"] = "1. From the project root, run " c ".\n2. Read the failure lines it prints."
            body["## Success criteria"] = "- [ ] " c " passes on every run."
            body["## Notes"] = "" }
        incom { if (index($0, "-->")) incom = 0; next }
        /^<!--/ { if (!index($0, "-->")) incom = 1; next }
        /^## / { skip = 0 }
        /^\*\*Created\*\*:/ { print; print "**Fix task**: #" ENVIRON["SB_FID"]; next }
        ($0 in body) { print; print ""; if (body[$0] != "") { print body[$0]; print "" }; skip = 1; next }
        skip { next }
        { sub(/\[CRITICAL [|] HIGH [|] MEDIUM [|] LOW\]/, "MEDIUM"); print }
    ' "$path" > "$path.tmp" && mv "$path.tmp" "$path"
    printf '%s' "$path"
}

# sprintbias_fix_bugs_close ID -> remove each open bug report whose **Fix task** is #ID (its fix
# just passed proof), through git when present; prints one line per report removed.
sprintbias_fix_bugs_close() {
    local f
    for f in docs/bugs/[0-9]*.md; do
        [ -f "$f" ] || continue
        grep -qE "^\*\*Fix task\*\*: #0*$1([^0-9]|$)" "$f" || continue
        git rm -q "$f" 2>/dev/null || rm -f "$f"
        echo "✓ Bug report closed: $f (fixed by #$1)"
    done
    return 0
}

# _sprintbias_fix_lock FN ARGS… — FN under the fix-pass lock, which holds its owner's pid, so
# parallel landings never file one failure twice. A dead owner's lock is taken at once, a pid-less
# one after ~10s; a live owner is waited on (it may be slow on a busy machine) for up to ~60s,
# then FN runs anyway. Returns FN's status.
_sprintbias_fix_lock() {
    local lock tries=0 held=0 pid rc=0
    mkdir -p docs/tmp 2>/dev/null
    lock="docs/tmp/.sprint-fix-pass.lock"
    while [ "$tries" -lt 600 ]; do
        if mkdir "$lock" 2>/dev/null; then echo "$$" > "$lock/pid"; held=1; break; fi
        tries=$((tries + 1))
        pid="$(cat "$lock/pid" 2>/dev/null)" || pid=""
        if { [ -n "$pid" ] && ! kill -0 "$pid" 2>/dev/null; } || { [ -z "$pid" ] && [ "$tries" -ge 100 ]; }; then
            rm -rf "$lock"; continue
        fi
        sleep 0.1
    done
    "$@" || rc=$?
    [ "$held" -eq 1 ] && rm -rf "$lock"
    return "$rc"
}

# sprintbias_fix_pass [--plan PLAN_FILE] [--owner ID] [--among "IDS"] -- CMD HOW LINES [CMD HOW LINES …]
# -> fix every failure. Each failure is a triple: the failing command, how it failed (an exit
# code, "timed out after Ns", or "flaky: …" for one that failed and then passed its rerun) and its
# failure lines. Each command gets one fix task (sprintbias_file_fix_task, **Found by**: agent,
# the command as **Tests**) on its owner: --owner, else the member of IDS (default: the plan's
# members) whose **Tests** runs it, else whose ### Files changed the failure names. No owner: a
# plan-level fix (with no plan, a backlog/ fix task) and a bug report (**Fix task**: #N). A command an open fix task already runs gets
# a dated ## Test log note on that task instead. An empty CMD is a person's report (the human
# test, ship --reject): it needs --owner and keeps the owner's **Tests**.
# The plan (--plan, else the owner's **Plan**) records each call as one '- Round N' line under
# ## Fix pass. After round 10 a failing command gets one backlog/ research task instead of a fix
# (a person's report still gets its fix). Sets SPRINTBIAS_FIX_IDS (one id per failure, in order;
# empty for one that failed to file), SPRINTBIAS_FIX_ID (the last) and SPRINTBIAS_RESEARCH_IDS.
# Returns 0 when it filed or noted fixes, 3 when it filed research tasks (the caller ends its run
# and names them), 1 when a failure could not be filed.
# --case (the breaker's outside failures): a failing test script's fix adds a case for the failure
# to it; a command that is no test script under the test roots is filed fenced in Problem, with
# **Tests** left for the fix worker and a Done when that asks for a case in an existing test script.
sprintbias_fix_pass() { _sprintbias_fix_lock _sprintbias_fix_pass_locked "$@"; }
_sprintbias_fix_pass_locked() {
    local plan_file="" owner="" among="" pid="" opath p rounds round today rc=0 stopped=0 casem=0
    local cmd how lines o why title fix fid first kind prob dw log tried f t entries="" rid tl span tcmd
    while [ "$#" -gt 0 ]; do
        case "$1" in
            --plan) plan_file="$2"; shift 2 ;;
            --owner) owner="${2#\#}"; shift 2 ;;
            --among) among="$2"; shift 2 ;;
            --case) casem=1; shift ;;
            --) shift; break ;;
            *) break ;;
        esac
    done
    SPRINTBIAS_FIX_IDS=(); SPRINTBIAS_RESEARCH_IDS=""; SPRINTBIAS_FIX_ID=""
    if [ "$#" -eq 0 ] || [ $(( $# % 3 )) -ne 0 ]; then
        echo "✗ The fix pass takes failures as CMD HOW LINES triples." >&2; return 1
    fi
    if [ -z "$plan_file" ] && [ -n "$owner" ]; then
        opath=$(sprintbias_task_path "$owner" 2>/dev/null) || opath=""
        p=$(sprintbias_meta_value "$opath" "Plan" 2>/dev/null) || p=""; p="${p//[^0-9]/}"
        [ -n "$p" ] && plan_file=$(sprintbias_find_plan "$p" 2>/dev/null || true)
    fi
    [ -n "$plan_file" ] && [ -f "$plan_file" ] && pid=$(sprintbias_plan_file_id "$plan_file") || plan_file=""
    [ -n "$among" ] || [ -z "$plan_file" ] || among=$(sprintbias_plan_member_ids "$plan_file" | tr '\n' ' ')
    rounds=0; [ -z "$pid" ] || rounds=$(_sprintbias_fix_rounds "$plan_file")
    round=$((rounds + 1))
    today="${SPRINTBIAS_TODAY:-$(date +%Y-%m-%d)}"

    while [ "$#" -ge 3 ]; do
        cmd="$(printf '%s' "$1" | LC_ALL=C tr '\r\n' '  ')"; how="$2"; lines="$3"; shift 3
        [ -n "$(printf '%s' "$lines" | tr -d '[:space:]')" ] || lines="      (output not kept)"
        if [ -z "$cmd" ]; then
            # A person's report: the owner keeps its **Tests**; the title names the report.
            first=$(printf '%s\n' "$lines" | awk '/[^[:space:]]/ { sub(/^[[:space:]]*([-*][[:space:]]+)?/, ""); print; exit }')
            if [ -z "$owner" ]; then
                echo "✗ A failure with no command needs its owner (--owner ID)." >&2
                SPRINTBIAS_FIX_IDS+=(""); rc=1; continue
            fi
            if sprintbias_file_fix_task "$owner" "$lines" "Fix #$owner: $(printf '%s' "$first" | cut -c1-60)"; then
                SPRINTBIAS_FIX_IDS+=("$SPRINTBIAS_FIX_ID")
                entries="${entries:+$entries; }#$owner: $(printf '%s' "$first" | cut -c1-60) → #$SPRINTBIAS_FIX_ID"
            else SPRINTBIAS_FIX_IDS+=(""); rc=1; fi
            continue
        fi
        case "$how" in
            ''|*[!0-9]*) ;;
            *) how="exited $how" ;;
        esac
        span=$(_sb_code_span "$cmd"); tcmd="$cmd"
        [ "$casem" -eq 1 ] && ! _sb_is_test_script "$cmd" && tcmd=""
        case "$how" in
            flaky*) kind=flaky ;;
            "timed out"*) kind=hung ;;
            *) kind=fail ;;
        esac

        if [ -n "$pid" ] && [ "$rounds" -ge 10 ]; then
            # After round 10: study it, in place of an 11th fix.
            title="Research: ${cmd//\`/} still fails after 10 fix rounds"
            tried=$(SB_C="$span → #" awk 'BEGIN { c = ENVIRON["SB_C"] } /^## Fix pass[[:space:]]*$/ { on = 1; next } on && /^## / { on = 0 }
                on && /^- Round / { s = $0; while ((i = index(s, c)) > 0) { s = substr(s, i + length(c)); match(s, /^[0-9]+/); if (RLENGTH > 0) print substr(s, 1, RLENGTH) } }' "$plan_file" | awk '!seen[$0]++')
            f=$(_sprintbias_open_task_titled "$title")
            if [ -n "$f" ]; then
                sprintbias_add_test_log "$f" "- $today · still fails after round $rounds ($how):"$'\n\n'"$lines"
                rid=$(task_id "$f")
            else
                fix=$(sprintbias_new_task "$title") || { SPRINTBIAS_FIX_IDS+=(""); rc=1; continue; }
                rid=$(task_id "$fix")
                log=""; tl="none were filed"
                [ -z "$tried" ] || tl=$(printf '#%s\n' $tried | paste -sd ',' - | sed 's/,/, /g')
                for t in $tried; do
                    f=$(sprintbias_task_path "$t" 2>/dev/null) || continue
                    log="$log- fix #$t ($(sprintbias_task_stage "$t")):"$'\n\n'"$(awk '/^## Test log[[:space:]]*$/ { on = 1; next } on && /^## / { exit } on' "$f")"$'\n\n'
                done
                log="$log- $today · still fails after round $rounds ($how):"$'\n\n'"$lines"
                SB_PROB="Plan $pid's fix pass ran $rounds rounds and $span still fails, so it needs study before another fix. The fix tasks already tried: $tl. Every round's failure lines are under ## Test log. Find why the fixes did not hold (a wrong owner, a cause outside the plan, a test that checks the wrong thing). This task is not a plan member; plan $pid stays open until $span passes." \
                SB_DW="- [ ] The cause is named and $span passes, or a filled task names the change that makes it pass.
" SB_LOG="$log" _sprintbias_fill_task "$fix"
                echo "✗ Research task #$rid → $fix"
            fi
            SPRINTBIAS_RESEARCH_IDS="${SPRINTBIAS_RESEARCH_IDS:+$SPRINTBIAS_RESEARCH_IDS }$rid"
            SPRINTBIAS_FIX_IDS+=("$rid")
            entries="${entries:+$entries; }$span → research #$rid"
            stopped=1; continue
        fi

        f=""; [ -z "$tcmd" ] || f=$(_sprintbias_open_fix_for "$cmd")
        if [ -n "$f" ]; then
            fid=$(task_id "$f")
            sprintbias_add_test_log "$f" "- $today · fix pass${pid:+ round $round of plan $pid}: $span $how again:"$'\n\n'"$lines"
            echo "↺ $span $how; noted on open fix task #$fid"
            SPRINTBIAS_FIX_IDS+=("$fid"); SPRINTBIAS_FIX_ID="$fid"
            entries="${entries:+$entries; }$span → #$fid (noted)"
            continue
        fi

        o="$owner"; why="it ran as #$owner's own test"
        if [ -z "$o" ]; then
            o=$(_sprintbias_fix_owner "$cmd" "$lines" "$among"); why="${o#*$'\t'}"; o="${o%%$'\t'*}"
        fi
        case "$kind" in
            flaky) prob="$span failed, then passed on its rerun ($how). A test that fails only sometimes hides real failures and trains everyone to ignore a red run. Find what makes it flaky (timing, order, shared state) and fix it, or delete it when another test proves the same behavior."
                   dw="- [ ] $span passes on every run, or it is deleted and the test that proves the same behavior is named here."
                   title="flaky" ;;
            hung)  prob="$span hung and was stopped ($how), with no rerun. A hang holds the whole run. Find what it waits on (a port, a prompt, a watcher) and fix it."
                   dw="- [ ] $span finishes within TEST_TIMEOUT and passes."
                   title="hangs" ;;
            *)     prob="$span $how. Fix what it reports: the code when the code is wrong, the test when the test is wrong."
                   dw="- [ ] $span passes."
                   title="fails" ;;
        esac
        if [ "$casem" -eq 1 ] && [ -z "$tcmd" ]; then
            prob="The breaker's repro $how. It is no test script under the test roots, so it cannot be **Tests**; the command, whole:"$'\n\n'"$(_sb_fenced "$cmd")"$'\n\n'"Add a case for this failure to the existing test script for its area, name that script in **Tests**, and fix what it reports."
            dw="- [ ] An existing test script holds a case for this failure (the repro under ## Problem), passes, and is named in **Tests**."
        elif [ "$casem" -eq 1 ] && [ "$kind" = fail ]; then
            prob="$span $how. Add a case for this failure to it, then fix what it reports: the code when the code is wrong, the test when the test is wrong."
            dw="- [ ] $span passes and holds a case for this failure."
        fi
        [ "$title" = flaky ] && title="${cmd//\`/} is flaky" || title="${cmd//\`/} $title"
        log="fix pass${pid:+ round $round of plan $pid}: $span $how"
        if [ -n "$o" ]; then
            prob="$prob It is filed on #$o because $why. Its failure lines:"$'\n\n'"$lines"
            if SPRINTBIAS_FIX_FOUND_BY=agent SPRINTBIAS_FIX_CMD="$cmd" SPRINTBIAS_FIX_TESTS="$tcmd" SPRINTBIAS_FIX_DONE="$dw" \
               SPRINTBIAS_FIX_PROBLEM="$prob" SPRINTBIAS_FIX_LOG="$log" SPRINTBIAS_FIX_SUMMARY="fix pass: $span $how" \
               sprintbias_file_fix_task "$o" "$lines" "Fix #$o: $(printf '%s' "$title" | cut -c1-70)"; then
                SPRINTBIAS_FIX_IDS+=("$SPRINTBIAS_FIX_ID")
                entries="${entries:+$entries; }$span → #$SPRINTBIAS_FIX_ID"
            else SPRINTBIAS_FIX_IDS+=(""); rc=1; fi
            continue
        fi
        if [ -z "$plan_file" ]; then
            # No plan and no owner: a standalone fix task in backlog/, and its bug report.
            prob="$prob No task's **Tests** runs it and its failure names no task's files; a bug report tracks it until this fix lands. Its failure lines:"$'\n\n'"$lines"
            fix=$(sprintbias_new_task "Fix: $(printf '%s' "$title" | cut -c1-70)") || { SPRINTBIAS_FIX_IDS+=(""); rc=1; continue; }
            fid=$(task_id "$fix")
            _sprintbias_write_field "$fix" "Found by" agent || true
            [ -z "$tcmd" ] || _sprintbias_write_field "$fix" "Tests" "$tcmd" || true
            SB_PROB="$prob" SB_DW="$dw"$'\n' SB_LOG="- $today · $log:"$'\n\n'"$lines" _sprintbias_fill_task "$fix"
            echo "✓ Filed fix task #$fid → $fix"
            f=$(_sprintbias_fix_bug "$cmd" "$how" "$lines" "$fid" "" "$span")
            [ -z "$f" ] || { echo "  Bug report: $f"; sprintbias_add_test_log "$fix" "- $today · bug report $f closes when this lands"; }
            SPRINTBIAS_FIX_ID="$fid"; SPRINTBIAS_FIX_IDS+=("$fid")
            continue
        fi
        prob="$prob No member's **Tests** runs it and its failure names no member's files, so it may predate the plan; a bug report tracks it until this fix lands. Its failure lines:"$'\n\n'"$lines"
        if SPRINTBIAS_FIX_FOUND_BY=agent SPRINTBIAS_FIX_CMD="$cmd" SPRINTBIAS_FIX_DONE="$dw" SPRINTBIAS_FIX_LOG="$log" \
           sprintbias_file_fix_task "" "$lines" "Fix plan $pid: $(printf '%s' "$title" | cut -c1-70)" "$plan_file" "$tcmd" "$prob"; then
            fid="$SPRINTBIAS_FIX_ID"
            f=$(_sprintbias_fix_bug "$cmd" "$how" "$lines" "$fid" "$pid" "$span")
            [ -z "$f" ] || { echo "  Bug report: $f"; sprintbias_add_test_log "$SPRINTBIAS_FIX_TASK" "- $today · bug report $f closes when this lands"; }
            SPRINTBIAS_FIX_ID="$fid"; SPRINTBIAS_FIX_IDS+=("$fid")
            entries="${entries:+$entries; }$span → #$fid (bug)"
        else SPRINTBIAS_FIX_IDS+=(""); rc=1; fi
    done

    if [ -n "$pid" ] && [ -n "$entries" ]; then
        if [ "$stopped" -eq 1 ]; then
            _sprintbias_section_append "$plan_file" "Fix pass" "- After round $rounds · $today · $entries" || true
        else
            _sprintbias_section_append "$plan_file" "Fix pass" "- Round $round · $today · $entries" || true
        fi
    fi
    [ "$stopped" -eq 1 ] && return 3
    return "$rc"
}

# sprintbias_plan_live_member PLAN_FILE — the first member a live work run
# still holds; 1 when none. ship plan:N waits for that run to end.
sprintbias_plan_live_member() {
    local mid f
    for mid in $(sprintbias_plan_member_ids "$1"); do
        f=$(sprintbias_task_path "$mid" 2>/dev/null) || continue
        sprintbias_run_live "$(basename "$f")" && { printf '%s' "$mid"; return 0; }
    done
    return 1
}

# sprintbias_break_lanes FILE… -> one line per lane (longest first) of 0-based FILE indexes run in
# order; tasks sharing a ### Files changed code path, or with no list, share a lane.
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

# sprintbias_break_signoff JOBS DRY FILE… — breaker before sign-off on each FILE with no
# **Breaker**: line or a not-run one (so ship <id> re-runs it by hand); never blocks. First, each
# FILE's ### Outside failures go to the fix pass (an emit-mode breaker's). Sets
# SPRINTBIAS_BREAK_LOST and SPRINTBIAS_BREAK_EMIT. DRY=1 lists only. Returns 0; does nothing
# when BREAK is off. Emit mode prints the breaker prompt for the agent to run.
sprintbias_break_signoff() {
    local jobs="$1" dry="$2" f todo=() i n id b today
    shift 2
    SPRINTBIAS_BREAK_LOST=""; SPRINTBIAS_BREAK_EMIT=0
    sprintbias_break_on || return 0
    for f in "$@"; do
        [ -f "$f" ] || continue
        sprintbias_is_human_task "$f" && continue
        [ "$dry" -eq 1 ] || sprintbias_break_route "$f"
        b="$(sprintbias_break_line "$f")"
        case "$b" in ""|"not run"*) todo+=("$f") ;; esac
    done
    n=${#todo[@]}
    [ "$n" -gt 0 ] || return 0
    echo "▸ Checking $n task(s) before sign-off (breaker)…"
    if [ "$dry" -eq 1 ]; then
        for f in "${todo[@]}"; do echo "  #$(task_id "$f")  would be checked  $(task_title "$f")"; done
        return 0
    fi
    # A not-run line is cleared so this run writes the one current line.
    for f in "${todo[@]}"; do
        awk '/^\*\*Breaker\*\*:[[:space:]]*not run/ { next } { print }' "$f" > "$f.tmp" && mv "$f.tmp" "$f"
    done
    if [ "$(sprintbias_ai_mode)" = "emit" ]; then
        _sprintbias_break_emit "${todo[@]}"
        SPRINTBIAS_BREAK_EMIT=1
        return 0
    fi
    mkdir -p docs/tmp
    local tmp lane l=0 k ps pids=() held=() live=() slot lanes; tmp="$(mktemp -d "${TMPDIR:-/tmp}/sb-break.XXXXXX")"
    [ "${jobs:-1}" -ge 1 ] 2>/dev/null || jobs=1
    lanes="$(sprintbias_break_lanes "${todo[@]}")"
    # Tasks that changed a common file share a lane and run one after another,
    # so two breakers never edit the same file at once. Lanes run in parallel,
    # each on its own claimed SPRINTBIAS_SLOT so their tests keep data apart;
    # one lane at a time runs on this run's own slot.
    [ "$(printf '%s\n' "$lanes" | grep -c .)" -gt 1 ] || jobs=1
    while IFS= read -r lane; do
        [ -n "$lane" ] || continue
        # A lane that ended frees its slot (its "pid:slot" leaves held).
        live=()
        for ps in ${held[@]+"${held[@]}"}; do
            if kill -0 "${ps%%:*}" 2>/dev/null; then live+=("$ps"); else sprintbias_slot_release "${ps#*:}"; fi
        done
        held=(${live[@]+"${live[@]}"})
        slot=""; [ "$jobs" -eq 1 ] || { sprintbias_slot_claim job; slot="$_sb_slot"; }
        ( [ "$jobs" -eq 1 ] || sprintbias_slot_env "$slot"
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
        pids+=("$!"); [ "$jobs" -eq 1 ] || held+=("$!:$slot")
        # A free slot: wait until fewer than JOBS lanes run (bash 3.2 has no wait -n).
        while :; do
            l=0
            for k in "${pids[@]}"; do kill -0 "$k" 2>/dev/null && l=$((l + 1)); done
            [ "$l" -lt "$jobs" ] && break
            sleep 1
        done
    done <<EOT
$lanes
EOT
    wait
    for ps in ${held[@]+"${held[@]}"}; do sprintbias_slot_release "${ps#*:}"; done
    today="${SPRINTBIAS_TODAY:-$(date +%Y-%m-%d)}"
    i=0
    for f in "${todo[@]}"; do
        id="$(task_id "$f")"
        local had=0 rc=1
        [ -f "$tmp/$i" ] && read -r had rc < "$tmp/$i"
        i=$((i + 1))
        if [ "$rc" -ne 0 ] && [ -z "$(sprintbias_break_line "$f")" ]; then
            printf '\n**Breaker**: not run (crashed or timed out, %s) — re-run: ./sprint.sh ship %s\n' "$today" "$id" >> "$f"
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

# _sprintbias_break_emit FILE… — emit mode: print the breaker prompt for the agent to run on
# each FILE (a fresh subagent each where the tier has them), then ship again.
_sprintbias_break_emit() {
    local f list="" how
    for f in "$@"; do list="$list
- $f"; done
    if sprintbias_orchestration_capable; then
        how="For each task below, launch $(sprintbias_subagent_own_fresh work) whose entire
instruction is the breaker rule, with <task file> set to that task:
---
$(sprintbias_subagent_no_nest)"
    else
        how="Work the tasks below one at a time; reset your focus before each and
follow the breaker rule, with <task file> set to that task:
---"
    fi
    sprintbias_run -p "You are running the SprintBias breaker on work in review: $# task(s).
$(sprintbias_orient)

$how
$(sprintbias_break_rule "<task file>")
---
Tasks:$list

When every task is done, print one line per task: #<id>  **Breaker**: <its line>,
then: ▸ Breaker: <N> task(s) checked — next: ./sprint.sh ship (it files each ### Outside failures line, then signs off)"
}

# sprintbias_break_route FILE — send each unfiled line under FILE's ### Outside failures (the
# breaker's cases outside its task's files: - `SCRIPT` — expected: E; actual: A, with an optional
# fenced probe right under it) to the fix pass in --case mode, among the plan's other members, and
# mark the line → #N. A line already marked is skipped. The command is everything between the
# line's first and last backtick before its last "expected:", so a backtick inside stays whole.
# Only the section after ## Completed and outside fences counts, as the Proof line readers do,
# so a fenced example elsewhere in the task never files a fix.
# _SB_OUTSIDE_AWK sets sec=1 on each line of that section (the heading and fence lines excluded).
_SB_OUTSIDE_AWK="$SPRINTBIAS_AWK_FENCE"'{ hdr = 0; isf = sb_fence($0, fence) }
    isf { fence = !fence }
    !isf && !fence && /^## Completed[[:space:]]*$/ { done = 1 }
    !isf && !fence && /^#/ { on = (done && $0 ~ /^### Outside failures[[:space:]]*$/); hdr = 1 }
    { sec = (on && !isf && !fence && !hdr) }'

# _sb_break_probe FILE N -> the body of the fence that follows line N (blank lines between
# allowed), its indentation removed; nothing when the next non-blank line opens no fence.
_sb_break_probe() {
    LC_ALL=C awk -v k="$2" "$SPRINTBIAS_AWK_FENCE"'
        NR <= k { next }
        !inb && /^[ \t\r]*$/ { next }
        !inb { if (!sb_fence($0, 0)) exit; inb = 1; t = $0; sub(/[^ \t].*/, "", t); ind = length(t); next }
        sb_fence($0, 1) { exit }
        { s = $0; i = 0; while (i < ind && substr(s, 1, 1) ~ /[ \t]/) { s = substr(s, 2); i++ }; print s }' "$1"
}

# _sb_tick_run STR -> the length of STR's longest backtick run (0 when none).
_sb_tick_run() {
    printf '%s\n' "$1" | LC_ALL=C awk '{ while (match($0, /`+/)) { if (RLENGTH > m) m = RLENGTH; $0 = substr($0, RSTART + RLENGTH) } }
        END { print m + 0 }'
}
# _sb_code_span STR -> STR as one inline code span, whole whatever backticks it holds.
_sb_code_span() {
    local n f; n=$(_sb_tick_run "$1")
    [ "$n" -eq 0 ] && { printf '`%s`' "$1"; return 0; }
    f=$(printf "%$((n + 1))s" "" | tr ' ' '`'); printf '%s %s %s' "$f" "$1" "$f"
}
# _sb_fenced STR -> STR as a fenced block, its fence one backtick longer than any run inside.
_sb_fenced() {
    local n f; n=$(_sb_tick_run "$1"); [ "$n" -ge 3 ] && n=$((n + 1)) || n=3
    f=$(printf "%${n}s" "" | tr ' ' '`'); printf '%s\n%s\n%s' "$f" "$1" "$f"
}

# _sb_is_test_script CMD -> 0 when CMD runs only test scripts under the test roots (with their
# arguments), the one form **Tests** runs; 1 for anything else (an inline probe, a pipeline).
_sb_is_test_script() {
    local k p a any=1
    # Ship passes a script's arguments as plain words, so shell syntax (a pipe, a redirect, an
    # &&, a substitution, quotes) would reach the script as arguments, not run.
    case "$1" in *[\|\&\<\>\$\`\'\"\(\)]*) return 1 ;; esac
    while IFS=$'\t' read -r k p a; do
        case "$k" in
            check) sprintbias_test_in_root "$p" || return 1; any=0 ;;
            prose) return 1 ;;
        esac
    done <<EOT
$(sprintbias_tests_entries "$1")
EOT
    return "$any"
}

sprintbias_break_route() {
    local file="$1" id plan among="" mid l nr cmd rest pre tail exp act how probe n=0 i fails=() lines=()
    [ -f "$file" ] && grep -q '^### Outside failures' "$file" || return 0
    id=$(task_id "$file")
    while IFS= read -r l; do
        nr="${l%%$'\t'*}"; l="${l#*$'\t'}"
        case "$l" in *" → #"[0-9]*) continue ;; esac
        case "$l" in [-*]*\`*) ;; *) continue ;; esac
        rest="${l#?}"; rest="${rest#"${rest%%[![:space:]]*}"}"
        case "$rest" in \`*) ;; *) continue ;; esac
        case "$rest" in *expected:*) pre="${rest%expected:*}"; tail="expected:${rest##*expected:}" ;; *) pre="$rest"; tail="" ;; esac
        # The span ends at the last backtick before "expected:" (a dash or space may follow it).
        pre="${pre%"${pre##*\`}"}"
        cmd="${pre#"${pre%%[!\`]*}"}"; cmd="${cmd%"${cmd##*[!\`]}"}"
        cmd="${cmd#"${cmd%%[![:space:]]*}"}"; cmd="${cmd%"${cmd##*[![:space:]]}"}"
        [ -n "$cmd" ] || continue
        exp=$(printf '%s' "$tail" | sed -n 's/.*expected:[[:space:]]*\(.*\);[[:space:]]*actual:.*/\1/p')
        act=$(printf '%s' "$tail" | sed -n 's/.*actual:[[:space:]]*//p')
        case "$act" in [Ff]laky*) how="flaky: ${act#*: }" ;; *) how="failed: expected ${exp:-(not given)}, got ${act:-(not given)}" ;; esac
        probe=$(_sb_break_probe "$file" "$nr")
        [ -z "$probe" ] || probe=$'\n\n'"The breaker's probe:"$'\n\n'"$(_sb_fenced "$probe")"
        fails+=("$cmd" "$how" "      expected: ${exp:-(not given)}
      actual: ${act:-(not given)}
      found by the breaker on #$id$probe")
        lines+=("$l")
    done < <(awk "$_SB_OUTSIDE_AWK"' sec { print NR "\t" $0 }' "$file")
    [ "${#fails[@]}" -gt 0 ] || return 0
    plan=$(sprintbias_meta_value "$file" Plan 2>/dev/null) || plan=""; plan="${plan//[^0-9]/}"
    [ -z "$plan" ] || plan=$(sprintbias_find_plan "$plan" 2>/dev/null) || plan=""
    if [ -n "$plan" ]; then
        for mid in $(sprintbias_plan_member_ids "$plan"); do [ "$mid" = "$id" ] || among="$among$mid "; done
    fi
    SPRINTBIAS_FIX_IDS=()
    sprintbias_fix_pass --case ${plan:+--plan "$plan"} ${among:+--among "$among"} -- "${fails[@]}" >/dev/null || true
    for ((i = 0; i < ${#lines[@]}; i++)); do
        n="${SPRINTBIAS_FIX_IDS[$i]:-}"; [ -n "$n" ] || continue
        SB_OLD="${lines[$i]}" SB_NEW="${lines[$i]} → #$n" awk "$_SB_OUTSIDE_AWK"'
            sec && !d && $0 == ENVIRON["SB_OLD"] { print ENVIRON["SB_NEW"]; d = 1; next } { print }' "$file" > "$file.tmp" \
            && mv "$file.tmp" "$file"
        echo "  #$id  outside failure → fix task #$n: $(_sb_code_span "${fails[$((i * 3))]}")" | cut -c1-160
    done
    return 0
}

# ── The suite runner ─────────────────────────────────────────────────
# The full suite and its reruns, read by the plan's test task and ship.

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

# _sb_suite_files LOG (above) names the files a failing suite's output names.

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

# ── The human test: writing it ───────────────────────────────────────
# sprintbias_dep_order [--also FN] ID… -> the ids, prerequisites first: each
# follows the listed ids its **Depends on** and `FN TASK_PATH` name, whatever
# their stage. Ties and a cycle keep list order.
sprintbias_dep_order() {
    local also="" all=" " deps=" " id d kind tok path remaining ready x waits
    [ "${1:-}" = "--also" ] && { also="$2"; shift 2; }
    for id in "$@"; do all="$all$id "; done
    for id in $all; do
        d=""
        path="$(sprintbias_task_path "$id" 2>/dev/null || true)"
        while read -r kind tok; do
            [ "$kind" = id ] && [ "$tok" != "$id" ] && case "$all" in *" $tok "*) d="$d$tok " ;; esac
        done <<EOF
$(sprintbias_iter_id_list "$(sprintbias_meta_value "$path" "Depends on")")
EOF
        if [ -n "$also" ] && [ -n "$path" ]; then
            for tok in $("$also" "$path"); do
                [ "$tok" != "$id" ] && case "$all" in *" $tok "*) d="$d$tok " ;; esac
            done
        fi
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

# _sprintbias_plan_member_order PLAN_FILE -> every member id, prerequisites first.
# shellcheck disable=SC2046
_sprintbias_plan_member_order() { sprintbias_dep_order $(sprintbias_plan_member_ids "$1"); }

# _sprintbias_check_tag LINE -> the '#ID' a check is tagged with ('#ID:' and
# '#ID assumed:' share it), or '-' for an untagged check (a plan-level item).
_sprintbias_check_tag() {
    local s="$1"
    s="${s#"${s%%[![:space:]]*}"}"; s="${s#[-*] }"; s="${s#\[[ xX]\] }"
    [[ "$s" =~ ^(#[0-9]+)(\ assumed)?: ]] && { printf '%s' "${BASH_REMATCH[1]}"; return 0; }
    printf '%s' "-"
}

# sprintbias_plan_human_checks PLAN_FILE -> '- [ ] …' checks: each member's ## Signoff (human)
# items ('#ID:'), prerequisites first, then the plan's own. Only Signoff items are checks: a
# worker's ### Assumptions are its calls and print with its Decided lines; an empty '- [ ]' is none.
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
    done
    while IFS= read -r item; do
        [ -n "$item" ] && printf -- '- [ ] %s\n' "$item"
    done <<EOT
$(_sprintbias_items "$plan" signoff)
EOT
    return 0
}

# _sprintbias_human_test_walkthrough CHECKS -> a new human test's ## Signoff (human) body: one
# numbered step per member's checks, the plan's own last; step lines sit between blank lines.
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

# _sprintbias_human_test_place FILE -> insert $SB_ADD checks after the last check with the same
# tag, else under one **New since the last pass.** step; existing lines never move.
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

# _sprintbias_insert_after FILE HEADING_RE ITEM_RE -> insert $SB_ADD after the section's last
# ITEM_RE line (or under the heading; with no heading, after the last ITEM_RE, else at the end).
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

# _sprintbias_human_test_refresh HT CHECKS -> append each check HT lacks (matched by text, checked
# or not). Never rewrites, reorders or drops a line: the person's edits stay, and a run with
# nothing new writes nothing.
_sprintbias_human_test_refresh() {
    local ht="$1" checks="$2" have new="" line
    have=$(_sprintbias_items "$ht" signoff)
    while IFS= read -r line; do
        [ -n "$line" ] || continue
        grep -qxF -- "${line#- \[ \] }" <<<"$have" && continue
        new="$new$line
"
    done <<EOT
$checks
EOT
    [ -n "$new" ] && SB_ADD="$new" _sprintbias_human_test_place "$ht"
    return 0
}

# _sprintbias_signoff_drop FILE -> remove from FILE's ## Signoff (human) each item whose text
# (as _sprintbias_items reads it) is a line of $SB_DROP, and any empty '- [ ]'. The heading,
# comments and every other line stay.
_sprintbias_signoff_drop() {
    awk '
        function keep(s) { kept[++k] = s }
        function flush(   i, m, ls) {
            if (blk != "" && txt != "" && !(txt in drop)) {
                m = split(blk, ls, "\n"); for (i = 1; i < m; i++) keep(ls[i])
            }
            blk = ""; txt = ""
        }
        function emit(   i, prev) {
            print ""; prev = 1
            for (i = 1; i <= k; i++) {
                if (kept[i] !~ /[^[:space:]]/) { if (prev) continue; prev = 1; print ""; continue }
                prev = 0; print kept[i]
            }
            if (!prev) print ""
            k = 0
        }
        BEGIN { n = split(ENVIRON["SB_DROP"], a, "\n"); for (i = 1; i <= n; i++) if (a[i] != "") drop[a[i]] = 1 }
        !seen && /^## Signoff \(human\)[[:space:]]*$/ { print; sec = 1; seen = 1; next }
        sec && /^#/ { flush(); emit(); sec = 0 }
        !sec { print; next }
        incom { flush(); keep($0); if (index($0, "-->")) incom = 0; next }
        index($0, "<!--") { flush(); keep($0); l = $0; sub(/.*<!--/, "", l); if (!index(l, "-->")) incom = 1; next }
        {
            l = $0; sub(/[[:space:]]+$/, "", l)
            if (l !~ /[^[:space:]]/) { flush(); keep(""); next }
            if (l ~ /^\*\*[^*]/) { flush(); keep($0); next }
            if (l ~ /^[[:space:]]*[-*][[:space:]]/) {
                flush(); blk = $0 "\n"
                sub(/^[[:space:]]*[-*][[:space:]]+(\[[ xX]\][[:space:]]*)?/, "", l); txt = l; next
            }
            if (blk != "") { blk = blk $0 "\n"; sub(/^[[:space:]]+/, "", l); txt = txt " " l; next }
            keep($0)
        }
        END { if (sec) { flush(); emit() } }
    ' "$1" > "$1.tmp" && mv "$1.tmp" "$1"
}

# _sprintbias_plan_signoff_move PLAN_FILE HT -> empty each member's and the plan's own
# ## Signoff (human) of every check HT now holds; the headings stay, so a check added later
# moves on the next refresh.
_sprintbias_plan_signoff_move() {
    local plan="$1" have mid path item tag drop
    have=$(_sprintbias_items "$2" signoff)
    for mid in $(sprintbias_plan_member_ids "$plan") plan; do
        if [ "$mid" = plan ]; then path="$plan"; tag=""
        else path=$(sprintbias_task_path "$mid" 2>/dev/null) || continue; tag="#$mid: "
             sprintbias_is_human_task "$path" && continue; fi
        drop=""
        while IFS= read -r item; do
            [ -n "$item" ] && grep -qxF -- "$tag$item" <<<"$have" && drop="$drop$item
"
        done <<EOT
$(_sprintbias_items "$path" signoff)
EOT
        [ -z "$drop" ] || SB_DROP="$drop" _sprintbias_signoff_drop "$path"
    done
    return 0
}

# sprintbias_is_deferred_human_test FILE -> 0 for a human test set aside (**Plan**: none,
# **From plan**: N); it closes on its own with ship --accept <id>.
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
                 docs/tasks/doing/*.md docs/tasks/review/*.md 2>/dev/null || true); do
        sprintbias_is_task_name "${f##*/}" || continue
        from=$(sprintbias_meta_value "$f" "From plan"); from="${from//[[:space:]#\`*]/}"
        sprintbias_id "$from" && [ "$_sb_tid" = "$pid" ] || continue
        sprintbias_is_deferred_human_test "$f" && { printf '%s' "$f"; return 0; }
    done
    return 0
}

# sprintbias_plan_landed PLAN_FILE -> 0 once every member has landed (the plan reads review or
# done) and the plan's test task, when it has one, passed on the files as they stand.
sprintbias_plan_landed() {
    local tt
    case "$(sprintbias_plan_state "$1")" in review|done) ;; *) return 1 ;; esac
    tt=$(sprintbias_plan_test_task "$1")
    [ -z "$tt" ] || sprintbias_plan_test_fresh "$tt"
}

# sprintbias_plan_ensure_human_test PLAN_FILE [--now] -> refresh the plan's human test and print
# its path; a deferred test refreshes and prints nothing. With none, create one (review/, listed
# last; only with checks) once the plan has landed (sprintbias_plan_landed), so the person signs
# off after every automated check; --now creates it before (ship --test-later sets it aside).
sprintbias_plan_ensure_human_test() {
    local plan="$1" now="${2:-}" pid title checks ht fix fid today
    pid=$(sprintbias_plan_file_id "$plan")
    checks=$(sprintbias_plan_human_checks "$plan")
    ht=$(sprintbias_plan_human_test "$plan")
    if [ -n "$ht" ]; then
        _sprintbias_human_test_refresh "$ht" "$checks"; _sprintbias_plan_signoff_move "$plan" "$ht"
        printf '%s' "$ht"
        return 0
    fi
    ht=$(sprintbias_plan_deferred_human_test "$plan")
    if [ -n "$ht" ]; then
        _sprintbias_human_test_refresh "$ht" "$checks"; _sprintbias_plan_signoff_move "$plan" "$ht"
        return 0
    fi
    [ -n "$checks" ] || return 0
    [ "$now" = --now ] || sprintbias_plan_landed "$plan" || return 0

    title=$(grep -m1 '^# ' "$plan" 2>/dev/null | sed 's/^# *//; s/^Plan [0-9]*: *//')
    fix=$(sprintbias_new_task "Human test for plan $pid: $title") || return 1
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

Agents built plan $pid and proved what a machine can. This is the one pass a
person makes in the real world: on hardware, in the live product, by eye, for
the checks no machine can prove.

When you finish this test, close the plan: \`./sprint.sh ship plan:$pid\`.

## Signoff (human)

$(_sprintbias_human_test_walkthrough "$checks")

## Results

<!-- sb:hint  One line per check that failed, in your words:
       - fail: the LED stays red after pairing
     ./sprint.sh ship plan:$pid files each one as a fix task the agents
     build, then asks you to re-run this test. All passed: leave this empty
     and approve the batch. -->
EOT
    move_file "$fix" "docs/tasks/review/${fix##*/}"
    fix="docs/tasks/review/${fix##*/}"
    SB_ADD="- #$fid — Human test for plan $pid
" _sprintbias_insert_after "$plan" '^## Member tasks[[:space:]]*$' '^- (\\[[ xX]\\] )?#[0-9]+'
    _sprintbias_plan_signoff_move "$plan" "$fix"
    printf '%s' "$fix"
}

# ── The plan's test task ─────────────────────────────────────────────
# One harness-run task per plan, 'Tests for plan N: <plan title>', made at plan start and
# listed last among the members. Once every other member lands, work runs it with no AI
# session: each member's **Tests** once, prerequisites first, then the full suite. Every
# failing command goes to the fix pass; the test task waits on the fixes, then runs again.

# sprintbias_write_proof FILE MODE [LINE] -> pass: drop every Proof line after ## Completed and
# put LINE last in that section (before its next column-0 ## heading, or at the end of the
# file), opening a ## Completed when there is none. clear: drop them only. proof.sh writes
# with it too, so a reader never counts a line the writer left.
sprintbias_write_proof() {
    local tmp
    tmp=$(mktemp "${TMPDIR:-/tmp}/sprintbias-proof.XXXXXX") || return 1
    SB_MODE="$2" SB_LINE="${3:-}" LC_ALL=C awk "$SPRINTBIAS_AWK_FENCE"'
      BEGIN { mode = ENVIRON["SB_MODE"]; l = ENVIRON["SB_LINE"] }
      function flush() { printf "%s", pend; pend = "" }
      function place() { print ""; print l; print ""; pend = ""; placed = 1 }
      sb_fence($0, fence) { fence = !fence; flush(); print; next }
      fence { print; next }
      /^## Completed[[:space:]\r]*$/ && !inc { inc = 1; print; next }
      inc && tolower($0) ~ /^(- )?\*\*proof(\*\*:|:\*\*)/ { next }
      inc && mode == "pass" && !placed && /^## / { place() }
      inc && mode == "pass" && !placed && /^[[:space:]\r]*$/ { pend = pend $0 "\n"; next }
      { flush(); print }
      END {
        if (mode != "pass") { flush(); exit }
        if (!inc) { flush(); print ""; print "## Completed"; print ""; print l }
        else if (!placed) { pend = ""; print ""; print l }
      }
    ' "$1" > "$tmp" && cat "$tmp" > "$1"
    rm -f "$tmp"
}

# sprintbias_plan_test_cmds PLAN_FILE -> each member's targeted **Tests** command once,
# prerequisites first, one per line. Person work (**Owner**: human), the test task itself and
# whole-suite entries (sprintbias_is_suite) are left out: the suite runs once, last.
sprintbias_plan_test_cmds() {
    local mid path k p a c suite out="" _sb_key _sb_suite
    sprintbias_suite_v; _sprintbias_cmd_key_v "$_sb_suite"; suite="$_sb_key"
    for mid in $(_sprintbias_plan_member_order "$1"); do
        path=$(sprintbias_task_path "$mid" 2>/dev/null) || continue
        sprintbias_is_human_task "$path" && continue
        sprintbias_is_plan_test_task "$path" && continue
        while IFS=$'\t' read -r k p a; do
            [ "$k" = check ] || continue
            c="$(sprintbias_test_cmd "$p")${a:+ $a}"
            _sprintbias_cmd_key_v "$c"
            [ -n "$suite" ] && [ "$_sb_key" = "$suite" ] && continue
            out="$out$c"$'\t'"$_sb_key"$'\n'
        done <<EOT
$(sprintbias_tests_entries "$(sprintbias_task_tests "$path")")
EOT
    done
    printf '%s' "$out" | awk -F'\t' 'NF && !seen[$2]++ { print $1 }'
}

# _sprintbias_plan_test_deps PLAN_FILE TT_PATH -> the test task's **Depends on**: every other
# member but person work, in list order (a member with no task file kept, so plan check names it
# missing), then the ids it already waits on that are no member (a research task),
# comma-separated; none when empty.
_sprintbias_plan_test_deps() {
    local mid path tid out="" members=" " id _sb_list_ids _sb_list_bad
    tid=$(task_id "$2")
    for mid in $(sprintbias_plan_member_ids "$1"); do
        members="$members$mid "
        [ "$mid" = "$tid" ] && continue
        if path=$(sprintbias_task_path "$mid" 2>/dev/null); then
            sprintbias_is_human_task "$path" && continue
        fi
        out="${out:+$out, }$mid"
    done
    sprintbias_id_list "$(sprintbias_meta_value "$2" "Depends on")"
    for id in $_sb_list_ids; do
        case "$members" in *" $id "*) continue ;; esac
        [ -n "$(sprintbias_task_stage "$id")" ] || continue
        out="${out:+$out, }$id"
    done
    printf '%s' "${out:-none}"
}

# _sprintbias_plan_member_last PLAN_FILE ID -> move ID's line after the last member line of
# ## Member tasks (a plan with no such section: of the whole file, as the plan reader reads
# it); a plan where it is already last is left as it is.
_sprintbias_plan_member_last() {
    local tmp whole=1
    grep -q '^## Member tasks[[:space:]]*$' "$1" 2>/dev/null && whole=0
    tmp=$(mktemp "${TMPDIR:-/tmp}/sprintbias-plan.XXXXXX") || return 0
    LC_ALL=C awk -v id="$2" -v sec="$whole" -v whole="$whole" '
        { l[++n] = $0 }
        /^## Member tasks[[:space:]]*$/ { sec = 1; next }
        !whole && sec && /^## / { sec = 0 }
        sec && /^- (\[[ xX]\] )?#[0-9]+/ {
            last = n
            s = $0; sub(/^- (\[[ xX]\] )?#0*/, "", s); sub(/[^0-9].*/, "", s)
            if (s == id && !mine) mine = n
        }
        END {
            if (!mine || mine == last) exit 1
            for (i = 1; i <= n; i++) { if (i != mine) print l[i]; if (i == last) print l[mine] }
        }' "$1" > "$tmp" && cat "$tmp" > "$1"
    rm -f "$tmp"
    return 0
}

# _sprintbias_plan_test_tests CMDS SUITE -> the test task's **Tests** value: each member command
# (one per line in CMDS), then SUITE, comma-separated.
_sprintbias_plan_test_tests() {
    printf '%s\n' "$1" ${2:+"$2"} | awk 'NF' | paste -sd, - | sed 's/,/, /g'
}

# _sprintbias_proof_names FILE TESTS -> 0 when FILE's passing Proof line names every command in
# TESTS (a **Tests** value, ", "-separated), compared as _sprintbias_cmd_key reads them.
_sprintbias_proof_names() {
    local line c nl=$'\n' have=$'\n' _sb_key
    line=$(LC_ALL=C awk "$SPRINTBIAS_AWK_FENCE$SPRINTBIAS_AWK_PROOF"'
        sb_fence($0, fence) { fence = !fence; next }
        fence { next }
        /^## Completed[[:space:]]*$/ { inc = 1; next }
        inc && sb_proof($0) { print; exit }' "$1" 2>/dev/null)
    [ -n "$line" ] || return 1
    line="${line// · /; }"
    while IFS= read -r c; do
        _sprintbias_cmd_key_v "$c"; have="$have$_sb_key$nl"
    done <<EOT
${line//; /$nl}
EOT
    while IFS= read -r c; do
        [ -n "$c" ] || continue
        _sprintbias_cmd_key_v "$c"
        case "$have" in *"$nl$_sb_key$nl"*) ;; *) return 1 ;; esac
    done <<EOT
${2//, /$nl}
EOT
    return 0
}

# sprintbias_plan_ensure_test_task PLAN_FILE -> create (next/, **Status: READY**, listed last)
# or refresh the plan's test task, and print its path. Its **Depends on** names every other
# member but person work; its **Tests**, each member's targeted **Tests** once in dependency
# order (sprintbias_plan_test_cmds), then the full suite. A refresh that changes either sends a
# landed test task back to next/ with its Proof line cleared, unless that Proof line already
# names every command in the new **Tests**. A plan with no targeted test and
# no suite gets none; a test task in done/ is left as it is.
sprintbias_plan_ensure_test_task() {
    local plan="$1" pid title tt tid cmds suite tests deps today old changed=0 dw
    [ -f "$plan" ] || return 0
    pid=$(sprintbias_plan_file_id "$plan")
    tt=$(sprintbias_plan_test_task "$plan")
    case "$tt" in docs/tasks/done/*) printf '%s' "$tt"; return 0 ;; esac
    cmds=$(sprintbias_plan_test_cmds "$plan")
    suite=$(sprintbias_suite_cmd)
    if [ -z "$cmds" ] && [ -z "$suite" ]; then
        [ -z "$tt" ] || printf '%s' "$tt"
        return 0
    fi
    tests=$(_sprintbias_plan_test_tests "$cmds" "$suite")
    if [ -z "$tt" ]; then
        title=$(grep -m1 '^# ' "$plan" 2>/dev/null | sed 's/^# *//; s/^Plan [0-9]*: *//')
        tt=$(sprintbias_new_task "Tests for plan $pid: $title") || return 1
        tid=$(task_id "$tt")
        today="${SPRINTBIAS_TODAY:-$(date +%Y-%m-%d)}"
        dw="- [ ] Every member's **Tests** passes, each once, prerequisites first."
        [ -z "$suite" ] || dw="$dw
- [ ] The full suite passes, once, after every member's tests: \`$suite\`."
        cat > "$tt" <<EOT
# Task $tid: Tests for plan $pid: $title

**Created**: $today
**Plan**: $pid
**From plan**: $pid
**Depends on**: none
**Tests**: $tests

## Problem

Plan $pid's one final check. Once every other member is in review, \`./sprint.sh work\`
runs this task with no AI session: each member's **Tests** once, prerequisites first,
then the full suite, which runs only after every member's tests pass. Each failing
command goes to the fix pass, which files a fix task on the member that owns it. This
task waits on those fixes, then runs again, starting with the commands that failed.
\`./sprint.sh plan check $pid\` keeps **Depends on** and **Tests** in step with the
members. An agent with no harness runs each command in order and records them:
\`./sprint.sh proof $tid "<command>" …\`.

## Done when (automated)

$dw

## Questions

**Status: READY**
EOT
        move_file "$tt" "docs/tasks/next/${tt##*/}"
        tt="docs/tasks/next/${tt##*/}"
        SB_ADD="- #$tid — Tests for plan $pid: $title
" _sprintbias_insert_after "$plan" '^## Member tasks[[:space:]]*$' '^- (\\[[ xX]\\] )?#[0-9]+'
    fi
    tid=$(task_id "$tt")
    deps=$(_sprintbias_plan_test_deps "$plan" "$tt")
    old=$(sprintbias_meta_value "$tt" "Depends on")
    [ "$old" = "$deps" ] || { _sprintbias_write_field "$tt" "Depends on" "$deps"; changed=1; }
    # A reorder alone (a fix task landing moves its command in dependency order) writes the
    # new order but leaves a landed test task where it is: the same commands passed. So does a
    # new command its Proof line already names: the green run ran it.
    old=$(sprintbias_task_tests "$tt")
    if [ "$old" != "$tests" ]; then
        _sprintbias_write_field "$tt" "Tests" "$tests"
        [ "$(printf '%s\n' "${old//, /$'\n'}" | sort)" = "$(printf '%s\n' "${tests//, /$'\n'}" | sort)" ] \
            || _sprintbias_proof_names "$tt" "$tests" || changed=1
    fi
    _sprintbias_plan_member_last "$plan" "$tid"
    case "$tt" in docs/tasks/review/*)
        if [ "$changed" -eq 1 ]; then
            sprintbias_write_proof "$tt" clear
            move_file "$tt" "docs/tasks/next/${tt##*/}"
            tt="docs/tasks/next/${tt##*/}"
        fi ;;
    esac
    printf '%s' "$tt"
}

# sprintbias_plan_test_stamp PLAN_ID -> the stamp a green test-task run leaves: the code
# fingerprint (sprintbias_tree_fingerprint) and the date.
sprintbias_plan_test_stamp() { printf 'docs/tmp/plan-test-%s.pass' "$1"; }

# sprintbias_plan_test_fresh TT_PATH -> 0 when the test task is in review/ or done/ with a Proof
# line and its plan's stamp matches the code as it stands (a tree git cannot fingerprint keeps
# any stamp).
sprintbias_plan_test_fresh() {
    local tt="$1" pid stamp sfp fp
    case "$tt" in docs/tasks/review/*|docs/tasks/done/*) ;; *) return 1 ;; esac
    sprintbias_has_proof "$tt" || return 1
    pid=$(sprintbias_meta_value "$tt" "From plan"); pid="${pid//[^0-9]/}"
    stamp=$(sprintbias_plan_test_stamp "$pid")
    [ -f "$stamp" ] || return 1
    read -r sfp _ < "$stamp" || true
    fp=$(sprintbias_tree_fingerprint "$(sprintbias_suite_cmd)" code)
    [ -z "$fp" ] || [ "$sfp" = "$fp" ]
}

# _sprintbias_block_tail LOG NAME -> NAME's run-all block in LOG as failure lines.
_sprintbias_block_tail() {
    local blk
    blk=$(mktemp "${TMPDIR:-/tmp}/sprintbias-block.XXXXXX") || return 0
    _sb_runall_block "$1" "$2" > "$blk"
    [ -s "$blk" ] || cp "$1" "$blk"
    sprintbias_tail_block "$blk"
    rm -f "$blk"
}

# sprintbias_suite_failures LOG -> run the full suite once into LOG and set SB_SF to its
# failures as fix-pass triples (CMD HOW LINES); empty when green. A run-all summary names its
# scripts: each under Failed fails, each under Flaky is flaky (run-all reran it alone). Another
# suite: each script its log names ('script FAIL (<name>)') reruns alone once (a pass is
# flaky); a log that names none, or a hang, is the suite's own failure.
sprintbias_suite_failures() {
    local log="$1" suite rc sum k n p cmd how names rl to
    SB_SF=()
    suite=$(sprintbias_suite_cmd)
    [ -n "$suite" ] || return 0
    sprintbias_run_reruns "$suite" "$log" 0
    rc=$SB_RC
    if [ -n "$SB_HUNG" ]; then SB_SF=("$suite" "$SB_FAIL_RC" "$SB_FAIL_TAIL"); return 0; fi
    sum="$(_sb_runall_summary "$log" || true)"
    if [ -n "$sum" ]; then
        while read -r k n; do
            case "$k" in failed|flaky) ;; *) continue ;; esac
            p="$(_sb_runall_path "$log" "$n")"; cmd="$(sprintbias_test_cmd "${p:-docs/tests/$n}")"
            if [ "$k" = flaky ]; then how="flaky: failed in the full suite, then passed alone"
            else
                how="$({ grep -F "script FAIL ($n) " "$log" || true; } | head -1 \
                    | sed -nE 's/.*\) exit=([0-9]+).*/exited \1 in the full suite/p; s/.*\) (timed out after [0-9]+s).*/\1 in the full suite/p')"
                how="${how:-failed in the full suite}"
            fi
            SB_SF+=("$cmd" "$how" "$(_sprintbias_block_tail "$log" "$n")")
        done <<EOT
$sum
EOT
        [ "$rc" -eq 0 ] || [ "${#SB_SF[@]}" -gt 0 ] || SB_SF=("$suite" "exited $rc" "$(sprintbias_tail_block "$log")")
        return 0
    fi
    [ "$rc" -eq 0 ] && return 0
    names="$(sprintbias_failing_tests "" "$log" | tr ',' '\n' | sed 's/^ *//' | grep -v '^none$' || true)"
    while IFS= read -r p; do
        [ -n "$p" ] || continue
        n="$(basename "$p")"; cmd="$(sprintbias_test_cmd "$p")"
        to="$({ grep -m1 -F "script FAIL ($n) timed out after" "$log" || true; } | sed -nE 's/.*(timed out after [0-9]+s).*/\1/p')"
        if [ -n "$to" ]; then SB_SF+=("$cmd" "$to in the full suite" "$(sprintbias_tail_block "$log")"); continue; fi
        rl="${log%.log}-rerun-$n.log"
        echo "    ↻ $n failed in the suite; rerun alone: $cmd"
        sprintbias_run_reruns "$cmd" "$rl" 0
        if [ "$SB_RC" -eq 0 ]; then
            SB_SF+=("$cmd" "flaky: failed in the full suite, then passed alone" "$(sprintbias_tail_block "$log")")
        else
            SB_SF+=("$cmd" "exited $SB_RC in the full suite and again alone" "$(sprintbias_tail_block "$rl")")
        fi
    done <<EOT
$names
EOT
    [ "${#SB_SF[@]}" -gt 0 ] || SB_SF=("$suite" "exited $rc" "$(sprintbias_tail_block "$log")")
    return 0
}

# _sprintbias_tick_done FILE -> check off every '- [ ]' under ## Done when (automated).
_sprintbias_tick_done() {
    awk '/^## Done when \(automated\)[[:space:]]*$/ { on = 1; print; next }
         on && /^## / { on = 0 }
         on { sub(/^- \[ \]/, "- [x]") } { print }' "$1" > "$1.tmp" && mv "$1.tmp" "$1"
}

# sprintbias_fix_to_next PATH -> move a backlog/ fix task the fix pass filed to next/, stamped
# **Status: READY** (the fix pass wrote its Problem and Done when), and print its new path. A
# plan run's fixes join the run this way: the test task's and the landing steps'.
sprintbias_fix_to_next() {
    local to="docs/tasks/next/${1##*/}"
    grep -q '^\*\*Status: READY\*\*' "$1" || printf '\n## Questions\n\n**Status: READY**\n' >> "$1"
    move_file "$1" "$to"
    printf '%s' "$to"
}

# sprintbias_plan_test_run FILE -> run the plan's test task FILE, from the project root. Its
# member commands run once each (sprintbias_plan_test_cmds), the commands that failed last round
# first; a failure reruns alone once, and a pass on that rerun is flaky, which counts as a
# failure. Each run stops at TEST_TIMEOUT. The full suite runs once, last, only when every member
# command passed. All green: Done when ticked, ## Completed with the Proof line naming every
# command run, and the plan's stamp (sprintbias_plan_test_stamp). Any failure: one fix-pass
# round on the plan (sprintbias_fix_pass); each fix and research task joins **Depends on**, each
# fix's command joins **Tests**, a fix in backlog/ moves to next/ stamped READY, the failed
# commands are kept for the next run, and FILE goes back to next/. Sets SB_PT_FIXES (fix task paths now in next/), SB_PT_RESEARCH (ids)
# and SB_PT_FAILED (how many commands failed). Returns 0 green, 1 failures sent to the fix
# pass, 3 when the fix pass passed round 10 (the run ends), 2 no plan or nothing to run.
sprintbias_plan_test_run() {
    local file="$1" tid pid plan cmds suite skey failed_f order c n=0 how ran="" log
    local fails=() among mid path fprc=0 id deps today ids="" entries="" _sb_key
    SB_PT_FIXES=""; SB_PT_RESEARCH=""; SB_PT_FAILED=0
    tid=$(task_id "$file")
    pid=$(sprintbias_meta_value "$file" "From plan"); pid="${pid//[^0-9]/}"
    plan=$(sprintbias_find_plan "$pid" 2>/dev/null) || plan=""
    if [ -z "$plan" ] || [ ! -f "$plan" ]; then echo "✗ #$tid names no open plan (**From plan**: ${pid:-none})."; return 2; fi
    cmds=$(sprintbias_plan_test_cmds "$plan")
    suite=$(sprintbias_suite_cmd); _sprintbias_cmd_key_v "$suite"; skey="$_sb_key"
    if [ -z "$cmds" ] && [ -z "$suite" ]; then echo "  No member names a targeted test and no full suite is set: nothing to run."; return 2; fi
    mkdir -p docs/tmp
    failed_f="docs/tmp/plan-test-$tid.failed"; log="docs/tmp/plan-test-$tid"
    # Last round's failures first (the suite stays last), then every other member command.
    order=$( { [ -f "$failed_f" ] && cat "$failed_f"; printf '%s\n' "$cmds"; } | while IFS= read -r c; do
        [ -n "$c" ] || continue
        _sprintbias_cmd_key_v "$c"; [ -n "$skey" ] && [ "$_sb_key" = "$skey" ] && continue
        printf '%s\t%s\n' "$c" "$_sb_key"; done | awk -F'\t' '!seen[$2]++ { print $1 }')
    while IFS= read -r c; do
        [ -n "$c" ] || continue
        n=$((n + 1)); echo "  ▸ $c"
        sprintbias_run_reruns "$c" "$log-$n.log" 1
        ran="${ran:+$ran; }$(printf '%s' "$c" | LC_ALL=C tr '\r\n' '  ')"
        if [ "$SB_RC" -ne 0 ]; then
            how="exited $SB_RC"; [ -z "$SB_HUNG" ] || how="$SB_FAIL_RC"
            [ "$SB_RUNS" -gt 1 ] && [ -z "$SB_HUNG" ] && how="$how, and again on its rerun alone"
            fails+=("$c" "$how" "$SB_FAIL_TAIL"); echo "    ✗ $how"
        elif [ "$SB_FAILS" -gt 0 ]; then
            fails+=("$c" "flaky: failed (exit $SB_FAIL_RC), then passed its rerun alone" "$SB_FAIL_TAIL")
            echo "    ⚠ flaky: failed, then passed its rerun alone"
        else echo "    ✓ pass"; fi
    done <<EOT
$order
EOT
    if [ "${#fails[@]}" -eq 0 ] && [ -n "$suite" ]; then
        echo "  ▸ full suite: $suite"
        sprintbias_suite_failures "$log-suite.log"
        ran="${ran:+$ran; }$(printf '%s' "$suite" | LC_ALL=C tr '\r\n' '  ')"
        if [ "${#SB_SF[@]}" -eq 0 ]; then echo "    ✓ pass"
        else fails=("${SB_SF[@]}"); echo "    ✗ $(( ${#SB_SF[@]} / 3 )) failing command(s)"; fi
    elif [ "${#fails[@]}" -gt 0 ] && [ -n "$suite" ]; then
        echo "  Full suite: not run, a member's tests failed (cheap checks first)."
    fi
    today="${SPRINTBIAS_TODAY:-$(date +%Y-%m-%d)}"

    if [ "${#fails[@]}" -eq 0 ]; then
        rm -f "$failed_f"
        _sprintbias_tick_done "$file"
        grep -q '^## Completed' "$file" \
            || printf '\n## Completed\n\n**Summary**: Every member'"'"'s tests and the full suite passed on the plan as built.\n' >> "$file"
        sprintbias_write_proof "$file" pass "**Proof**: $today · $ran · pass"
        printf '%s %s\n' "$(sprintbias_tree_fingerprint "$suite" code)" "$today" > "$(sprintbias_plan_test_stamp "$pid")"
        echo "  ✓ Plan $pid's tests pass: $n member command(s)${suite:+ and the full suite}."
        return 0
    fi

    # Red: the fix pass files each failure on the member that owns it.
    SB_PT_FAILED=$(( ${#fails[@]} / 3 ))
    : > "$failed_f"
    for ((n = 0; n < ${#fails[@]}; n += 3)); do printf '%s\n' "${fails[$n]}" >> "$failed_f"; done
    among=""
    for mid in $(sprintbias_plan_member_ids "$plan"); do
        [ "$mid" = "$tid" ] && continue
        path=$(sprintbias_task_path "$mid" 2>/dev/null) || continue
        sprintbias_is_human_task "$path" && continue
        among="$among$mid "
    done
    SPRINTBIAS_FIX_IDS=()
    sprintbias_fix_pass --plan "$plan" --among "$among" -- "${fails[@]}" || fprc=$?
    SB_PT_RESEARCH="${SPRINTBIAS_RESEARCH_IDS:-}"
    n=0
    for id in ${SPRINTBIAS_FIX_IDS[@]+"${SPRINTBIAS_FIX_IDS[@]}"}; do
        entries="${entries:+$entries; }\`${fails[$((n * 3))]}\` → #${id:-none}"; n=$((n + 1))
        [ -n "$id" ] || continue
        case " $ids " in *" $id "*) continue ;; esac
        ids="$ids $id"
        case " $SB_PT_RESEARCH " in *" $id "*) continue ;; esac
        path=$(sprintbias_task_path "$id" 2>/dev/null) || continue
        case "$path" in docs/tasks/backlog/*) path=$(sprintbias_fix_to_next "$path") ;; esac
        case "$path" in docs/tasks/next/*) SB_PT_FIXES="${SB_PT_FIXES:+$SB_PT_FIXES }$path" ;; esac
    done
    deps=$(sprintbias_meta_value "$file" "Depends on")
    case "$deps" in ""|none|None) deps="" ;; esac
    for id in $ids; do
        sprintbias_id_list "$deps"
        case "$_sb_list_ids" in *" $id "*) continue ;; esac
        deps="${deps:+$deps, }$id"
    done
    [ -z "$deps" ] || _sprintbias_write_field "$file" "Depends on" "$deps"
    # Each fix's command joins **Tests** in the same step, so the field names what the next run runs.
    c=$(_sprintbias_plan_test_tests "$(sprintbias_plan_test_cmds "$plan")" "$suite")
    [ "$c" = "$(sprintbias_task_tests "$file")" ] || _sprintbias_write_field "$file" "Tests" "$c"
    sprintbias_add_test_log "$file" "- $today · $SB_PT_FAILED command(s) failed: ${entries:-none filed}"
    sprintbias_write_proof "$file" clear
    case "$file" in docs/tasks/next/*) ;; *) move_file "$file" "docs/tasks/next/${file##*/}" ;; esac
    [ "$fprc" -eq 3 ] && return 3
    return 1
}
