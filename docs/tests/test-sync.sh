#!/usr/bin/env bash
# Test: sync.sh
# Covers the "completes or changes nothing" promise of ./sprint.sh sync:
# each missing precondition stops before any staging or commit (sync not
# installed, no origin, gh missing / logged out / workflow absent for --all),
# a sync commit carries only task paths and the state file (other staged work
# stays staged), a rerun after a rejected push pushes the waiting commit, and
# a task moved with plain mv lands on the remote in one folder only, the
# printed fix after a rejection works with other work staged, a stopped commit
# restores the index, non-ASCII task names sync, and .platform-config reads
# the way setup reads it.
# Runs in a scratch repo with a local bare remote and a fake gh on PATH;
# never against this repo.

set -euo pipefail

PASS=0
FAIL=0
SPRINTBIAS_SRC="$(cd "$(dirname "$0")/../sprintbias" && pwd)"
BASE_TMP="${TMPDIR:-/tmp}"
ROOT=$(mktemp -d "$BASE_TMP/test-sync.XXXXXX")
trap 'rm -rf "$ROOT"' EXIT

pass() { echo "  PASS: $1"; PASS=$((PASS + 1)); }
fail() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
check() { local desc="$1"; shift; if "$@"; then pass "$desc"; else fail "$desc"; fi; }
has() { grep -qF -- "$2" <<<"$1"; }

# Fake gh: FAKE_GH_AUTH=0 fails auth, FAKE_GH_WF=0 hides the workflow;
# every call is logged so a test can see whether `workflow run` happened.
FAKEBIN="$ROOT/bin"
mkdir -p "$FAKEBIN"
cat > "$FAKEBIN/gh" <<'GH'
#!/usr/bin/env bash
echo "$*" >> "$FAKE_GH_LOG"
case "$1 ${2:-}" in
    "auth status")   [ "${FAKE_GH_AUTH:-1}" = 1 ] ;;
    "workflow view") [ "${FAKE_GH_WF:-1}" = 1 ] ;;
    *) exit 0 ;;
esac
GH
chmod +x "$FAKEBIN/gh"
export FAKE_GH_LOG="$ROOT/gh.log"
export PATH="$FAKEBIN:$PATH"
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t

N=0
# setup: fresh project P with sync installed, one task in doing, pushed to
# bare remote R. Sets P and R.
setup() {
    N=$((N + 1))
    P="$ROOT/p$N"; R="$ROOT/r$N.git"
    git init -q --bare -b main "$R"
    git init -q -b main "$P"
    git -C "$P" config commit.gpgsign false
    git -C "$P" config core.hooksPath /dev/null
    mkdir -p "$P/docs/sprintbias/scripts"
    cp "$SPRINTBIAS_SRC/scripts/sync.sh" "$P/docs/sprintbias/scripts/"
    cp "$SPRINTBIAS_SRC/lib.sh" "$P/docs/sprintbias/"
    cp -R "$SPRINTBIAS_SRC/cli" "$P/docs/sprintbias/"
    for f in backlog next doing review done; do mkdir -p "$P/docs/tasks/$f"; touch "$P/docs/tasks/$f/.gitkeep"; done
    printf 'PLATFORM="github-issues"\n' > "$P/docs/.platform-config"
    echo "# Task 1" > "$P/docs/tasks/doing/1-a.md"
    echo "app" > "$P/app.txt"
    git -C "$P" add -A
    git -C "$P" commit -q -m init
    git -C "$P" remote add origin "$R"
    git -C "$P" push -q -u origin main
    : > "$FAKE_GH_LOG"
}

run_sync() { rc=0; out=$(cd "$P" && bash docs/sprintbias/scripts/sync.sh "$@" </dev/null 2>&1) || rc=$?; }
head_of() { git -C "$1" rev-parse main; }
nothing_staged() { git -C "$P" diff --cached --quiet; }

# Asserts a stopped run: exit 1, a line naming $1, no new commit, nothing staged.
assert_stopped() {
    local needle="$1" before="$2"
    check "exits 1" [ "$rc" = 1 ]
    if has "$out" "$needle"; then pass "names: $needle"; else fail "names: $needle (got: $out)"; fi
    check "no new local commit" [ "$(head_of "$P")" = "$before" ]
    check "remote unchanged" [ "$(head_of "$R")" = "$before" ]
    check "nothing staged" nothing_staged
}

echo "Test 1: sync not installed stops before staging"
setup
rm "$P/docs/.platform-config"
echo "# Task 2" > "$P/docs/tasks/backlog/2-b.md"
before=$(head_of "$P")
run_sync
assert_stopped "./setup.sh" "$before"
check "one error line" [ "$(grep -c ERROR <<<"$out")" = 1 ]

echo "Test 2: no origin remote stops before staging"
setup
git -C "$P" remote remove origin
echo "# Task 2" > "$P/docs/tasks/backlog/2-b.md"
before=$(head_of "$P")
run_sync
check "exits 1" [ "$rc" = 1 ]
check "names git remote add" has "$out" "git remote add origin"
check "no new local commit" [ "$(head_of "$P")" = "$before" ]
check "nothing staged" nothing_staged

echo "Test 3: --all with gh logged out stops before any commit"
setup
echo "# Task 2" > "$P/docs/tasks/backlog/2-b.md"
before=$(head_of "$P")
FAKE_GH_AUTH=0 run_sync --all
assert_stopped "gh auth login" "$before"
check "no workflow run" [ "$(grep -c 'workflow run' "$FAKE_GH_LOG" || true)" = 0 ]

echo "Test 4: --all with the workflow absent on GitHub stops before any commit"
setup
echo "# Task 2" > "$P/docs/tasks/backlog/2-b.md"
before=$(head_of "$P")
FAKE_GH_WF=0 run_sync --all
assert_stopped "sync-tasks-to-issues.yml" "$before"

echo "Test 5: --all without gh on PATH stops before any commit"
setup
echo "# Task 2" > "$P/docs/tasks/backlog/2-b.md"
before=$(head_of "$P")
NOGH="$ROOT/nogh"; mkdir -p "$NOGH"
for t in git bash dirname cat grep sed awk tr date mkdir rm wc head tail sort cut basename env; do
    w=$(command -v "$t" 2>/dev/null) && ln -sf "$w" "$NOGH/$t"
done
rc=0; out=$(cd "$P" && PATH="$NOGH" bash docs/sprintbias/scripts/sync.sh --all </dev/null 2>&1) || rc=$?
assert_stopped "cli.github.com" "$before"

echo "Test 6: other staged work stays staged and out of the sync commit"
setup
echo "change" >> "$P/app.txt"
git -C "$P" add app.txt
echo "# Task 2" > "$P/docs/tasks/backlog/2-b.md"
run_sync
check "exits 0" [ "$rc" = 0 ]
files=$(git -C "$P" show --name-only --format= HEAD)
check "commit has the task" has "$files" "docs/tasks/backlog/2-b.md"
check "commit leaves app.txt out" [ "$(grep -c app.txt <<<"$files" || true)" = 0 ]
check "app.txt still staged" has "$(git -C "$P" diff --cached --name-only)" "app.txt"
check "remote has the task" git -C "$R" cat-file -e main:docs/tasks/backlog/2-b.md

echo "Test 7: a rerun after a rejected push pushes the waiting commit"
setup
cat > "$R/hooks/pre-receive" <<'HOOK'
#!/usr/bin/env bash
if [ -f "$GIT_DIR/reject-once" ]; then rm -f "$GIT_DIR/reject-once"; echo "rejected" >&2; exit 1; fi
HOOK
chmod +x "$R/hooks/pre-receive"
touch "$R/reject-once"
echo "# Task 2" > "$P/docs/tasks/backlog/2-b.md"
before=$(head_of "$R")
run_sync
check "first run exits 1" [ "$rc" = 1 ]
check "first run names the rerun" has "$out" "./sprint.sh sync"
check "remote unchanged after rejection" [ "$(head_of "$R")" = "$before" ]
waiting=$(head_of "$P")
run_sync
check "rerun exits 0" [ "$rc" = 0 ]
check "rerun names the waiting commit" has "$out" "1 commit(s) waiting"
check "rerun is not 'No task changes'" [ "$(grep -c 'No task changes' <<<"$out" || true)" = 0 ]
check "remote now has the waiting commit" [ "$(head_of "$R")" = "$waiting" ]

echo "Test 8: a task moved with plain mv lands in one folder only"
setup
mv "$P/docs/tasks/doing/1-a.md" "$P/docs/tasks/review/1-a.md"
run_sync
check "exits 0" [ "$rc" = 0 ]
check "remote has review/1-a.md" git -C "$R" cat-file -e main:docs/tasks/review/1-a.md
check "remote has no doing/1-a.md" [ -z "$(git -C "$R" ls-tree --name-only main docs/tasks/doing/1-a.md)" ]
check "working tree clean for tasks" [ -z "$(git -C "$P" status --porcelain docs/tasks)" ]

echo "Test 9: --all with everything ready runs the workflow"
setup
run_sync --all
check "exits 0" [ "$rc" = 0 ]
check "workflow run called" grep -q "workflow run sync-tasks-to-issues.yml -f force_sync_all=true" "$FAKE_GH_LOG"

echo "Test 10: nothing to sync changes nothing"
setup
before=$(head_of "$P")
run_sync
check "exits 0" [ "$rc" = 0 ]
check "says no task changes" has "$out" "No task changes"
check "no new commit" [ "$(head_of "$P")" = "$before" ]

echo "Test 11: after a push rejected because origin moved, the printed fix works with other work staged"
# guards: a person with staged work runs the command sync prints after a rejection
setup
printf '#!/usr/bin/env bash\nshift; exec bash docs/sprintbias/scripts/sync.sh "$@"\n' > "$P/sprint.sh"; chmod +x "$P/sprint.sh"
OTHER="$ROOT/other$N"
git clone -q "$R" "$OTHER"
echo "# Task 3" > "$OTHER/docs/tasks/next/3-c.md"
git -C "$OTHER" add -A && git -C "$OTHER" commit -q -m other && git -C "$OTHER" push -q origin main
echo "wip" >> "$P/app.txt"; git -C "$P" add app.txt
echo "# Task 2" > "$P/docs/tasks/backlog/2-b.md"
run_sync
check "rejected run exits 1" [ "$rc" = 1 ]
fix=$(sed -n 's/.*Run: //p' <<<"$out" | head -1)
rc=0; fixout=$(cd "$P" && eval "$fix" </dev/null 2>&1) || rc=$?
if [ "$rc" = 0 ]; then pass "printed fix exits 0"; else fail "printed fix exits 0 (ran: $fix; got: $fixout)"; fi
check "remote has the synced task" git -C "$R" cat-file -e main:docs/tasks/backlog/2-b.md
check "remote keeps the other clone's task" git -C "$R" cat-file -e main:docs/tasks/next/3-c.md
check "the person's app.txt change is kept" grep -q wip "$P/app.txt"

echo "Test 12: a pre-commit hook that stops the commit leaves the index as it was"
# guards: projects with husky or lint-staged hooks; a stopped run changes nothing
setup
git -C "$P" config --unset core.hooksPath
printf '#!/bin/sh\nexit 1\n' > "$P/.git/hooks/pre-commit"; chmod +x "$P/.git/hooks/pre-commit"
echo "# Task 2" > "$P/docs/tasks/backlog/2-b.md"
echo "keep" >> "$P/app.txt"; git -C "$P" add app.txt
before=$(head_of "$P")
run_sync
check "exits 1" [ "$rc" = 1 ]
check "one error line" [ "$(grep -c ERROR <<<"$out")" = 1 ]
check "no new commit" [ "$(head_of "$P")" = "$before" ]
check "only the person's staged work stays staged" [ "$(git -C "$P" diff --cached --name-only)" = "app.txt" ]

echo "Test 13: a task file with a non-ASCII name syncs"
# guards: git quotes such names in --name-only output, and a quoted path matches no file
setup
echo "# Task 2" > "$P/docs/tasks/backlog/2-café.md"
run_sync
if [ "$rc" = 0 ]; then pass "exits 0"; else fail "exits 0 (got: $out)"; fi
check "remote has the task" git -C "$R" cat-file -e "main:docs/tasks/backlog/2-café.md"

echo "Test 14: docs/.platform-config reads the way setup reads it"
# guards: a hand edit that drops or swaps the quotes, or saves CRLF; setup keeps sync on for these
for line in "PLATFORM=github-issues" "PLATFORM='github-issues'" $'PLATFORM="github-issues"\r'; do
    setup
    printf '%s\n' "$line" > "$P/docs/.platform-config"
    echo "# Task 2" > "$P/docs/tasks/backlog/2-b.md"
    run_sync
    if [ "$rc" = 0 ]; then pass "syncs with: $line"; else fail "syncs with: $line (got: $out)"; fi
done
setup
printf 'PLATFORM="none"\n' > "$P/docs/.platform-config"
echo "# Task 2" > "$P/docs/tasks/backlog/2-b.md"
before=$(head_of "$P")
run_sync
assert_stopped "./setup.sh" "$before"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
