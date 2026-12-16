#!/usr/bin/env bash
# Test: no stale legacy references after the SprintBias rename.
#
# Guards the class of bug that slipped through the docs/5day -> docs/sprint ->
# docs/sprintmd -> docs/sprintbias renames: a reference in a form the search
# didn't anticipate (e.g. a relative "../sprint/scripts" that a "docs/sprint"-
# anchored sweep skipped). Any future rename that misses a spot fails here
# instead of at runtime in a user's install.
#
# Scope: functional + distributable surfaces only. The file list comes from git
# (tracked + untracked-but-not-ignored), which excludes .git, the SprintBias
# submodule's internals, and gitignored paths (docs/tmp) for free. src/ is the
# product people edit, so it is scanned; the installed copy release.sh lays down
# from it (docs/sprintbias/, the root sprint.sh, DOCUMENTATION.md, GETSTARTED.md)
# is dropped, as are dev-internal work-item narratives (tasks/ideas/features/
# bugs/plans) that legitimately discuss project history.
#
# sb:tests-installed-copy it names the installed copy's paths only as text: to drop them from its scan and in the old dev-doc lines its edit-place probes quote; each shipped-file check reads src/
#
# Allowlist rule: checks for retired *config keys* are anchored to an assignment
# form (^\s*KEY=) rather than a bare name, so intentional migration blocks that
# must name a retired key to strip it from an upgrading user's config — comments,
# arrays, and alternation regexes in setup.sh — do not trip the suite, while a
# real retired KEY=value line still fails. Prefer this anchor over deleting the
# historical migration code.
#
# Written for bash 3.2 (macOS default): indexed arrays only, no mapfile.

set -uo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
PASS=0
FAIL=0

# Build the policed file list once, from git.
FILES=()
while IFS= read -r f; do
    [ -f "$f" ] && FILES+=("$f")
done < <(
    { git ls-files; git ls-files --others --exclude-standard; } 2>/dev/null \
        | grep -E '\.(sh|md|yml|template)$|(^|/)config$' \
        | grep -vE '^(docs/sprintbias/|sprint\.sh$|DOCUMENTATION\.md$|GETSTARTED\.md$|(src/)?docs/(tasks|ideas|features|bugs|plans)/)' \
        | sort -u
)

# check [-i] <regex> <label> — fail if any policed file (other than this test)
# matches. A leading -i makes the match case-insensitive (for prose patterns
# whose capitalization varies).
check() {
    local ci=""
    if [ "$1" = "-i" ]; then ci="-i"; shift; fi
    local re="$1" label="$2" hits
    if [ ${#FILES[@]} -eq 0 ]; then
        echo "  FAIL: $label (no files to scan — not a git repo?)"
        FAIL=$((FAIL + 1))
        return
    fi
    # Exclude the rename-tooling files that legitimately CONTAIN the legacy
    # names as tripwire patterns / documentation rather than as live references:
    # this test itself, release.sh (whose LEGACY_RE gate scans for them), setup.sh
    # (detects and removes leftover prior-docs paths on overlay), and the unit
    # test that drives those helpers.
    hits=$(grep $ci -InE "$re" "${FILES[@]}" 2>/dev/null \
        | grep -vE '(^|/)(release|test-no-stale-refs|setup|test-setup-detection)\.sh:' \
        | grep -vE 'docs/guides/command-matrix\.md:' \
        | grep -vE 'docs/plans/')
    if [ -n "$hits" ]; then
        echo "  FAIL: $label"
        echo "$hits" | sed 's/^/        /'
        FAIL=$((FAIL + 1))
    else
        echo "  PASS: $label"
        PASS=$((PASS + 1))
    fi
}

echo "=== test-no-stale-refs.sh ==="

# Legacy framework directory (any path form).
check 'docs/5day' "no docs/5day path references"

# Legacy launcher name.
check '5day\.sh' "no 5day.sh launcher references"

# Retired framework dirs docs/sprint/ (interim) and docs/sprintmd/ (pre-rebrand),
# both renamed to the current docs/sprintbias/. 'docs/sprintbias' has 'b' after
# 'sprint', so [^b] catches docs/sprint/, docs/sprintmd, docs/sprint at EOL, etc.
# while sparing the live docs/sprintbias path.
check 'docs/sprint([^b]|$)' "no retired docs/sprint or docs/sprintmd path references"

# Pre-rebrand framework dir + lowercase symbol namespace (sprintmd -> sprintbias).
# Live surface must say sprintbias for paths and sprintbias_ for functions. The
# check is LOWERCASE on purpose: the two env vars SPRINTMD_CLI / SPRINTMD_PROVIDER
# survive as documented back-compat fallbacks (lib.sh), so they must NOT trip it.
check 'sprintmd' "no retired sprintmd path or symbol references"

# Relative / bare framework-subdir refs like ../sprint/scripts that a
# 'docs/sprint'-anchored replace would miss. [^m] before 'sprint' skips sprintmd.
check '(^|[^m])sprint/(scripts|ai|help|cli|guides|lib|config|DOC_STATE|theory)' \
    "no bare/relative sprint/ framework references"

# The framework dir shown bare in a path/tree context: "sprint/" followed by
# whitespace or end-of-line (e.g. a directory-tree diagram "└── sprint/"). The
# trailing [[:space:]]|$ requirement avoids matching the workflow-noun prose
# "sprint/backlog" (a 'b' follows the slash, not whitespace).
check '(^|[^m])sprint/([[:space:]]|$)' \
    "no bare sprint/ framework-dir references (tree diagrams)"

# Old brand prose (display names).
check '5DayDocs|Five Day Docs|5 Day Docs' "no legacy brand prose"

# Pre-SprintBias product name. Live surface must say SprintBias (product) while
# keeping ./sprint.sh, alias sprint, and docs/sprintmd/ paths. Dual-compat
# markers in setup/install and the unit tests that pin them are allowlisted;
# so is the retired help path review-sprint.md (filename, not product brand).
if [ ${#FILES[@]} -eq 0 ]; then
    echo "  FAIL: no pre-SprintBias product name (sprint.md) (no files to scan — not a git repo?)"
    FAIL=$((FAIL + 1))
else
    # Allow dual-compat: setup/install markers, unit tests, GitHub sync legacy
    # issue tags (sprint.md-task-id), and the retired review-sprint.md filename.
    _hits=$(grep -InE 'sprint\.md' "${FILES[@]}" 2>/dev/null \
        | grep -vE '(^|/)(ship|test-no-stale-refs|setup|install|test-setup-detection)\.sh:' \
        | grep -vE 'docs/guides/command-matrix\.md:' \
        | grep -vE 'docs/plans/' \
        | grep -vE 'review-sprint\.md' \
        | grep -vE 'METADATA_TAG_LEGACY|sprint\.md-task-id' \
        || true)
    if [ -n "$_hits" ]; then
        echo "  FAIL: no pre-SprintBias product name (sprint.md)"
        echo "$_hits" | sed 's/^/        /'
        FAIL=$((FAIL + 1))
    else
        echo "  PASS: no pre-SprintBias product name (sprint.md)"
        PASS=$((PASS + 1))
    fi
    unset _hits
fi

# Pre-rebrand symbol namespace (task 237). Functions were fiveday_*; env vars
# and shell vars were FIVEDAY_*. Both are now sprintmd_ / SPRINTMD_. release.sh is
# excluded above — its LEGACY_RE patterns deliberately mention the old paths
# (docs/5day, 5day.sh) as tripwires, not as live symbols.
check -i 'fiveday' "no fiveday/FIVEDAY symbol namespace"
check 'five-day|5-day' "no five-day / 5-day brand prose"

# ── Task 212 stale patterns (docs/guides + docs/tests audit) ─────────
# These guard the specific rot this plan hunted down, so it can never silently
# return. Each is prophylactic: the tree is clean today, and this list keeps it
# clean on every future edit.

# A build/mirror script that never existed. Two guides were deleted for citing
# it; nothing should mention it again. The real mirror tool is release.sh.
check 'build-distribution\.sh' "no build-distribution.sh references"

# 'setup.sh .' written as if it SYNCS docs/ into src/. setup.sh is the installer
# (it installs INTO a target project); the mirror step is release.sh. Matching
# 'setup.sh' followed by a literal '.' argument catches the miswritten sync.
check 'setup\.sh[[:space:]]+\.' "no 'setup.sh .' sync claims"

# A root-level /VERSION. Versioning lives at src/VERSION (bumped by release.sh);
# there is no repo-root VERSION file. Anchor to a path-like '/VERSION' or a
# leading 'VERSION' so ordinary prose ("the VERSION was bumped") is not matched.
check '(^|[^A-Za-z])/VERSION([^A-Za-z]|$)' "no root /VERSION claims"

# The edit place (plan 78). src/ is edited and tested; release.sh installs it
# into docs/, the installed copy that runs this repo. A dev doc that names
# docs/ or docs/sprintbias/ as the place to edit (or calls src/ a mirror of
# docs/) sends a worker to change the running copy, the failure plan 78 ends.
# Each pattern is proved first on a probe line that trips it. The edit branch
# reads a Perl regex: an edit/change verb that reaches docs/ with no src/ in
# between and no "don't"/"not"/"never" before it, so "Edit `src/`, then release
# into `docs/`" and "Don't edit `docs/sprintbias/`" pass.
# guards (breaker, 992): both correct lines failed the check, and "Make your
# change in `docs/sprintbias/scripts/`" passed it.
export EDIT_PLACE_RE='(?<!n.t )(?<!not )(?<!never )\b(?:edit[a-z]*|chang(?:e[sd]?|ing)\b|modif[a-z]*)(?:(?!src/)[^.;]){0,40}(?<![/A-Za-z])docs/(?:sprintbias/|`|\s|$)|product source you edit|docs/`?\**\s*is live|docs/sprintbias/`?\s+live|(?:ship|distribution) mirror|mirrors? `?docs/|docs/`?\s*(?:→|──)[^|]{0,40}src/|New code goes:.*(?:^|[^/])docs/sprintbias/'
# edit_place_hits FILE... -> FILE:LINE:text of each line naming docs/ as the edit place
edit_place_hits() {
    perl -ne 'print "$ARGV:$.:$_" if /$ENV{EDIT_PLACE_RE}/i; close ARGV if eof' "$@" 2>/dev/null
}
edit_place_line() { printf '%s\n' "$1" | perl -ne '$h = 1 if /$ENV{EDIT_PLACE_RE}/i; END { exit($h ? 0 : 1) }'; }
_edit_probes=(
    '1. **Edit the live file**: under `docs/`, `setup.sh`, or `src/.github/`.'
    'here, those files are the product source you edit.'
    '- **`docs/`** is live: `./sprint.sh` runs `docs/sprintbias/scripts/` directly'
    '**Structure:** `docs/sprintbias/` live framework'
    '`src/` ship mirror filled by `release.sh`'
    'It mirrors `docs/sprintbias/` plus the root `sprint.sh`'
    '| KK-07 | Dual tree: edit `docs/` → `./release.sh` → `src/` |'
    'docs/  ──./release.sh──▶  src/'
    '**New code goes:** command scripts in `docs/sprintbias/scripts/`'
    'Make your change in `docs/sprintbias/scripts/`; it runs at once.'
    'Edit files in `docs/sprintbias/` directly.'
)
_probe_miss=""
for _p in "${_edit_probes[@]}"; do
    edit_place_line "$_p" || _probe_miss="${_probe_miss}${_p}
"
done
for _ok in 'Edit the product in `src/`; `./release.sh` installs it.' \
           'command scripts in `src/docs/sprintbias/scripts/`' \
           'edit `docs/sprintbias.local.conf`' \
           'Edit in `src/`, then release into `docs/`.' \
           "Don't edit \`docs/sprintbias/\`: it is the installed copy." \
           'After an edit, run `docs/tests/test-commands.sh`.'; do
    edit_place_line "$_ok" && _probe_miss="${_probe_miss}(false hit) ${_ok}
"
done
if [ -z "$_probe_miss" ]; then
    echo "  PASS: the edit-place check trips on each old phrasing and passes the src/ forms"
    PASS=$((PASS + 1))
else
    echo "  FAIL: the edit-place check misreads its probes:"
    printf '%s' "$_probe_miss" | sed 's/^/        /'
    FAIL=$((FAIL + 1))
fi
DEV_DOCS=(CLAUDE.md CONTRIBUTING.md docs/project.md)
for _g in docs/guides/*.md; do [ -f "$_g" ] && DEV_DOCS+=("$_g"); done
# CLAUDE.md ## Human-owned actions is human-owned policy: its "edited and
# tested under `docs/`" line waits on the person (#992 ### Doc follow-ups).
_edit_hits="$(edit_place_hits "${DEV_DOCS[@]}" \
    | grep -vE '^CLAUDE\.md:[0-9]+:ask\. Your part ends once you have edited and tested under `docs/` and updated$')"
if [ -z "$_edit_hits" ]; then
    echo "  PASS: dev docs name src/ as the place to edit, not docs/ or docs/sprintbias/"
    PASS=$((PASS + 1))
else
    echo "  FAIL: dev docs name docs/ or docs/sprintbias/ as the place to edit (edit src/; release.sh installs it):"
    printf '%s\n' "$_edit_hits" | sed 's/^/        /'
    FAIL=$((FAIL + 1))
fi

# Open tasks' paths (plan 78, #992): the one-time rewrite maps docs/sprintbias/
# to src/docs/sprintbias/; a second run of a prefix rewrite doubles it. No open
# task names a src/src/ path. Proved on a probe line first.
SRCSRC_RE='(^|[^A-Za-z0-9_])src/src/[A-Za-z0-9._-]'
if printf '%s\n' '**Touching:** src/src/docs/sprintbias/lib.sh' | grep -qE -- "$SRCSRC_RE" \
   && ! printf '%s\n' '**Touching:** src/docs/sprintbias/lib.sh' | grep -qE -- "$SRCSRC_RE"; then
    echo "  PASS: the src/src/ check trips on a doubled prefix and passes a single one"
    PASS=$((PASS + 1))
else
    echo "  FAIL: the src/src/ check misreads its probes"
    FAIL=$((FAIL + 1))
fi
_srcsrc_hits="$(grep -nHE -- "$SRCSRC_RE" docs/tasks/backlog/*.md docs/tasks/next/*.md docs/tasks/doing/*.md 2>/dev/null)"
if [ -z "$_srcsrc_hits" ]; then
    echo "  PASS: no open task names a src/src/ path"
    PASS=$((PASS + 1))
else
    echo "  FAIL: open tasks name a src/src/ path (a path rewrite ran twice):"
    printf '%s\n' "$_srcsrc_hits" | sed 's/^/        /'
    FAIL=$((FAIL + 1))
fi

# Distribution AI-pointer files ship to users but are gitignored, so they are
# absent from the git-based FILES list above. A stale brand here reaches every
# install, so scan them by explicit path. (This blind spot shipped a "5DayDocs"
# reference in src/CLAUDE.md, src/.cursorrules and src/.windsurfrules once.)
pointer_hits=""
for pf in src/CLAUDE.md src/AGENTS.md src/GEMINI.md src/.cursorrules \
          src/.windsurfrules src/.github/copilot-instructions.md; do
    [ -f "$pf" ] || continue
    m=$(grep -InE '5DayDocs|Five Day Docs|docs/5day|5day\.sh' "$pf" 2>/dev/null)
    [ -n "$m" ] && pointer_hits="${pointer_hits}${pf}: ${m}
"
done
if [ -n "$pointer_hits" ]; then
    echo "  FAIL: shipped AI-pointer files free of legacy refs"
    printf '%s' "$pointer_hits" | sed 's/^/        /'
    FAIL=$((FAIL + 1))
else
    echo "  PASS: shipped AI-pointer files free of legacy refs"
    PASS=$((PASS + 1))
fi


# ── Plan 8 retired command surface ──────────────────────────────────
# After the chat/work/gate/align/context/deps remap, live surface paths must
# not teach retired dispatch labels as runnable commands. Command-matrix
# retired-names table and this test's own patterns are allowlisted below.
check '\./sprint\.sh (talk|tasks|define|checkfeatures|ai-context|audit-deps|context)\b' \
    "no retired ./sprint.sh command invocations on live surface"

# settle retired in plan 32 (gate and work take every suggestion themselves).
check '\./sprint\.sh settle\b' \
    "no ./sprint.sh settle on live surface (retired: work <id> · chat <id>)"

# align, newtest, deps and split retired in plan 46 (plan think · newtask ·
# chat <id>); sprint.sh prints the replacement when one is typed.
check '\./sprint\.sh (align|newtest|deps|split)\b' \
    "no ./sprint.sh align/newtest/deps/split on live surface (retired)"

# newtest's test-loop template is retired with it (task 693). The test guide
# and the user checklist name neither; only setup.sh's retired list, the
# changelog and the two tests that prove an update removes it name the file.
_hits=$(grep -nHwE 'newtest|\.TEMPLATE-test\.md' docs/guides/running-tests.md docs/tests/user-testing.md 2>/dev/null)
_hits="$_hits$(grep -InF '.TEMPLATE-test.md' "${FILES[@]}" setup.sh 2>/dev/null \
    | grep -vE '^(setup\.sh|CHANGELOG\.md|docs/tests/(test-setup-guard|test-files-only|test-no-stale-refs)\.sh):')"
if [ -z "$_hits" ]; then
    echo "  PASS: newtest and .TEMPLATE-test.md are gone from the test guides (retired)"
    PASS=$((PASS + 1))
else
    echo "  FAIL: newtest and .TEMPLATE-test.md are gone from the test guides (retired)"
    echo "$_hits" | sed 's/^/        /'
    FAIL=$((FAIL + 1))
fi

# shell retired in plan 48 (setup.sh offers the AI status line). The changelog
# and docs/history/ record what shipped then, so they keep the old name.
_hits=$(grep -InE '\./sprint\.sh (help )?shell\b' "${FILES[@]}" setup.sh 2>/dev/null \
    | grep -vE '^(CHANGELOG\.md:|docs/history/|docs/guides/command-matrix\.md:|docs/tests/test-no-stale-refs\.sh:)')
if [ -z "$_hits" ]; then
    echo "  PASS: no ./sprint.sh shell on live surface (retired: ./setup.sh)"
    PASS=$((PASS + 1))
else
    echo "  FAIL: no ./sprint.sh shell on live surface (retired: ./setup.sh)"
    echo "$_hits" | sed 's/^/        /'
    FAIL=$((FAIL + 1))
fi

# Old installs drop the retired scripts and help pages on re-run of setup.sh,
# and the live tree carries none of them.
_retired_ok=1
for _f in scripts/check-alignment.sh help/align.md scripts/create-test.sh help/newtest.md \
          scripts/deps.sh help/deps.md scripts/split.sh help/split.md \
          scripts/shell.sh shell/prompt.bash shell/prompt.zsh shell/tmux.conf help/shell.md; do
    grep -qF "sprintbias/$_f\"" setup.sh || { echo "        not in setup.sh retired list: $_f"; _retired_ok=0; }
    [ -e "src/docs/sprintbias/$_f" ] && { echo "        still present: src/docs/sprintbias/$_f"; _retired_ok=0; }
done
if [ "$_retired_ok" -eq 1 ]; then
    echo "  PASS: align/newtest/deps/split/shell files are gone and in setup.sh's retired list"
    PASS=$((PASS + 1))
else
    echo "  FAIL: align/newtest/deps/split/shell files are gone and in setup.sh's retired list"
    FAIL=$((FAIL + 1))
fi

# Config keys renamed with the surface (hard cut). Anchored to an assignment
# form (line-start + optional indent + KEY=) so it fires only on a real live
# config line, never on prose. This is deliberate: setup.sh carries a migration
# block that must NAME these retired keys — in comments, in a _dead_keys array,
# and in a _dead_re alternation — to strip them from an upgrading user's config.
# Those references are bare names or alternations (KEY|KEY|…), not KEY= lines, so
# the assignment anchor scopes the whole block out while a planted MODEL_TALK=foo
# in docs/sprintmd/config still fails the check.
check '^[[:space:]]*(MODEL_TALK|MODEL_DEFINE|MODEL_TASKS|BUDGET_TASKS|MODEL_SPLIT|MODEL_DEPS)=' \
    "no retired MODEL_TALK/DEFINE/TASKS/SPLIT/DEPS or BUDGET_TASKS config keys"

# ── Compiled artifacts in the distribution ───────────────────────────
# Every check above is text-only: the policed list keeps .sh/.md/.yml/.template
# /config and drops src/ outright, and release.sh's legacy gate greps with -I
# (skip binaries). A .pyc is invisible to both — yet its bytes embed the source
# path and brand it was compiled from, so committed bytecode smuggled
# `docs/sprintmd/learning/gate.py` and `sprint.md` into every install. This
# check is deliberately placed OUTSIDE the text scan: it walks src/ on the
# filesystem, so the src/ exclusion above cannot hide it.
_pyc_hits=$(find src -name '__pycache__' -o -name '*.pyc' -o -name '*.pyo' 2>/dev/null)
if [ -n "$_pyc_hits" ]; then
    echo "  FAIL: no compiled Python artifacts under src/"
    printf '%s\n' "$_pyc_hits" | sed 's/^/        /'
    echo "        Bytecode embeds the path+brand it was compiled from and is"
    echo "        invisible to every text-based scan. Remove it, and confirm"
    echo "        __pycache__/*.pyc are in .gitignore and release.sh TREE_EXCLUDES."
    FAIL=$((FAIL + 1))
else
    echo "  PASS: no compiled Python artifacts under src/"
    PASS=$((PASS + 1))
fi

# ── Plan state reads in the folder words (plan 38, task 510) ─────────
# The old plan-state words STARTED, LANDED and SIGNED OFF are gone from the
# shipped surface: case-sensitive, whole-word, so GETSTARTED.md, LANDED_STAGES
# and the task-level "signed off" pass. The plan **Status:** latch is retired
# too (task 716): a plan's state reads from its members' folders, so no
# STARTED form is allowed.
PLAN_WORD_FILES=()
for f in src/docs/sprintbias/scripts/* src/docs/sprintbias/help/* src/docs/sprintbias/guides/* \
         src/docs/sprintbias/ai/* src/docs/sprintbias/learning/*.py src/docs/sprintbias/*.sh \
         src/docs/sprintbias/cli/* src/docs/sprintbias/shell/* src/docs/sprintbias/default.conf \
         src/docs/sprintbias/*.md src/sprint.sh src/DOCUMENTATION.md src/GETSTARTED.md \
         src/docs/*/.TEMPLATE-* docs/guides/command-matrix.md; do
    [ -f "$f" ] && PLAN_WORD_FILES+=("$f")
done
_latch_strip=''
_plan_word_hits=$(for f in "${PLAN_WORD_FILES[@]}"; do
        perl -ne "$_latch_strip; print \"$f:\$.: \$_\" if /\\b(STARTED|LANDED)\\b|\\bSIGNED OFF\\b/" "$f"
    done)
if [ -z "$_plan_word_hits" ]; then
    echo "  PASS: no old plan-state word (STARTED, LANDED, SIGNED OFF) on the shipped surface"
    PASS=$((PASS + 1))
else
    echo "  FAIL: old plan-state words on the shipped surface (use backlog, next, doing, review, done):"
    printf '%s\n' "$_plan_word_hits" | sed 's/^/        /'
    FAIL=$((FAIL + 1))
fi

# "not started" as a plan state, over the files that taught it. The backlog/
# folder row ("planned, not started") names a task folder and stays.
# A name in the list that is gone fails by name, so a rename is caught the day
# it lands instead of the grep going quiet on it.
not_started_hits() {
    local f _gone=0
    for f in "$@"; do
        if [ ! -f "$f" ]; then
            echo "$f: missing; update the \"not started\" file list in test-no-stale-refs.sh"
            _gone=1
        fi
    done
    [ "$_gone" -eq 1 ] && return 0
    grep -nH 'not started' "$@" | grep -v 'planned, not started' || true
}
_not_started_hits=$(not_started_hits src/DOCUMENTATION.md \
        src/docs/sprintbias/help/{plan,status,ship,crew,chat,newplan}.md src/docs/sprintbias/help/_registry \
        src/docs/sprintbias/guides/crew.md src/docs/sprintbias/ai/crew-setup.md docs/guides/command-matrix.md \
        src/docs/sprintbias/scripts/{ship,plan-check,crew,chat-folder,signoff-lib}.sh src/docs/sprintbias/lib.sh)
if [ -z "$_not_started_hits" ]; then
    echo "  PASS: no \"not started\" plan state in the manual, help, guides, scripts or demos"
    PASS=$((PASS + 1))
else
    echo "  FAIL: \"not started\" as a plan state (a plan not yet started reads backlog):"
    printf '%s\n' "$_not_started_hits" | sed 's/^/        /'
    FAIL=$((FAIL + 1))
fi
# guards (942): a file the list names that is gone fails by name, so the next
# rename is caught instead of the grep skipping it with a stderr line.
_nsfix="$(mktemp -d)"
printf 'A plan reads backlog.\n' > "$_nsfix/here.md"
_ns_gone="$(cd "$_nsfix" && not_started_hits here.md gone.md 2>&1)"
rm -rf "$_nsfix"
if [ "$_ns_gone" = 'gone.md: missing; update the "not started" file list in test-no-stale-refs.sh' ]; then
    echo "  PASS: a \"not started\" list naming a missing file fails with one line naming it"
    PASS=$((PASS + 1))
else
    echo "  FAIL: a missing file in the \"not started\" list did not fail by name:"
    printf '        %s\n' "${_ns_gone:-<none>}"
    FAIL=$((FAIL + 1))
fi

# The manual reads a plan's state from its members' folders (task 716);
# a plan that needs you keeps its folder word and the note names the cause
# (held on a decision); the Folders table names next/ as where a budget stop
# waits (task 715; help work carries the resume).
# Matched on the manual joined into one line, whitespace squeezed, so a
# rewrap of the prose never fails it.
_manual_flat=$(tr '\n' ' ' < src/DOCUMENTATION.md | tr -s '[:space:]' ' ')
_manual_ok=1
for want in "A plan in \`backlog/\` waits for \`work plan N\`" \
            "A plan that needs you keeps its word" "\`next (held on #N: <question>)\`" \
            "\`plan check\` exits 3" \
            "or paused at its budget cap"; do
    case "$_manual_flat" in *"$want"*) ;; *) false ;; esac || { echo "  FAIL: src/DOCUMENTATION.md says: $want"; _manual_ok=0; }
done
if [ "$_manual_ok" -eq 1 ]; then
    echo "  PASS: the manual reads plan state from the members' folders and reads a held plan and a budget stop in folder words"
    PASS=$((PASS + 1))
else
    FAIL=$((FAIL + 1))
fi

# guards (plan 54 polish): help work said bare `work` "runs only doing/ and
# next/" while its Dependencies paragraph and work.sh pull READY backlog/
# prerequisites into the run; the two lines must agree.
_work_flat=$(tr '\n' ' ' < src/docs/sprintbias/help/work.md | tr -s '[:space:]' ' ')
case "$_work_flat" in
    *"runs only doing/ and next/"*) echo "  FAIL: help work says bare work runs only doing/ and next/ (it also pulls backlog/ prerequisites)"; FAIL=$((FAIL + 1)) ;;
    *"plus the backlog/ prerequisites they wait on"*"starts no plan from backlog/"*)
        echo "  PASS: help work names the backlog/ prerequisites a bare run pulls in, and starts no plan"; PASS=$((PASS + 1)) ;;
    *) echo "  FAIL: help work no longer says what bare work takes from backlog/"; FAIL=$((FAIL + 1)) ;;
esac
grep -q 'sprintbias_pull_backlog_prereqs' src/docs/sprintbias/scripts/work.sh \
    && { echo "  PASS: work.sh still pulls backlog/ prerequisites (the help line's promise)"; PASS=$((PASS + 1)); } \
    || { echo "  FAIL: work.sh no longer pulls backlog/ prerequisites; update help work"; FAIL=$((FAIL + 1)); }

# Five task states (task 715): blocked/ is retired. A shipped file names it
# only on a migration line (validate --fix / setup moving old files to
# backlog/): the line says retired or old, or is the move loop itself.
_blocked_hits=$(grep -rn 'blocked/' src/docs/sprintbias src/DOCUMENTATION.md src/GETSTARTED.md src/sprint.sh 2>/dev/null \
    | grep -vE 'retire|[Oo]ld (`docs/tasks/)?blocked/|blocked/ (files )?(→|to) backlog/|for f in docs/tasks/blocked/\*' || true)
if [ -z "$_blocked_hits" ]; then
    echo "  PASS: blocked/ appears on the shipped surface only in migration lines"
    PASS=$((PASS + 1))
else
    echo "  FAIL: blocked/ outside a migration line (task states: backlog, next, doing, review, done):"
    printf '%s\n' "$_blocked_hits" | sed 's/^/        /'
    FAIL=$((FAIL + 1))
fi
_mig_hits=$(grep -c 'docs/tasks/blocked' src/docs/sprintbias/scripts/validate-tasks.sh || true)
if [ "${_mig_hits:-0}" -gt 0 ] && grep -q 'sprintbias_retire_blocked' src/docs/sprintbias/lib.sh; then
    echo "  PASS: validate --fix still migrates an old blocked/ folder"
    PASS=$((PASS + 1))
else
    echo "  FAIL: the blocked/ → backlog/ migration (sprintbias_retire_blocked, validate-tasks.sh) is missing"
    FAIL=$((FAIL + 1))
fi

# plan.sh dispatches no `why`; a plan's health report is `plan check`.
check 'sprint\.sh plan why' "no ./sprint.sh plan why (use plan check)"

# Breaker of #932: guides/test.md sent readers to `help polish` after polish
# retired (#911); the suite summary now lives on `help work`.
check 'sprint\.sh help polish' "no ./sprint.sh help polish (polish is retired; see help work)"

# Polish is retired (#911, task 928): the plan's test task closes a plan, the
# fix pass takes its failures, and `ship <id>` runs the breaker by hand. A doc
# or script that names polish as a live command sends a reader to a command
# that is gone. Allowed: CHANGELOG.md, docs/history/ and a dated log entry
# (`- 2026-08-20 — …` in provider-reality.md) as history, and a line that calls
# polish retired or replaced, the word within a clause of polish (the
# `# guards:` notes), so "polish … to retire stale tasks" still fails.
# polish_hits FILE… -> file:line of each live-polish mention.
# Scripts fail on the command forms; a .md doc fails on any mention of the
# word in any case ("Polish the plan" opens a sentence).
polish_hits() {
    { grep -InHE 'sprint\.sh polish|polish plan|polish --(break|code|safe)|`polish( [^`]*)?`' "$@" 2>/dev/null
      grep -iInHwE 'polish(es|ed)?' "$@" 2>/dev/null | grep -E '^[^:]+\.md:'; } | sort -u \
        | grep -vE '^(CHANGELOG\.md|docs/history/|docs/guides/command-matrix\.md|docs/tests/test-no-stale-refs\.sh|release\.sh|setup\.sh)' \
        | grep -vE '^[^:]+:[0-9]+:- [0-9]{4}-[0-9]{2}-[0-9]{2} ' \
        | grep -viE 'polish[^.;]{0,30}(retired|replaced)|(retired|replaced)[^.;]{0,30}polish' || true
}
_polish_hits="$(polish_hits "${FILES[@]}")"
if [ -z "$_polish_hits" ]; then
    echo "  PASS: no doc names polish as a live command (the test task, the fix pass and ship <id> replaced it)"
    PASS=$((PASS + 1))
else
    echo "  FAIL: polish named as a live command (say the plan's test task, the fix pass, or ./sprint.sh ship <id>):"
    printf '%s\n' "$_polish_hits" | sed 's/^/        /'
    FAIL=$((FAIL + 1))
fi
# guards: a widened allowlist or a dropped pattern lets a live polish line
# through; a planted line must fail by file and line, a retired note must pass.
_pfix="$(mktemp -d)"
mkdir -p "$_pfix/docs/guides"
printf 'Intro.\nRun ./sprint.sh polish plan:3 after the plan lands.\nPolish the plan before ship.\nRun ./sprint.sh polish to retire stale tasks.\n' > "$_pfix/docs/guides/live.md"
printf 'polish is retired; ship <id> runs the breaker.\n' > "$_pfix/docs/guides/note.md"
_pf_live="$(cd "$_pfix" && polish_hits docs/guides/live.md)"
_pf_note="$(cd "$_pfix" && polish_hits docs/guides/note.md)"
rm -rf "$_pfix"
_pf_want="$(printf '%s\n' 'docs/guides/live.md:2:Run ./sprint.sh polish plan:3 after the plan lands.' \
    'docs/guides/live.md:3:Polish the plan before ship.' \
    'docs/guides/live.md:4:Run ./sprint.sh polish to retire stale tasks.')"
# guards (breaker, 928): a capitalized "Polish the plan" and a live line that
# only happens to say "retire" both passed the check.
if [ "$_pf_live" = "$_pf_want" ] && [ -z "$_pf_note" ]; then
    echo "  PASS: a planted ./sprint.sh polish plan:3, \"Polish the plan\" and \"polish to retire\" fail by file and line; \"polish is retired\" passes"
    PASS=$((PASS + 1))
else
    echo "  FAIL: the live-polish check missed a planted line or flagged a retired note:"
    printf '        live: %s\n        note: %s\n' "${_pf_live:-<none>}" "${_pf_note:-<none>}"
    FAIL=$((FAIL + 1))
fi

# One demo (task 706): `learn` plays learning/example.py and `--demo` is gone,
# so a shipped file points at bare `./sprint.sh learn` and names no other demo
# and no `<cmd> --demo`. Prose that uses the verb ("learn the most") passes:
# only `sprint.sh learn <name>` and a backticked `learn <name>` count.
DEMO_FILES=()
for f in src/docs/sprintbias/scripts/* src/docs/sprintbias/help/* src/docs/sprintbias/guides/* \
         src/docs/sprintbias/ai/* src/docs/sprintbias/learning/* src/docs/sprintbias/*.sh \
         src/docs/sprintbias/cli/* src/docs/sprintbias/default.conf src/docs/sprintbias/*.md \
         src/sprint.sh src/DOCUMENTATION.md src/GETSTARTED.md README.md src/docs/*/.TEMPLATE-* \
         src/CLAUDE.md src/AGENTS.md; do
    [ -f "$f" ] && DEMO_FILES+=("$f")
done
_demo_hits=$(grep -nHE 'sprint\.sh learn [a-z]|`learn [a-z]|[a-z] --demo\b' "${DEMO_FILES[@]}" 2>/dev/null || true)
if [ -z "$_demo_hits" ]; then
    echo "  PASS: no \`learn <name>\` pointer or \`<cmd> --demo\` line on the shipped surface"
    PASS=$((PASS + 1))
else
    echo "  FAIL: a pointer to a deleted demo or to --demo (point at ./sprint.sh learn):"
    printf '%s\n' "$_demo_hits" | sed 's/^/        /'
    FAIL=$((FAIL + 1))
fi

# One vocabulary (task 716): the five folders are the states. What a person
# reads (the manual, GETSTARTED, help, ai/ prompts, guides, templates and the
# strings scripts print) says "in review" for review/ with proof, "in next/"
# for a vetted task, and next/ for the sprint; "the sprint" appears only in
# the manual's word list. Code comments and identifiers (landed=, @landed,
# sprintbias_dep_landed) keep their names. The policy docs (build, test,
# audit) change only by a person, so they sit outside the scan.
VOCAB_DOCS=()
for f in src/DOCUMENTATION.md src/GETSTARTED.md src/docs/sprintbias/help/* src/docs/sprintbias/ai/* \
         src/docs/sprintbias/guides/* src/docs/*/.TEMPLATE-*; do
    case "$f" in src/docs/sprintbias/guides/build.md|src/docs/sprintbias/guides/test.md|src/docs/sprintbias/guides/audit.md) continue ;; esac
    [ -f "$f" ] && VOCAB_DOCS+=("$f")
done
VOCAB_CODE=()
for f in src/sprint.sh src/docs/sprintbias/lib.sh src/docs/sprintbias/scripts/*.sh src/docs/sprintbias/cli/*.sh; do
    [ -f "$f" ] && VOCAB_CODE+=("$f")
done
# vocab_hits <regex> -> matching lines: every doc line, and each code line
# that is not a comment, with identifier forms of the word stripped first. A
# case label (`landed)` opening the line) is an identifier; `landed)` inside a
# printed string is not (breaker #933: "(fix #N landed)" hid behind it).
vocab_hits() {
    grep -nHiE -- "$1" "${VOCAB_DOCS[@]}" 2>/dev/null
    grep -nHE '' "${VOCAB_CODE[@]}" 2>/dev/null \
        | grep -vE '^[^:]+:[0-9]+:[[:space:]]*#' \
        | sed -E 's/^([^:]+:[0-9]+:[[:space:]]*)landed\)/\1/; s/[@_$]landed|landed[=_|]|"landed"|\(landed \+|open landed signed//g' \
        | grep -iE -- "$1"
}
vocab_check() {
    local label="$1" hits="$2"
    if [ -z "$hits" ]; then
        echo "  PASS: $label"; PASS=$((PASS + 1))
    else
        echo "  FAIL: $label"; printf '%s\n' "$hits" | sed 's/^/        /'; FAIL=$((FAIL + 1))
    fi
}
vocab_check 'no "landed" on what people read (say "in review")' \
    "$(vocab_hits '\blanded\b')"
_ready_hits="$(vocab_hits 'stamps it READY|READY plan|READY-gate' | grep -E 'stamps it READY|READY plan|READY-gate')"
vocab_check 'no READY-stamp wording for a task in next/ (say "in next/")' "$_ready_hits"
# The manual's word list is the one place "the sprint" is defined.
_sprint_hits="$(vocab_hits '\bthe sprint\b' | grep -viE 'the sprint\.sh' \
    | grep -vE '^src/DOCUMENTATION\.md:[0-9]+:- \*\*the sprint\*\*:')"
vocab_check '"the sprint" only in the manual'"'"'s word list (elsewhere: next/)' "$_sprint_hits"

# Crew and step words (task 722): the coordinating member is the lead, the AI
# step into next/ is the readiness check, chat → work → ship is the main path.
# orcha, spine and gate leave the help, the manual and GETSTARTED. Allowed:
# the one line naming the old forms still read for one release ("for one
# release"), and the uppercase config role GATE (MODEL_GATE). Names in code
# (gate-lib.sh, sprintbias_gate_*) are outside this scan.
_word_hits="$(grep -rnwi 'orcha\|spine\|gate' src/docs/sprintbias/help src/DOCUMENTATION.md src/GETSTARTED.md 2>/dev/null \
    | grep -vi 'for one release' \
    | perl -pe 's/\bGATE\b//g' | grep -wi 'orcha\|spine\|gate')"
if [ -z "$_word_hits" ]; then
    echo "  PASS: no orcha, spine or gate in help, manual or GETSTARTED (say lead, the main path, the readiness check)"
    PASS=$((PASS + 1))
else
    echo "  FAIL: orcha, spine or gate in help, manual or GETSTARTED (say lead, the main path, the readiness check):"
    printf '%s\n' "$_word_hits" | sed 's/^/        /'
    FAIL=$((FAIL + 1))
fi
_alias_lines="$(grep -rnwi 'orcha' src/docs/sprintbias/help src/DOCUMENTATION.md src/GETSTARTED.md 2>/dev/null | grep -ci 'for one release' || true)"
if [ "${_alias_lines:-0}" -le 1 ]; then
    echo "  PASS: the old orcha forms are named on at most one alias line per surface"
    PASS=$((PASS + 1))
else
    echo "  FAIL: $_alias_lines alias lines name orcha (keep one)"
    FAIL=$((FAIL + 1))
fi

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
