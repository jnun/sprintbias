#!/usr/bin/env bash
# Test: framework commands work on files and leave the person's git alone
# (task 745). In a git repo holding the person's staged change, an uncommitted
# change and a stash, each command (newtask, newbug, newplan, work with a stub
# CLI, ship, plan start, plan done) keeps HEAD, every ref, the stash list and
# the person's changes as they were, and stages no new file: the index gains
# only renames and removals of files the command moved or deleted. The same
# commands run in a folder with no git, and in the git repo `history record`,
# `polish` (stub AI, a fix it reverts) and a `setup.sh` upgrade keep it too.
# The guard (task 750): a grep over every shipped file finds no git command
# but sync's, the move and delete forms (`git mv`, `git rm`), the read-only
# listers and the allow-list below; a planted call is reported by file and line.
# Dev-only (does not ship).

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-work-stub.sh" --stub  # the shared AI stub: stub_result, STUB_LIB

PASS=0
FAIL=0
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
ROOT_TMP=$(mktemp -d)
trap 'rm -rf "$ROOT_TMP"' EXIT

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
is()  { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (expected '$3', got '$2')"; fi; }

# The sandbox reads only its own settings.
unset SPRINTBIAS_FAST SPRINTBIAS_USER_SHELL_PREFIX
export NO_COLOR=1 SPRINTBIAS_BREAK=off

# setup NAME → $P: a project with the framework, a plan and fixture tasks.
setup() {
    P="$ROOT_TMP/$1"
    mkdir -p "$P"/docs/tasks/{backlog,next,doing,review,done} \
             "$P"/docs/{plans,bugs,history,tests,tmp}
    cp -R "$REPO/docs/sprintbias" "$P/docs/sprintbias"
    cp "$REPO/sprint.sh" "$P/sprint.sh"
    local t
    for t in tasks/.TEMPLATE-task.md bugs/.TEMPLATE-bug.md plans/.TEMPLATE-plan.md; do
        cp "$REPO/docs/$t" "$P/docs/$t"
    done
    export SPRINTBIAS_CONFIG_LOCAL_FILE="$P/no-local.conf"
    printf 'TASK_ID=20\nBUG_ID=0\nPLAN_ID=5\n' > "$P/docs/sprintbias.state"
    printf '#!/usr/bin/env bash\nexit 0\n' > "$P/docs/tests/t-pass.sh"
    # #10 waits in next/ for work; #11 in review/ for ship; #12 in backlog/
    # for plan start; #13 in done/ closes plan 2.
    task next 10 '**Tests**: docs/tests/t-pass.sh'
    task review 11 '**Tests**: docs/tests/t-pass.sh' proof
    task backlog 12 '**Tests**: docs/tests/t-pass.sh'
    task "done" 13 '**Tests**: docs/tests/t-pass.sh' proof
    plan 1 12
    plan 2 13
    # The stub CLI: a worker writes ## Completed with a proof line.
    cat > "$P/stub-cli" <<'STUB'
#!/usr/bin/env bash
prompt=""
while [ $# -gt 0 ]; do case "$1" in -p) prompt="$2"; shift 2 ;; *) shift ;; esac; done
f="$(grep -oE 'Task file: docs/tasks/[a-z]+/[0-9]+-item\.md' <<<"$prompt" | head -1)"
f="${f#Task file: }"
r=""
[ -n "$f" ] && [ -f "$f" ] && printf '\n## Completed\n\n**Summary**: built it.\n\n**Proof**: 2026-12-02 · bash docs/tests/t-pass.sh · pass\n' >> "$f" && r=REVIEW
. "$STUB_LIB" --stub; stub_end ${r:-}
STUB
    chmod +x "$P/stub-cli"
}
task() {  # DIR ID TESTS-LINE [proof]
    local f="$P/docs/tasks/$1/$2-item.md"
    # shellcheck disable=SC2016  # the backticks are the task's markdown
    printf '# Task %s: Item %s\n\n**Depends on**: none\n%s\n\n## Problem\n\nDo the thing.\n\n## Done when (automated)\n\n- [ ] It works (`bash docs/tests/t-pass.sh`)\n\n## Questions\n\n**Status: READY**\n' \
        "$2" "$2" "$3" > "$f"
    [ -z "${4:-}" ] || printf '\n## Completed\n\n**Summary**: built it.\n\n**Proof**: 2026-12-02 · bash docs/tests/t-pass.sh · pass\n' >> "$f"
}
plan() {  # ID MEMBER
    printf '# Plan %s: Throwaway\n\n## Goal\n\nExercise the commands.\n\n## Members\n- [ ] #%s — item\n' \
        "$1" "$2" > "$P/docs/plans/$1-throwaway.md"
}
sb() { (cd "$P" && bash sprint.sh "$@" </dev/null 2>&1) || echo "EXIT=$?"; }

# The person's git state: HEAD, refs, stash list, and their own two changes.
person_state() {
    (cd "$P" && {
        git rev-parse HEAD
        git for-each-ref --format='%(refname) %(objectname)'
        git stash list --format='%gd %H'
        git diff --cached -- mine.txt
        git diff -- notes.txt
    })
}
# Paths the index gained that HEAD lacks and that are no rename (rename
# detection on): a staged new file.
staged_new() { (cd "$P" && git diff --cached -M --name-only --diff-filter=A); }

# check NAME → the person's state matches the baseline and nothing new is staged.
check() {
    is "$1: HEAD, refs, stash and the person's changes unchanged" "$(person_state)" "$BASE"
    is "$1: no new file staged" "$(staged_new)" ""
}

# landed DESC PATH-GLOB → ok when a file matches, else bad with the output's tail.
landed() {
    if compgen -G "$2" >/dev/null; then ok "$1"; else bad "$1 ($(printf '%s' "$out" | tail -5))"; fi
}
# after NAME → in a git repo, the person's state matches the baseline and
# nothing new is staged.
after() { [ -z "$BASE" ] || check "$1"; }

# run_all → each command once, checked after each.
run_all() {
    out="$(sb newtask "Add a login page")"
    landed "newtask: wrote its file" "$P/docs/tasks/backlog/21-add-a-login-page.md"; after newtask
    out="$(sb newbug "The page crashes")"
    landed "newbug: wrote its file" "$P/docs/bugs/*.md"; after newbug
    out="$(sb newplan "Login work" 21)"
    landed "newplan: wrote its file" "$P/docs/plans/6-login-work.md"; after newplan
    out="$( (cd "$P" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$P/stub-cli" bash sprint.sh work 10 </dev/null 2>&1) || true)"
    landed "work: landed the task in review/" "$P/docs/tasks/review/10-item.md"; after work
    out="$(sb ship 11 --no-break)"
    landed "ship: closed the task to done/" "$P/docs/tasks/done/11-item.md"; after ship
    out="$(sb plan start 1 --commit-only)"
    landed "plan start: moved the member to next/" "$P/docs/tasks/next/12-item.md"; after "plan start"
    out="$(sb plan "done" 2)"
    landed "plan done: wrote its record" "$P/docs/history/*.md"
    is "plan done: removed the plan file" "$([ -f "$P/docs/plans/2-throwaway.md" ] && echo kept || echo removed)" removed
    after "plan done"
}

# ── The guard: git used as a command in a shipped file ───────────────
# Allowed everywhere: `git mv` and `git rm` (not --cached), the framework's
# moves and deletes; `git ls-files [-z] -co --exclude-standard` and
# `git hash-object`, which list and fingerprint the work tree; `git rev-parse
# --is-inside-work-tree`, which detects one. sync is the person's own git step.
# The allow-list: FILE<TAB>PHRASE<TAB>REASON, one fixed phrase it clears from a
# line; an entry that clears nothing fails, so the list stays current.
ALLOW="$ROOT_TMP/allow.tsv"
cat > "$ALLOW" <<'LIST'
docs/sprintbias/learning/example.py	git status --short	the learn demo shows the person's own review of a finished run
docs/sprintbias/learning/example.py	one git diff to review	the learn demo's beat: the person reviews the run in one diff
GETSTARTED.md	git diff                 # check the change	the person's own check after a work run
setup.sh	git ls-files --error-unmatch "$old"	asks whether the old project map is tracked, so its move goes through git mv
setup.sh	git ls-remote --exit-code --tags https://github.com/jnun/sprintbias.git	reads whether the installed release tag is on GitHub, to pin the sync workflows; touches no local repo
LIST

# scan ROOT → "path:line: text" for each git call the rules above do not allow.
scan() {
    python3 - "$1" "$ALLOW" <<'PY'
import os, re, sys
root, allow_file = sys.argv[1], sys.argv[2]
SUB = ("add am apply archive bisect blame branch bundle cat-file check-ignore checkout cherry-pick "
       "clean clone commit-tree commit config describe diff-files diff-index diff-tree diff fetch "
       "for-each-ref format-patch fsck gc grep hash-object init log ls-files ls-remote ls-tree "
       "merge-base merge mv name-rev notes pull push read-tree rebase reflog remote replace reset "
       "restore rev-list rev-parse revert rm shortlog show-ref show sparse-checkout stash status "
       "submodule switch symbolic-ref tag update-index update-ref worktree write-tree "
       # write and history verbs outside the everyday set; `stage` is `add`
       "annotate checkout-index commit-graph fast-export fast-import filter-branch lfs "
       "maintenance merge-file merge-tree mktag mktree pack-refs prune range-diff "
       "repack rerere show-branch stage whatchanged "
       # reads of history, refs and config, and verbs that run hooks or tools
       "cherry count-objects credential difftool hook mergetool replay var "
       "verify-commit verify-tag").split()
# Longest first, so `checkout-index` wins over `checkout`.
SUB.sort(key=len, reverse=True)
# git, its global options (-C DIR, -c KEY=V, --git-dir PATH, --flag, -P), a
# subcommand; a quoted argv form ("git", "log") too.
OPTS = (r"(?:\s+-[cC]\s+\S+"
        r"|\s+--(?:git-dir|work-tree|namespace|exec-path|config-env)\s+\S+"
        r"|\s+--?[A-Za-z][\w-]*(?:=\S+)?)*")
SUBS = "|".join(map(re.escape, SUB))
CALL = re.compile(r"(?<![\w./$-])git" + OPTS + r"\s+(?:" + SUBS + r")(?![\w-])"
                  r"|[\"']git[\"']\s*,(?:\s*[^,\[\]()]+,)*?\s*[\"'](?:" + SUBS + r")[\"']")
ALLOWED = [re.compile(x) for x in (
    r"(?<![\w./$-])git\s+(?:mv|rm)(?![\w-])(?![^|;&\n]*--cached)",
    r"(?<![\w./$-])git\s+ls-files(?:\s+-z)?\s+-co\s+--exclude-standard",
    # hash-object reads; with -w it writes the object store, so -w is reported.
    r"(?<![\w./$-])git\s+hash-object(?![\w-])(?![^|;&\n]*\s-w(?![\w-]))",
    r"(?<![\w./$-])git\s+rev-parse\s+--is-inside-work-tree",
)]
allow = []
for ln in open(allow_file):
    f, phrase, _ = ln.rstrip("\n").split("\t")
    allow.append([f, phrase, 0])
SKIP = {"docs/sprintbias/scripts/sync.sh", "docs/sprintbias/help/sync.md"}
def files():
    for top in ("docs/sprintbias", "src/.github"):
        for d, dirs, names in os.walk(os.path.join(root, top)):
            dirs[:] = sorted(x for x in dirs if x not in ("tmp", "__pycache__"))
            for n in sorted(names):
                yield os.path.relpath(os.path.join(d, n), root)
    yield from ("sprint.sh", "setup.sh", "DOCUMENTATION.md", "GETSTARTED.md")
    docs = os.path.join(root, "docs")
    for d in sorted(os.listdir(docs)) if os.path.isdir(docs) else []:
        sub = os.path.join(docs, d)
        if os.path.isdir(sub):
            for n in sorted(os.listdir(sub)):
                if n.startswith(".TEMPLATE-"):
                    yield os.path.join("docs", d, n)
for rel in files():
    path = os.path.join(root, rel)
    if rel in SKIP or not os.path.isfile(path):
        continue
    try:
        raw = open(path, encoding="utf-8").read().splitlines()
    except UnicodeDecodeError:
        continue
    # A command continued with a trailing backslash reads as one line, named
    # by its first line's number: `git \` then `add x` is one call.
    lines, i = [], 0
    while i < len(raw):
        start, line = i + 1, raw[i]
        while line.endswith("\\") and i + 1 < len(raw):
            i += 1
            line = line[:-1] + " " + raw[i].lstrip()
        lines.append((start, line)); i += 1
    for i, line in lines:
        if not CALL.search(line):
            continue
        rest = line
        for rx in ALLOWED:
            rest = rx.sub("", rest)
        for a in allow:
            if a[0] == rel and a[1] in rest:
                rest = rest.replace(a[1], "", 1); a[2] += 1
        if CALL.search(rest):
            print(f"{rel}:{i}: {line.strip()}")
for f, phrase, used in allow:
    if not used and os.path.isfile(os.path.join(root, f)):
        print(f"allow-list: {f}: '{phrase}' clears no line")
PY
}

echo "=== test-files-only.sh ==="

echo "The guard: shipped files use git only to move and delete"
is "no git call outside sync, moves, deletes, the listers and the allow-list" "$(scan "$REPO")" ""

echo "The guard reports a planted call by file and line"
S="$ROOT_TMP/scan"
mkdir -p "$S/docs/sprintbias/scripts" "$S/docs/sprintbias/learning" "$S/docs/tasks"
cp "$REPO/docs/sprintbias/lib.sh" "$S/docs/sprintbias/lib.sh"
cp "$REPO/docs/sprintbias/learning/example.py" "$S/docs/sprintbias/learning/example.py"
cp "$REPO/docs/sprintbias/scripts/sync.sh" "$S/docs/sprintbias/scripts/sync.sh"
cp "$REPO/docs/tasks/.TEMPLATE-task.md" "$S/docs/tasks/"
cp "$REPO/GETSTARTED.md" "$REPO/setup.sh" "$S/"
is "a clean scratch copy scans clean" "$(scan "$S")" ""
planted() {  # FILE LINE-TEXT → the guard names FILE and the new line's number
    local n hits
    cp "$S/$1" "$ROOT_TMP/keep"
    printf '%s\n' "$2" >> "$S/$1"
    n="$(wc -l < "$S/$1" | tr -d ' ')"
    hits="$(scan "$S")"
    case "$hits" in
        *"$1:$n: "*) ok "planted '$2' in $1 is reported at line $n" ;;
        *) bad "planted '$2' in $1 is reported at line $n (got: '$hits')" ;;
    esac
    cp "$ROOT_TMP/keep" "$S/$1"
}
planted docs/sprintbias/lib.sh 'git add x'
planted docs/sprintbias/lib.sh 'git stash create'
planted docs/sprintbias/lib.sh '    git show HEAD:x > y'
planted docs/sprintbias/lib.sh 'git diff --name-only HEAD'
planted docs/sprintbias/lib.sh 'git rm --cached x || rm x'
planted docs/sprintbias/lib.sh 'git mv a b || mv a b; git commit -qm moved'
# shellcheck disable=SC2016  # literal text, planted as written
planted docs/sprintbias/lib.sh 'git -C "$d" restore x'
# shellcheck disable=SC2016  # literal text, planted as written
planted docs/tasks/.TEMPLATE-task.md 'Run `git status` first.'
planted GETSTARTED.md 'git diff --name-only HEAD   # an allow-listed file still reports a new call'
planted docs/sprintbias/learning/example.py 'subprocess.run(["git", "log"])'
# shellcheck disable=SC2016  # literal text, planted as written
planted docs/sprintbias/lib.sh 'git --git-dir "$P/.git" add x'
planted docs/sprintbias/lib.sh 'git --work-tree . commit -qm x'
planted docs/sprintbias/lib.sh 'git -P log -1'
planted docs/sprintbias/lib.sh 'git checkout-index -f -a'
# shellcheck disable=SC2016  # literal text, planted as written
planted docs/tasks/.TEMPLATE-task.md 'Keep it with `git stage x`.'
# Polish round 2: a write behind an allowed reader, argv with options, verbs
# outside the first list, and a call split by a trailing backslash.
planted docs/sprintbias/lib.sh 'git hash-object -w --stdin < x'
planted docs/sprintbias/learning/example.py 'subprocess.run(["git", "-C", d, "add", "x"])'
planted docs/sprintbias/lib.sh 'git hook run pre-commit'
planted docs/sprintbias/lib.sh 'git replay --onto main a..b'
planted docs/sprintbias/lib.sh 'git cherry main'
cp "$S/docs/sprintbias/lib.sh" "$ROOT_TMP/keep"
printf 'git \\\n    add x\n' >> "$S/docs/sprintbias/lib.sh"
n="$(($(wc -l < "$S/docs/sprintbias/lib.sh") - 1))"
case "$(scan "$S")" in
    *"docs/sprintbias/lib.sh:$n: "*) ok "a call continued over two lines is reported at its first line ($n)" ;;
    *) bad "a call continued over two lines is reported at its first line ($n)" ;;
esac
cp "$ROOT_TMP/keep" "$S/docs/sprintbias/lib.sh"
printf 'git mv a b \\\n    || mv a b\n' >> "$S/docs/sprintbias/lib.sh"
is "a move continued over two lines stays allowed" "$(scan "$S")" ""
cp "$ROOT_TMP/keep" "$S/docs/sprintbias/lib.sh"
cp "$S/docs/sprintbias/scripts/sync.sh" "$ROOT_TMP/keep"
printf 'git commit -qm x\n' >> "$S/docs/sprintbias/scripts/sync.sh"
is "sync.sh is the person's git step and stays out of the scan" "$(scan "$S")" ""
cp "$ROOT_TMP/keep" "$S/docs/sprintbias/scripts/sync.sh"
printf 'Keep .gitignore and .gitkeep; a gitignored file; git keeps history.\n' >> "$S/docs/sprintbias/lib.sh"
is "words that name git files or git itself are no call" "$(scan "$S")" ""

echo "In a git repo with a staged change, an uncommitted change and a stash"
setup git
(cd "$P" && {
    git init -q
    git config user.email t@example.com
    git config user.name t
    echo one > mine.txt; echo one > notes.txt; echo one > kept.txt
    # polish's fixture: #14 landed in review/ with its code in src/a.sh; and
    # the retired test template a setup.sh upgrade deletes.
    mkdir -p src && echo one > src/a.sh
    printf '# Old template\n' > docs/tests/.TEMPLATE-test.md
    git add -A && git commit -qm base
    echo kept > kept.txt && git stash -q
    echo staged > mine.txt && git add mine.txt
    echo uncommitted > notes.txt
})
task review 14 '**Tests**: docs/tests/t-pass.sh' proof
printf '\n### Files changed\n- src/a.sh\n' >> "$P/docs/tasks/review/14-item.md"
BASE="$(person_state)"

run_all
is "plan done: the record stays untracked" \
    "$(cd "$P" && git ls-files --error-unmatch docs/history >/dev/null 2>&1 && echo tracked || echo untracked)" untracked

# The moves the commands made reach the index as renames, and the plan file as a removal.
renames="$(cd "$P" && git diff --cached -M --name-status | awk '$1 ~ /^R/ {print $3}' | sort | tr '\n' ' ')"
is "the index holds the commands' moves as renames" "$renames" \
    "docs/tasks/done/11-item.md docs/tasks/next/12-item.md docs/tasks/review/10-item.md "
is "the index holds the plan file's removal" \
    "$(cd "$P" && git diff --cached --name-status --diff-filter=D | awk '{print $2}')" "docs/plans/2-throwaway.md"

echo "history record, polish and a setup.sh upgrade in the same repo"
out="$(sb history record)"
landed "history record: wrote its record" "$P/docs/history/*-tasks.md"; check "history record"

# The polish stub: each lane and repair breaks src/a.sh and adds src/new.sh;
# the lane reports #14 open with a test that fails, so polish reverts the fix.
cat > "$P/polish-cli" <<'STUB'
#!/usr/bin/env bash
prompt=""
while [ $# -gt 0 ]; do case "$1" in -p) prompt="$2"; shift 2 ;; *) shift ;; esac; done
rep="$(printf '%s\n' "$prompt" | sed -n 's/^Report file: \([^ ]*\) .*/\1/p' | tail -1)"
echo broken >> src/a.sh; echo new > src/new.sh
case "$rep" in
    *-lane-*) echo "open #14: a.sh breaks | test: false | files: src/a.sh, src/new.sh" > "$rep" ;;
    ?*) echo "open: it still fails" > "$rep" ;;
esac
. "$STUB_LIB" --stub; stub_end
STUB
chmod +x "$P/polish-cli"
out="$( (cd "$P" && SPRINTBIAS_MODE=exec SPRINTBIAS_CLI="$P/polish-cli" SPRINTBIAS_RETRIES=0 \
    bash sprint.sh polish 14 </dev/null 2>&1) || true)"
is "polish: the reverted fix put src/a.sh back" "$(cat "$P/src/a.sh")" one
is "polish: the reverted fix removed its new file" "$([ -e "$P/src/new.sh" ] && echo kept || echo removed)" removed
case "$out" in *"reverted src/a.sh"*) ok "polish: it reverted the fix" ;; *) bad "polish: it reverted the fix ($(printf '%s' "$out" | tail -5))" ;; esac
check polish

# A setup.sh upgrade, from the installer as the next release ships it.
# shellcheck source=/dev/null
source "$REPO/docs/tests/lib-release-src.sh"; sb_release_src "$ROOT_TMP/rel"
out="$(cd "$ROOT_TMP" && HOME="$ROOT_TMP/home" CLAUDE_CONFIG_DIR="$ROOT_TMP/home/.claude" GROK_HOME="$ROOT_TMP/home/.grok" \
    bash "$ROOT_TMP/rel/setup.sh" "$P" </dev/null 2>&1)" || bad "setup.sh upgrade exited non-zero ($(printf '%s' "$out" | tail -5))"
is "setup.sh upgrade: deleted the retired template" \
    "$([ -e "$P/docs/tests/.TEMPLATE-test.md" ] && echo kept || echo removed)" removed
is "setup.sh upgrade: its delete reaches the index as a removal" \
    "$(cd "$P" && git diff --cached --name-status --diff-filter=D -- docs/tests | awk '{print $2}')" "docs/tests/.TEMPLATE-test.md"
check "setup.sh upgrade"

echo "In a folder with no git"
setup nogit
BASE=""
run_all
is "no git repo appeared" "$([ -e "$P/.git" ] && echo yes || echo no)" no

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
