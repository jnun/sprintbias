#!/bin/bash
# Test: the GitHub task-sync workflows match the installed project layout.
#
# Covers:
#   1. The reusable task sync defaults state_file to docs/sprintbias.state.
#   2. The task-sync caller triggers on docs/tasks/**/*.md only, and its
#      comments name docs/sprintbias.state.
#   3. Each caller in src/.github/workflows/ matches its repo-root
#      .github/workflows/ copy byte for byte.
#   4. The reusable workflow's "Validate structure" step, run with its default
#      inputs against a fresh ./setup.sh install, passes.
#   5. The status set is the lifecycle folders (backlog next doing review
#      done, plus unknown), held once in STATUS_FOLDERS, with no blocked.
#   6. The shared issue_body helper, run on a task built from the template,
#      carries its Problem text and Done when checklist without sb:hint
#      comments; a task with no Done when section reads "No criteria".
#   7. Project board: the callers pass PROJECT_NUMBER, one secret name
#      (GH_PROJECT_TOKEN) runs through workflows and guides, and the
#      "GitHub Projects integration" step, run against a fake gh, sets each
#      moved task's Status for a user or an organization owner, logs one
#      line naming GH_PROJECT_TOKEN when the token is missing, and warns
#      per task when a mutation fails.
#   8. Hand-edit and earlier-version forms: CRLF task files, a heading with a
#      trailing space, ## Success criteria from the earlier template, a ## line
#      inside a code fence, a fence cut by the 20-line cap; and the label
#      workflow's combined query resolving user and organization owners.
#
# Offline: reads the workflow YAML with grep/python3 and installs into a
# mktemp folder; a fake gh on PATH stands in for GitHub. No GitHub call, no AI.

set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
REUSABLE="$ROOT/.github/workflows/sync-tasks-reusable.yml"
CALLER="$ROOT/src/.github/workflows/sync-tasks-to-issues.yml"

PASS=0; FAIL=0
check() {
    if [ "$2" = "$3" ]; then PASS=$((PASS + 1)); echo "  ok   $1"
    else FAIL=$((FAIL + 1)); echo "  FAIL $1"; echo "       expected: $3"; echo "       actual:   $2"; fi
}

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# input_default FILE INPUT — the default: of a workflow_call input
input_default() {
    python3 -I - "$1" "$2" <<'PY'
import re, sys
text = open(sys.argv[1]).read().splitlines()
name, inside = sys.argv[2], False
for line in text:
    if re.match(r"^\s{6}%s:\s*$" % re.escape(name), line):
        inside = True; continue
    if inside:
        if re.match(r"^\s{6}\S", line): break
        m = re.match(r"^\s+default:\s*'?([^']*)'?\s*$", line)
        if m: print(m.group(1)); break
PY
}

# step_run FILE STEP — the run: block of the named step, dedented
step_run() {
    python3 -I - "$1" "$2" <<'PY'
import sys
lines = open(sys.argv[1]).read().splitlines()
step, out, state, indent = sys.argv[2], [], 0, None
for line in lines:
    if state == 0 and line.strip() == "- name: %s" % step:
        state = 1
    elif state == 1 and line.strip() == "run: |":
        state = 2
    elif state == 1 and line.strip().startswith("- name:"):
        break
    elif state == 2:
        if line.strip() == "":
            out.append(""); continue
        cur = len(line) - len(line.lstrip())
        if indent is None: indent = cur
        if cur < indent: break
        out.append(line[indent:])
print("\n".join(out))
PY
}

# ── 1. reusable default ───────────────────────────────────────────────
echo "=== reusable task sync reads docs/sprintbias.state ==="
check "state_file defaults to docs/sprintbias.state" \
    "$(input_default "$REUSABLE" state_file)" "docs/sprintbias.state"
check "tasks_path defaults to docs/tasks" \
    "$(input_default "$REUSABLE" tasks_path)" "docs/tasks"
check "no workflow names the retired DOC_STATE.md" \
    "$(grep -l 'DOC_STATE' "$ROOT"/.github/workflows/*.yml "$ROOT"/src/.github/workflows/*.yml 2>/dev/null)" ""

# ── 2. caller triggers and comments ───────────────────────────────────
echo "=== caller triggers on docs/tasks only ==="
paths="$(sed -n '/^    paths:/,/^    branches:/p' "$CALLER" | grep -E "^\s+- '" | tr -d " '-")"
check "push paths are exactly docs/tasks/**/*.md" "$paths" "docs/tasks/**/*.md"
check "no docs/docs path in the caller" "$(grep -c 'docs/docs' "$CALLER")" "0"
check "the state_file comment names docs/sprintbias.state" \
    "$(grep -c "# state_file: 'docs/sprintbias.state'" "$CALLER")" "1"

# ── 3. src/ callers match the repo-root copies ────────────────────────
echo "=== src/ callers match the repo-root copies ==="
for f in "$ROOT"/src/.github/workflows/*.yml; do
    b="$(basename "$f")"
    if cmp -s "$f" "$ROOT/.github/workflows/$b"; then same=yes; else same=no; fi
    check "$b matches .github/workflows/$b" "$same" "yes"
done

# ── 4. structure check on a fresh install ─────────────────────────────
echo "=== Validate structure passes on a fresh install ==="
validate="$(step_run "$REUSABLE" "Validate structure")"
check "the Validate structure step was found" "$([ -n "$validate" ] && echo yes)" "yes"
export HOME="$TMP/home" CLAUDE_CONFIG_DIR="$TMP/home/.claude" GROK_HOME="$TMP/home/.grok"
mkdir -p "$HOME" "$TMP/proj"
unset SPRINT_TARGET
rc=0; bash "$ROOT/setup.sh" "$TMP/proj" </dev/null >"$TMP/setup.log" 2>&1 || rc=$?
check "setup.sh installs into the temp project" "$rc" "0"
[ "$rc" = 0 ] || tail -5 "$TMP/setup.log"
rc=0
out="$(cd "$TMP/proj" && TASKS_PATH="$(input_default "$REUSABLE" tasks_path)" \
    STATE_FILE="$(input_default "$REUSABLE" state_file)" bash -c "$validate" 2>&1)" || rc=$?
check "Validate structure exits 0 with the default inputs" "$rc" "0"
check "Validate structure reports success" \
    "$(printf '%s\n' "$out" | grep -c 'structure validated')" "1"

# ── 5. status set ─────────────────────────────────────────────────────
echo "=== status set is the lifecycle folders, no blocked ==="
check "STATUS_FOLDERS is backlog next doing review done" \
    "$(sed -n 's/^ *STATUS_FOLDERS: *//p' "$REUSABLE")" "backlog next doing review done"
check "the reusable sync names no blocked status" "$(grep -c 'blocked' "$REUSABLE")" "0"
check "no step hardcodes the folder list" \
    "$(grep -cE 'backlog[ |]next[ |]doing' "$REUSABLE")" "1"
for step in "Write helpers" "Setup labels" "Sync tasks" "Reconcile issues with filesystem" "GitHub Projects integration"; do
    body="$(step_run "$REUSABLE" "$step")"
    rc=1; [ -n "$body" ] && { bash -n <<<"$body" 2>/dev/null; rc=$?; }
    check "the $step step parses as bash" "$rc" "0"
done

# ── 6. issue body from a template-built task ──────────────────────────
echo "=== issue body carries Problem and Done when ==="
rc=0; RUNNER_TEMP="$TMP" bash -c "$(step_run "$REUSABLE" "Write helpers")" || rc=$?
check "the Write helpers step writes the helper file" "$rc$([ -f "$TMP/sprintbias-sync.sh" ] && echo ok)" "0ok"
task="$TMP/tasks/doing/42-sync-me.md"
mkdir -p "$(dirname "$task")"
python3 -I - "$ROOT/docs/tasks/.TEMPLATE-task.md" "$task" <<'PY2'
import sys
t = open(sys.argv[1]).read()
t = t.replace("Task [ID]: [Brief Description]", "Task 42: Sync me")
t = t.replace("<!-- sb:hint  2-5 plain sentences at user-story height. -->\n",
              "<!-- sb:hint  2-5 plain sentences at user-story height. -->\nPartners cannot see what done means.\nSecond line of the problem.\n", 1)
t = t.replace("- [ ]\n- [ ]\n- [ ]\n", "- [ ] The issue shows the checklist: `bash t.sh`\n- [ ] A second outcome\n", 1)
open(sys.argv[2], "w").write(t)
PY2
body="$(. "$TMP/sprintbias-sync.sh" && issue_body "$task" 42 doing)"
problem="$(printf '%s\n' "$body" | sed -n '/^## Problem$/,/^## Done when$/p' | sed '1d;$d' | sed '/^$/d')"
check "the body carries the Problem text" "$problem" "Partners cannot see what done means.
Second line of the problem."
check "the body carries the Done when checklist" \
    "$(printf '%s\n' "$body" | sed -n '/^## Done when$/,$p' | sed 1d)" \
    "- [ ] The issue shows the checklist: \`bash t.sh\`
- [ ] A second outcome"
check "the body leaves sb:hint comments out" "$(printf '%s\n' "$body" | grep -c 'sb:hint')" "0"
check "the body names the task id and folder" \
    "$(printf '%s\n' "$body" | grep -cE '^<!-- SprintBias-task-id: 42 -->$|^\| Status \| doing \|$')" "2"
printf '# Task 43: Old layout\n\n## Problem\n\nStill here.\n\n## Notes\n\n- none\n' > "$TMP/tasks/doing/43-old.md"
body="$(. "$TMP/sprintbias-sync.sh" && issue_body "$TMP/tasks/doing/43-old.md" 43 doing)"
check "a task with no Done when section reads No criteria" \
    "$(printf '%s\n' "$body" | sed -n '/^## Done when$/,$p' | sed 1d)" "No criteria"
check "the Problem stops at the next heading" \
    "$(printf '%s\n' "$body" | grep -c -- '- none')" "0"

# Polish edges: forms a hand edit or an earlier version leaves in a task file.
section_of() { printf '%s\n' "$1" | sed -n "/^## $2\$/,/^## /p" | sed '1d' | sed '/^## /d;/^$/d'; }
# guards: a task committed with CRLF line endings (Windows editor) lost its whole body
printf '# Task 44: a\r\n\r\n**Feature**: f1\r\n\r\n## Problem\r\n\r\nCRLF problem.\r\n\r\n## Done when (automated)\r\n\r\n- [ ] crlf item\r\n' > "$TMP/tasks/doing/44-crlf.md"
body="$(. "$TMP/sprintbias-sync.sh" && issue_body "$TMP/tasks/doing/44-crlf.md" 44 doing)"
check "a CRLF task keeps its Problem and Done when, with no carriage returns" \
    "$(section_of "$body" Problem)|$(section_of "$body" 'Done when')|$(printf '%s' "$body" | tr -cd '\r' | wc -c | tr -d ' ')" \
    "CRLF problem.|- [ ] crlf item|0"
# guards: a task from before the Done when template (## Success criteria) synced as "No criteria"
printf '# Task 45: a\n\n## Problem \n\nOld layout.\n\n## Success criteria\n\n- [ ] old one\n\n## Notes\n\n- n\n' > "$TMP/tasks/doing/45-old.md"
body="$(. "$TMP/sprintbias-sync.sh" && issue_body "$TMP/tasks/doing/45-old.md" 45 doing)"
check "a heading with a trailing space still reads" "$(section_of "$body" Problem)" "Old layout."
check "an older task's Success criteria fill Done when" "$(section_of "$body" 'Done when')" "- [ ] old one"
# guards: a "## " line inside a code fence ended Problem and left the fence open,
# so GitHub drew the rest of the issue, Done when included, as code
printf '# Task 46: a\n\n## Problem\n\nRun:\n```\n## not a heading\n<!-- literal -->\n```\n\n## Done when (automated)\n\n- [ ] fenced\n' > "$TMP/tasks/doing/46-fence.md"
body="$(. "$TMP/sprintbias-sync.sh" && issue_body "$TMP/tasks/doing/46-fence.md" 46 doing)"
check "a ## line inside a code fence stays in Problem" \
    "$(printf '%s\n' "$body" | sed -n '/^## Problem$/,/^## Done when$/p' | sed '1d;$d' | sed '/^$/d' | tr '\n' '|')" \
    'Run:|```|## not a heading|<!-- literal -->|```|'
check "the fenced task still shows its Done when" "$(printf '%s\n' "$body" | sed -n '/^## Done when$/,$p' | sed 1d)" "- [ ] fenced"
{ printf '# Task 47: a\n\n## Problem\n\n~~~\n'; for i in $(seq 1 30); do echo "line $i"; done; printf '~~~\n\n## Done when (automated)\n\n- [ ] after\n'; } > "$TMP/tasks/doing/47-long.md"
body="$(. "$TMP/sprintbias-sync.sh" && issue_body "$TMP/tasks/doing/47-long.md" 47 doing)"
check "a fence cut at 20 lines is closed with its own marker" \
    "$(printf '%s\n' "$body" | sed -n '/^## Problem$/,/^## Done when$/p' | grep -c '^~~~$')|$(printf '%s\n' "$body" | sed -n '/^## Done when$/,$p' | sed 1d)" \
    "2|- [ ] after"

# ── 7. Project board status ───────────────────────────────────────────
echo "=== Project board: callers, secret name ==="
f="$ROOT/src/.github/workflows/sync-tasks-to-issues.yml"
check "the task-sync caller passes vars.PROJECT_NUMBER" \
    "$(grep -c '^      project_number: \${{ vars.PROJECT_NUMBER }}$' "$f")" "1"
check "the task-sync caller keeps secrets: inherit" "$(grep -c '^    secrets: inherit$' "$f")" "1"
check "the Projects step runs whenever project_number is set" \
    "$(grep -A4 -- '- name: GitHub Projects integration' "$REUSABLE" | grep -c "if: steps.files.outputs.count != '0' && inputs.project_number != ''")" "1"
check "the Projects step reads secrets.GH_PROJECT_TOKEN" \
    "$(grep -c 'GH_PROJECT_TOKEN: \${{ secrets.GH_PROJECT_TOKEN }}' "$REUSABLE")" "1"
check "the label workflow reads secrets.GH_PROJECT_TOKEN" \
    "$(grep -c 'GH_TOKEN: \${{ secrets.GH_PROJECT_TOKEN }}' "$ROOT/.github/workflows/sync-status-to-label-reusable.yml")" "1"
for f in "$REUSABLE" "$ROOT/.github/workflows/sync-status-to-label-reusable.yml"; do
    check "$(basename "$f") declares the GH_PROJECT_TOKEN secret" \
        "$(sed -n '/^    secrets:/,/^[a-z]/p' "$f" | grep -c '^      GH_PROJECT_TOKEN:$')" "1"
done
for f in "$ROOT"/src/.github/workflows/sync-status-to-label.yml "$ROOT"/.github/workflows/sync-status-to-label.yml; do
    check "$(basename "$f") passes GH_PROJECT_TOKEN by name" \
        "$(grep -c '^      GH_PROJECT_TOKEN: \${{ secrets.GH_PROJECT_TOKEN }}$' "$f")" "1"
done
check "no workflow or guide names another Projects token secret" \
    "$(grep -inE '(^|[^_a-z])project_token' "$ROOT"/.github/workflows/*.yml "$ROOT"/src/.github/workflows/*.yml \
        "$ROOT"/docs/guides/github-projects-setup.md "$ROOT"/docs/guides/github-label-project-sync.md)" ""
check "the label workflow header says it serves labels people apply" \
    "$(grep -c 'When a person applies a label' "$ROOT/src/.github/workflows/sync-status-to-label.yml")" "1"
check "the Projects step runs after the issue and label steps" \
    "$(grep -nE -- '- name: (Sync tasks|Reconcile issues with filesystem|GitHub Projects integration)$' "$REUSABLE" | sed 's/.*name: //' | tr '\n' '|')" \
    "Sync tasks|Reconcile issues with filesystem|GitHub Projects integration|"

echo "=== Project board: the step against a fake gh ==="
mkdir -p "$TMP/bin" "$TMP/repo/docs/tasks/doing" "$TMP/repo/docs/tasks/review"
cat > "$TMP/bin/gh" <<'GH'
#!/bin/bash
# Fake gh: logs each call with its token, answers from FAKE_* settings.
printf '%s|%s\n' "${GH_TOKEN:-}" "$(printf '%s ' "$@" | tr '\n' ' ')" >> "$FAKE_LOG"
case "$1 $2" in
  "issue list") printf '42\tI_42\n43\tI_43\n'; exit 0 ;;
  "api graphql") ;;
  *) echo "fake gh: unexpected $*" >&2; exit 2 ;;
esac
q="$*"
project='{"id":"P_1","field":{"id":"F_1","options":[{"id":"O_doing","name":"doing"},{"id":"O_review","name":"review"}]}}'
case "$q" in
  *"user(login"*|*"organization(login"*)
    kind=user; case "$q" in *"organization(login"*) kind=organization ;; esac
    if [ "$kind" = "$FAKE_OWNER" ]; then
      printf '{"data":{"%s":{"projectV2":%s}}}\n' "$kind" "$project"
    else
      label=User; [ "$kind" = organization ] && label=Organization
      printf '{"data":{"%s":null},"errors":[{"type":"NOT_FOUND","message":"Could not resolve to a%s %s with the login of '"'"'acme'"'"'."}]}\n' \
        "$kind" "$([ "$kind" = organization ] && echo 'n')" "$label"
      echo "gh: Could not resolve to a $label with the login of 'acme'." >&2
      exit 1
    fi ;;
  *addProjectV2ItemById*)
    cid="$(printf '%s\n' "$@" | sed -n 's/^cid=//p')"
    echo "ITEM_$cid" ;;
  *updateProjectV2ItemFieldValue*)
    iid="$(printf '%s\n' "$@" | sed -n 's/^iid=//p')"
    if [ "$iid" = "${FAKE_FAIL_ITEM:-}" ]; then echo "gh: Resource not accessible by personal access token" >&2; exit 1; fi
    echo '{"data":{"updateProjectV2ItemFieldValue":{"projectV2Item":{"id":"x"}}}}' ;;
esac
GH
chmod +x "$TMP/bin/gh"
touch "$TMP/repo/docs/tasks/doing/42-a.md" "$TMP/repo/docs/tasks/review/43-b.md"
printf 'docs/tasks/doing/42-a.md\ndocs/tasks/review/43-b.md\ndocs/tasks/done/44-gone.md\n' > "$TMP/files.txt"
board="$(step_run "$REUSABLE" "GitHub Projects integration")"
board="${board//\/tmp\/task_files.txt/$TMP/files.txt}"
folders="$(sed -n 's/^ *STATUS_FOLDERS: *//p' "$REUSABLE")"
# run_board OWNER TOKEN — run the step; output in $out, exit code in $rc, gh log in $TMP/gh.log
run_board() {
    : > "$TMP/gh.log"; rc=0
    out="$(cd "$TMP/repo" && PATH="$TMP/bin:$PATH" FAKE_LOG="$TMP/gh.log" FAKE_OWNER="$1" \
        GH_PROJECT_TOKEN="$2" REPO_TOKEN=repo-token PROJECT_NUM=3 PROJECT_OWNER=acme \
        STATUS_FOLDERS="$folders" bash -c "$board" 2>&1)" || rc=$?
}
# set_calls — "item=option" for each Status mutation, in order
set_calls() {
    grep updateProjectV2ItemFieldValue "$TMP/gh.log" | sed -E 's/.*iid=([^ ]+).*oid=([^ ]+).*/\1=\2/' | tr '\n' ' '
}

run_board user board-token
check "user-owned project: the step exits 0" "$rc" "0"
check "user-owned project: each moved task gets its folder's Status" "$(set_calls)" "ITEM_I_42=O_doing ITEM_I_43=O_review "
check "user-owned project: graphql calls carry GH_PROJECT_TOKEN" \
    "$(grep 'api graphql' "$TMP/gh.log" | grep -vc '^board-token|')" "0"
check "user-owned project: the issue listing carries the repo token" \
    "$(grep -c '^repo-token|issue list' "$TMP/gh.log")" "1"
check "user-owned project: the log counts both tasks" "$(printf '%s\n' "$out" | grep -c 'Board Status set for 2 task(s)')" "1"
check "user-owned project: no warning" "$(printf '%s\n' "$out" | grep -c '::warning::')" "0"

run_board organization board-token
check "organization-owned project: the step exits 0" "$rc" "0"
check "organization-owned project: each moved task gets its folder's Status" "$(set_calls)" "ITEM_I_42=O_doing ITEM_I_43=O_review "
check "organization-owned project: asks user, then organization" \
    "$(grep -oE '(user|organization)\(login' "$TMP/gh.log" | tr '\n' ' ')" "user(login organization(login "
check "organization-owned project: no warning" "$(printf '%s\n' "$out" | grep -c '::warning::')" "0"

run_board user ""
check "no token: the step exits 0" "$rc" "0"
check "no token: one plain line naming GH_PROJECT_TOKEN" \
    "$(printf '%s\n' "$out" | grep -c .)|$(printf '%s\n' "$out" | grep -c '^::warning::.*GH_PROJECT_TOKEN')" "1|1"
check "no token: gh is never called" "$(grep -c . "$TMP/gh.log")" "0"

FAKE_FAIL_ITEM=ITEM_I_43 run_board user board-token
check "a failed Status mutation: the step still exits 0" "$rc" "0"
check "a failed Status mutation: one warning names the task" \
    "$(printf '%s\n' "$out" | grep -c '^::warning::Task 43: setting Status to "review" failed: gh: Resource not accessible')" "1"
check "a failed Status mutation: the other task is still set" \
    "$(printf '%s\n' "$out" | grep -c 'Board Status set for 1 task(s)')" "1"

run_board nobody board-token
check "project not found: one warning, exit 0" \
    "$rc|$(printf '%s\n' "$out" | grep -c '^::warning::Project 3 of acme not found')" "0|1"

# guards: the label workflow asks user and organization in one query, which
# always errors on the kind the owner is not; both owner kinds still resolve
echo "=== label workflow: user and organization owners ==="
mkdir -p "$TMP/lbin"
cat > "$TMP/lbin/gh" <<'GH'
#!/bin/bash
printf '%s\n' "$*" >> "$FAKE_LOG"
case "$1 $2" in "issue view") echo I_42; exit 0 ;; "issue edit") exit 0 ;; esac
p='{"id":"P_1","field":{"id":"F_1","options":[{"id":"O_doing","name":"doing"}]}}'
case "$*" in
  *"organization(login"*)
    if [ "$FAKE_OWNER" = user ]; then u="{\"projectV2\":$p}" o=null; else u=null o="{\"projectV2\":$p}"; fi
    printf '{"data":{"user":%s,"organization":%s},"errors":[{"type":"NOT_FOUND"}]}\n' "$u" "$o"
    echo "gh: Could not resolve to an owner with the login of 'acme'." >&2; exit 1 ;;
  *addProjectV2ItemById*) echo ITEM_1 ;;
  *updateProjectV2ItemFieldValue*) echo '{}' ;;
esac
GH
chmod +x "$TMP/lbin/gh"
label_step="$(step_run "$ROOT/.github/workflows/sync-status-to-label-reusable.yml" "Sync label to project status")"
for owner in user organization; do
    : > "$TMP/lgh.log"; rc=0
    out="$(PATH="$TMP/lbin:$PATH" FAKE_LOG="$TMP/lgh.log" FAKE_OWNER="$owner" GH_TOKEN=t PROJECT_NUM=3 \
        PROJECT_OWNER=acme LABEL_NAME=doing ISSUE_NUM=5 REPO=a/b bash -c "$label_step" 2>&1)" || rc=$?
    check "label workflow, $owner-owned project: sets the Status" \
        "$rc|$(grep -c 'oid=O_doing' "$TMP/lgh.log")|$(printf '%s\n' "$out" | grep -c "Updated issue #5")" "0|1|1"
done

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
