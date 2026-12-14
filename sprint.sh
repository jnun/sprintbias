#!/usr/bin/env bash
# Guard: requires full bash (arrays, [[ ]], process substitution). Started
# from sh, dash, zsh, or bash in POSIX mode (macOS's sh), the launcher starts
# itself again once under bash; with no bash on PATH it says how to run it.
# Plain POSIX only up to the brace below, and before set -u.
case "${BASH_VERSION:-}:${SHELLOPTS:-}" in
    :*|*posix*)
        if [ -z "${SPRINTBIAS_REEXEC:-}" ] && command -v bash >/dev/null 2>&1; then
            SPRINTBIAS_REEXEC=1 exec env -u POSIXLY_CORRECT SPRINTBIAS_REEXEC=1 bash "$0" "$@"
        fi
        echo "Error: sprint.sh must be run with bash, not sh/zsh." >&2
        echo "Run it as:  ./sprint.sh  or  bash sprint.sh" >&2
        exit 1 ;;
esac
unset SPRINTBIAS_REEXEC

# Bash reads a script as it runs. A `work` run can outlive edits to this
# file (an agent's task, or a setup.sh update), so the braces make bash
# parse the whole script before running any of it.
{
set -euo pipefail

# SprintBias CLI

# Colors — blanked when NO_COLOR is set (matches docs/sprintbias/lib.sh).
if [ -n "${NO_COLOR:-}" ]; then
    RED='' YELLOW='' BLUE='' CYAN='' NC=''
else
    RED='\033[0;31m'
    YELLOW='\033[1;33m'
    BLUE='\033[0;34m'
    CYAN='\033[0;36m'
    NC='\033[0m'
fi

# Resolve project root
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -d "$SCRIPT_DIR/docs/sprintbias/scripts" ]; then
    PROJECT_ROOT="$SCRIPT_DIR"
else
    PROJECT_ROOT="$(dirname "$(dirname "$(dirname "$SCRIPT_DIR")")")"
fi
# Every command reads docs/ from the project root, so run from there whatever
# folder the launcher was called from (../../sprint.sh in docs/plans works).
# Commands that take the person's own paths (start) resolve them from here.
export SPRINTBIAS_CALLER_DIR="$PWD"
cd "$PROJECT_ROOT" || { echo "Cannot enter the project root: $PROJECT_ROOT" >&2; exit 1; }

# Count files matching $2 (default *.md) directly under directory $1.
# Robust to empty/missing dirs (returns 0 via nullglob), spaces in the
# directory path (quoted) and in filenames (glob results are not
# word-split), and the caller's CWD (pass an absolute $1). nullglob is
# restored so callers see no global side effect.
count_files() {
    local dir="$1" pat="${2:-*.md}" restore
    local -a files
    restore="$(shopt -p nullglob)"
    shopt -s nullglob
    # shellcheck disable=SC2206  # $pat is an intentional glob, not a split risk
    files=( "$dir"/$pat )
    eval "$restore"
    echo "${#files[@]}"
}

# Utility: run helper script
run_script() {
    local script="$PROJECT_ROOT/docs/sprintbias/scripts/$1"
    shift
    if [ ! -f "$script" ]; then
        echo -e "${RED}ERROR: Script not found: $script${NC}"
        exit 1
    elif [ -x "$script" ]; then
        "$script" "$@"
    else
        # Fallback for filesystems that don't preserve the exec bit
        # (Windows volumes under WSL, Docker mounts, FAT32, some NFS/SMB,
        # git on Windows with core.fileMode=false, etc.). On those hosts
        # setup.sh's chmod +x silently no-ops, so we run via bash directly
        # rather than failing every command.
        bash "$script" "$@"
    fi
}

# Path to the command registry — the single source of truth for the catalog.
REGISTRY="$PROJECT_ROOT/docs/sprintbias/help/_registry"

# Print the registry rows for one group as aligned "  cmd usage   summary"
# lines. Rows are 4 pipe-delimited fields (no field contains a pipe — see the
# registry header), so IFS splitting is safe.
print_command_group() {
    local want="$1"
    [ -f "$REGISTRY" ] || { echo "  (command registry missing: $REGISTRY)"; return; }
    local cmd group usage summary left
    while IFS='|' read -r cmd group usage summary; do
        cmd="${cmd//[[:space:]]/}"
        case "$cmd" in ''|'#'*) continue ;; esac
        group="${group//[[:space:]]/}"
        [ "$group" = "$want" ] || continue
        usage="${usage#"${usage%%[![:space:]]*}"}"; usage="${usage%"${usage##*[![:space:]]}"}"
        summary="${summary#"${summary%%[![:space:]]*}"}"; summary="${summary%"${summary##*[![:space:]]}"}"
        left="$cmd${usage:+ $usage}"
        printf "  %-42s %s\n" "$left" "$summary"
    done < "$REGISTRY"
}

show_help() {
    echo -e "${CYAN}SprintBias CLI${NC}"
    echo ""
    echo "Usage: ./sprint.sh [-c|-g] <command> [options]"
    echo ""
    echo -e "${BLUE}Provider (this run only — does not rewrite config):${NC}"
    echo "  -c, --claude                     Claude Code  (CLI=claude, PROVIDER=claude-code)"
    echo "  -g, --grok                       Grok Build   (CLI=grok, PROVIDER=grok-build)"
    echo "  Default comes from docs/sprintbias.conf (or setup.sh). Env SPRINTBIAS_CLI /"
    echo "  SPRINTBIAS_PROVIDER also override. Examples: ./sprint.sh -g work"
    echo ""
    echo -e "${BLUE}Model (this run only — does not rewrite config):${NC}"
    echo "  work|chat|plan --model <id>   pin this run (e.g. opus)"
    echo "  Persist: ./sprint.sh config set MODEL_DEFAULT <id>   (see help config)"
    echo ""
    echo -e "${BLUE}Create:${NC}"
    print_command_group create
    echo ""
    echo -e "${BLUE}Chat:${NC}  (human in the loop)"
    print_command_group chat
    echo ""
    echo -e "${BLUE}Plan:${NC}  (compose next/: the tasks ready to build)"
    print_command_group plan
    echo ""
    echo -e "${BLUE}Work:${NC}  (autonomous: work runs everything to your sign-off)"
    print_command_group work
    echo ""
    echo -e "${BLUE}Look:${NC}  (read-only)"
    print_command_group look
    echo ""
    echo -e "${BLUE}Keep:${NC}  (housekeeping)"
    print_command_group keep
    echo ""
    echo -e "${BLUE}Several agents at once:${NC}  (one checkout — a task in doing/ is claimed)"
    echo "  One machine   work N in each terminal (work 12, work 15), or a crew: crew <name> each"
    echo "  A server      one clone on one branch, one tmux window per member running crew <name>;"
    echo "                bare crew shows who holds what and who is running; the human commits"
    echo "  Every agent   lists its files as **Touching:** in ## Grounding; leaves others' edits alone"
    echo "  More          help crew · docs/sprintbias/guides/crew.md"
    echo ""
    echo "  help                             Show this message"
    echo "  help <command>                   Show details for a command (e.g. help work)"
    echo "  help <plain words>               Find the command for it (e.g. help new idea)"
    echo ""
}

# Registry commands whose name and summary hold every plain word asked (no AI).
# Prints one name per line, in registry order: the matches whose name holds the
# most of the words. Empty when nothing matches. Words are lowercased, filler
# words dropped, and a plural s ignored, so "idea", "Ideas?" and "an idea" agree.
help_matches() {
    [ -f "$REGISTRY" ] || return 0
    awk -F'|' -v q="$*" '
        function norm(s) { s = tolower(s); gsub(/[^a-z0-9]+/, " ", s); return s }
        function stem(w) { return (length(w) > 3 && w ~ /s$/) ? substr(w, 1, length(w) - 1) : w }
        BEGIN {
            split("a an the to i my me we you your do does did how what which where when why who is are be it its of for in on into and or with can could get use run want would like should will this that from by at about need make please command commands sh", sw, " ")
            for (i in sw) stop[sw[i]] = 1
            n = split(norm(q), raw, " ")
            for (i = 1; i <= n; i++) if (!(raw[i] in stop)) qw[++nq] = stem(raw[i])
        }
        /^[[:space:]]*(#|$)/ { next }
        {
            cmd = $1; gsub(/[[:space:]]/, "", cmd)
            if (!(cmd in text)) order[++nc] = cmd
            text[cmd] = text[cmd] " " norm($3 " " $4)
        }
        END {
            if (nq == 0) exit
            best = -1
            for (c = 1; c <= nc; c++) {
                cmd = order[c]
                split("", words)
                m = split(text[cmd], tw, " ")
                for (j = 1; j <= m; j++) words[stem(tw[j])] = 1
                score = 0; ok = 1
                for (i = 1; i <= nq; i++) {
                    w = qw[i]
                    if (w == cmd || (length(w) >= 4 && index(cmd, w))) score++
                    else if (!(w in words)) { ok = 0; break }
                }
                if (!ok) continue
                sc[cmd] = score; hit[++nh] = cmd
                if (score > best) best = score
            }
            for (h = 1; h <= nh; h++) if (sc[hit[h]] == best) print hit[h]
        }' "$REGISTRY"
}

# One-line registry summary for a command (its first row).
registry_summary() {
    local want="$1" cmd group usage summary
    while IFS='|' read -r cmd group usage summary; do
        cmd="${cmd//[[:space:]]/}"
        [ "$cmd" = "$want" ] || continue
        summary="${summary#"${summary%%[![:space:]]*}"}"; summary="${summary%"${summary##*[![:space:]]}"}"
        printf '%s' "$summary"
        return 0
    done < "$REGISTRY"
}

# help <words>: exact name, then the words joined (new idea → newidea), then a
# keyword match over the registry. One hit prints its page; several print a
# short list (exit 0); none prints one line and the pointer (exit 1). Sets
# HELP_RESULT to page, list or miss for the terminal menu.
HELP_RESULT=""
help_resolve() {
    local helpdir="$PROJECT_ROOT/docs/sprintbias/help" joined matches m
    local -a hits=()
    joined="$(printf '%s' "$*" | tr -d '[:space:]' | tr '[:upper:]' '[:lower:]')"
    if [ $# -eq 1 ] && [[ "$1" =~ ^[a-z0-9-]+$ ]] && [ -f "$helpdir/$1.md" ]; then
        HELP_RESULT=page; show_command_help "$1"; return 0
    fi
    if [[ "$joined" =~ ^[a-z0-9-]+$ ]] && [ -f "$helpdir/$joined.md" ]; then
        HELP_RESULT=page; show_command_help "$joined"; return 0
    fi
    matches="$(help_matches "$@")"
    while IFS= read -r m; do [ -n "$m" ] && hits+=("$m"); done <<<"$matches"
    case ${#hits[@]} in
        0)
            HELP_RESULT=miss
            echo "No command matches '$*'."
            _SB_HINTED=1; echo -e "${YELLOW}Type './sprint.sh help' for helpful hints.${NC}" >&2
            return 1
            ;;
        1)
            HELP_RESULT=page; show_command_help "${hits[0]}"; return 0
            ;;
    esac
    HELP_RESULT=list
    echo "Commands that match '$*':"
    local summary
    for m in "${hits[@]}"; do
        summary="$(registry_summary "$m")"
        [ ${#summary} -le 66 ] || summary="${summary:0:65}…"
        printf "  %-10s %s\n" "$m" "$summary"
    done
    echo "Run ./sprint.sh help <command> for one."
}

# A person at a terminal gets the menu (help_menu). Agents, pipes and
# CI get the static list only. SPRINTBIAS_HELP_TTY=1/0 forces it for tests.
help_is_terminal() {
    case "${SPRINTBIAS_HELP_TTY:-}" in 1) return 0 ;; 0) return 1 ;; esac
    [ -t 0 ] && [ -t 1 ]
}

# The main commands, in the order a newcomer uses them: one place, so the menu
# and any later front page read the same set. Each entry is "usage|line".
HELP_MAIN=(
    'start|Say what you want; get an outline and a plan'
    'chat <id>|Talk a task through with an AI until it is ready'
    'work|Build everything ready, up to your sign-off'
    'ship|Sign off: close review/ to done/'
    'status|See where work stands and the next step'
)

# Bare help at a terminal: the main commands, then one question with three
# choices. 1 prints the full list, 2 resolves words like help <words> (and
# offers the read-only AI, scripts/help-ask.sh, when no single page matched),
# 3 plays learn. Enter, end of input or any other answer ends quietly.
help_menu() {
    local entry answer="" reply=""
    local -a words=()
    echo -e "${CYAN}SprintBias: the main commands, in the order you use them${NC}"
    for entry in "${HELP_MAIN[@]}"; do
        printf "  %-12s %s\n" "${entry%%|*}" "${entry#*|}"
    done
    echo ""
    echo "What would you like?"
    echo "  1  List all commands and their use"
    echo "  2  Search for a command (e.g. work, chat)"
    echo "  3  Walk me through the whole process"
    printf 'Choose 1, 2 or 3 (Enter to quit): '
    IFS= read -r answer || true
    case "${answer//[[:space:]]/}" in
        1) echo ""; show_help ;;
        2)
            printf 'Command or plain words: '
            answer=""
            IFS= read -r answer || true
            read -r -a words <<<"$answer" || true
            [ ${#words[@]} -gt 0 ] || return 0
            echo ""
            help_resolve "${words[@]}" || true
            [ "$HELP_RESULT" = page ] && return 0
            echo ""
            printf 'Ask the AI instead? [y/N] '
            IFS= read -r reply || true
            case "$reply" in
                y|Y|yes|Yes|YES) run_script "help-ask.sh" "$answer" ;;
            esac
            ;;
        3) echo ""; cmd_learn ;;
    esac
    return 0
}

show_command_help() {
    local cmd="$1"
    local helpfile="$PROJECT_ROOT/docs/sprintbias/help/$cmd.md"
    if [ ! -f "$helpfile" ]; then
        echo -e "${RED}Unknown command: $cmd${NC}"
        _SB_HINTED=1; echo -e "${YELLOW}Type './sprint.sh help' for helpful hints.${NC}" >&2
        exit 1
    fi
    echo -e "${CYAN}./sprint.sh $cmd${NC}"
    echo ""
    cat "$helpfile"
}

cmd_start() {
    # The front door: what you want → a first plan, in one conversation.
    run_script "start.sh" "$@"
}

cmd_newidea() {
    # Optional name — same dual path as newfeature: no name = AI Q&A session.
    run_script "create-idea.sh" "$@"
}

cmd_newtask() {
    [ -z "${1:-}" ] && { echo -e "${RED}ERROR: Task description required${NC}"; exit 1; }
    run_script "create-task.sh" "$@"
}

cmd_newfeature() {
    run_script "create-feature.sh" "$@"
}

cmd_newplan() {
    [ -z "${1:-}" ] && { echo -e "${RED}ERROR: Plan name required${NC}"; echo "Usage: ./sprint.sh newplan \"<name>\" [task-id ...]"; exit 1; }
    run_script "create-plan.sh" "$@"
}

# review_fields FILE... -> one line per file, "path<US>tests<US>owner"
# (US = \037): the first **Tests**: value, else the first **Proven by**:,
# trimmed; the first **Owner**: value, spaces removed and lowercased. Labels
# match in any case. One awk for every file.
review_fields() {
    [ -f "${1:-}" ] || [ "$#" -gt 1 ] || return 0
    # LC_ALL=C: labels are ASCII; a non-UTF-8 byte would abort a UTF-8 awk
    # and drop every later review/ file from the list.
    LC_ALL=C awk -v US=$'\037' '
        function val(s) { sub(/^[^:]*:/, "", s); sub(/^[[:space:]]+/, "", s); sub(/[[:space:]]+$/, "", s); return s }
        BEGIN {
            for (i = 1; i < ARGC; i++) {
                f = ARGV[i]; t = pb = o = ""; gt = gp = go = 0
                while ((getline line < f) > 0) {
                    low = tolower(line)
                    if (!gt && low ~ /^\*\*tests\*\*:/)     { gt = 1; t = val(line) }
                    if (!gp && low ~ /^\*\*proven by\*\*:/) { gp = 1; pb = val(line) }
                    if (!go && low ~ /^\*\*owner\*\*:/)     { go = 1; o = val(line); gsub(/[[:space:]]/, "", o); o = tolower(o) }
                }
                close(f)
                print f US (t != "" ? t : pb) US o
            }
            exit
        }' "$@" 2>/dev/null
}

# The installed release: the VERSION= line setup.sh writes to the state file
# at every install and update; empty when there is none.
installed_version() {
    local v=""
    [ -f "$PROJECT_ROOT/docs/sprintbias.state" ] &&
        v="$(sed -n 's/^VERSION=//p' "$PROJECT_ROOT/docs/sprintbias.state" | head -1 | tr -d "\"' \r")"
    printf '%s' "$v"
}

# version (and --version): one line for an update check or a bug report.
cmd_version() {
    local v
    v="$(installed_version)"
    echo "SprintBias ${v:-unknown}"
}

# status: what each folder holds, what each listed item means and the command
# that moves it, then the closing pair every command ends with: one plain
# result line, then `Next: ./sprint.sh …` (the single best next step).
cmd_status() {
    # <id>: one task (status-task.sh); bare: the project status.
    if [ "${1:-}" = "--edges" ]; then
        echo "status --edges is retired: use ./sprint.sh status" >&2; return 1
    fi
    if [ "$#" -gt 0 ]; then run_script "status-task.sh" "$@"; return; fi
    local root="$PROJECT_ROOT"
    local tasks="$root/docs/tasks"

    local version
    version="$(installed_version)"
    echo -e "${CYAN}=== Project Status ===${NC}${version:+ (SprintBias $version)}"
    echo ""

    local fast_state
    fast_state=$( cd "$root" && source docs/sprintbias/lib.sh && sprintbias_fast_state ) || fast_state="off"
    # The helpers below re-source lib.sh; a budget typo already warned above.
    local -x _SPRINTBIAS_BUDGET_WARNED="BUDGET_WORK BUDGET_AUDIT BUDGET_BREAK"
    echo -e "${BLUE}Mode:${NC}   fast: ${fast_state}  (switch with ./sprint.sh config set FAST on|off)"
    # What the newest work run cost (its run_cost event); none, no line.
    local last_run
    last_run=$( cd "$root" && source docs/sprintbias/lib.sh && sprintbias_cost_last ) || last_run=""
    [ -n "$last_run" ] && echo -e "${BLUE}Last run:${NC} $last_run"
    # A queue work or full ship run that owns this checkout now (docs/tmp/run.lock).
    # Tasks in doing/ a live work run (R) or crew session (C) holds; single work <id> runs
    # take no lock, and only work-run holds count as a run on the Running now line.
    local holder h_pid h_kind h_start h_scope _held _live _live_ids
    _held=$( cd "$root" && source docs/sprintbias/lib.sh && {
        sprintbias_run_holder | sed 's/^/L /'
        for task in docs/tasks/doing/[0-9]*-?*.md; do
            [ -f "$task" ] || continue
            if sprintbias_run_live "${task##*/}"; then echo "R ${task##*/}"
            elif sprintbias_task_held_live "$task"; then echo "C ${task##*/}"; fi
        done; } ) || true
    holder=$(printf '%s\n' "$_held" | sed -n 's/^L //p')
    _live=$(printf '%s\n' "$_held" | sed -n 's/^[RC] //p')
    _live_ids=$(printf '%s\n' "$_held" | sed -n 's/^R \([0-9][0-9]*\).*/#\1/p' | paste -sd' ' - || true)
    if [ -n "$holder" ]; then
        read -r h_pid h_kind h_start h_scope <<< "$holder"
        echo -e "${BLUE}Running now:${NC} ${h_kind}${h_scope:+ $h_scope} since ${h_start} (pid ${h_pid}; stop it: kill ${h_pid})${_live_ids:+ · on $_live_ids}"
    elif [ -n "$_live_ids" ]; then
        echo -e "${BLUE}Running now:${NC} work on $_live_ids"
    else
        echo -e "${BLUE}Running now:${NC} no work or ship run"
    fi
    echo ""

    # Only <id>-<slug>.md files are tasks: a README.md or notes in a task
    # folder never counts as work (lib.sh sprintbias_count_tasks).
    local n_backlog=0 n_next=0 n_doing=0 n_review=0 n_done=0 n_held=0
    read -r n_backlog n_next n_doing n_review n_done <<< "$( cd "$root" \
        && source docs/sprintbias/lib.sh \
        && for _st in backlog next doing review done; do sprintbias_count_tasks "docs/tasks/$_st"; done \
        | tr '\n' ' ' )" || true
    # next/ tasks waiting on the person's decision (an Owner: human task with
    # a Safety hold): in the sprint, but work skips them until it is answered.
    n_held=$( cd "$root" && source docs/sprintbias/lib.sh \
        && for _hf in docs/tasks/next/[0-9]*-?*.md; do
               if [ -f "$_hf" ] && [ -n "$(sprintbias_decision_holds "$_hf")" ]; then echo x; fi
           done | grep -c x ) || n_held=0
    # Person-only tasks (**Owner**: human, not a plan's human test): open work
    # only the person can do. Listed on their own, never in the Next count.
    local person_files n_person=0 n_person_next=0
    person_files=$( cd "$root" && source docs/sprintbias/lib.sh && sprintbias_task_index_build \
        && for _st in backlog next doing review; do sprintbias_person_tasks "docs/tasks/$_st"; done ) || person_files=""
    if [ -n "$person_files" ]; then
        n_person=$(printf '%s\n' "$person_files" | grep -c .)
        n_person_next=$(printf '%s\n' "$person_files" | grep -c '^docs/tasks/next/' || true)
        n_next=$((n_next - n_person_next))
    fi
    echo -e "${BLUE}Tasks:${NC}  (a task's folder is its state)"
    printf '  Backlog:  %-5s waiting to be planned\n' "$n_backlog"
    if [ "$n_held" -gt 0 ]; then
        printf '  Next:     %-5s ready to work (%s held on your decision)\n' "$n_next" "$n_held"
    else
        printf '  Next:     %-5s ready to work\n' "$n_next"
    fi
    printf '  Doing:    %-5s being worked now\n' "$n_doing"
    printf '  Review:   %-5s built, waiting for sign-off\n' "$n_review"
    printf '  Done:     %-5s signed off\n' "$n_done"
    [ "$n_person" -gt 0 ] && printf '  Yours:    %-5s only you can do these (Owner: human); agents leave them\n' "$n_person"

    local first_person=""
    if [ "$n_person" -gt 0 ]; then
        echo ""
        echo -e "${YELLOW}Yours (only you can do these):${NC}  done it? close it"
        local _pf _pid
        while IFS= read -r _pf; do
            [ -n "$_pf" ] || continue
            _pid=$(basename "$_pf" | grep -oE '^[0-9]+' || true)
            [ -n "$first_person" ] || first_person="$_pid"
            echo "  $(basename "$_pf" .md)  ($(basename "$(dirname "$_pf")")/)"
            echo "    ./sprint.sh ship --accept $_pid"
        done <<< "$person_files"
    fi


    if [ "$n_doing" -gt 0 ]; then
        echo ""
        echo -e "${YELLOW}In progress:${NC}  claimed by a run"
        for task in "$tasks"/doing/[0-9]*-?*.md; do
            [ -f "$task" ] || continue
            [[ "${task##*/}" =~ ^[0-9]+-.+\.md$ ]] || continue  # lib.sh sprintbias_is_task_name
            # A person-only task is listed under Yours above; no run resumes it.
            case "$person_files" in *"/doing/${task##*/}"*) continue ;; esac
            if printf '%s\n' "$_live" | grep -qxF "${task##*/}"; then
                echo "  $(basename "$task" .md)  (running now)"
            else
                echo "  $(basename "$task" .md)  (no live run → ./sprint.sh work $(basename "$task" | grep -oE "^[0-9]+") --force)"
            fi
        done
    fi

    local n_tested=0
    if [ "$n_review" -gt 0 ]; then
        echo ""
        echo -e "${YELLOW}Waiting for sign-off (review/):${NC}  built; sign off what you agree with"
        local _tf _tests _id _shown=0 _owner _line _us=$'\037'
        # One awk reads every review/ file's **Tests** (else **Proven by**)
        # and **Owner**, so the list costs the same at 10 tasks or 1,000.
        while IFS="$_us" read -r _tf _tests _owner; do
            [ -n "$_tf" ] || continue
            # Same shape the Review count uses (lib.sh sprintbias_is_task_name).
            [[ "${_tf##*/}" =~ ^[0-9]+-.+\.md$ ]] || continue
            _id="${_tf##*/}"; _id="${_id%%-*}"
            # A person-only task is listed under Yours above.
            case "$person_files" in *"/review/${_tf##*/}"*) continue ;; esac
            if [ "$_owner" = "human" ]; then
                _line="human test: run its checks, write results under ## Results"
            elif [ -z "$_tests" ] || [ "$(printf '%s' "$_tests" | tr '[:upper:]' '[:lower:]')" = "none" ]; then
                _line="no Tests: your sign-off → ./sprint.sh ship --accept ${_id}"
            else
                n_tested=$((n_tested + 1))
                _line="Tests set → ./sprint.sh ship ${_id}"
            fi
            _shown=$((_shown + 1))
            [ "$_shown" -le 8 ] && echo "  $(basename "$_tf" .md)  ($_line)"
        done < <(review_fields "$tasks"/review/[0-9]*-?*.md)
        [ "$_shown" -gt 8 ] && echo "  … and $((_shown - 8)) more in docs/tasks/review/"
        echo "  ./sprint.sh ship closes every one whose Tests pass; a plan's members close with ship plan:N."
    fi

    local ideas_count bugs_count features_count
    ideas_count=$(count_files "$root/docs/ideas")
    if [ "$ideas_count" -gt 0 ]; then
        echo ""
        echo -e "${BLUE}Ideas:${NC}  $ideas_count"
    fi

    bugs_count=$(count_files "$root/docs/bugs" "[0-9]*.md")
    if [ "$bugs_count" -gt 0 ]; then
        echo ""
        echo -e "${BLUE}Bugs:${NC}   $bugs_count open"
    fi

    features_count=$(count_files "$root/docs/features")
    if [ "$features_count" -gt 0 ]; then
        echo ""
        echo -e "${BLUE}Features:${NC}"
        echo "  Backlog:  $(grep -l "Status:.*BACKLOG" "$root"/docs/features/*.md 2>/dev/null | wc -l | tr -d ' ')"
        echo "  Doing:    $(grep -l "Status:.*DOING" "$root"/docs/features/*.md 2>/dev/null | wc -l | tr -d ' ')"
        echo "  Done:     $(grep -l "Status:.*DONE" "$root"/docs/features/*.md 2>/dev/null | wc -l | tr -d ' ')"
    fi

    # Plan lines print as they come; "@<state> <id>" lines are hints for the
    # closing pair below and never print.
    local plans_out p_landed p_signed p_open p_attn
    plans_out="$(status_plans "$root")"
    [ -n "$plans_out" ] && printf '%s\n' "$plans_out" | grep -v '^@' || true
    p_landed=$(printf '%s\n' "$plans_out" | sed -n 's/^@landed //p' | head -1)
    p_signed=$(printf '%s\n' "$plans_out" | sed -n 's/^@signed //p' | head -1)
    p_open=$(printf '%s\n' "$plans_out" | sed -n 's/^@open //p' | head -1)
    p_attn=$(printf '%s\n' "$plans_out" | sed -n 's/^@attn //p' | head -1)

    local result next
    if [ $((n_next - n_held)) -gt 0 ]; then
        result="$((n_next - n_held)) task(s) ready in next/."
        next="work"
    elif [ "$n_tested" -gt 0 ]; then
        result="$n_tested task(s) in review/ name Tests; ship runs them and signs off the green ones."
        next="ship"
    elif [ -n "$p_landed" ]; then
        result="Plan $p_landed is in review: every member is in review/ with proof."
        next="ship plan:$p_landed"
    elif [ -n "$p_signed" ]; then
        result="Plan $p_signed is signed off: every member is in done/."
        next="plan done $p_signed"
    elif [ -n "$p_attn" ]; then
        local _bp _bnote _bcmd
        IFS='|' read -r _bp _bnote _bcmd <<<"$p_attn"
        result="Plan $_bp needs you ($_bnote); plan check $_bp lists every cause."
        next="$_bcmd"
    elif [ -n "$p_open" ]; then
        result="Plan $p_open has open work."
        next="work plan $p_open"
    elif [ -n "$first_person" ]; then
        result="$n_person task(s) only you can do; agents leave them."
        next="ship --accept $first_person   # once you have done it"
    elif [ "$n_backlog" -gt 0 ]; then
        result="$n_backlog task(s) wait in backlog/; group them into a plan to start them."
        next="chat plan"
    elif [ "$n_doing" -gt 0 ]; then
        result="$n_doing task(s) in progress; nothing else is waiting."
        next="status"
    else
        result="No open work."
        next="newtask \"<what you want built>\""
    fi
    echo ""
    echo "$result"
    echo "Next: ./sprint.sh $next"
}

# Roll up docs/plans/*.md as GROUPINGS, never as tasks: one line per plan in
# the folder words, from lib.sh's sprintbias_plan_summary (the same line bare
# plan check prints); ./sprint.sh plan check <id> is the drill-down. The plan
# file is a relational index: it is listed here, never added to the task
# tallies above, and nothing is stamped into it. "@<state> <id>" lines are
# hints for the closing Next, derived from the plan word and open count.
status_plans() {
    local root="$1"
    [ -d "$root/docs/plans" ] && [ -f "$root/docs/sprintbias/lib.sh" ] || return 0
    (
        cd "$root" || exit 0
        # shellcheck source=/dev/null
        source docs/sprintbias/lib.sh
        # Read the task folders once for every plan line (lib.sh).
        sprintbias_task_index_build
        local printed=0 sf
        # The one plan listing (lib.sh): numeric order, non-plan files
        # skipped, a duplicated id listed twice with one warning.
        while IFS= read -r sf; do
            [ -n "$sf" ] || continue
            if [ "$printed" -eq 0 ]; then
                echo ""
                echo -e "${BLUE}Plans:${NC}  (one line each; why: ./sprint.sh plan check <id>)"
                printed=1
            fi
            # Called directly, never in $(...): its globals feed the hints.
            sprintbias_plan_summary "$sf"
            if [ -n "$SPRINTBIAS_PLAN_CAUSES" ]; then
                # The first cause and the command that clears it, as
                # plan check <id> ends: "@attn ID|note|command".
                IFS='|' read -r _ _bid _bcause _ <<EOB
${SPRINTBIAS_PLAN_CAUSES%%$'\n'*}
EOB
                echo "@attn $SPRINTBIAS_PLAN_ID|$SPRINTBIAS_PLAN_NOTE|$(sprintbias_cause_cmd "$_bcause" "$_bid" "$SPRINTBIAS_PLAN_ID")"
                continue
            fi
            case "$SPRINTBIAS_PLAN_WORD" in
                review) echo "@landed $SPRINTBIAS_PLAN_ID" ;;
                done)   echo "@signed $SPRINTBIAS_PLAN_ID" ;;
                doing|next|backlog)
                    # work plan N starts members still in backlog/; a
                    # memberless plan has no open work and needs a chat first.
                    # Open work a live run or session already holds needs
                    # nothing from you: work plan N would start it twice.
                    [ $((SPRINTBIAS_PLAN_OPEN - SPRINTBIAS_PLAN_LIVE)) -gt 0 ] || continue
                    echo "@open $SPRINTBIAS_PLAN_ID" ;;
            esac
        done <<EOF
$(sprintbias_plan_files)
EOF
    )
}

cmd_newbug() {
    [ -z "${1:-}" ] && { echo -e "${RED}ERROR: Bug description required${NC}"; exit 1; }
    run_script "create-bug.sh" "$1"
}

cmd_search() {
    [ -z "${1:-}" ] && { echo -e "${RED}ERROR: Search term required${NC}"; echo "Usage: ./sprint.sh search <keyword>"; exit 1; }
    run_script "search.sh" "$@"
}

cmd_profile() {
    run_script "profile.sh" "$@"
}

cmd_history() {
    run_script "history.sh" "$@"
}

# With a task id: chat that one task through (chat.sh). With NO id: walk the
# whole sprint — chat.sh routes the empty arg to the sprint walkthrough. An empty
# arg is valid here, so there is no required-arg guard.
cmd_chat() {
    run_script "chat.sh" "$@"
}

# plan is a namespace for decisive plan verbs (think, start). Authoring is
# chat plan. plan.sh dispatches subcommands; the old auto-planner is retired.
cmd_plan() {
    run_script "plan.sh" "$@"
}

# work: run everything forward to the person's sign-off (pipeline.sh calls
# plan start and work.sh).
cmd_work() {
    local _a
    for _a in "$@"; do [ "$_a" = --safe ] || continue
        echo "work --safe is retired: use ./sprint.sh work --no-break" >&2; exit 1; done
    run_script "pipeline.sh" "$@"
}

# crew: named AI sessions with roles (work family).
cmd_crew() {
    run_script "crew.sh" "$@"
}

# config: provider, models and fast mode — walk, show, set, models (no AI).
cmd_config() {
    run_script "config.sh" "$@"
}

# Retired flags print their live form, like the retired commands below.

cmd_ship() {
    local _a
    for _a in "$@"; do case "$_a" in --audit|--move)
        echo "ship --audit is retired: use ./sprint.sh ship <id>" >&2; exit 1 ;; esac; done
    run_script "ship.sh" "$@"
}

cmd_proof() {
    run_script "proof.sh" "$@"
}

cmd_validate() {
    run_script "validate-tasks.sh" "$@"
}

cmd_cleanup() {
    run_script "cleanup-tmp.sh" "$@"
}

cmd_sync() {
    run_script "sync.sh" "$@"
}

# learn: play the one demo, a recording that writes nothing. Look family.
cmd_learn() {
    run_script "learn.sh" "$@"
}

# Global flags (leading only). This-run env override — does not rewrite
# docs/sprintbias.conf or docs/sprintbias.local.conf. lib.sh prefers SPRINTBIAS_CLI /
# SPRINTBIAS_PROVIDER / SPRINTBIAS_FAST over config.
#   ./sprint.sh -g work          # Grok Build for this run
#   ./sprint.sh --claude chat 12 # Claude Code for this run
#   ./sprint.sh --fast chat 12   # fast mode for this run (--steady = off)
# _SPRINTBIAS_RUN_FLAGS keeps them, so a printed command can repeat them.
export _SPRINTBIAS_RUN_FLAGS=""
while [ $# -gt 0 ]; do
    case "$1" in
        -c|--claude|-g|--grok|--fast|--steady) _SPRINTBIAS_RUN_FLAGS="${_SPRINTBIAS_RUN_FLAGS:+$_SPRINTBIAS_RUN_FLAGS }$1" ;;
    esac
    case "$1" in
        -c|--claude)
            export SPRINTBIAS_CLI=claude
            export SPRINTBIAS_PROVIDER=claude-code
            shift
            ;;
        -g|--grok)
            export SPRINTBIAS_CLI=grok
            export SPRINTBIAS_PROVIDER=grok-build
            shift
            ;;
        --fast)
            export SPRINTBIAS_FAST=on
            shift
            ;;
        --steady)
            export SPRINTBIAS_FAST=off
            shift
            ;;
        -h|--help|--version)
            # Leave for the main dispatcher (help with or without a command).
            break
            ;;
        -*)
            echo -e "${RED}Unknown option: $1${NC}" >&2
            echo "Global flags: -c/--claude, -g/--grok, --fast/--steady" >&2
            _SB_HINTED=1; echo -e "${YELLOW}Type './sprint.sh help' for helpful hints.${NC}" >&2
            exit 1
            ;;
        *)
            break
            ;;
    esac
done

# Intercept --help/-h on any command: ./sprint.sh work --help → help work
CMD="${1:-}"
# --version is the flag spelling of version: one command, one help page.
[ "$CMD" = --version ] && { shift; set -- version "$@"; CMD=version; }
# Renamed for one release: print the new form, then run it as ship.
[ "$CMD" = promote ] && { shift; { printf 'promote is now ship: ./sprint.sh ship'; [ $# -gt 0 ] && printf ' %q' "$@"; echo; } >&2; set -- ship "$@"; CMD=ship; }

# A command that fails ends with one pointer to its help page, for a person at
# a terminal. Output read by a script keeps its own lines (stderr not a
# terminal), Ctrl-C and other signals (exit 128+) stay quiet, and a path that
# already printed the pointer sets _SB_HINTED.
_help_hint() {
    local rc=$?
    if [ "$rc" -ne 0 ] && [ "$rc" -lt 128 ] && [ -z "${_SB_HINTED:-}" ] && [ -t 2 ]; then
        local page="help"
        [ -n "$CMD" ] && [ -f "$PROJECT_ROOT/docs/sprintbias/help/$CMD.md" ] && page="help $CMD"
        echo -e "${YELLOW}Type './sprint.sh $page' for helpful hints.${NC}" >&2
    fi
    return "$rc"
}
trap _help_hint EXIT
if [ -n "$CMD" ] && [ "$CMD" != "help" ] && [ "$CMD" != "--help" ] && [ "$CMD" != "-h" ]; then
    for arg in "$@"; do
        if [ "$arg" = "--help" ] || [ "$arg" = "-h" ]; then
            show_command_help "$CMD"
            exit 0
        fi
    done
fi

# work, plan start and ship export the command as typed (run flags kept), so
# each emit banner can name the same step as its own run; others clear it.
unset _SPRINTBIAS_TYPED
case "$CMD ${2:-}" in
    "work "*|"ship "*|"plan start")
        _SPRINTBIAS_TYPED="${_SPRINTBIAS_RUN_FLAGS:+$_SPRINTBIAS_RUN_FLAGS }$(printf '%q ' "$@")"
        export _SPRINTBIAS_TYPED="${_SPRINTBIAS_TYPED% }" ;;
esac

# Main
case "$CMD" in
    start)         shift; cmd_start "$@" ;;
    newidea)       shift; cmd_newidea "$@" ;;
    newtask)       shift; cmd_newtask "$@" ;;
    newfeature)    shift; cmd_newfeature "$@" ;;
    newplan)       shift; cmd_newplan "$@" ;;
    newbug)        shift; cmd_newbug "$@" ;;
    status)        shift; cmd_status "$@" ;;
    profile)       shift; cmd_profile "$@" ;;
    search)        shift; cmd_search "$@" ;;
    history)       shift; cmd_history "$@" ;;
    learn)         shift; cmd_learn "$@" ;;
    chat)          shift; cmd_chat "$@" ;;
    plan)          shift; cmd_plan "$@" ;;
    work)          shift; cmd_work "$@" ;;
    crew)          shift; cmd_crew "$@" ;;
    config)        shift; cmd_config "$@" ;;
    polish)        echo "polish is retired: use ./sprint.sh work plan N (its test task) or ./sprint.sh ship <id> (the breaker)" >&2; exit 1 ;;
    ship)          shift; cmd_ship "$@" ;;
    proof)         shift; cmd_proof "$@" ;;
    sync)          shift; cmd_sync "$@" ;;
    validate)      shift; cmd_validate "$@" ;;
    cleanup)       shift; cmd_cleanup "$@" ;;
    version)       shift; cmd_version "$@" ;;
    # Retired commands: name the replacement for old notes and habits.
    align)         echo "align is retired: use ./sprint.sh plan think" >&2; exit 1 ;;
    newtest)       echo "newtest is retired: use ./sprint.sh newtask" >&2; exit 1 ;;
    deps)          echo "deps is retired: use ./sprint.sh newtask" >&2; exit 1 ;;
    split)         echo "split is retired: use ./sprint.sh chat <id>" >&2; exit 1 ;;
    model)         echo "model is retired: use ./sprint.sh config show" >&2; exit 1 ;;
    fast)          echo "fast is retired: use ./sprint.sh config set FAST on" >&2; exit 1 ;;
    shell)         echo "shell is retired: use ./setup.sh (it offers the AI status line)" >&2; exit 1 ;;
    agents)        echo "agents is retired: use ./sprint.sh crew" >&2; exit 1 ;;
    gate)          echo "gate is retired: use ./sprint.sh work <id>" >&2; exit 1 ;;
    help|--help|-h)
        shift
        if [ $# -gt 0 ]; then
            help_resolve "$@"
        else
            if help_is_terminal; then help_menu; else show_help; fi
        fi
        ;;
    "") show_help ;;
    *)
        echo -e "${RED}Unknown command: $CMD${NC}"
        show_help
        exit 1
        ;;
esac
exit
}
