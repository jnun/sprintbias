#!/usr/bin/env bash
# Test: updating a working project to the docs/sprintbias.* layout (task 536).
# Installs the previous release for real (HEAD's setup.sh + src/), uses it the
# way a person does, then updates it with the live setup.sh over a
# release-shaped source (lib-release-src.sh) and checks nothing a project relies
# on changed. Every run targets a mktemp folder. No AI.
#
#   1. Settings, personal settings and id counters carry over; the old files go;
#      docs/sprintbias/ holds only framework.
#   2. A second update changes nothing.
#   3. Both config files: the update keeps docs/sprintbias.conf and goes on.
#   4. A fresh install gets the new layout.
#   5. Missing state heals; a personal file left at the old path moves itself.
#
# Discovered by run-all.sh (test-*.sh).

set -euo pipefail

PASS=0
FAIL=0
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
# shellcheck source=/dev/null
source "$ROOT/docs/tests/lib-release-src.sh"
TMP="$(mktemp -d)"
trap '[ -n "${KEEP:-}" ] || rm -rf "$TMP"' EXIT; [ -n "${KEEP:-}" ] && echo "TMP=$TMP"
unset SPRINT_TARGET SPRINTBIAS_CONFIG_FILE SPRINTBIAS_CONFIG_LOCAL_FILE SPRINTBIAS_CONFIG_DEFAULT_FILE \
    SPRINTBIAS_DOC_STATE SPRINTBIAS_CLI SPRINTBIAS_PROVIDER SPRINTBIAS_FAST SPRINTBIAS_MODEL_DEFAULT
export HOME="$TMP/home" CLAUDE_CONFIG_DIR="$TMP/home/.claude" GROK_HOME="$TMP/home/.grok" NO_COLOR=1
mkdir -p "$HOME"
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }

# The previous release: the last commit whose src/ still shipped
# docs/sprintbias/config, its setup.sh with the src/ it installs from. Pinned
# by history, not HEAD: once the new layout is committed, HEAD is the new one.
OLD="$TMP/old-source"
mkdir -p "$OLD"
_moved="$(git -C "$ROOT" log -1 --diff-filter=DR --format=%H -- src/docs/sprintbias/config 2>/dev/null || true)"
if [ -n "$_moved" ] && git -C "$ROOT" cat-file -e "${_moved}^:src/docs/sprintbias/config" 2>/dev/null; then
    OLD_REV="${_moved}^"
elif git -C "$ROOT" cat-file -e "HEAD:src/docs/sprintbias/config" 2>/dev/null; then
    OLD_REV=HEAD
else
    echo "SKIP: no old-layout release in this clone's history (shallow clone?)"
    echo "Results: 0 passed, 0 failed"; exit 0
fi
git -C "$ROOT" show "$OLD_REV:setup.sh" > "$OLD/setup.sh"
git -C "$ROOT" archive "$OLD_REV" src | tar -x -C "$OLD"
NEW="$TMP/new-source"
sb_release_src "$NEW"

# values DIR -> "KEY VALUE" per row of config show (the source column dropped).
values() { (cd "$1" && ./sprint.sh config show 2>/dev/null | awk 'NF >= 2 && $1 ~ /^[A-Z_]+$/ { print $1, $2 }'); }
fingerprint() {
    (cd "$1" && find . -path ./.git -prune -o -path ./docs/tmp -prune -o -type f -print | LC_ALL=C sort \
        | while IFS= read -r f; do cksum "$f"; done)
}

echo "=== 1. update carries a working project over ==="
P="$TMP/project"
mkdir -p "$P" && git -C "$P" init -q
bash "$OLD/setup.sh" "$P" </dev/null >"$TMP/old-install.log" 2>&1 || { bad "previous release installs"; tail -20 "$TMP/old-install.log"; }
check "previous release left its layout" '[ -f "$P/docs/sprintbias/config" ] && [ -f "$P/docs/sprintbias/DOC_STATE.md" ]'
# Use it: a team pin, an explicit empty, a custom key, a personal pin, tasks.
(cd "$P" \
  && sed -i.b -e 's/^MODEL_WORK=.*/MODEL_WORK=opus/' -e 's/^STALL_MIN=.*/STALL_MIN=/' docs/sprintbias/config && rm -f docs/sprintbias/config.b \
  && printf 'MY_TEAM_KEY=kept\n' >> docs/sprintbias/config \
  && printf 'FAST=on\nMODEL_DEFAULT=sonnet\n' > docs/sprintbias/config.local \
  && ./sprint.sh newtask "First" >/dev/null 2>&1 && ./sprint.sh newtask "Second" >/dev/null 2>&1 \
  && ./sprint.sh newbug "A bug" >/dev/null 2>&1 \
  && printf '# Task 9: Hand made\n' > docs/tasks/backlog/9-hand-made.md \
  && git add -A >/dev/null && git commit -qm old >/dev/null)
before="$(values "$P")"
# The person's own work in progress: a staged file the update must leave be.
(cd "$P" && printf 'draft\n' > notes.txt && git add notes.txt)
old_conf="$(cat "$P/docs/sprintbias/config")"
head_before="$(git -C "$P" rev-parse HEAD)"; refs_before="$(git -C "$P" for-each-ref)"
check "old layout reads MODEL_WORK=opus before" 'grep -qx "MODEL_WORK opus" <<<"$before"'
rc=0; out="$(bash "$NEW/setup.sh" "$P" </dev/null 2>&1)" || rc=$?
check "update exits 0" '[ "$rc" = 0 ]'
[ "$rc" = 0 ] || printf '%s\n' "$out" | tail -15
after="$(values "$P")"
# Each setting the person had keeps its value; keys new in this release may appear.
lost="$(printf '%s\n' "$before" | grep -vxF -f <(printf '%s\n' "$after") || true)"
check "every setting reads the same after" '[ -n "$before" ] && [ -z "$lost" ]'
[ -z "$lost" ] || printf '%s\n' "$lost" | sed 's/^/    changed or dropped: /'
[ "$before" = "$after" ] || diff <(printf '%s\n' "$before") <(printf '%s\n' "$after") || true
check "the old files are gone" '[ ! -e "$P/docs/sprintbias/config" ] && [ ! -e "$P/docs/sprintbias/config.local" ] && [ ! -e "$P/docs/sprintbias/DOC_STATE.md" ]'
check "team pin kept in sprintbias.conf" 'grep -qx "MODEL_WORK=opus" "$P/docs/sprintbias.conf"'
check "explicit empty kept" 'grep -qx "STALL_MIN=" "$P/docs/sprintbias.conf"'
check "custom key kept" 'grep -qx "MY_TEAM_KEY=kept" "$P/docs/sprintbias.conf"'
check "every old line kept: the config moved whole" '[ "$old_conf" = "$(cat "$P/docs/sprintbias.conf")" ]'
[ "$old_conf" = "$(cat "$P/docs/sprintbias.conf")" ] || diff <(printf '%s\n' "$old_conf") "$P/docs/sprintbias.conf" || true
check "HEAD unchanged" '[ "$head_before" = "$(git -C "$P" rev-parse HEAD)" ]'
check "every ref unchanged" '[ "$refs_before" = "$(git -C "$P" for-each-ref)" ]'
check "the staged change is as it was" '[ "$(git -C "$P" diff --cached --name-status -- notes.txt)" = "$(printf "A\tnotes.txt")" ]'
check "the move stages no new file" '! git -C "$P" diff --cached --name-status | grep -q "^A.*docs/"'
check "it says the config moved whole" 'grep -qF "Moved docs/sprintbias/config → docs/sprintbias.conf (every line kept)" <<<"$out"'
check "personal settings moved" 'grep -qx "FAST=on" "$P/docs/sprintbias.local.conf"'
check "state counters carried, raised to the hand-made 9" 'grep -qx "TASK_ID=9" "$P/docs/sprintbias.state" && grep -qx "BUG_ID=1" "$P/docs/sprintbias.state"'
check "state names the new version" 'grep -qx "VERSION=$(cat "$NEW/src/VERSION")" "$P/docs/sprintbias.state"'
check "personal file is gitignored" '(cd "$P" && git check-ignore -q docs/sprintbias.local.conf)'
check "docs/sprintbias/ is exactly the framework" 'diff -r "$NEW/src/docs/sprintbias" "$P/docs/sprintbias" >/dev/null'
id="$(cd "$P" && ./sprint.sh newtask "After update" 2>&1 | sed -n 's|.*docs/tasks/backlog/\([0-9]*\)-.*|\1|p' | head -1)"
check "next task id skips the hand-made 9 (got $id)" '[ "$id" = 10 ]'

echo "=== 2. a second update changes nothing ==="
(cd "$P" && git add -A >/dev/null && git commit -qm migrated >/dev/null)
fp1="$(fingerprint "$P")"
rc=0; bash "$NEW/setup.sh" "$P" </dev/null >/dev/null 2>&1 || rc=$?
check "second update exits 0" '[ "$rc" = 0 ]'
check "second update leaves every file as it was" '[ "$fp1" = "$(fingerprint "$P")" ]'
[ "$fp1" = "$(fingerprint "$P")" ] || diff <(printf '%s\n' "$fp1") <(fingerprint "$P") || true

echo "=== 3. both config files: keep docs/sprintbias.conf and go on ==="
C="$TMP/conflict"
mkdir -p "$C" && git -C "$C" init -q
bash "$OLD/setup.sh" "$C" </dev/null >/dev/null 2>&1 || true
printf 'MY_TEAM_KEY=new\n' > "$C/docs/sprintbias.conf"
rc=0; out="$(bash "$NEW/setup.sh" "$C" </dev/null 2>&1)" || rc=$?
check "update exits 0" '[ "$rc" = 0 ]'
check "one line names the old file as an older copy" '[ "$(grep -c "⚠ Kept docs/sprintbias.conf (your settings); docs/sprintbias/config is an older copy" <<<"$out")" = 1 ]'
check "docs/sprintbias.conf stays the settings file" 'grep -qx "MY_TEAM_KEY=new" "$C/docs/sprintbias.conf"'
check "the old file is left as it is" '[ -f "$C/docs/sprintbias/config" ] && ! grep -q "^MY_TEAM_KEY=" "$C/docs/sprintbias/config"'
cfg_err="$(cd "$C" && ./sprint.sh config show 2>&1 >/dev/null || true)"
check "commands run without a re-run-setup warning" '! grep -q "re-run setup.sh" <<<"$cfg_err"'

echo "=== 4. a fresh install gets the new layout ==="
F="$TMP/fresh"
mkdir -p "$F"
rc=0; bash "$NEW/setup.sh" "$F" </dev/null >/dev/null 2>&1 || rc=$?
check "fresh install exits 0" '[ "$rc" = 0 ]'
check "fresh install writes the state and team files" '[ -f "$F/docs/sprintbias.state" ] && [ -f "$F/docs/sprintbias.conf" ]'
check "fresh install's team file opens with its header" 'head -n 1 "$F/docs/sprintbias.conf" | grep -q "^# SprintBias settings for this project"'
check "fresh install puts nothing project-owned in docs/sprintbias/" 'diff -r "$NEW/src/docs/sprintbias" "$F/docs/sprintbias" >/dev/null'

echo "=== 5. missing state heals; a stray personal file moves itself ==="
rm -f "$F/docs/sprintbias.state"
printf '# Task 4: Hand made\n' > "$F/docs/tasks/backlog/4-hand-made.md"
out="$(cd "$F" && ./sprint.sh newtask "Heals" 2>&1)" || true
check "newtask still creates a task" 'ls "$F"/docs/tasks/backlog/5-heals.md >/dev/null 2>&1'
check "it warns once about the rebuilt counter" '[ "$(grep -c "rebuilt it from the files on disk" <<<"$out")" = 1 ]'
check "the counter is written back" 'grep -qx "TASK_ID=5" "$F/docs/sprintbias.state"'
rm -f "$F/docs/sprintbias.local.conf"
printf 'FAST=on\n' > "$F/docs/sprintbias/config.local"
(cd "$F" && ./sprint.sh config show >/dev/null 2>&1) || true
check "a teammate's old config.local moves on first use" '[ ! -e "$F/docs/sprintbias/config.local" ] && grep -qx "FAST=on" "$F/docs/sprintbias.local.conf"'

echo "=== 6. lines no commit holds move whole (breaker, #536) ==="
# A tracked config with an uncommitted note, staged but never committed.
U="$TMP/uncommitted"
mkdir -p "$U" && git -C "$U" init -q
bash "$OLD/setup.sh" "$U" </dev/null >/dev/null 2>&1 || true
printf '# our note: opus for work, agreed in review\nMODEL_WORK=opus\n' >> "$U/docs/sprintbias/config"
git -C "$U" add -A
rc=0; bash "$NEW/setup.sh" "$U" </dev/null >/dev/null 2>&1 || rc=$?
check "update exits 0" '[ "$rc" = 0 ]'
check "the uncommitted note survives in sprintbias.conf" 'grep -qx "# our note: opus for work, agreed in review" "$U/docs/sprintbias.conf"'
check "and the value carries" 'grep -qx "MODEL_WORK opus" <<<"$(values "$U")"'

echo "=== 7. a config saved with Windows line ends moves whole and reads clean (polish) ==="
W="$TMP/crlf"
mkdir -p "$W"
bash "$OLD/setup.sh" "$W" </dev/null >/dev/null 2>&1 || true
printf 'MODEL_WORK=opus\r\nSTALL_MIN=7\r\n' >> "$W/docs/sprintbias/config"
rc=0; bash "$NEW/setup.sh" "$W" </dev/null >/dev/null 2>&1 || rc=$?
check "update exits 0" '[ "$rc" = 0 ]'
check "the CRLF lines moved whole" 'grep -q "^MODEL_WORK=opus"$'"'"'\r'"'"'"$" "$W/docs/sprintbias.conf"'
check "config show reads the value without the CR" 'grep -qx "MODEL_WORK opus" <<<"$(values "$W")"'
check "a preloaded key reads without the CR" '[ "$(cd "$W" && bash -c "source docs/sprintbias/lib.sh >/dev/null 2>&1; printf %s \"\$_SBC_STALL_MIN\"")" = 7 ]'

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
