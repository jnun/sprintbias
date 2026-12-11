# shellcheck shell=bash
# signoff-lib.sh — fix tasks and the plan's human test, sourced after lib.sh by
# gate-lib.sh, polish-lib.sh and plan-check.sh. Not a command.

# ── Fix tasks ────────────────────────────────────────────────────────
# sprintbias_file_fix_task ORIGINAL_ID REPORT [TITLE] -> file a fix task for a rejected review/ task, hold it
# (**Held**: fix #NEW), set SPRINTBIAS_FIX_ID/_TASK and **Found by** ($SPRINTBIAS_FIX_FOUND_BY, default person);
# 1 on failure. With '' ORIGINAL_ID: REPORT TITLE PLAN_FILE [TESTS] [PROBLEM] files the plan's full-suite fix.
sprintbias_file_fix_task() {
    local orig_id="$1" report="$2" orig title fix fid today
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
        _sprintbias_write_field "$fix" "Fixes" "#$orig_id" || true
    fi
    # Who found it: person by default; polish and work's checks set agent.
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

# sprintbias_plan_human_checks PLAN_FILE -> '- [ ] …' checks: each member's Signoff items
# ('#ID:') and assumptions ('#ID assumed:'), prerequisites first, then the plan's own.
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
# moves on the next refresh. ### Assumptions stay with their task.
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

# sprintbias_plan_ensure_human_test PLAN_FILE -> create (review/, listed last; only with checks)
# or refresh the plan's human test and print its path; a deferred test refreshes, prints nothing.
sprintbias_plan_ensure_human_test() {
    local plan="$1" pid title checks ht fix fid today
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

Agents built plan $pid on reasonable assumptions and simulated tests, and kept
moving. This is the one pass a person makes in the real world: on hardware,
in the live product, by eye. Run it when \`./sprint.sh plan check $pid\` reads
review (earlier is fine; what you find feeds the agents sooner).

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
