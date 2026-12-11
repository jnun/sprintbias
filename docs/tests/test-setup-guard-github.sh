#!/usr/bin/env bash
# Test: setup.sh's GitHub sync guards:
#   7. GitHub sync leaves a project's own .github/ files in place, turns off
#      on an upgrade's no, writes the Copilot pointer the run it turns on, and
#      names commit-and-push as the next step (task 813).
#   8. The installed callers pin the release tag when GitHub has it, and @main
#      with one line when it does not; a stub git answers ls-remote (task 825).
# Every setup.sh run targets a mktemp folder. No AI.

set -euo pipefail

. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib-setup-guard.sh"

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
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
