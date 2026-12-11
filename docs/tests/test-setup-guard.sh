#!/usr/bin/env bash
# Test: setup.sh's safety guards.
#
#   1. The SprintBias source repo is never an install target: a checkout shaped
#      like it (release.sh, or ship.sh in an older checkout, beside
#      src/VERSION and src/docs/sprintbias/), or the folder setup.sh lives in,
#      is refused with a warning and left byte-for-byte
#      unchanged.
#   2. `source setup.sh` defines the functions and installs nothing, so
#      `source setup.sh; pointer_block` is safe.
#   3. An update carries the counters into docs/sprintbias.state: only VERSION and
#      changes, and a counter rises only to a higher ID on disk.
#   4. No answer at the target prompt (empty stdin, no argument) installs
#      nothing; an explicit `.` still installs.
#   5. pointer_block is the one pointer source (task 713): every AI pointer an
#      install writes carries its text, src/ holds no copy, and an update
#      removes the retired docs/tests/.TEMPLATE-test.md.
#   6. A DOCUMENTATION.md the person wrote stays; ours installs as
#      SPRINTDOCUMENTATION.md with one line and no question (task 749).
#   7. GitHub sync leaves a project's own .github/ files in place, turns off
#      on an upgrade's no, writes the Copilot pointer the run it turns on, and
#      names commit-and-push as the next step (task 813).
#   8. The installed callers pin the release tag when GitHub has it, and @main
#      with one line when it does not; a stub git answers ls-remote (task 825).
#   9. A fresh install prints no pruning and leaves no .gitkeep in
#      docs/sprintbias/; an upgrade removes the old ai/ and scripts/ ones (task 734).
#
# Every setup.sh run targets a mktemp folder. No AI.

set -euo pipefail

PASS=0
FAIL=0
ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
check() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (expected '$3', got '$2')"; fi; }
has()   { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1 (missing '$3')" ;; esac; }

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
VERSION="$(cat "$ROOT/src/VERSION")"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
# The installer as the next release ships it (live docs/ shaped as src/).
# shellcheck source=/dev/null
source "$ROOT/docs/tests/lib-release-src.sh"; sb_release_src "$TMP/rel"
SETUP_SH="$TMP/rel/setup.sh"
unset SPRINT_TARGET
# setup.sh's status-line offer looks in the AI tools' home folders; point them
# at the sandbox so a run never reads or writes the real ones.
export HOME="$TMP/home" CLAUDE_CONFIG_DIR="$TMP/home/.claude" GROK_HOME="$TMP/home/.grok"
mkdir -p "$HOME"
# A git stub stands in for GitHub: `ls-remote` finds the release tag only when
# FAKE_TAG is set; every other git call runs the real git.
REAL_GIT="$(command -v git)"
mkdir -p "$TMP/bin"
cat > "$TMP/bin/git" <<STUB
#!/usr/bin/env bash
if [ "\${1:-}" = ls-remote ]; then
    [ -n "\${FAKE_TAG:-}" ] || exit 2
    printf '0000000000000000000000000000000000000000\trefs/tags/%s\n' "\$FAKE_TAG"
    exit 0
fi
exec "$REAL_GIT" "\$@"
STUB
chmod +x "$TMP/bin/git"
export PATH="$TMP/bin:$PATH"
unset FAKE_TAG

# fingerprint DIR — every path plus a checksum of every file, in a stable order
fingerprint() {
    (cd "$1" && find . | LC_ALL=C sort && find . -type f | LC_ALL=C sort | while IFS= read -r f; do cksum "$f"; done)
}

# ── 1. the source repo is refused ─────────────────────────────────────
echo "=== source repo is never an install target ==="
REPO="$TMP/sprintbias-copy"
mkdir -p "$REPO/src/docs/sprintbias" "$REPO/docs/sprintbias/scripts" "$REPO/docs/tasks/doing"
printf '#!/bin/bash\n' > "$REPO/release.sh"
printf '%s\n' "$VERSION" > "$REPO/src/VERSION"
printf 'shipped\n' > "$REPO/src/docs/sprintbias/lib.sh"
printf 'live, unshipped work\n' > "$REPO/docs/sprintbias/scripts/lib.sh"
printf '# Task 1\n' > "$REPO/docs/tasks/doing/1-wip.md"
printf '# Dev notes\n' > "$REPO/CLAUDE.md"
before="$(fingerprint "$REPO")"
rc=0; out="$(bash "$SETUP_SH" "$REPO" </dev/null 2>&1)" || rc=$?
check "a checkout shaped like the source repo exits 1" "$rc" "1"
has   "the warning names the folder" "$out" "$REPO is the SprintBias source repo"
has   "the warning says nothing was written" "$out" "nothing was written"
check "the source-shaped checkout is byte-for-byte unchanged" "$(fingerprint "$REPO")" "$before"

# An older source checkout still holds ship.sh in place of release.sh.
OLD="$TMP/sprintbias-old"
mkdir -p "$OLD/src/docs/sprintbias"
printf '#!/bin/bash\n' > "$OLD/ship.sh"
printf '%s\n' "$VERSION" > "$OLD/src/VERSION"
printf 'shipped\n' > "$OLD/src/docs/sprintbias/lib.sh"
before_old="$(fingerprint "$OLD")"
rc=0; out="$(bash "$SETUP_SH" "$OLD" </dev/null 2>&1)" || rc=$?
check "an older checkout holding ship.sh exits 1" "$rc" "1"
has   "the warning names the older checkout" "$out" "$OLD is the SprintBias source repo"
check "the older checkout is byte-for-byte unchanged" "$(fingerprint "$OLD")" "$before_old"

# Breaker: a folder inside the repo (`./setup.sh src` rewrote the src/ mirror's
# pointer files and deleted its .github workflows) is refused the same way.
mkdir -p "$REPO/src/.github/workflows"
printf 'on: push\n' > "$REPO/src/.github/workflows/sync.yml"
printf 'shipped pointer\n' > "$REPO/src/CLAUDE.md"
before="$(fingerprint "$REPO")"
for sub in src docs docs/tasks; do
    rc=0; out="$(cd "$REPO" && bash "$SETUP_SH" "$sub" </dev/null 2>&1)" || rc=$?
    check "a folder inside the source repo ($sub) exits 1" "$rc" "1"
    has   "the warning names the repo for $sub" "$out" "inside the SprintBias source repo at"
done
check "the repo is unchanged after targeting folders inside it" "$(fingerprint "$REPO")" "$before"
ln -s "$REPO/src" "$TMP/src-link"
rc=0; (bash "$SETUP_SH" "$TMP/src-link" </dev/null >/dev/null 2>&1) || rc=$?
check "a symlink to a folder inside the repo exits 1" "$rc" "1"
check "the repo is unchanged after the symlinked target" "$(fingerprint "$REPO")" "$before"

SELF="$TMP/self"
mkdir -p "$SELF"
cp "$SETUP_SH" "$SELF/setup.sh"
printf 'keep\n' > "$SELF/notes.txt"
before="$(fingerprint "$SELF")"
rc=0; out="$(cd "$TMP" && bash "$SELF/setup.sh" "$SELF" </dev/null 2>&1)" || rc=$?
check "the folder setup.sh lives in exits 1" "$rc" "1"
has   "the self-target warning names the folder" "$out" "$SELF is the SprintBias source repo"
check "the folder setup.sh lives in is unchanged" "$(fingerprint "$SELF")" "$before"

# ── 2. sourcing installs nothing ──────────────────────────────────────
echo "=== source setup.sh defines functions and installs nothing ==="
SRCD="$TMP/sourced"
mkdir -p "$SRCD"
rc=0
out="$(cd "$SRCD" && MANUAL_FILE=DOCUMENTATION.md bash -c 'source "$1"; pointer_block; echo; echo "after-source"' _ "$SETUP_SH" </dev/null 2>&1)" || rc=$?
check "source exits 0" "$rc" "0"
has   "pointer_block prints the versioned pointer" "$out" "<!-- SprintBias v$VERSION -->"
has   "pointer_block names the manual" "$out" 'Read `DOCUMENTATION.md`'
has   "the sourcing shell keeps running" "$out" "after-source"
case "$out" in *"Project Documentation Setup"*) bad "sourcing printed the installer banner" ;; *) ok "sourcing prints no installer banner" ;; esac
check "the sourcing folder is still empty" "$(ls -A "$SRCD")" ""
# Breaker: sourced with a dot argument (the current folder) — still installs nothing.
rc=0; out="$(cd "$SRCD" && bash -c 'source "$1" .; echo "after-source"' _ "$SETUP_SH" </dev/null 2>&1)" || rc=$?
check "sourced with a dot argument: exits 0" "$rc" "0"
has   "sourced with a dot argument: the shell keeps running" "$out" "after-source"
check "sourced with a dot argument: writes nothing" "$(ls -A "$SRCD")" ""
# Breaker: sourced from inside a function, so return still stops at the guard.
rc=0; out="$(cd "$SRCD" && bash -c 'f() { source "$1"; }; f "$1"; type pointer_block >/dev/null && echo "after-source"' _ "$SETUP_SH" </dev/null 2>&1)" || rc=$?
has   "sourcing inside a function defines the functions" "$out" "after-source"
check "sourcing inside a function writes nothing" "$(ls -A "$SRCD")" ""
# Breaker: sourced from zsh (macOS's login shell). The bash check refuses it and
# returns, so the caller's shell keeps running instead of exiting.
if command -v zsh >/dev/null 2>&1; then
    rc=0; out="$(cd "$SRCD" && zsh -fc 'source "$1"; echo "after-source rc=$?"' _ "$SETUP_SH" </dev/null 2>&1)" || rc=$?
    has   "zsh: the bash check names bash" "$out" "must be run with bash"
    has   "zsh: the sourcing shell keeps running" "$out" "after-source rc=1"
    check "zsh: sourcing writes nothing" "$(ls -A "$SRCD")" ""
else
    ok "zsh not installed; zsh sourcing check skipped"
fi

# ── 3. counters survive an update ─────────────────────────────────────
echo "=== an update carries DOC_STATE.md's counters into docs/sprintbias.state ==="
P="$TMP/project"
mkdir -p "$P/docs/sprintbias" "$P/docs/tasks/backlog" "$P/docs/bugs" "$P/docs/plans"
printf '# Task 5\n' > "$P/docs/tasks/backlog/5-five.md"
printf '# Bug 3\n'  > "$P/docs/bugs/3-three.md"
printf '# Plan 2\n' > "$P/docs/plans/2-two.md"
cat > "$P/docs/sprintbias/DOC_STATE.md" <<'EOF'
# SprintBias Documentation State

**Last Updated**: 2020-01-01
**sprint_VERSION**: 0.0.1
**sprint_TASK_ID**: 50
**sprint_BUG_ID**: 1
**sprint_PLAN_ID**: 9
**sprint_WIDGET_ID**: 4
EOF
rc=0; bash "$SETUP_SH" "$P" </dev/null >"$TMP/update.log" 2>&1 || rc=$?
check "update install exits 0" "$rc" "0"
field() { grep "^$1=" "$P/docs/sprintbias.state" | sed 's/^[^=]*=//'; }
check "a task counter above disk is kept (50 > 5)" "$(field TASK_ID)" "50"
check "a bug counter below disk rises to it (1 → 3)" "$(field BUG_ID)" "3"
check "a plan counter above disk is kept (9 > 2)" "$(field PLAN_ID)" "9"
check "a counter setup.sh does not know carries over" "$(field WIDGET_ID)" "4"
check "VERSION is the shipped version" "$(field VERSION)" "$VERSION"
check "the old state file is gone" "$([ -e "$P/docs/sprintbias/DOC_STATE.md" ] && echo there || echo gone)" "gone"
cp "$P/docs/sprintbias.state" "$TMP/state1"
rc=0; bash "$SETUP_SH" "$P" </dev/null >/dev/null 2>&1 || rc=$?
check "a second update leaves the state file as it was" "$(cmp -s "$TMP/state1" "$P/docs/sprintbias.state" && echo same || echo changed)" "same"

# ── 4. no answer installs nothing ─────────────────────────────────────
echo "=== no answer at the target prompt installs nothing ==="
E="$TMP/empty-stdin"
mkdir -p "$E"
rc=0; out="$(cd "$E" && bash "$SETUP_SH" </dev/null 2>&1)" || rc=$?
check "empty stdin, no argument exits 1" "$rc" "1"
has   "it asks for a path" "$out" "Enter the path to your project"
has   "it says nothing was installed" "$out" "nothing installed"
check "empty stdin wrote nothing" "$(ls -A "$E")" ""
printf '\n' > "$TMP/blank-answer"
rc=0; out="$(cd "$E" && bash "$SETUP_SH" <"$TMP/blank-answer" 2>&1)" || rc=$?
check "a blank answer exits 1" "$rc" "1"
check "a blank answer wrote nothing" "$(ls -A "$E")" ""
D="$TMP/dot"
mkdir -p "$D"
rc=0; (cd "$D" && bash "$SETUP_SH" . </dev/null >/dev/null 2>&1) || rc=$?
check "an explicit . still installs (exit 0)" "$rc" "0"
if [ -f "$D/docs/sprintbias.state" ] && [ -x "$D/sprint.sh" ]; then
    ok "an explicit . installs into the current folder"
else
    bad "an explicit . installs into the current folder"
fi

echo ""
echo "=== the retired blocked/ folder (task 715) ==="
BT="$TMP/blocked-target"
mkdir -p "$BT/docs/tasks/blocked" "$BT/docs/tasks/backlog"
printf '# Task 3: parked\n' > "$BT/docs/tasks/blocked/3-parked.md"
printf '# Task 4: twin\n' > "$BT/docs/tasks/blocked/4-twin.md"
printf '# Task 4: kept\n' > "$BT/docs/tasks/backlog/4-twin.md"
: > "$BT/docs/tasks/blocked/.gitkeep"
out="$(cd "$BT" && bash -c 'source "$1" >/dev/null 2>&1; ensure_task_folders; retire_blocked_folder; retire_blocked_folder' _ "$SETUP_SH" 2>&1)"
check "a blocked/ task moves to backlog/" "$([ -f "$BT/docs/tasks/backlog/3-parked.md" ] && echo yes)" "yes"
check "a name already in backlog/ is never overwritten" "$(cat "$BT/docs/tasks/backlog/4-twin.md")" "# Task 4: kept"
has   "the kept file is named" "$out" "Left docs/tasks/blocked/4-twin.md in place"
check "the five task folders, no new blocked/" "$(cd "$BT/docs/tasks" && ls -d */ | grep -v blocked | tr -d '/' | tr '\n' ' ')" "backlog doing done next review "
GK="$TMP/gitkeep-target"; mkdir -p "$GK/docs/tasks/blocked"
: > "$GK/docs/tasks/blocked/.gitkeep"; : > "$GK/docs/tasks/blocked/.DS_Store"
(cd "$GK" && bash -c 'source "$1" >/dev/null 2>&1; retire_blocked_folder' _ "$SETUP_SH" >/dev/null 2>&1)
check "an old install's blocked/ holding only .gitkeep and .DS_Store goes" "$([ -d "$GK/docs/tasks/blocked" ] && echo yes || echo no)" "no"
NB="$TMP/fresh-target"; mkdir -p "$NB"
(cd "$NB" && bash -c 'source "$1" >/dev/null 2>&1; ensure_task_folders; retire_blocked_folder' _ "$SETUP_SH" >/dev/null 2>&1)
check "a fresh install makes no blocked/ folder" "$([ -d "$NB/docs/tasks/blocked" ] && echo yes || echo no)" "no"

echo ""
echo "=== the AI pointer goes into CLAUDE.md and AGENTS.md only (task 713) ==="
# Cursor, Windsurf and Copilot read AGENTS.md, so setup writes no tool dotfile
# and leaves a project's own .cursorrules, .windsurfrules and Copilot file alone.
PT="$TMP/pointer-target"
mkdir -p "$PT/.github" "$PT/docs"
printf 'my cursor rules\n' > "$PT/.cursorrules"
printf 'my windsurf rules\n' > "$PT/.windsurfrules"
printf 'my copilot notes\n' > "$PT/.github/copilot-instructions.md"
rc=0; (bash "$SETUP_SH" "$PT" </dev/null >"$TMP/pointer.log" 2>&1) || rc=$?
check "a fresh install with user dotfiles exits 0" "$rc" "0"
# A second run, with GitHub sync on (SprintBias's workflow installed).
mkdir -p "$PT/.github/workflows"
cp "$ROOT/src/.github/workflows/sync-tasks-to-issues.yml" "$PT/.github/workflows/"
mkdir -p "$PT/docs/tests"; printf 'old loop template\n' > "$PT/docs/tests/.TEMPLATE-test.md"
rc=0; (bash "$SETUP_SH" "$PT" </dev/null >>"$TMP/pointer.log" 2>&1) || rc=$?
check "an update with GitHub sync on exits 0" "$rc" "0"
block="$(cd "$TMP" && MANUAL_FILE=DOCUMENTATION.md bash -c 'source "$1" >/dev/null 2>&1; pointer_block' _ "$SETUP_SH")"
has "pointer_block carries the sentence" "$block" "manages its work with SprintBias"
for f in CLAUDE.md AGENTS.md; do
    has "$f carries pointer_block's text" "$(cat "$PT/$f" 2>/dev/null)" "$block"
done
check "the pointer appears once in AGENTS.md after two runs" \
    "$(grep -c 'manages its work with SprintBias' "$PT/AGENTS.md")" "1"
check "a project's own tool dotfiles stay exactly as written" \
    "$(cat "$PT/.cursorrules" "$PT/.windsurfrules" "$PT/.github/copilot-instructions.md")" \
    "my cursor rules
my windsurf rules
my copilot notes"
check "setup offers no extra AI files" "$(grep -c 'Add all AI instructions' "$TMP/pointer.log" "$SETUP_SH" | awk -F: '{s+=$2} END {print s}')" "0"
check "src/ holds no second copy of the pointer sentence" \
    "$(grep -rlF 'manages its work with SprintBias' "$ROOT/src" 2>/dev/null || true)" ""
check "an update removes the retired docs/tests/.TEMPLATE-test.md" \
    "$([ -e "$PT/docs/tests/.TEMPLATE-test.md" ] && echo present || echo gone)" "gone"
check "docs/tests/ stays for the project's own tests" "$([ -d "$PT/docs/tests" ] && echo yes)" "yes"

echo ""
echo "=== the person's own DOCUMENTATION.md stays, no question (task 749) ==="
MD="$TMP/own-manual"
mkdir -p "$MD"
printf '# Our API docs\n' > "$MD/DOCUMENTATION.md"
# Answers for the three questions an install asks (continue, which agent, more
# options), then a line that stays unread unless setup asks about the manual.
# A regular file, never a pipe: setup rebinds a piped stdin to /dev/tty, so
# under a terminal it would wait on the keyboard instead of these answers.
printf 'y\n\n\nunread\n' > "$TMP/manual-answers"
rc=0; out="$( { bash "$SETUP_SH" "$MD" 2>&1 || echo "rc=$?"; echo "--rest--"; cat; } < "$TMP/manual-answers" )" || rc=$?
check "an install over the person's manual exits 0" "$(grep -c '^rc=' <<<"$out" || true)" "0"
check "setup asks nothing about the manual (the extra line is unread)" "$(sed -n '/^--rest--$/{n;p;}' <<<"$out")" "unread"
check "their DOCUMENTATION.md is kept as it was" "$(cat "$MD/DOCUMENTATION.md")" "# Our API docs"
has   "ours installs as SPRINTDOCUMENTATION.md" "$(head -n 3 "$MD/SPRINTDOCUMENTATION.md" 2>/dev/null)" "SprintBias v$VERSION"
check "one line says so" "$(grep -c 'Your DOCUMENTATION.md left in place; installing manual as SPRINTDOCUMENTATION.md' <<<"$out")" "1"
case "$out" in *Replace*) bad "setup offers Replace" ;; *) ok "setup offers no Replace" ;; esac

echo ""
echo "=== GitHub sync leaves the project's own .github/ files (task 813) ==="
GH="$TMP/gh-own"
mkdir -p "$GH/.github/ISSUE_TEMPLATE" "$GH/.github/workflows"
printf '# Our bug form\n' > "$GH/.github/ISSUE_TEMPLATE/bug_report.md"
printf '# Our PR checklist\n' > "$GH/.github/pull_request_template.md"
# Answers (a fresh install asks no continue): agent, More options, enable
# sync, alias.
printf '\ny\ny\nn\n' > "$TMP/gh-on"
rc=0; out="$(bash "$SETUP_SH" "$GH" < "$TMP/gh-on" 2>&1)" || rc=$?
check "an install turning sync on exits 0" "$rc" "0"
check "sync is on: SprintBias's workflow is installed" "$(grep -c SprintBias "$GH/.github/workflows/sync-tasks-to-issues.yml")" "$(grep -c SprintBias "$ROOT/src/.github/workflows/sync-tasks-to-issues.yml")"
# The sync flag file setup wrote before the workflow became the one switch.
OLD_CFG=".platform-config"
check "setup writes no sync flag file" "$([ -e "$GH/docs/$OLD_CFG" ] && echo present || echo absent)" "absent"
check "their bug_report.md stays as written" "$(cat "$GH/.github/ISSUE_TEMPLATE/bug_report.md")" "# Our bug form"
check "their pull_request_template.md stays as written" "$(cat "$GH/.github/pull_request_template.md")" "# Our PR checklist"
has   "setup names the kept bug form" "$out" "Kept .github/ISSUE_TEMPLATE/bug_report.md (your own)"
has   "setup names the kept PR template" "$out" "Kept .github/pull_request_template.md (your own)"
check "an absent template is written" "$(grep -c SprintBias "$GH/.github/ISSUE_TEMPLATE/task.md" 2>/dev/null || echo 0)" "$(grep -c SprintBias "$ROOT/src/.github/ISSUE_TEMPLATE/task.md")"
check "with no release tag on GitHub, the sync workflow is written as shipped" "$(cmp -s "$ROOT/src/.github/workflows/sync-tasks-to-issues.yml" "$GH/.github/workflows/sync-tasks-to-issues.yml" && echo same)" "same"
check "one line says the workflows call @main" "$(grep -c "Sync workflows call SprintBias @main: tag v$VERSION was not found on GitHub" <<<"$out")" "1"
for wf in sync-tasks-to-issues.yml sync-status-to-label.yml; do
    has "$wf says it runs the installed release" "$(cat "$GH/.github/workflows/$wf")" "the SprintBias release this project"
    has "$wf says it updates when setup re-runs" "$(cat "$GH/.github/workflows/$wf")" "updates when ./setup.sh re-runs"
done
check "turning sync on writes no Copilot file" "$([ -e "$GH/.github/copilot-instructions.md" ] && echo present || echo absent)" "absent"
has   "the closing lines name commit and push" "$out" "commit and push .github/, then ./sprint.sh sync --all"

# An upgrade with sync on: Enter through More options keeps it; their files stay.
printf 'y\n\ny\n\n' > "$TMP/gh-keep"
rc=0; out="$(bash "$SETUP_SH" "$GH" < "$TMP/gh-keep" 2>&1)" || rc=$?
check "an upgrade keeping sync exits 0" "$rc" "0"
has   "the upgrade asks to keep sync, yes by default" "$out" "Keep GitHub Issues sync (workflows + issue/PR templates)? [Y/n]"
check "Enter keeps sync on" "$([ -e "$GH/.github/workflows/sync-tasks-to-issues.yml" ] && echo there || echo gone)" "there"
check "the upgrade leaves their bug form" "$(cat "$GH/.github/ISSUE_TEMPLATE/bug_report.md")" "# Our bug form"
case "$out" in *"commit and push .github/"*) bad "an upgrade that changes no .github/ file repeats the commit line" ;; *) ok "an upgrade that changes nothing skips the commit line" ;; esac

# With the release tag on GitHub, both callers pin it and nothing else moves.
# Guards: every install called jnun/sprintbias@main, so one bad push broke all.
before_wf="$(cat "$GH/.github/workflows/sync-tasks-to-issues.yml")"
rc=0; out="$(FAKE_TAG="v$VERSION" bash "$SETUP_SH" "$GH" < "$TMP/gh-keep" 2>&1)" || rc=$?
check "an upgrade finding the tag exits 0" "$rc" "0"
for wf in sync-tasks-to-issues.yml sync-status-to-label.yml; do
    check "$wf calls SprintBias @v$VERSION" \
        "$(grep -c "uses: jnun/sprintbias/.github/workflows/.*-reusable.yml@v$VERSION\$" "$GH/.github/workflows/$wf")" "1"
    check "$wf names no @main" "$(grep -c '@main' "$GH/.github/workflows/$wf")" "0"
done
check "only the uses: line changes" \
    "$(diff <(printf '%s\n' "$before_wf") "$GH/.github/workflows/sync-tasks-to-issues.yml" | grep -c '^[<>]')" "2"
case "$out" in *"Sync workflows call SprintBias @main"*) bad "a found tag prints the @main line" ;; *) ok "a found tag prints no @main line" ;; esac
has "the pinned workflows are named for commit and push" "$out" "commit and push .github/"
rc=0; out="$(FAKE_TAG="v$VERSION" bash "$SETUP_SH" "$GH" < "$TMP/gh-keep" 2>&1)" || rc=$?
case "$out" in *"commit and push .github/"*) bad "a re-run with the same pin rewrites the workflows" ;; *) ok "a re-run with the same pin writes nothing" ;; esac

# An upgrade answering no: sync turns off and says so; their workflow stays.
printf 'name: our own sync\non: push\n' > "$GH/.github/workflows/sync-status-to-label.yml"
printf 'y\n\ny\nn\n' > "$TMP/gh-off"
rc=0; out="$(bash "$SETUP_SH" "$GH" < "$TMP/gh-off" 2>&1)" || rc=$?
check "an upgrade turning sync off exits 0" "$rc" "0"
has   "setup says sync is off" "$out" "GitHub Issues sync is off"
check "SprintBias's workflow is removed" "$([ -e "$GH/.github/workflows/sync-tasks-to-issues.yml" ] && echo there || echo gone)" "gone"
check "their own workflow of the same name stays" "$(head -n 1 "$GH/.github/workflows/sync-status-to-label.yml")" "name: our own sync"
has   "setup names their kept workflow" "$out" "Kept .github/workflows/sync-status-to-label.yml (your own)"
# A later default run stays off and copies nothing back.
rc=0; bash "$SETUP_SH" "$GH" </dev/null >/dev/null 2>&1 || rc=$?
check "a later run keeps sync off: no workflow is copied back" "$([ -e "$GH/.github/workflows/sync-tasks-to-issues.yml" ] && echo there || echo gone)" "gone"

# An update from an install that still has the old sync flag file: setup
# removes it and reads only the workflow file.
# Guards: the flag said on while the project's own workflow ran, or no workflow.
printf 'PLATFORM="none"\n' > "$GH/docs/$OLD_CFG"
bash "$SETUP_SH" "$GH" </dev/null >/dev/null 2>&1
check "an old off flag with no workflow stays off" "$([ -e "$GH/.github/workflows/sync-tasks-to-issues.yml" ] && echo there || echo gone)" "gone"
check "the update removes the old flag file" "$([ -e "$GH/docs/$OLD_CFG" ] && echo present || echo absent)" "absent"
cp "$ROOT/src/.github/workflows/sync-tasks-to-issues.yml" "$GH/.github/workflows/"
printf 'PLATFORM="github-issues"\n' > "$GH/docs/$OLD_CFG"
printf 'y\n\ny\n\n' > "$TMP/gh-keep-old"
rc=0; out="$(bash "$SETUP_SH" "$GH" < "$TMP/gh-keep-old" 2>&1)" || rc=$?
has   "an old on flag with SprintBias's workflow stays on" "$out" "Keep GitHub Issues sync"
check "its workflow stays" "$([ -e "$GH/.github/workflows/sync-tasks-to-issues.yml" ] && echo there || echo gone)" "there"
check "the old flag file is removed" "$([ -e "$GH/docs/$OLD_CFG" ] && echo present || echo absent)" "absent"
rm "$GH/.github/workflows/sync-tasks-to-issues.yml"
printf 'PLATFORM="github-issues"\n' > "$GH/docs/$OLD_CFG"
rc=0; out="$(bash "$SETUP_SH" "$GH" < "$TMP/gh-keep-old" 2>&1)" || rc=$?
has   "an old on flag with the workflow gone reads as off" "$out" "Enable GitHub Issues sync"
check "a workflow-less on flag copies no workflow back" "$([ -e "$GH/.github/workflows/sync-tasks-to-issues.yml" ] && echo there || echo gone)" "gone"

# A fresh install declining sync removes only SprintBias-marked workflows.
GD="$TMP/gh-decline"
mkdir -p "$GD/.github/workflows"
printf 'name: our issue sync\non: push\n' > "$GD/.github/workflows/sync-tasks-to-issues.yml"
cp "$ROOT/src/.github/workflows/sync-status-to-label.yml" "$GD/.github/workflows/"
printf '\ny\nn\nn\nn\n' > "$TMP/gh-decline-answers"
rc=0; out="$(bash "$SETUP_SH" "$GD" < "$TMP/gh-decline-answers" 2>&1)" || rc=$?
check "a fresh install declining sync exits 0" "$rc" "0"
check "their own sync-tasks-to-issues.yml stays" "$(head -n 1 "$GD/.github/workflows/sync-tasks-to-issues.yml")" "name: our issue sync"
has   "setup names the kept workflow" "$out" "Kept .github/workflows/sync-tasks-to-issues.yml (your own)"
check "a SprintBias-marked workflow is removed" "$([ -e "$GD/.github/workflows/sync-status-to-label.yml" ] && echo there || echo gone)" "gone"

# The setup guide names the same next step and the same off switches.
GUIDE="$(cat "$ROOT/docs/guides/github-projects-setup.md")"
has "the setup guide names commit and push" "$GUIDE" 'commit and push `.github/`, so'
has "the guide turns sync off through Keep GitHub Issues sync?" "$GUIDE" '**Keep GitHub Issues sync?**'
has "the guide turns sync off by deleting the workflow" "$GUIDE" 'delete `.github/workflows/sync-tasks-to-issues.yml`'

echo ""
echo "=== a fresh install prunes nothing and leaves no .gitkeep in docs/sprintbias/ (task 734) ==="
FI="$TMP/fresh-install"; mkdir -p "$FI"
rc=0; out="$(cd "$FI" && bash "$SETUP_SH" . </dev/null 2>&1)" || rc=$?
check "a fresh install exits 0" "$rc" "0"
check "a fresh install prints no Removed retired or Pruned line" "$(printf '%s\n' "$out" | grep -cE 'Removed retired|Pruned' || true)" "0"
check "a fresh install leaves no .gitkeep under docs/sprintbias/" "$(find "$FI/docs/sprintbias" -name .gitkeep | wc -l | tr -d ' ')" "0"
: > "$FI/docs/sprintbias/scripts/.gitkeep"; mkdir -p "$FI/docs/sprintbias/ai"; : > "$FI/docs/sprintbias/ai/.gitkeep"
rc=0; out="$(cd "$FI" && bash "$SETUP_SH" . </dev/null 2>&1)" || rc=$?
check "an upgrade over stray .gitkeep files exits 0" "$rc" "0"
check "an upgrade removes docs/sprintbias/ai/.gitkeep" "$([ -e "$FI/docs/sprintbias/ai/.gitkeep" ] && echo there || echo gone)" "gone"
check "an upgrade removes docs/sprintbias/scripts/.gitkeep" "$([ -e "$FI/docs/sprintbias/scripts/.gitkeep" ] && echo there || echo gone)" "gone"
has   "the upgrade names the removed file" "$out" "Removed retired docs/sprintbias/scripts/.gitkeep"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
