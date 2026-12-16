#!/usr/bin/env bash
# validate-tasks.sh — Task-file integrity (IDs + dependency refs).
# See: ./sprint.sh help validate
#
# Default path checks what the runtime actually needs — numeric filename IDs,
# title/filename ID match, unique IDs across stages, and well-formed
# **Depends on** / **Dependents** tokens. Template-stamped presence checks
# (**Feature**, ## Problem, ## Done when (automated)) are not re-checked; those are
# guaranteed by create-task.sh from .TEMPLATE-task.md.
#
# Cycle detection among Depends-on edges is intentionally out of scope (v1).

set -euo pipefail

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../../.." && pwd)"

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib.sh"

# Options
FIX_MODE=false
DRY_RUN=false

# Parse arguments
for arg in "$@"; do
    case $arg in
        --fix)
            FIX_MODE=true
            ;;
        --dry-run)
            DRY_RUN=true
            ;;
        --help|-h)
            echo "Usage: $0 [--fix] [--dry-run]"
            echo ""
            echo "Default: integrity checks on every task file under docs/tasks/*/ (a done/ task: numeric and duplicate ID only)"
            echo "  — numeric filename ID"
            echo "  — title ID matches filename"
            echo "  — no duplicate task IDs across stages"
            echo "  — **Depends on** / **Dependents** token shape (no cycle detection)"
            echo "  — a review/ task has one ## Completed and no ## section inside it"
            echo "  — **Tests** scripts exist and live under a test root (docs/tests/ + TEST_ROOTS; report only)"
            echo ""
            echo "Options:"
            echo "  --fix       Auto-fix safe issues (duplicate IDs renumbered, title-line ID, review/ task structure, Plan reverse-index drift, retired blocked/ files → backlog/)"
            echo "  --dry-run   Show what --fix would change without writing"
            echo "  --help      Show this help message"
            exit 0
            ;;
        *)
            echo -e "${RED}Unknown option: $arg${NC}" >&2
            echo "Usage: ./sprint.sh validate [--fix] [--dry-run]" >&2
            exit 1
            ;;
    esac
done

# Counters
TOTAL_FILES=0
VALID_FILES=0
INVALID_FILES=0
FIXED_FILES=0
REMAINING_INVALID=0
HAND_FIX=0
echo "🔍 Validating task integrity..."
echo ""

# The retired blocked/ folder: --fix moves its files to backlog/; a plain run
# names them so the fix is one command away.
if [ -d docs/tasks/blocked ] && [ -n "$(ls -A docs/tasks/blocked 2>/dev/null | grep -v '^\.gitkeep$' || true)" ]; then
    if [ "$FIX_MODE" = true ]; then
        if [ "$DRY_RUN" = true ]; then sprintbias_retire_blocked --dry-run; else sprintbias_retire_blocked; fi
    else
        echo -e "${YELLOW}⚠ docs/tasks/blocked/ is retired; its files belong in backlog/: ./sprint.sh validate --fix${NC}"
    fi
    echo ""
elif [ -d docs/tasks/blocked ] && [ "$FIX_MODE" = true ] && [ "$DRY_RUN" = false ]; then
    sprintbias_retire_blocked
fi

# ── Collect every task file (skip folder docs) ─────────────────────────
# Build a flat list of paths and an "id path" index for duplicate detection.
# Bash 3.2 has no associative arrays, so the index is a temp file.
ID_INDEX=$(mktemp)
trap 'rm -f "$ID_INDEX"' EXIT

# index_tasks -> fill TASK_FILES, the "id<TAB>path" index and DUP_IDS from disk.
# Runs again after the duplicate repair, so the report reads the repaired tree.
# A dry run also reads each old blocked/ file --fix moves to backlog/, so its plan matches the real run.
index_tasks() {
    local _stage task_dir file filename tid stages=("${SPRINTBIAS_STAGES[@]}")
    [ "$FIX_MODE" = true ] && [ "$DRY_RUN" = true ] && stages+=(blocked)
    TASK_FILES=()
    : > "$ID_INDEX"
    for _stage in "${stages[@]}"; do
        task_dir="$PROJECT_ROOT/docs/tasks/$_stage"
        [ -d "$task_dir" ] || continue
        for file in "$task_dir"/*.md; do
            [ -e "$file" ] || continue
            filename=$(basename "$file")
            # README.md / INDEX.md / templates describe the folder; any other
            # name is a task and must carry a numeric ID (foo.md, 12.md fail).
            sprintbias_is_folder_doc "$filename" && continue
            [ "$_stage" = blocked ] && [ -e "$PROJECT_ROOT/docs/tasks/backlog/$filename" ] && continue
            TASK_FILES+=("$file")
            # Keyed by the id itself: 012-x.md and 12-y.md both index 12. Every
            # file is indexed, even a non-numeric id (the per-file check fails it).
            tid="${filename%%-*}"; sprintbias_id "$tid" && tid="$_sb_tid"
            printf '%s\t%s\n' "$tid" "$file" >> "$ID_INDEX"
        done
    done
    # Duplicate numeric IDs across any stage (two files sharing N, however
    # padded). Non-numeric ids are ignored here — per-file check covers them.
    DUP_IDS=$(awk '$1 ~ /^[0-9]+$/ {print $1}' "$ID_INDEX" | sort | uniq -d || true)
}
index_tasks

# id_is_duplicate N -> 0 if N is a known duplicate
id_is_duplicate() {
    local id="$1" d
    [ -z "$DUP_IDS" ] && return 1
    for d in $DUP_IDS; do
        [ "$d" = "$id" ] && return 0
    done
    return 1
}

# paths_for_id N -> newline-separated paths from the index
paths_for_id() {
    local id="$1"
    awk -F'\t' -v id="$id" '$1 == id { print $2 }' "$ID_INDEX"
}

# id_fields PATH -> F_DEPENDS_ON F_DEPENDENTS F_BLOCKS F_PARENT F_PLAN: each id-list field's
# raw value from one in-shell read of PATH (the first line of each field counts, CR dropped).
id_fields() {
    local line key re='^[[:space:]]*\*\*(Depends on|Dependents|Blocks|Parent|Plan)(\*\*[[:space:]]*:|:\*\*)(.*)' nc=0 seen=" "
    F_DEPENDS_ON=""; F_DEPENDENTS=""; F_BLOCKS=""; F_PARENT=""; F_PLAN=""
    shopt -q nocasematch && nc=1
    shopt -s nocasematch
    while IFS= read -r line || [ -n "$line" ]; do
        [[ "$line" =~ $re ]] || continue
        key="${BASH_REMATCH[1]}"; line="${BASH_REMATCH[3]//$'\r'/}"
        line="${line#"${line%%[![:space:]]*}"}"
        case "$key" in "Depends on") key=DEPENDS_ON ;; Dependents) key=DEPENDENTS ;; Blocks) key=BLOCKS ;; Parent) key=PARENT ;; *) key=PLAN ;; esac
        case "$seen" in *" $key "*) continue ;; esac
        seen="$seen$key "
        eval "F_$key=\$line"
    done < "$1"
    [ "$nc" = 1 ] || shopt -u nocasematch
}

# field_ids RAW -> REPLY=" a b c ": the task ids RAW names; a value with no digit names
# none and skips the parse.
field_ids() {
    REPLY=" "
    case "$1" in *[0-9]*) sprintbias_id_list "$1"; REPLY="$_sb_list_ids" ;; esac
}

# check_id_list_field LABEL RAW [FALLBACK_LABEL FALLBACK_RAW] -> appends to ID_ISSUES one
# line per token of RAW that is no task ID (the fallback when RAW is empty: **Dependents**
# falls back to **Blocks**, and issues name the field the file really uses). An ID with no
# file is archived or gone and passes. Cycle detection is out of scope.
check_id_list_field() {
    local label="$1" raw="$2" tok
    if [ -z "$raw" ] && [ -n "${4:-}" ]; then label="$3"; raw="$4"; fi
    [ -n "$raw" ] || return 0
    sprintbias_id_list "$raw"
    for tok in "${_sb_list_bad[@]+"${_sb_list_bad[@]}"}"; do
        ID_ISSUES+=("Malformed **$label** token (not a task ID or none): $tok")
    done
}

# check_tests_field FILE — Tests-field integrity (report-only, close-path).
# ship closes a review/ task only when every **Tests** check (legacy alias
# **Proven by**) runs green. A script that is a typo, missing or outside the
# test roots never promotes and never says why — the task strands in review/
# forever. Surface each here instead, one "path → reason" line per problem, and
# prose once per field; empty output means the field is clean. A
# `none`/empty/missing field is fine (human sign-off). A file not written yet on
# backlog/, next/ or doing/ work is new work, not a problem: its line starts "new: ".
# Pure shell, no AI.
check_tests_field() {
    local file="$1" raw kind p args open=0 tt=0
    raw=$(sprintbias_task_tests "$file")
    [ -z "$raw" ] && return 0
    # Work not yet built may name the test it will write.
    case "$file" in */tasks/backlog/*|*/tasks/next/*|*/tasks/doing/*) open=1 ;; esac
    sprintbias_is_plan_test_task "$file" && tt=1
    # sprintbias_tests_entries reads the field the way ship runs it: one
    # check per script path, prose reported once for the whole field.
    while IFS=$'\t' read -r kind p args; do
        case "$kind" in
            prose)
                # A plan's test task names the full suite as the project spells it.
                [ "$tt" -eq 1 ] && continue
                printf '"%s" → prose, not a runnable check (ship skips it; name a script, or write none)\n' "$p" ;;
            check)
                if ! sprintbias_test_in_root "$p"; then
                    printf '%s → not under a test root (%s; add more with TEST_ROOTS in config)\n' "$p" "$(sprintbias_test_roots | tr '\n' ' ' | sed 's/ $//')"
                elif [ ! -e "$PROJECT_ROOT/$p" ] && [ "$open" -eq 1 ]; then
                    printf 'new: %s → new: the task writes it\n' "$p"
                elif [ ! -e "$PROJECT_ROOT/$p" ]; then
                    printf '%s → file not found (typo or missing)\n' "$p"
                elif [ ! -f "$PROJECT_ROOT/$p" ]; then
                    printf '%s → not a runnable script (not a file)\n' "$p"
                fi ;;
        esac
    done <<EOF
$(sprintbias_tests_entries "$raw")
EOF
    return 0
}

# check_suite_cites FILE SUITE_KEY [PARTS] — whole-suite citations (report-only). Each Done when
# line and **Tests** entry names the targeted test that proves it; the whole-codebase
# suite (sprintbias_is_suite) runs on its own, outside the task. One line per citation
# of the suite with no filter arguments; a **Tests** line naming only the suite, or only
# scripts the suite runs (PARTS, sprintbias_suite_parts), gets sprintbias_suite_only's finding. A human test (**Owner**: human) and a plan's test task
# are exempt. Pure shell, no AI.
check_suite_cites() {
    local file="$1" key="$2" parts="${3- }" part named="" line span rest ln body="" _sb_meta _sb_meta_found _sb_sn=0 _sb_ss=0 _sb_sp=""
    [ -n "$key" ] || return 0
    # A file that never spells the suite's key, its script path or a part cites it nowhere: most
    # tasks stop here. A last word that is no path (`npm test` → test) would match every task.
    IFS= read -rd '' body < "$file" || true
    for part in $parts; do [[ "$body" == *"$part"* ]] && { named=1; break; }; done
    case "${key##* }" in */*|*.*) [[ "$body" == *"${key##* }"* ]] && named=1 ;; esac
    [[ -n "$named" || "$body" == *"$key"* ]] || return 0
    sprintbias_meta_get "$file" Owner
    case "$_sb_meta" in *[Hh][Uu][Mm][Aa][Nn]*) return 0 ;; esac
    # The full suite is the plan's test task's own job.
    sprintbias_is_plan_test_task "$file" && return 0
    sprintbias_suite_only "$file" "$key" "$parts"
    [ -z "$_sb_sp" ] || [ "$_sb_ss" -eq "$_sb_sn" ] \
        || printf 'Tests: %s is the whole suite → name the targeted tests that prove the task; the platform suite runs on its own\n' "$_sb_sp"
    while IFS= read -r line; do
        rest="$line"
        while [[ "$rest" =~ \`([^\`]+)\` ]]; do
            span="${BASH_REMATCH[1]}"; rest="${rest#*"\`$span\`"}"
            [[ "$span" == *"$key"* ]] && sprintbias_is_suite "$span" "$key" || continue
            ln="$(grep -nF -- "$line" "$file" | head -1 | cut -d: -f1)"
            printf 'Done when%s cites the whole suite `%s` → cite the targeted test that proves the line; the platform suite runs on its own\n' "${ln:+ line $ln}" "$span"
            break
        done
    done <<EOF
$(sprintbias_done_when "$file")
EOF
    return 0
}

# Rewrite first-line title to match filename ID, keeping a CRLF ending.
fix_title_line() {
    local file="$1"
    local task_id="$2"
    local title_text temp_file cr=""

    title_text=$(task_title "$file" || true)
    if [ -z "$title_text" ]; then
        title_text=$(basename "$file" .md | sed -E 's/^[0-9]+-?//; s/-/ /g')
        [ -z "$title_text" ] && title_text="untitled"
    fi

    if [ "$DRY_RUN" = true ]; then
        echo "  [DRY RUN] Would set title to: # Task ${task_id}: ${title_text}"
        return 0
    fi

    case "$(head -n1 "$file")" in *$'\r') cr=$'\r' ;; esac
    temp_file="${file}.tmp"
    {
        echo "# Task ${task_id}: ${title_text}${cr}"
        tail -n +2 "$file"
    } > "$temp_file"
    move_file "$temp_file" "$file"
    return 0
}

validate_task() {
    local file="$1"
    local task_id
    local filename
    local issues=()
    local title_line title_id
    local can_fix_title=false
    local structure="" fixable=0 fixed=0

    filename=$(basename "$file")
    TOTAL_FILES=$((TOTAL_FILES + 1))
    task_id=$(task_id "$filename")

    # 1. Numeric filename ID
    if ! [[ "$task_id" =~ ^[0-9]+$ ]]; then
        issues+=("Invalid task ID in filename (must be numeric): $filename")
        INVALID_FILES=$((INVALID_FILES + 1))
        REMAINING_INVALID=$((REMAINING_INVALID + 1))
        HAND_FIX=$((HAND_FIX + 1))
        printf "${RED}✗${NC} %s\n" "$file"
        for issue in "${issues[@]}"; do
            printf "  ${YELLOW}⚠${NC}  %s\n" "$issue"
        done
        return 1
    fi
    sprintbias_id "$task_id"; task_id="$_sb_tid"

    if [ ! -f "$file" ]; then
        issues+=("File does not exist")
        INVALID_FILES=$((INVALID_FILES + 1))
        REMAINING_INVALID=$((REMAINING_INVALID + 1))
        printf "${RED}✗${NC} %s\n" "$file"
        for issue in "${issues[@]}"; do
            printf "  ${YELLOW}⚠${NC}  %s\n" "$issue"
        done
        return 1
    fi

    # A done/ task gets the duplicate-ID check only: nothing reads a finished
    # task's fields, and its ID is the one thing other work depends on.
    local open=true _dep_issue
    case "$file" in */tasks/done/*) open=false ;; esac

    # 2. Title ID matches filename
    if [ "$open" = true ]; then
        title_line=$(head -n1 "$file")
        if [[ "$title_line" =~ ^#\ Task\ ([0-9]+): ]]; then
            sprintbias_id "${BASH_REMATCH[1]}"; title_id="$_sb_tid"
            if [ "$title_id" != "$task_id" ]; then
                issues+=("Title ID ($title_id) does not match filename ID ($task_id)")
                can_fix_title=true
            fi
        else
            issues+=("Title must start with '# Task $task_id: ' (found: $title_line)")
            can_fix_title=true
        fi
    fi

    # 3. Duplicate ID across stages
    if id_is_duplicate "$task_id"; then
        local others="" p
        while IFS= read -r p; do
            [ -z "$p" ] && continue
            [ "$p" = "$file" ] && continue
            others="${others}${others:+, }${p}"
        done <<EOF
$(paths_for_id "$task_id")
EOF
        issues+=("Duplicate task ID $task_id (also at: ${others:-?})")
    fi

    # 4–5. Depends on / Dependents token integrity (no cycle detection).
    #      Dependents falls back to the legacy **Blocks** spelling on read.
    ID_ISSUES=()
    if [ "$open" = true ]; then
        id_fields "$file"
        check_id_list_field "Depends on" "$F_DEPENDS_ON"
        check_id_list_field Dependents "$F_DEPENDENTS" Blocks "$F_BLOCKS"
    fi
    for _dep_issue in "${ID_ISSUES[@]+"${ID_ISSUES[@]}"}"; do issues+=("$_dep_issue"); done
    [ "${#ID_ISSUES[@]}" -eq 0 ] || HAND_FIX=$((HAND_FIX + 1))

    # 6. Structure of a landed task (review/ only: a doing/ file may be mid-edit
    #    by its worker): one ## Completed, no ## section inside it.
    case "$file" in
        */tasks/review/*)
            structure="$(sprintbias_tidy_task "$file" --check)"
            local _what
            while IFS= read -r _what; do
                [ -n "$_what" ] || continue
                issues+=("Structure: $_what")
                fixable=$((fixable + 1))
            done <<< "$structure"
            ;;
    esac
    [ "$can_fix_title" = true ] && fixable=$((fixable + 1))

    if [ ${#issues[@]} -eq 0 ]; then
        VALID_FILES=$((VALID_FILES + 1))
        printf "${GREEN}✓${NC} %s\n" "$file"
        return 0
    fi

    INVALID_FILES=$((INVALID_FILES + 1))
    printf "${RED}✗${NC} %s\n" "$file"
    for issue in "${issues[@]}"; do
        printf "  ${YELLOW}⚠${NC}  %s\n" "$issue"
    done

    # --fix: the title-line ID / missing Task N prefix and a review/ task's
    # structure are safe. A file is "fully repaired" only when every issue was
    # one of those and each fix succeeded; any other issue (duplicate ID, bad
    # dependency token) leaves the file invalid regardless.
    local fully_repaired=false
    if [ "$FIX_MODE" = true ] && [ "$can_fix_title" = true ]; then
        printf "  ${BLUE}🔧 Attempting to fix title...${NC}\n"
        if fix_title_line "$file" "$task_id"; then
            printf "  ${GREEN}✓${NC} Title fixed\n"
            fixed=$((fixed + 1))
        else
            printf "  ${RED}✗${NC} Could not auto-fix title\n"
        fi
    fi
    if [ "$FIX_MODE" = true ] && [ -n "$structure" ]; then
        if [ "$DRY_RUN" = true ]; then
            while IFS= read -r _what; do
                printf '  [DRY RUN] Would repair: %s\n' "$_what"
            done <<< "$structure"
        else
            sprintbias_tidy_task "$file"
        fi
        fixed=$((fixed + $(printf '%s\n' "$structure" | grep -c .)))
    fi
    if [ "$fixed" -gt 0 ]; then
        FIXED_FILES=$((FIXED_FILES + 1))
        [ "$fixed" -eq "$fixable" ] && [ "$fixable" -eq ${#issues[@]} ] && fully_repaired=true
    fi

    if [ "$fully_repaired" = false ]; then
        REMAINING_INVALID=$((REMAINING_INVALID + 1))
    fi

    return 1
}

# ── Duplicate task IDs: --fix renumbers every copy but the older one ──
# The older task keeps N (it owns the GitHub issue tagged N): the later
# lifecycle folder, then the earlier **Created** date, then the lower path.
# Each other copy moves to the next free TASK_ID; a doing/ copy a live run
# holds waits for the next run. A reference to N that only one copy can mean
# is rewritten; every other one is listed for a person to decide.
RENUMBERED=0
CP_ID=(); CP_PATH=(); CP_ROLE=(); CP_NEW=(); CP_DEST=(); CP_DEP=(); CP_REV=(); CP_PLAN=()
REWRITTEN=""

# dup_stage_rank PATH -> the folder's place in SPRINTBIAS_STAGES: the later folder ranks higher.
dup_stage_rank() {
    local i
    for i in "${!SPRINTBIAS_STAGES[@]}"; do
        case "$1" in */tasks/"${SPRINTBIAS_STAGES[$i]}"/*) echo "$i"; return 0 ;; esac
    done
    echo 0
}

# dup_created PATH -> the **Created** date, or 9999-99-99 when absent (unknown never reads older).
dup_created() {
    local c
    c=$(sprintbias_meta_value "$1" Created | grep -oE '[0-9]{4}-[0-9]{2}-[0-9]{2}' | head -1 || true)
    printf '%s' "${c:-9999-99-99}"
}

# dup_rev PATH -> REV_FIELD (Dependents, or its only Blocks) and REV_IDS, after id_fields PATH.
dup_rev() {
    REV_FIELD=$(sprintbias_reverse_edge_field "$1")
    if [ "$REV_FIELD" = Blocks ]; then field_ids "$F_BLOCKS"; else field_ids "$F_DEPENDENTS"; fi
    REV_IDS="$REPLY"
}

# dup_claimants N LIST_NAME ID -> copy indexes of N whose LIST (CP_DEP, CP_REV, CP_PLAN) holds ID.
dup_claimants() {
    local n="$1" list="$2" id="$3" i v
    for i in "${!CP_ID[@]}"; do
        [ "${CP_ID[$i]}" = "$n" ] || continue
        eval "v=\${${list}[$i]}"
        case "$v" in *" $id "*) printf '%s ' "$i" ;; esac
    done
}

# dup_keeper_means N CLAIM -> 0 when CLAIM (dup_claimants output) is the one copy keeping N.
dup_keeper_means() {
    [ -n "$2" ] && [ "${2% }" = "${2%% *}" ] && [ "${CP_ROLE[${2%% *}]}" = keep ]
}

# dup_resolve ID -> the one file that holds ID after the repair; empty when none or several.
dup_resolve() {
    local id="$1" i hit="" count=0 p
    for i in "${!CP_ID[@]}"; do
        [ "${CP_ID[$i]}" = "$id" ] || continue
        case "${CP_ROLE[$i]}" in keep|held) hit="${CP_PATH[$i]}"; count=$((count + 1)) ;; esac
    done
    if [ "$count" -eq 0 ]; then
        while IFS= read -r p; do
            [ -n "$p" ] || continue
            hit="${p#"$PROJECT_ROOT"/}"; count=$((count + 1))
        done <<EOF
$(paths_for_id "$id")
EOF
    fi
    [ "$count" -eq 1 ] && printf '%s' "$hit"
    return 0
}

# dup_resume PATH N -> the new ID a cut-short run already wrote into PATH's title (its
# **Renumbered from** names N and no file holds that ID yet); empty otherwise.
dup_resume() {
    local t r
    t=$(head -n1 "$1")
    [[ "$t" =~ ^#\ Task\ ([0-9]+): ]] || return 0
    t="${BASH_REMATCH[1]}"
    r=$(sprintbias_meta_value "$1" "Renumbered from")
    [ "${r%% *}" = "$2" ] && [ "$t" != "$2" ] && [ -z "$(paths_for_id "$t")" ] && printf '%s' "$t"
    return 0
}

# dup_say VERB DONE TEXT -> one plan line: "[DRY RUN] Would VERB TEXT", else "✓ DONE TEXT".
dup_say() {
    if [ "$DRY_RUN" = true ]; then printf '  [DRY RUN] Would %s %s\n' "$1" "$3"
    else printf "  ${GREEN}✓${NC} %s %s\n" "$2" "$3"; fi
}

repair_duplicates() {
    local n p i rows first dry_next="" new dir dest state_tmp k kf field claim plan_f mirror tid f fld ids sec s_dep s_dts s_blk s_par
    cd "$PROJECT_ROOT" || return 0
    echo "Duplicate task IDs: the older task keeps each ID; every other copy gets the next free ID"

    # Crash-safe order: each copy first gets its new ID in its title and a **Renumbered
    # from** line (phase 1), then every reference follows it (phase 2), and the move
    # comes last (phase 3). Until the move, N stays a duplicate, so the next --fix
    # repairs it again and reads the new ID back from the title (dup_resume).

    # Phase 1: order each ID's copies, record their links, then mark every copy but the keeper.
    for n in $DUP_IDS; do
        rows=$(paths_for_id "$n" | while IFS= read -r p; do
            [ -n "$p" ] || continue
            p="${p#"$PROJECT_ROOT"/}"
            printf '%s\t%s\t%s\n' "$(dup_stage_rank "$p")" "$(dup_created "$p")" "$p"
        done | sort -t "$(printf '\t')" -k1,1nr -k2,2 -k3,3 | cut -f3)
        first=1
        while IFS= read -r p; do
            [ -n "$p" ] || continue
            i=${#CP_ID[@]}
            id_fields "$p"; dup_rev "$p"
            CP_ID[$i]="$n"; CP_PATH[$i]="$p"; CP_NEW[$i]=""; CP_REV[$i]="$REV_IDS"
            field_ids "$F_DEPENDS_ON"; CP_DEP[$i]="$REPLY"
            field_ids "$F_PLAN"; CP_PLAN[$i]="$REPLY"
            if [ "$first" = 1 ]; then
                CP_ROLE[$i]=keep; first=0
                printf '  #%s keeps: %s\n' "$n" "$p"
                continue
            fi
            case "$p" in
                docs/tasks/doing/*)
                    if sprintbias_task_held_live "$p"; then
                        CP_ROLE[$i]=held
                        printf "  ${YELLOW}⚠${NC}  #%s stays for now: %s is held by a live run; re-run validate --fix after the run ends\n" "$n" "$p"
                        continue
                    fi ;;
            esac
            CP_ROLE[$i]=move
            new=$(dup_resume "$p" "$n")
            if [ -n "$new" ]; then :
            elif [ "$DRY_RUN" = true ]; then
                if [ -z "$dry_next" ]; then
                    # alloc_id on a scratch copy of the state: a dry run writes nothing.
                    state_tmp=$(mktemp)
                    [ -f "$SPRINTBIAS_DOC_STATE" ] && cat "$SPRINTBIAS_DOC_STATE" > "$state_tmp"
                    dry_next=$(SPRINTBIAS_DOC_STATE="$state_tmp" alloc_id TASK_ID 'docs/tasks/*/[0-9]*-*.md' 2>/dev/null)
                    rm -f "$state_tmp"
                else
                    dry_next=$((dry_next + 1))
                fi
                new="$dry_next"
            else
                new=$(alloc_id TASK_ID 'docs/tasks/*/[0-9]*-*.md') || return 1
                bump_doc_state TASK_ID "$new" || return 1
            fi
            # An old blocked/ file reaches backlog/ before --fix renumbers it.
            dir=$(dirname "$p"); [ "$dir" = docs/tasks/blocked ] && dir=docs/tasks/backlog
            # The new id replaces the whole prefix, padded (012-) or not.
            f="${p##*/}"; dest="$dir/${new}-${f#*-}"
            CP_NEW[$i]="$new"; CP_DEST[$i]="$dest"
            RENUMBERED=$((RENUMBERED + 1))
            dup_say renumber Renumbered "#$n → #$new: $p → $dest"
            if [ "$DRY_RUN" = false ]; then
                _sprintbias_write_field "$p" "Renumbered from" "$n (duplicate ID)" || true
                fix_title_line "$p" "$new"
            fi
        done <<EOF
$rows
EOF
    done

    # Phase 2: references. A reciprocal edge or plan listing that only the
    # renumbered copy can mean follows it; every other mention of N is listed.
    for i in "${!CP_ID[@]}"; do
        [ "${CP_ROLE[$i]}" = move ] || continue
        n="${CP_ID[$i]}"; new="${CP_NEW[$i]}"
        for mirror in CP_DEP CP_REV; do
            eval "ids=\${${mirror}[$i]}"
            for k in $ids; do
                [ "$k" = "$n" ] && continue
                [ "$(dup_claimants "$n" "$mirror" "$k")" = "$i " ] || continue
                kf=$(dup_resolve "$k"); [ -n "$kf" ] || continue
                id_fields "$kf"
                if [ "$mirror" = CP_DEP ]; then dup_rev "$kf"; field="$REV_FIELD"; ids="$REV_IDS"
                else field="Depends on"; field_ids "$F_DEPENDS_ON"; ids="$REPLY"; fi
                case "$ids" in *" $n "*) ;; *) continue ;; esac
                dup_say rewrite Rewrote "$kf **$field**: $n → $new"
                [ "$DRY_RUN" = true ] || _sprintbias_rewrite_field "$kf" "$field" "$n" "$new" || true
                REWRITTEN="${REWRITTEN}${kf}|${field}
"
            done
        done
        for k in ${CP_PLAN[$i]}; do
            [ "$(dup_claimants "$n" CP_PLAN "$k")" = "$i " ] || continue
            while IFS= read -r plan_f; do
                [ -n "$plan_f" ] || continue
                sprintbias_plan_member_ids "$plan_f" | grep -qx "$n" || continue
                dup_say rewrite Rewrote "$plan_f member #$n → #$new"
                # Only member lines change: the ## Member tasks section, or the whole plan without one.
                sec='/^## Member tasks/,/^## /'; grep -q '^## Member tasks' "$plan_f" || sec=""
                [ "$DRY_RUN" = true ] || sed_inplace -E "${sec}s/^(- (\[[ xX]\] )?#)0*${n}([^0-9]|\$)/\1${new}\3/" "$plan_f"
                REWRITTEN="${REWRITTEN}${plan_f}|plan
"
            done <<EOF
$(sprintbias_plan_files "$k" 2>/dev/null)
EOF
        done
    done

    # Every other mention of a duplicated ID: listed, unchanged. A mention that
    # the one copy keeping N mirrors back means that copy and needs nothing.
    # One read per task file checks every duplicated ID; the copies have not moved yet.
    for f in docs/tasks/*/[0-9]*.md; do
        [ -f "$f" ] || continue
        sprintbias_is_task_name "${f##*/}" || continue
        id_fields "$f"
        field_ids "$F_DEPENDS_ON"; s_dep="$REPLY"; field_ids "$F_DEPENDENTS"; s_dts="$REPLY"
        field_ids "$F_BLOCKS"; s_blk="$REPLY"; field_ids "$F_PARENT"; s_par="$REPLY"
        tid="${f##*/}"; sprintbias_id "${tid%%-*}"; tid="$_sb_tid"
        for n in $DUP_IDS; do
            for i in "${!CP_ID[@]}"; do
                [ "${CP_ID[$i]}" = "$n" ] && [ "${CP_PATH[$i]}" = "$f" ] && continue 2
            done
            for fld in "Depends on" Dependents Blocks Parent; do
                case "$fld" in
                    "Depends on") ids="$s_dep"; claim=$(dup_claimants "$n" CP_REV "$tid") ;;
                    Dependents) ids="$s_dts"; claim=$(dup_claimants "$n" CP_DEP "$tid") ;;
                    Blocks) ids="$s_blk"; claim=$(dup_claimants "$n" CP_DEP "$tid") ;;
                    *) ids="$s_par"; claim="" ;;
                esac
                case "$ids" in *" $n "*) ;; *) continue ;; esac
                case "$REWRITTEN" in *"${f}|${fld}"*) continue ;; esac
                dup_keeper_means "$n" "$claim" && continue
                printf "  ${YELLOW}⚠${NC}  check: %s **%s** names #%s; left as written (decide which task it means)\n" "$f" "$fld" "$n"
            done
        done
    done
    for n in $DUP_IDS; do
        while IFS= read -r plan_f; do
            [ -n "$plan_f" ] || continue
            sprintbias_plan_member_ids "$plan_f" | grep -qx "$n" || continue
            case "$REWRITTEN" in *"${plan_f}|plan"*) continue ;; esac
            k=$(sprintbias_plan_file_id "$plan_f"); k="${k#"${k%%[!0]*}"}"
            dup_keeper_means "$n" "$(dup_claimants "$n" CP_PLAN "${k:-0}")" && continue
            printf "  ${YELLOW}⚠${NC}  check: %s lists #%s; left as written (decide which task it means)\n" "$plan_f" "$n"
        done <<EOF
$(sprintbias_plan_files 2>/dev/null)
EOF
    done

    # Phase 3: the move. Each renumbered ID is unique from here on.
    for i in "${!CP_ID[@]}"; do
        if [ "$DRY_RUN" = false ] && [ "${CP_ROLE[$i]}" = move ]; then move_file "${CP_PATH[$i]}" "${CP_DEST[$i]}"; fi
    done
    echo ""
    return 0
}

if [ "$FIX_MODE" = true ] && [ -n "$DUP_IDS" ]; then
    [ "$DRY_RUN" = true ] || { sprintbias_lock; trap 'sprintbias_unlock; rm -f "$ID_INDEX"' EXIT; }
    repair_duplicates
    [ "$DRY_RUN" = true ] || { sprintbias_unlock; index_tasks; }
fi

# Report global duplicate summary once (per-file lines already detail each hit)
if [ -n "$DUP_IDS" ]; then
    echo "Duplicate task IDs detected: $(echo $DUP_IDS)"
    echo ""
fi

# Validate every collected file
for file in "${TASK_FILES[@]+"${TASK_FILES[@]}"}"; do
    validate_task "$file" || true
done

# ── Plan reverse-index drift ─────────────────────────────────────────
# The plan file member list is the membership authority; each task's **Plan**
# field mirrors it. Flag drift both ways: a task claiming Plan N no plan lists
# (removed member / stale id), and a task saying none/wrong when a plan does
# list it. --fix rewrites each to the primary (lowest) plan. done/ is skipped
# (migrate on touch). One line per drifted task: ID  field → computed.
PLAN_DRIFT=0
PLAN_FIXED=0
(cd "$PROJECT_ROOT" && sprintbias_plan_index_drift) > "$ID_INDEX.plan" 2>/dev/null || true
if [ -s "$ID_INDEX.plan" ]; then
    echo ""
    echo "Plan reverse-index drift (plan file is authority):"
    while IFS=$'\t' read -r _pid _cur _want; do
        [ -n "$_pid" ] || continue
        PLAN_DRIFT=$((PLAN_DRIFT + 1))
        printf "  ${YELLOW}⚠${NC}  #%s  Plan: %s → %s\n" "$_pid" "$_cur" "$_want"
    done < "$ID_INDEX.plan"
    if [ "$FIX_MODE" = true ] && [ "$DRY_RUN" = false ]; then
        (cd "$PROJECT_ROOT" && sprintbias_plan_index_drift --fix) >/dev/null 2>&1 || true
        PLAN_FIXED=$PLAN_DRIFT
        PLAN_DRIFT=0
        printf "  ${GREEN}✓${NC} Synced Plan on %d task(s)\n" "$PLAN_FIXED"
    fi
fi
rm -f "$ID_INDEX.plan"

# ── Tests-field integrity (report-only, ship close-path) ──────────
# The dependency edge is only half the graph; the **Tests** path is the other
# gate ship runs. A path that is a typo, missing, out-of-tree, or not runnable
# silently strands a task in review/ — report each with its task id so it never
# becomes a silent never-ship. Report-only: it never flips the exit code.
TESTS_ISSUES=0
TESTS_REPORT=""
for file in "${TASK_FILES[@]+"${TASK_FILES[@]}"}"; do
    case "$file" in */tasks/done/*) continue ;; esac
    _tnotes=$(check_tests_field "$file")
    [ -n "$_tnotes" ] || continue
    _tid=$(task_id "$(basename "$file")")
    while IFS= read -r _tn; do
        [ -n "$_tn" ] || continue
        case "$_tn" in
            "new: "*) TESTS_REPORT="${TESTS_REPORT}  ·  #${_tid}  Tests: ${_tn#new: }
"; continue ;;
        esac
        TESTS_REPORT="${TESTS_REPORT}  ${YELLOW}⚠${NC}  #${_tid}  Tests: ${_tn}
"
        TESTS_ISSUES=$((TESTS_ISSUES + 1))
    done <<EOF
$_tnotes
EOF
done
if [ -n "$TESTS_REPORT" ]; then
    echo ""
    echo "Tests-field integrity (ship close-path — report only):"
    printf '%s' "$TESTS_REPORT"
fi

# ── Whole-suite citations (report-only) ─────────────────────────────
# The whole-codebase suite runs on its own (the platform suite, and before a
# release); a task cites the targeted test for each line so its worker proves
# each piece fast. Report-only: it never flips the exit code.
SUITE_CITES=0
SUITE_REPORT=""
SUITE_KEY="$(cd "$PROJECT_ROOT" && _sprintbias_cmd_key "$(sprintbias_suite_cmd)")"
SUITE_PARTS=" $(cd "$PROJECT_ROOT" && sprintbias_suite_parts | tr '\n' ' ')"
if [ -n "$SUITE_KEY" ]; then
    for file in "${TASK_FILES[@]+"${TASK_FILES[@]}"}"; do
        case "$file" in */tasks/done/*) continue ;; esac
        _tnotes=$(check_suite_cites "$file" "$SUITE_KEY" "$SUITE_PARTS")
        [ -n "$_tnotes" ] || continue
        _tid=$(task_id "$(basename "$file")")
        while IFS= read -r _tn; do
            [ -n "$_tn" ] || continue
            SUITE_REPORT="${SUITE_REPORT}  ${YELLOW}⚠${NC}  #${_tid}  ${_tn}
"
            SUITE_CITES=$((SUITE_CITES + 1))
        done <<EOF
$_tnotes
EOF
    done
fi
if [ "$SUITE_CITES" -gt 0 ]; then
    echo ""
    echo "Whole-suite citations (report only):"
    printf '%s' "$SUITE_REPORT"
fi

# Print summary
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Summary:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
printf "Total files:    %d\n" "$TOTAL_FILES"
printf "${GREEN}Valid files:    %d${NC}\n" "$VALID_FILES"
printf "${RED}Invalid files:  %d${NC}\n" "$INVALID_FILES"

if [ "$FIX_MODE" = true ]; then
    printf "${BLUE}Fixed files:    %d${NC}\n" "$FIXED_FILES"
    [ "$RENUMBERED" -gt 0 ] && [ "$DRY_RUN" = false ] && printf "${BLUE}Renumbered:     %d${NC}\n" "$RENUMBERED"
    [ "$PLAN_FIXED" -gt 0 ] && printf "${BLUE}Plan synced:    %d${NC}\n" "$PLAN_FIXED"
fi
[ "$PLAN_DRIFT" -gt 0 ] && printf "${YELLOW}Plan drift:     %d${NC}\n" "$PLAN_DRIFT"
[ "$TESTS_ISSUES" -gt 0 ] && printf "${YELLOW}Tests issues:   %d (report only)${NC}\n" "$TESTS_ISSUES"
[ "$SUITE_CITES" -gt 0 ] && printf "${YELLOW}Suite cites:    %d (report only)${NC}\n" "$SUITE_CITES"

echo ""

# Exit with error code if any file is still invalid after fixes are applied.
# REMAINING_INVALID (not FIXED_FILES < INVALID_FILES) is the source of truth:
# a file with both a fixed title and an unfixable issue stays counted here.
# Unfixed Plan drift is also non-clean — --fix reconciles it in one pass.
if [ "$REMAINING_INVALID" -gt 0 ] || [ "$PLAN_DRIFT" -gt 0 ]; then
    if [ "$REMAINING_INVALID" -gt 0 ]; then
        if [ "$FIX_MODE" = false ]; then
            echo "💡 Tip: Run with --fix to renumber duplicate IDs and auto-correct title-line ID mismatches, review/ task structure and Plan drift"
        elif [ "$DRY_RUN" = true ]; then
            if [ $((FIXED_FILES + RENUMBERED + PLAN_DRIFT)) -gt 0 ]; then
                echo "💡 Dry run: nothing changed; run with --fix alone to apply the plan above"
            else
                echo "💡 Dry run: --fix changes nothing here"
            fi
            [ "$HAND_FIX" -gt 0 ] && echo "   $HAND_FIX file(s) need a hand edit --fix leaves as written (malformed dependency token or task ID)"
        else
            echo "⚠️  Some files could not be auto-fixed (bad dependency tokens, or a duplicate a live run holds) — see the lines above"
        fi
    elif [ "$PLAN_DRIFT" -gt 0 ]; then
        echo "💡 Tip: Run with --fix to sync each task's **Plan** to its plan file"
    fi
    exit 1
fi

echo "✅ All task files are valid!"
exit 0
