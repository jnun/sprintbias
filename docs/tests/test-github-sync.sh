#!/bin/bash
# Test: the GitHub task-sync workflows match the installed project layout.
#
# Covers:
#   1. The reusable task sync defaults state_file to docs/sprintbias.state.
#   2. The task-sync caller triggers on docs/tasks/**/*.md only, its job runs
#      only on the repository's default branch, and its comments name
#      docs/sprintbias.state.
#   3. Each caller in src/.github/workflows/ matches its repo-root
#      .github/workflows/ copy byte for byte.
#   4. The reusable workflow's "Validate structure" step, run with its default
#      inputs against a fresh ./setup.sh install, passes.
#   5. The status set is the lifecycle folders (backlog next doing review
#      done, plus unknown), held once in STATUS_FOLDERS.
#   6. The shared issue_body helper, run on a task built from the template,
#      carries its Problem text and Done when checklist without sb:hint
#      comments; a task with no Done when section reads "No criteria".
#   7. Project board: the callers pass PROJECT_NUMBER, one secret name
#      (GH_PROJECT_TOKEN) runs through workflows and guides, and the
#      "GitHub Projects integration" step, run against a fake gh, reads the
#      board's cards through every page and brings every task's card to its
#      folder for a user or an organization owner (one query asks both),
#      reusing the sync step's issue list when that step created none: a card
#      already right gets no write, a card in the wrong column is set, an
#      issue not on the board is added and set, a title-case Done option
#      serves done/, a re-run writes nothing; it logs one line naming
#      GH_PROJECT_TOKEN when the token is missing, warns per task when a
#      mutation fails, and stops at its budget.
#   8. Hand-edit and earlier-version forms: CRLF task files, a heading with a
#      trailing space, ## Success criteria from the earlier template, a ## line
#      inside a code fence, a fence cut by the 20-line cap.
#   9. Setup labels and the sync step run against the fake gh: labels and
#      issues are read through every page, a failed listing stops the step
#      with one error line and no create, a failed create warns naming its
#      task and the run goes on and counts it, a title-less task file is
#      skipped with one warning, and issues match by the tag line (a renamed
#      issue keeps its task and board card; a tag quoted in prose claims
#      nothing; an untagged issue matches by title).
#  10. Every run syncs every task: an issue that matches its file gets no
#      write, a drifted title, body, label or state is fixed with no push
#      diff read, writes stop at the run budget and report what is left,
#      force_sync_all callers still run, and the Projects step and Summary
#      read the sync step's task list and counts.
#  10a. A task ID held by two or more files (in one folder or several) warns
#      once per ID naming every file and validate --fix, gets no issue write,
#      create, close or board card, and a re-run warns again; others sync.
#  11. The label workflow: only its sync job holds the per-issue group; the
#      folder check matches any letter case and skips green with one notice
#      when docs/tasks or PROJECT_NUMBER is missing, and with one warning when
#      GH_PROJECT_TOKEN is missing (checked last); a missing board option is
#      added through updateProjectV2Field with every existing option kept by
#      id; access errors name the token; labels come off only after the
#      Status is set, in one edit for those present, and a failed edit warns
#      naming them and stays green; the summary reads
#      updated, skipped (why) or failed.
#
# Offline: reads the workflow YAML with grep/python3 and installs into a
# mktemp folder; a fake gh on PATH stands in for GitHub. No GitHub call, no AI.

set -uo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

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

# ── 2. caller triggers and comments ───────────────────────────────────
echo "=== caller triggers on docs/tasks only ==="
paths="$(sed -n '/^    paths:/,/^  workflow_dispatch:/p' "$CALLER" | grep -E "^\s+- '" | tr -d " '-")"
check "push paths are exactly docs/tasks/**/*.md" "$paths" "docs/tasks/**/*.md"
# guards: a branches: [main] filter kept a master or trunk project from syncing
check "the push trigger names no branch" "$(grep -c '^    branches:' "$CALLER")" "0"
check "the sync job runs only on the default branch, read from the event" \
    "$(sed -n '/^  sync:/,/^    uses:/p' "$CALLER" | grep -c '^    if: github.ref_name == github.event.repository.default_branch$')" "1"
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
# Installed the way a release ships it (sb_release_src carries the release
# manifest), so an unreleased src/ here still installs.
. "$ROOT/docs/tests/lib-release-src.sh"; sb_release_src "$TMP/rel"
rc=0; bash "$TMP/rel/setup.sh" "$TMP/proj" </dev/null >"$TMP/setup.log" 2>&1 || rc=$?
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
check "no step hardcodes the folder list" \
    "$(grep -cE 'backlog[ |]next[ |]doing' "$REUSABLE")" "1"
for step in "Write helpers" "Setup labels" "Sync issues with task files" "GitHub Projects integration" "Summary"; do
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
python3 -I - "$SB_SRC/docs/tasks/.TEMPLATE-task.md" "$task" <<'PY2'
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
# `secrets: inherit` reaches only a reusable workflow in the caller's own
# organization; installed projects call jnun/sprintbias, so the token goes by name.
check "the task-sync caller passes GH_PROJECT_TOKEN by name" \
    "$(grep -c '^      GH_PROJECT_TOKEN: \${{ secrets.GH_PROJECT_TOKEN }}$' "$f")|$(grep -c '^    secrets: inherit$' "$f")" "1|0"
check "the Projects step runs whenever project_number is set" \
    "$(grep -A4 -- '- name: GitHub Projects integration' "$REUSABLE" | grep -c "if: inputs.project_number != ''$")" "1"
check "the Projects step reads secrets.GH_PROJECT_TOKEN" \
    "$(grep -c 'GH_PROJECT_TOKEN: \${{ secrets.GH_PROJECT_TOKEN }}' "$REUSABLE")" "1"
check "the label workflow reads secrets.GH_PROJECT_TOKEN, then the older project_token" \
    "$(grep -c 'GH_TOKEN: \${{ secrets.GH_PROJECT_TOKEN || secrets.project_token }}' "$ROOT/.github/workflows/sync-status-to-label-reusable.yml")" "1"
# Callers installed before the release pin reach @main; a caller from before
# GH_PROJECT_TOKEN passes project_token, so the workflow keeps declaring it and
# requires neither name (a required secret the caller omits fails the run).
check "the label workflow still accepts an installed caller's project_token" \
    "$(sed -n '/^    secrets:/,/^[a-z]/p' "$ROOT/.github/workflows/sync-status-to-label-reusable.yml" | grep -c '^      project_token:$')|$(sed -n '/^    secrets:/,/^[a-z]/p' "$ROOT/.github/workflows/sync-status-to-label-reusable.yml" | grep -c 'required: true')" "1|0"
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
        "$ROOT"/docs/guides/github-projects-setup.md "$ROOT"/docs/guides/github-label-project-sync.md \
        | grep -v '^[^:]*sync-status-to-label-reusable.yml:')" ""
check "the label workflow header says it serves labels people apply" \
    "$(grep -c 'When a person applies a label' "$ROOT/src/.github/workflows/sync-status-to-label.yml")" "1"
check "the Projects step and Summary run after the sync step" \
    "$(grep -nE -- '- name: (Sync issues with task files|GitHub Projects integration|Summary)$' "$REUSABLE" | sed 's/.*name: //' | tr '\n' '|')" \
    "Sync issues with task files|GitHub Projects integration|Summary|"

echo "=== Project board: the step against a fake gh ==="
mkdir -p "$TMP/bin" "$TMP/repo/docs/tasks/doing" "$TMP/repo/docs/tasks/review" "$TMP/t" "$TMP/rt"
cat > "$TMP/bin/gh" <<'GH'
#!/bin/bash
# Fake gh: logs each call with its token, answers from FAKE_* settings.
# FAKE_ISSUES and FAKE_LABELS hold one page (a JSON array) per line; only
# --paginate reads past the first page, as the real gh does.
printf '%s|%s\n' "${GH_TOKEN:-}" "$(printf '%s ' "$@" | tr '\n' ' ')" >> "$FAKE_LOG"
pages() { case " $* " in *" --paginate "*) cat "$PAGES" ;; *) head -1 "$PAGES" ;; esac; }
case "$1 $2" in
  "api graphql") ;;
  "api --paginate"|"api repos/"*)
    case "$*" in
      *issues*) [ -z "${FAKE_FAIL_LIST:-}" ] || { echo "gh: HTTP 502: Bad Gateway" >&2; exit 1; }; PAGES="$FAKE_ISSUES" ;;
      *labels*) [ -z "${FAKE_FAIL_LIST:-}" ] || { echo "gh: HTTP 502: Bad Gateway" >&2; exit 1; }; PAGES="$FAKE_LABELS" ;;
    esac
    pages "$@"; exit 0 ;;
  "label create")
    case " ${FAKE_LABEL_RACE:-} " in *" $3 "*) echo "label with name \"$3\" already exists; use \`--force\` to update" >&2; exit 1 ;; esac
    exit 0 ;;
  "issue create")
    title="$(printf '%s\n' "$@" | sed -n '/^--title$/{n;p;}')"
    case "$title" in "${FAKE_FAIL_CREATE:-none}"*) echo "gh: HTTP 500: Internal Server Error" >&2; exit 1 ;; esac
    n=$(( $(cat "$FAKE_LOG.n" 2>/dev/null || echo 3000) + 1 )); echo "$n" > "$FAKE_LOG.n"
    echo "https://github.com/a/b/issues/$n"; exit 0 ;;
  "issue edit"|"issue close"|"issue reopen") exit 0 ;;
  *) echo "fake gh: unexpected $*" >&2; exit 2 ;;
esac
q="$*"
# A default board's columns are title case; next/ has no option here.
project='{"id":"P_1","field":{"id":"F_1","options":[{"id":"O_backlog","name":"backlog"},{"id":"O_doing","name":"doing"},{"id":"O_review","name":"Review"},{"id":"O_Done","name":"Done"}]}}'
case "$q" in
  *"items(first"*)
    [ -z "${FAKE_FAIL_ITEMS:-}" ] || { echo "gh: HTTP 502: Bad Gateway" >&2; exit 1; }
    PAGES="$FAKE_ITEMS"; pages "$@" ;;
  *"user(login"*)
    # One query asks both owner kinds: GitHub answers NOT_FOUND for the kind
    # the owner is not, exits 1, and still returns the other's data.
    u=null o=null
    case "$FAKE_OWNER" in user) u="{\"projectV2\":$project}" ;; organization) o="{\"projectV2\":$project}" ;; esac
    printf '{"data":{"user":%s,"organization":%s},"errors":[{"type":"NOT_FOUND"}]}\n' "$u" "$o"
    echo "gh: Could not resolve to a User with the login of 'acme'." >&2
    exit 1 ;;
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
# issue_pages OUT FILLER JSON — GitHub's issue listing as pages of 100: FILLER
# non-task issues (one a pull request) first, then the JSON list of
# {number, title, body, state, labels} issues; node ids read I_<number>.
issue_pages() {
    python3 -I - "$@" <<'PY2'
import json, sys
out, filler, extra = sys.argv[1], int(sys.argv[2]), json.loads(sys.argv[3])
items = [{"number": 10000 + i, "node_id": "I_%d" % (10000 + i), "title": "Chore %d" % i,
          "body": "nothing", "state": "open", "labels": []} for i in range(filler)]
if items: items[0]["pull_request"] = {"url": "x"}
for e in extra:
    items.append({"number": e["number"], "node_id": "I_%d" % e["number"], "title": e["title"],
                  "body": e.get("body"), "state": e.get("state", "open"),
                  "labels": [{"name": n} for n in e.get("labels", [])]})
with open(out, "w") as f:
    for i in range(0, max(len(items), 1), 100):
        f.write(json.dumps(items[i:i + 100]) + "\n")
PY2
}
issue_pages "$TMP/board-issues.jsonl" 0 '[
  {"number": 42, "title": "A person renamed this", "body": "<!-- SprintBias-task-id: 42 -->\n| Field | Value |"},
  {"number": 43, "title": "Task 43: b", "body": "made before the tag"},
  {"number": 44, "title": "Task 44: c", "body": "<!-- SprintBias-task-id: 44 -->", "state": "closed"},
  {"number": 45, "title": "Task 45: d", "body": "<!-- SprintBias-task-id: 45 -->"},
  {"number": 47, "title": "Task 47: f", "body": "<!-- SprintBias-task-id: 47 -->"}]'
RUNNER_TEMP="$TMP/rt" bash -c "$(step_run "$REUSABLE" "Write helpers")"
# The sync step's task list: every task file (46 has no issue yet).
printf '42\tdoing\tdocs/tasks/doing/42-a.md\n43\treview\tdocs/tasks/review/43-b.md\n44\tdone\tdocs/tasks/done/44-c.md\n45\tnext\tdocs/tasks/next/45-d.md\n46\tbacklog\tdocs/tasks/backlog/46-e.md\n47\tbacklog\tdocs/tasks/backlog/47-f.md\n' > "$TMP/t/fs.tsv"
# item_pages OUT JSON... — the board's cards, one page per JSON argument, each
# a list of [card id, issue node id or "", option id or null].
item_pages() {
    local out="$1"; shift; : > "$out"
    for page in "$@"; do
        jq -c '{data: {node: {items: {pageInfo: {hasNextPage: true, endCursor: "c"},
            nodes: [.[] | {id: .[0], content: (if .[1] == "" then {} else {id: .[1]} end),
                           fieldValueByName: (if .[2] == null then null else {optionId: .[2]} end)}]}}}}' <<<"$page" >> "$out"
    done
}
# Page 1: a draft, task 43 already right, 47 with no Status, another repo's
# issue; page 2: task 42 in the wrong column. Task 44 has no card.
item_pages "$TMP/items.jsonl" '[["DRAFT","",null],["ITEM_43","I_43","O_review"],["ITEM_47","I_47",null],["ITEM_X","I_999","O_doing"]]' \
    '[["ITEM_42","I_42","O_review"]]'
# The same board once converged.
item_pages "$TMP/items-done.jsonl" '[["ITEM_43","I_43","O_review"],["ITEM_47","I_47","O_backlog"],["ITEM_I_44","I_44","O_Done"]]' \
    '[["ITEM_42","I_42","O_doing"]]'
board="$(step_run "$REUSABLE" "GitHub Projects integration")"
board="${board//\/tmp\//$TMP/t/}"
folders="$(sed -n 's/^ *STATUS_FOLDERS: *//p' "$REUSABLE")"
# run_board OWNER TOKEN [VAR=value...] — run the step; output in $out, exit code in $rc, gh log in $TMP/gh.log
run_board() {
    local owner="$1" token="$2"; shift 2
    : > "$TMP/gh.log"; rc=0
    out="$(cd "$TMP/repo" && env PATH="$TMP/bin:$PATH" FAKE_LOG="$TMP/gh.log" FAKE_OWNER="$owner" \
        FAKE_ISSUES="$TMP/board-issues.jsonl" FAKE_ITEMS="$TMP/items.jsonl" RUNNER_TEMP="$TMP/rt" GITHUB_REPOSITORY=a/b \
        GH_PROJECT_TOKEN="$token" REPO_TOKEN=repo-token PROJECT_NUM=3 PROJECT_OWNER=acme SYNC_PACE=0 \
        STATUS_FOLDERS="$folders" "$@" bash -c "$board" 2>&1)" || rc=$?
}
# set_calls — "item=option" for each Status mutation, in order
set_calls() {
    grep updateProjectV2ItemFieldValue "$TMP/gh.log" | sed -E 's/.*iid=([^ ]+).*oid=([^ ]+).*/\1=\2/' | tr '\n' ' '
}
warnings() { printf '%s\n' "$out" | grep '^::warning::' | tr '\n' '|'; }
NEXT_WARN='::warning::The Project has no Status option named "next", so its tasks'"'"' cards were not set.|'

# guards: the step set Status only for the files one push changed, so a card
# missed by a cancelled run, or for an issue Reconcile created, stayed put
run_board user board-token
check "user-owned project: the step exits 0" "$rc" "0"
check "every task's card is brought to its folder, only where it differs" \
    "$(set_calls)" "ITEM_42=O_doing ITEM_I_44=O_Done ITEM_47=O_backlog "
check "an issue missing from the board is added, then set" \
    "$(grep addProjectV2ItemById "$TMP/gh.log" | sed -n 's/.*cid=\([^ ]*\).*/\1/p' | tr '\n' ' ')" "I_44 "
# guards: select(.name == $n) missed a default board's title-case Done column
check "Status options match the folder in any letter case (Done serves done/)" \
    "$(set_calls | grep -c 'O_Done')|$(grep -c 'oid=O_review' "$TMP/gh.log")" "1|0"
check "the board's cards are read through every page in one listing" \
    "$(grep 'items(first' "$TMP/gh.log" | grep -c -- '--paginate')|$(grep -c 'items(first' "$TMP/gh.log")" "1|1"
check "user-owned project: graphql calls carry GH_PROJECT_TOKEN" \
    "$(grep 'api graphql' "$TMP/gh.log" | grep -vc '^board-token|')" "0"
check "the issue listing runs in this step, after the sync step's creates" \
    "$(grep -c '^repo-token|api --paginate repos/a/b/issues' "$TMP/gh.log")" "1"
check "the log counts set, added, unchanged and issueless cards" \
    "$(printf '%s\n' "$out" | grep -c '^Board: set=3 added=1 unchanged=1 no_issue=1 left=0$')" "1"
check "a folder with no board option warns once" "$(warnings)" "$NEXT_WARN"
# guards: a person renaming an issue lost its board card (the step matched titles)
check "a renamed issue keeps its board card through the tag line" \
    "$(set_calls | grep -c 'ITEM_42=O_doing')" "1"

# guards: the step listed every issue with its body a second time after a
# sync step that created none
cp "$TMP/t/board_issues.json" "$TMP/t/issues.json"
run_board user board-token CREATED=0
check "with no issue created this run, the sync step's list serves and no listing runs" \
    "$rc|$(grep -c 'issues' "$TMP/gh.log")|$(set_calls)" "0|0|ITEM_42=O_doing ITEM_I_44=O_Done ITEM_47=O_backlog "
rm -f "$TMP/t/issues.json"

run_board user board-token FAKE_ITEMS="$TMP/items-done.jsonl"
check "a re-run on a converged board writes nothing" \
    "$rc|$(grep -cE 'addProjectV2ItemById|updateProjectV2ItemFieldValue' "$TMP/gh.log")|$(printf '%s\n' "$out" | grep -c '^Board: set=0 added=0 unchanged=4 no_issue=1 left=0$')" "0|0|1"

run_board organization board-token
check "organization-owned project: the step exits 0" "$rc" "0"
check "organization-owned project: each task gets its folder's Status" "$(set_calls)" "ITEM_42=O_doing ITEM_I_44=O_Done ITEM_47=O_backlog "
# guards: asking each owner kind alone spent a second query on every organization
check "organization-owned project: one query asks both owner kinds" \
    "$(grep -c 'user(login' "$TMP/gh.log")|$(grep 'user(login' "$TMP/gh.log" | grep -c 'organization(login')" "1|1"
check "organization-owned project: only the missing-option warning" "$(warnings)" "$NEXT_WARN"

run_board user ""
check "no token: the step exits 0" "$rc" "0"
check "no token: one plain line naming GH_PROJECT_TOKEN" \
    "$(printf '%s\n' "$out" | grep -c .)|$(printf '%s\n' "$out" | grep -c '^::warning::.*GH_PROJECT_TOKEN')" "1|1"
check "no token: gh is never called" "$(grep -c . "$TMP/gh.log")" "0"

run_board user board-token FAKE_FAIL_ITEM=ITEM_47
check "a failed Status mutation: the step still exits 0" "$rc" "0"
check "a failed Status mutation: one warning names the task" \
    "$(printf '%s\n' "$out" | grep -c '^::warning::Task 47: setting Status to "backlog" failed: gh: Resource not accessible')" "1"
check "a failed Status mutation: the other tasks are still set" \
    "$(printf '%s\n' "$out" | grep -c '^Board: set=2 ')" "1"

run_board nobody board-token
check "project not found: one warning, exit 0" \
    "$rc|$(printf '%s\n' "$out" | grep -c '^::warning::Project 3 of acme not found')" "0|1"

cp "$TMP/t/fs.tsv" "$TMP/fs.keep"; : > "$TMP/t/fs.tsv"
run_board user board-token
check "no task files: the board step exits 0 with no gh call" \
    "$rc|$(grep -c . "$TMP/gh.log")" "0|0"
cp "$TMP/fs.keep" "$TMP/t/fs.tsv"

run_board user board-token FAKE_FAIL_LIST=1
check "a failed issue listing: the board warns once and exits 0" \
    "$rc|$(printf '%s\n' "$out" | grep -c '^::warning::Could not list issues for the Project board: gh: HTTP 502')|$(grep -c addProjectV2ItemById "$TMP/gh.log")" "0|1|0"

# guards: an unread board would add every card again and write every Status
run_board user board-token FAKE_FAIL_ITEMS=1
check "a failed card listing: the board warns once, writes nothing, exits 0" \
    "$rc|$(printf '%s\n' "$out" | grep -c "^::warning::Could not list the Project's cards, so the board is unchanged: gh: HTTP 502")|$(grep -cE 'addProjectV2ItemById|updateProjectV2ItemFieldValue' "$TMP/gh.log")" "0|1|0"

# guards: a first board sync on hundreds of tasks ran past the job timeout
run_board user board-token BOARD_BUDGET=0
check "a spent board budget writes nothing and reports the cards left" \
    "$rc|$(grep -cE 'addProjectV2ItemById|updateProjectV2ItemFieldValue' "$TMP/gh.log")|$(printf '%s\n' "$out" | grep -c '^::warning::Stopped after 0s with 6 card(s) left; the next run sets them.$')" "0|0|1"

# ── 9. issue and label steps against the fake gh ─────────────────────
echo "=== Setup labels and the sync step against a fake gh ==="
# run_step STEP [VAR=value...] — run a step in $TMP/repo with /tmp moved into
# $TMP/t; output in $out, exit code in $rc, gh log in $TMP/gh.log
run_step() {
    local s="$1"; shift
    local body; body="$(step_run "$REUSABLE" "$s")"; body="${body//\/tmp\//$TMP/t/}"
    : > "$TMP/gh.log"; : > "$TMP/t/output"; rc=0
    out="$(cd "$TMP/repo" && env PATH="$TMP/bin:$PATH" FAKE_LOG="$TMP/gh.log" RUNNER_TEMP="$TMP/rt" \
        GITHUB_REPOSITORY=a/b GITHUB_OUTPUT="$TMP/t/output" GH_TOKEN=repo-token TASKS_PATH=docs/tasks \
        SYNC_PACE=0 STATUS_FOLDERS="$folders" FAKE_ISSUES="$TMP/issues.jsonl" FAKE_LABELS="$TMP/labels.jsonl" "$@" \
        bash -c "$body" 2>&1)" || rc=$?
}
creates() { sed -n 's/.*|issue create --title \(Task [0-9]*\):.*/\1/p' "$TMP/gh.log" | tr '\n' ','; }

# guards: gh label list reads 30 labels, so a status label past 30 read as
# missing and its create stopped the job
python3 -I -c '
import json
names = ["area-%02d" % i for i in range(40)] + ["backlog", "next", "doing", "review"]
for i in range(0, len(names), 30): print(json.dumps([{"name": n} for n in names[i:i + 30]]))' > "$TMP/labels.jsonl"
run_step "Setup labels" FAKE_LABEL_RACE=done
check "Setup labels reads every page and creates only the missing labels" \
    "$rc|$(grep -c 'api --paginate repos/a/b/labels' "$TMP/gh.log")|$(sed -n 's/.*|label create \([a-z]*\) .*/\1/p' "$TMP/gh.log" | tr '\n' ',')" \
    "0|1|done,unknown,"
check "a label that already exists on create counts as present" \
    "$(printf '%s\n' "$out" | grep -c '^Label already present: done$')|$(printf '%s\n' "$out" | grep -c '::')" "1|0"
run_step "Setup labels" FAKE_FAIL_LIST=1
check "a failed label listing: one error line, no label created" \
    "$rc|$(printf '%s\n' "$out" | grep -c .)|$(printf '%s\n' "$out" | grep -c '^::error::Could not list labels')|$(grep -c 'label create' "$TMP/gh.log")" "1|1|1|0"

# The board as a large repo has it: 1200 other issues first, so the task issues
# sit on page 13, past any fixed 1000 limit.
rm -rf "$TMP/repo/docs/tasks"; mkdir -p "$TMP/repo/docs/tasks/"{backlog,next,doing,review,done,blocked}
for spec in doing/7-a next/8-b review/9-c done/11-e backlog/12-f doing/13-g doing/17-h blocked/15-x; do
    id="${spec#*/}"; id="${id%%-*}"
    printf '# Task %s: title %s\n\n## Problem\n\nText.\n' "$id" "$id" > "$TMP/repo/docs/tasks/$spec.md"
done
printf 'No title line.\n\n## Problem\n\nText.\n' > "$TMP/repo/docs/tasks/backlog/10-d.md"
# Issues 2004 and 2017 already match their files (2017 as GitHub stores a body
# edited on the web, with CRLF); 2005-2007 have no file in a status folder.
synced_body() { (cd "$TMP/repo" && . "$TMP/rt/sprintbias-sync.sh" && issue_body "docs/tasks/doing/$1" "$2" doing); }
issue_pages "$TMP/issues.jsonl" 1200 "$(jq -n --arg b13 "$(synced_body 13-g.md 13)" --arg b17 "$(synced_body 17-h.md 17 | sed 's/$/\r/')" '[
  {"number": 2001, "title": "A person renamed this", "body": "<!-- SprintBias-task-id: 7 -->\n| Field | Value |", "labels": ["next"]},
  {"number": 2002, "title": "Bug: copy of 8", "body": "Quoted: <!-- SprintBias-task-id: 8 --> in prose"},
  {"number": 2003, "title": "Task 9: made before the tag", "body": "no tag here", "state": "closed", "labels": ["review"]},
  {"number": 2004, "title": "Task 13: title 13", "body": $b13, "labels": ["doing", "bug"]},
  {"number": 2005, "title": "Task 14: deleted", "body": "<!-- SprintBias-task-id: 14 -->", "labels": ["next"]},
  {"number": 2006, "title": "Task 15: blocked", "body": "<!-- SprintBias-task-id: 15 -->", "labels": []},
  {"number": 2007, "title": "Task 16: seen", "body": "<!-- SprintBias-task-id: 16 -->", "labels": ["unknown"]},
  {"number": 2017, "title": "Task 17: title 17", "body": $b17, "labels": ["doing"]}]')"

# guards: a failed gh issue list wrote an empty cache, and every task got a new issue
run_step "Sync issues with task files" FAKE_FAIL_LIST=1
check "a failed issue listing stops the sync with one error line and creates nothing" \
    "$rc|$(printf '%s\n' "$out" | grep -c .)|$(printf '%s\n' "$out" | grep -c '^::error::Could not list issues, so nothing was synced: gh: HTTP 502')|$(grep -c 'issue create' "$TMP/gh.log")" "1|1|1|0"

# guards: one failed create ended the step; a title-less file exited under pipefail;
# --limit 1000 counted other issues, so older task issues fell out and were duplicated
run_step "Sync issues with task files" FAKE_FAIL_CREATE="Task 8:"
check "the sync reads every issue page in one listing and finishes after a failed create" \
    "$rc|$(grep -c 'api --paginate' "$TMP/gh.log")" "0|1"
check "the failed create warns once, naming its task" \
    "$(printf '%s\n' "$out" | grep -c '^::warning::Task 8: its issue could not be created: gh: HTTP 500')" "1"
check "only the tasks with no issue are created, the ones after the failure too" "$(creates)" "Task 12,Task 8,Task 11,"
check "the step reports the failure count" \
    "$(printf '%s\n' "$out" | grep -c 'errors=1 left=0$')|$(grep -c '^errors=1$' "$TMP/t/output")" "1|1"
check "a title-less task file is skipped with one warning naming it" \
    "$(printf '%s\n' "$out" | grep -c '::warning.*backlog/10-d.md has no .# Task 10:. title line')|$(grep -c 'Task 10' "$TMP/gh.log")" "1|0"
# guards: a person renaming an issue, or an issue quoting another task's tag
check "a renamed issue gets its title, body and label back in one edit" \
    "$(grep '|issue edit 2001 ' "$TMP/gh.log" | grep -c '^repo-token|issue edit 2001 --title Task 7: title 7 --body <!-- SprintBias-task-id: 7 -->.* --remove-label next --add-label doing $')" "1"
check "an issue quoting a tag in prose claims no task" "$(grep -c ' 2002 ' "$TMP/gh.log")" "0"
check "an untagged issue matches by title and the edit writes its tag" \
    "$(grep -c '|issue edit 2003 --title Task 9: title 9 --body <!-- SprintBias-task-id: 9 -->' "$TMP/gh.log")" "1"
check "the closed review issue reopens" "$(grep -c '|issue reopen 2003' "$TMP/gh.log")" "1"
check "a created done task is closed" "$(grep -cE '\|issue close 30[0-9]+ --reason completed' "$TMP/gh.log")" "1"

echo "=== every run syncs every task ==="
# guards: each run rewrote only the pushed files, so a cancelled run's edits were lost;
# rewriting every issue instead would spend GitHub's write limit for nothing
check "an issue that matches its file gets no write" "$(grep -c ' 2004 ' "$TMP/gh.log")" "0"
check "a body GitHub stored with CRLF still matches" "$(grep -c ' 2017 ' "$TMP/gh.log")" "0"
check "a deleted task's issue is labelled unknown and closed as not planned" \
    "$(grep -c '|issue edit 2005 --remove-label next --add-label unknown $' "$TMP/gh.log")|$(grep -c '|issue close 2005 --comment Task file deleted --reason not planned $' "$TMP/gh.log")" "1|1"
check "a task outside the status folders (blocked/) is labelled unknown and stays open" \
    "$(grep -c '|issue edit 2006 --add-label unknown $' "$TMP/gh.log")|$(grep -c 'issue close 2006' "$TMP/gh.log")" "1|0"
# guards: an issue already labelled unknown skipped the close check, so deleting its file left it open
check "an issue labelled unknown earlier gets no second label and still closes once its file is gone" \
    "$(grep -c '|issue edit 2007 ' "$TMP/gh.log")|$(grep -c '|issue close 2007 --comment Task file deleted --reason not planned $' "$TMP/gh.log")" "0|1"
check "the step reports created, updated, closed, unknown" \
    "$(grep -E '^(created|updated|closed|unknown)=' "$TMP/t/output" | tr '\n' ' ')" "created=2 updated=2 closed=3 unknown=2 "
check "the Projects step reads every task file the sync step listed" \
    "$(cut -f1,2 "$TMP/t/fs.tsv" | tr '\t\n' ':,')" \
    "10:backlog,12:backlog,8:next,13:doing,17:doing,7:doing,9:review,11:done,"

# guards: a first sync on hundreds of tasks wrote past GitHub's rate limit and the 15-minute timeout
run_step "Sync issues with task files" SYNC_BUDGET=0
check "a spent budget writes nothing and leaves every task for the next run" \
    "$rc|$(grep -vc 'api --paginate' "$TMP/gh.log")|$(grep -c '^left=11$' "$TMP/t/output")|$(printf '%s\n' "$out" | grep -c '^::warning::Stopped after 0s of writing with 11 task(s) left; the next run syncs them.$')" \
    "0|0|1|1"
run_step "Sync issues with task files" SYNC_PACE=1 SYNC_BUDGET=2
left="$(sed -n 's/^left=//p' "$TMP/t/output")"
check "writes are paced and stop at the budget, part done and part left" \
    "$rc|$([ "${left:-0}" -gt 0 ] && [ "$left" -lt 11 ] && echo partial)|$([ "$(grep -vc 'api --paginate' "$TMP/gh.log")" -gt 0 ] && echo wrote)" "0|partial|wrote"
run_step "Sync issues with task files"
check "the next run finishes the rest" "$rc|$(grep -c '^left=0$' "$TMP/t/output")" "0|1"

echo "=== a converged issue stays converged on real labels and titles ==="
# Real repos carry labels that share a word with a status (needs-review,
# Ready for review) or a status label in title case (Done, made by hand or by
# the label workflow's users); a hand-edited title keeps trailing spaces.
printf '# Task 18: spaced title  \n\n## Problem\n\nText.\n' > "$TMP/repo/docs/tasks/doing/18-s.md"
body_in() { (cd "$TMP/repo" && . "$TMP/rt/sprintbias-sync.sh" && issue_body "docs/tasks/$1/$2" "$3" "$1"); }
issue_pages "$TMP/issues-real.jsonl" 0 "$(jq -n --arg b13 "$(body_in doing 13-g.md 13)" --arg b9 "$(body_in review 9-c.md 9)" \
    --arg b7 "$(body_in doing 7-a.md 7)" --arg b18 "$(body_in doing 18-s.md 18)" '[
  {"number": 2001, "title": "Task 7: title 7", "body": $b7, "labels": ["Doing", "needs-review"]},
  {"number": 2003, "title": "Task 9: title 9", "body": $b9, "labels": ["needs-review"]},
  {"number": 2004, "title": "Task 13: title 13", "body": $b13, "labels": ["doing", "Ready for review"]},
  {"number": 2018, "title": "Task 18: spaced title", "body": $b18, "labels": ["doing"]}]')"
run_step "Sync issues with task files" FAKE_ISSUES="$TMP/issues-real.jsonl"
# guards: grep -w read needs-review as the review label, so every run re-sent --remove-label review
check "a label sharing a word with a status (needs-review) is not that status" \
    "$(grep -c ' 2004 ' "$TMP/gh.log")" "0"
# guards: a status label in title case (Doing) read as missing, so every run re-added doing
check "a status label in another letter case counts as the status" \
    "$(grep -c ' 2001 ' "$TMP/gh.log")" "0"
check "a review task whose issue has only needs-review gets the review label" \
    "$(grep -c '|issue edit 2003 --add-label review $' "$TMP/gh.log")" "1"
# guards: GitHub trims a title, so a task title with trailing spaces was rewritten every run
check "a task title with trailing spaces matches GitHub's trimmed title" \
    "$(grep -c ' 2018 ' "$TMP/gh.log")" "0"
issue_pages "$TMP/issues-real.jsonl" 0 "$(jq -n --arg b7 "$(body_in doing 7-a.md 7)" '[
  {"number": 2001, "title": "Task 7: title 7", "body": $b7, "labels": ["Review", "needs-review"]}]')"
run_step "Sync issues with task files" FAKE_ISSUES="$TMP/issues-real.jsonl"
check "a stale status label in title case is removed by its own name" \
    "$(grep -c '|issue edit 2001 --remove-label Review --add-label doing $' "$TMP/gh.log")" "1"
rm -f "$TMP/repo/docs/tasks/doing/18-s.md"

echo "=== a title alone never outranks a tag or closes a person's issue ==="
# A person's own issue titled "Task N: ..." carries no tag; every issue the
# sync makes has carried one since the first release.
issue_pages "$TMP/issues-own.jsonl" 0 "$(jq -n --arg b12 "$(body_in backlog 12-f.md 12)" '[
  {"number": 2100, "title": "Task 12: my own older note", "body": "hand written", "labels": ["bug"]},
  {"number": 2101, "title": "Task 12: title 12", "body": $b12, "labels": ["backlog"]},
  {"number": 2102, "title": "Task 99: buy milk", "body": "hand written", "labels": []}]')"
run_step "Sync issues with task files" FAKE_ISSUES="$TMP/issues-own.jsonl"
# guards: oldest-first let an untagged issue claim a task that has its tagged issue, and rewrote it
check "a tagged issue wins over an older issue matched by title" \
    "$(grep -c ' 2100 ' "$TMP/gh.log")|$(grep -c ' 2101 ' "$TMP/gh.log")|$(grep -c 'issue create --title Task 12:' "$TMP/gh.log")" "0|0|0"
# guards: an untagged "Task N:" issue with no file was labelled unknown and closed as "Task file deleted"
check "an untagged issue with no task file is left alone" "$(grep -c ' 2102 ' "$TMP/gh.log")" "0"
cp "$TMP/t/fs.tsv" "$TMP/fs.keep"; printf '12\tbacklog\tdocs/tasks/backlog/12-f.md\n' > "$TMP/t/fs.tsv"
item_pages "$TMP/items-own.jsonl" '[]'
run_board user board-token FAKE_ISSUES="$TMP/issues-own.jsonl" FAKE_ITEMS="$TMP/items-own.jsonl"
check "the board's lookup also prefers the tagged issue" \
    "$rc|$(grep addProjectV2ItemById "$TMP/gh.log" | sed -n 's/.*cid=\([^ ]*\).*/\1/p' | tr '\n' ' ')" "0|I_2101 "
cp "$TMP/fs.keep" "$TMP/t/fs.tsv"

echo "=== a task ID held by two files is warned and left alone ==="
# Task 19 in two folders, task 20 twice in one folder; 19 has an issue in
# the wrong state, 20 has none. Task 12 has no issue and still gets one.
printf '# Task 19: one\n\n## Problem\n\nText.\n' > "$TMP/repo/docs/tasks/doing/19-one.md"
printf '# Task 19: two\n\n## Problem\n\nText.\n' > "$TMP/repo/docs/tasks/done/19-two.md"
printf '# Task 20: p\n\n## Problem\n\nText.\n' > "$TMP/repo/docs/tasks/backlog/20-p.md"
printf '# Task 20: q\n\n## Problem\n\nText.\n' > "$TMP/repo/docs/tasks/backlog/20-q.md"
issue_pages "$TMP/issues-dup.jsonl" 0 '[
  {"number": 2019, "title": "Task 19: one", "body": "<!-- SprintBias-task-id: 19 -->", "labels": ["review"]}]'
dup_warns() { printf '%s\n' "$out" | grep '^::warning::Task [0-9]* is held by more than one file' | sort; }
DUP19='::warning::Task 19 is held by more than one file (docs/tasks/doing/19-one.md, docs/tasks/done/19-two.md), so its issue and board card were left as they are. Run ./sprint.sh validate --fix to give each file its own ID.'
DUP20='::warning::Task 20 is held by more than one file (docs/tasks/backlog/20-p.md, docs/tasks/backlog/20-q.md), so its issue and board card were left as they are. Run ./sprint.sh validate --fix to give each file its own ID.'
for pass in first again; do
    run_step "Sync issues with task files" FAKE_ISSUES="$TMP/issues-dup.jsonl"
    # guards: the file list kept the later folder's file and dropped the other without a word
    check "$pass run: one warning per duplicate ID, naming every file and validate --fix" \
        "$rc|$(dup_warns | tr '\n' '|')" "0|$DUP19|$DUP20|"
    # guards: a dropped ID read as an orphan would close the keeper's issue
    check "$pass run: the duplicate IDs' issue gets no write and no create" \
        "$(grep -c ' 2019 ' "$TMP/gh.log")|$(grep -cE 'issue create --title Task (19|20):' "$TMP/gh.log")" "0|0"
    check "$pass run: the other tasks sync as before" \
        "$(creates | tr ',' '\n' | grep -cE '^Task (7|8|9|11|12|13|17)$')" "7"
    check "$pass run: the Projects step's list leaves out the duplicate IDs" \
        "$(cut -f1 "$TMP/t/fs.tsv" | grep -cE '^(19|20)$')" "0"
done
issue_pages "$TMP/board-dup.jsonl" 0 '[
  {"number": 19, "title": "Task 19: one", "body": "<!-- SprintBias-task-id: 19 -->"},
  {"number": 13, "title": "Task 13: title 13", "body": "<!-- SprintBias-task-id: 13 -->"}]'
item_pages "$TMP/items-dup.jsonl" '[["ITEM_19","I_19","O_review"],["ITEM_13","I_13","O_review"]]'
run_board user board-token FAKE_ISSUES="$TMP/board-dup.jsonl" FAKE_ITEMS="$TMP/items-dup.jsonl"
check "the Projects step sets no card for a duplicate ID and sets the others" \
    "$rc|$(set_calls)" "0|ITEM_13=O_doing "
rm -f "$TMP/repo/docs/tasks/doing/19-one.md" "$TMP/repo/docs/tasks/done/19-two.md" \
    "$TMP/repo/docs/tasks/backlog/20-p.md" "$TMP/repo/docs/tasks/backlog/20-q.md"

echo "=== duplicate IDs: many files, a tree of only duplicates, an orphan beside them ==="
mv "$TMP/repo/docs/tasks" "$TMP/tasks-kept"
mkdir -p "$TMP/repo/docs/tasks/"{backlog,next,doing,review,done,blocked}
printf '# Task 19: a\n\n## Problem\n\nText.\n' > "$TMP/repo/docs/tasks/backlog/19-a.md"
printf '# Task 19: b\n\n## Problem\n\nText.\n' > "$TMP/repo/docs/tasks/doing/19-my task.md"
printf '# Task 19: c\n\n## Problem\n\nText.\n' > "$TMP/repo/docs/tasks/done/19-c.md"
issue_pages "$TMP/issues-dup-only.jsonl" 0 '[
  {"number": 2019, "title": "Task 19: one", "body": "<!-- SprintBias-task-id: 19 -->", "labels": ["review"]},
  {"number": 2021, "title": "Task 21: gone", "body": "<!-- SprintBias-task-id: 21 -->", "labels": ["doing"]}]'
run_step "Sync issues with task files" FAKE_ISSUES="$TMP/issues-dup-only.jsonl"
# guards: three files on one ID (one name with a space) cut to two names, or warned twice
check "three files on one ID: one warning naming all three in folder order" \
    "$rc|$(dup_warns | tr '\n' '|')" \
    "0|::warning::Task 19 is held by more than one file (docs/tasks/backlog/19-a.md, docs/tasks/doing/19-my task.md, docs/tasks/done/19-c.md), so its issue and board card were left as they are. Run ./sprint.sh validate --fix to give each file its own ID.|"
# guards: with no single-file task the file list is empty, and the
# duplicate's issue still gets no write
check "a tree of only duplicates: the duplicate's issue gets no write" \
    "$(grep -c ' 2019 ' "$TMP/gh.log")|$(grep -c 'issue create' "$TMP/gh.log")" "0|0"
# guards: the duplicate list read as issue IDs would hide a real orphan
check "an orphan beside a duplicate is still labelled unknown and closed" \
    "$(grep -c 'issue edit 2021 --remove-label doing --add-label unknown' "$TMP/gh.log")|$(grep -c 'issue close 2021 ' "$TMP/gh.log")" "1|1"
rm -f "$TMP/repo/docs/tasks/"*/19-*.md
run_step "Sync issues with task files" FAKE_ISSUES="$TMP/issues-dup-only.jsonl"
# guards: with the file list and the duplicate list both empty, an NR == FNR
# read takes the issue list for the file list and labels no orphan
check "no task files at all: every task issue is still an orphan" \
    "$rc|$(grep -c 'add-label unknown' "$TMP/gh.log")|$(grep -c 'issue close 20' "$TMP/gh.log")" "0|2|2"
rm -rf "$TMP/repo/docs/tasks"; mv "$TMP/tasks-kept" "$TMP/repo/docs/tasks"

echo "=== a zero-padded file name is the same task id ==="
mv "$TMP/repo/docs/tasks" "$TMP/tasks-kept"
mkdir -p "$TMP/repo/docs/tasks/"{backlog,next,doing,review,done,blocked}
printf '# Task 12: x\n\n## Problem\n\nText.\n' > "$TMP/repo/docs/tasks/backlog/012-x.md"
issue_pages "$TMP/issues-pad.jsonl" 0 '[]'
run_step "Sync issues with task files" FAKE_ISSUES="$TMP/issues-pad.jsonl"
# guards: the file listing kept 012 as text, so the issue read "Task 012" and tag 012
check "012-x.md creates its issue as task 12, title and tag" \
    "$rc|$(grep -c 'issue create --title Task 12: x --body <!-- SprintBias-task-id: 12 -->' "$TMP/gh.log")|$(grep -c 'Task 012' "$TMP/gh.log")|$(cut -f1 "$TMP/t/fs.tsv")" "0|1|0|12"
issue_pages "$TMP/issues-pad.jsonl" 0 '[
  {"number": 2012, "title": "Task 12: x", "body": "<!-- SprintBias-task-id: 12 -->", "labels": ["doing"]},
  {"number": 2013, "title": "Task 13: y", "body": "<!-- SprintBias-task-id: 013 -->", "labels": ["doing"]}]'
printf '# Task 13: y\n\n## Problem\n\nText.\n' > "$TMP/repo/docs/tasks/next/13-y.md"
run_step "Sync issues with task files" FAKE_ISSUES="$TMP/issues-pad.jsonl"
# guards: 012 ≠ 12 read the tagged issue as an orphan and closed it, then made a second one
check "an issue tagged 12 is 012-x.md's issue, and a tag 013 is 13-y.md's: edited, never orphaned or recreated" \
    "$rc|$(grep -c 'issue create' "$TMP/gh.log")|$(grep -c 'add-label unknown' "$TMP/gh.log")|$(grep -c '|issue edit 2012 .*--remove-label doing --add-label backlog' "$TMP/gh.log")|$(grep -c '|issue edit 2013 .*--add-label next' "$TMP/gh.log")" \
    "0|0|0|1|1"
rm -f "$TMP/repo/docs/tasks/next/13-y.md"
printf '# Task 12: y\n\n## Problem\n\nText.\n' > "$TMP/repo/docs/tasks/next/12-y.md"
run_step "Sync issues with task files" FAKE_ISSUES="$TMP/issues-pad.jsonl"
# guards: 012-x.md and 12-y.md synced as two tasks fighting over one issue
check "012-x.md beside 12-y.md: one duplicate warning for 12, the issue left alone" \
    "$rc|$(dup_warns | tr '\n' '|')|$(grep -c ' 2012 ' "$TMP/gh.log")" \
    "0|::warning::Task 12 is held by more than one file (docs/tasks/backlog/012-x.md, docs/tasks/next/12-y.md), so its issue and board card were left as they are. Run ./sprint.sh validate --fix to give each file its own ID.||0"
rm -rf "$TMP/repo/docs/tasks"; mv "$TMP/tasks-kept" "$TMP/repo/docs/tasks"

echo "=== force_sync_all callers, Summary ==="
# guards: installed callers pass force_sync_all; an undeclared input fails their run
check "force_sync_all stays a declared boolean input the caller passes" \
    "$(sed -n '/^      force_sync_all:/,/default:/p' "$REUSABLE" | grep -c 'type: boolean')|$(grep -c "force_sync_all: \${{ github.event.inputs.force_sync_all == 'true' }}" "$CALLER")" "1|1"
missing=""
for id in $(grep -oE 'steps\.[a-z_]+\.' "$REUSABLE" | cut -d. -f2 | sort -u); do
    grep -qE "^ +id: $id$" "$REUSABLE" || missing="$missing $id"
done
check "every step output the workflow reads comes from a step that exists" "$missing" ""
summary="$(step_run "$REUSABLE" "Summary")"
: > "$TMP/t/summary"; rc=0
GITHUB_STEP_SUMMARY="$TMP/t/summary" C=2 U=1 X=1 K=1 E=0 L=3 bash -c "$summary" || rc=$?
check "Summary shows the sync counts in one table and passes with no errors" \
    "$rc|$(grep -cE '^\| (Created \| 2|Updated \| 1|Closed \| 1|Labelled unknown \| 1|Errors \| 0|Left for the next run \| 3) \|$' "$TMP/t/summary")|$(grep -c '^## ' "$TMP/t/summary")" "0|6|1"
rc=0; GITHUB_STEP_SUMMARY="$TMP/t/summary" E=1 bash -c "$summary" || rc=$?
check "Summary fails the run on a sync error" "$rc" "1"
rc=0; GITHUB_STEP_SUMMARY="$TMP/t/summary" bash -c "$summary" || rc=$?
check "Summary passes with no counts (the sync step never ran)" "$rc" "0"

# ── 11. label workflow ────────────────────────────────────────────────
LABEL_WF="$ROOT/.github/workflows/sync-status-to-label-reusable.yml"
echo "=== label workflow: jobs ==="
# guards: a `bug` label added with `doing` cancelled the status run when the
# whole workflow held the per-issue group; only the sync job holds it now
check "only the sync job holds the per-issue concurrency group" \
    "$(grep -c '^concurrency:' "$LABEL_WF")|$(grep -c '^    concurrency:' "$LABEL_WF")|$(sed -n '/^  sync-status:$/,/^  summary:$/p' "$LABEL_WF" | grep -c '^    concurrency:$')|$(sed -n '/^  check-folder:$/,/^  sync-status:$/p' "$LABEL_WF" | grep -c 'concurrency')" \
    "0|1|1|0"
check "the sync job runs only for a label that names a folder" \
    "$(sed -n '/^  sync-status:$/,/^    steps:$/p' "$LABEL_WF" | grep -c "^    if: needs.check-folder.outputs.folder != ''$")" "1"
# guards: labels came off even when the board update failed or was skipped
check "status labels come off only after the board Status is set" \
    "$(grep -A1 -- '- name: Remove conflicting status labels' "$LABEL_WF" | grep -c "if: steps.sync.outputs.outcome == 'updated'$")" "1"

echo "=== label workflow: the folder check ==="
fold_step="$(step_run "$LABEL_WF" "Check the label against the task folders")"
mkdir -p "$TMP/lrepo/docs/tasks/doing" "$TMP/lrepo/docs/tasks/review" "$TMP/lempty"
# fold DIR LABEL PROJECT [HAS_TOKEN] — run the folder check; sets rc, out, $TMP/lout
fold() {
    : > "$TMP/lout"; rc=0
    out="$(cd "$1" && GITHUB_OUTPUT="$TMP/lout" TASKS_PATH=docs/tasks LABEL_NAME="$2" PROJECT_NUM="$3" HAS_TOKEN="${4:-true}" bash -c "$fold_step" 2>&1)" || rc=$?
}
lout() { sed -n "s/^$1=//p" "$TMP/lout"; }
fold "$TMP/lrepo" Doing 3
check "a label matches its folder in any letter case" "$rc|$(lout folder)|$(sed -n '/^statuses<</,/^SB_STATUSES_EOF$/p' "$TMP/lout" | sed '1d;$d' | tr '\n' ,)" "0|doing|doing,review,"
fold "$TMP/lrepo" bug 3
check "a label that names no folder skips green, saying why" "$rc|$(lout folder)|$(lout reason)|$(printf '%s\n' "$out" | grep -c '::')" "0||label 'bug' is not a task status|0"
# guards: a repo with no docs/tasks failed every label red, bug included
fold "$TMP/lempty" bug 3
check "no tasks folder: one notice, green, no folder" "$rc|$(printf '%s\n' "$out" | grep -c '^::notice::')|$(printf '%s\n' "$out" | grep -c '^::error::')|$(lout folder)" "0|1|0|"
# guards: a hand-applied status label in a repo without a board failed red
fold "$TMP/lrepo" doing ""
check "no PROJECT_NUMBER: one notice, green, the reason names it" "$rc|$(printf '%s\n' "$out" | grep -c '^::notice::')|$(lout folder)|$(lout reason)" "0|1||PROJECT_NUMBER is not set"
# guards: a missing token turned the label run red while the task sync warned green
fold "$TMP/lrepo" doing 3 false
check "no token: one warning naming GH_PROJECT_TOKEN and where to add it, green, no folder" \
    "$rc|$(printf '%s\n' "$out" | grep -c '^::')|$(printf '%s\n' "$out" | grep -c '^::warning::.*GH_PROJECT_TOKEN.*Settings → Secrets and variables → Actions')|$(lout folder)|$(lout reason)" \
    "0|1|1||GH_PROJECT_TOKEN is not set"
# guards: the token check runs last, so a non-status label or a repo with no
# board never warns about a token it does not need
fold "$TMP/lrepo" bug 3 false
check "no token, a label that names no folder: skips as before, no token warning" "$rc|$(printf '%s\n' "$out" | grep -c '::')|$(lout reason)" "0|0|label 'bug' is not a task status"
fold "$TMP/lrepo" doing "" false
check "no token, no PROJECT_NUMBER: skips as before, no token warning" "$rc|$(printf '%s\n' "$out" | grep -c '^::warning::')|$(lout reason)" "0|0|PROJECT_NUMBER is not set"
check "the folder check reads only whether a token is set" \
    "$(grep -c "HAS_TOKEN: \${{ secrets.GH_PROJECT_TOKEN != '' || secrets.project_token != '' }}$" "$LABEL_WF")" "1"

echo "=== label workflow: the sync step against a fake gh ==="
mkdir -p "$TMP/lbin"
cat > "$TMP/lbin/gh" <<'GH'
#!/bin/bash
# Fake gh for the label workflow. FAKE_OPTIONS is the Status option list;
# a request sent with --input - is kept in $FAKE_LOG.input.
printf '%s\n' "$*" >> "$FAKE_LOG"
case "$1 $2" in
  "issue view")
    [ -z "${FAKE_ISSUE_ERR:-}" ] || { echo "$FAKE_ISSUE_ERR" >&2; exit 1; }
    case "$*" in *"--json labels"*) echo "${FAKE_LABELS:-{\"labels\":[]\}}" ;; *) echo I_42 ;; esac; exit 0 ;;
  "issue edit") exit "${FAKE_EDIT_RC:-0}" ;;
esac
case "$*" in
  *"--input -"*)
    cat > "$FAKE_LOG.input"
    [ -z "${FAKE_FAIL_FIELD:-}" ] || { echo "gh: Resource not accessible by personal access token" >&2; exit 1; }
    python3 -I -c 'import json,sys
r = json.load(open(sys.argv[1]))
opts = [dict(o, id=o.get("id") or "O_new") for o in r["variables"]["options"]]
print(json.dumps({"data": {"updateProjectV2Field": {"projectV2Field": {"options": opts}}}}))' "$FAKE_LOG.input" ;;
  *"organization(login"*)
    p="{\"id\":\"P_1\",\"field\":{\"id\":\"F_1\",\"options\":$FAKE_OPTIONS}}"
    if [ "$FAKE_OWNER" = user ]; then u="{\"projectV2\":$p}" o=null; else u=null o="{\"projectV2\":$p}"; fi
    printf '{"data":{"user":%s,"organization":%s},"errors":[{"type":"NOT_FOUND"}]}\n' "$u" "$o"
    echo "gh: Could not resolve to an owner with the login of 'acme'." >&2; exit 1 ;;
  *addProjectV2ItemById*) echo ITEM_1 ;;
  *updateProjectV2ItemFieldValue*) echo '{}' ;;
esac
GH
chmod +x "$TMP/lbin/gh"
label_step="$(step_run "$LABEL_WF" "Sync label to project status")"
BOARD='[{"id":"O_doing","name":"doing","color":"GREEN","description":"Work in progress"},{"id":"O_rev","name":"Review","color":"BLUE","description":""}]'
# sync FOLDER [VAR=value...] — run the sync step; sets rc, out, $TMP/lgh.log, $TMP/lout
sync() {
    local folder="$1"; shift
    : > "$TMP/lgh.log"; : > "$TMP/lout"; rm -f "$TMP/lgh.log.input"; rc=0
    out="$(env PATH="$TMP/lbin:$PATH" FAKE_LOG="$TMP/lgh.log" FAKE_OWNER=user FAKE_OPTIONS="$BOARD" GH_TOKEN=t PROJECT_NUM=3 \
        PROJECT_OWNER=acme FOLDER="$folder" ISSUE_NUM=5 REPO=a/b GITHUB_OUTPUT="$TMP/lout" "$@" bash -c "$label_step" 2>&1)" || rc=$?
}
# guards: the combined query errors on the owner kind it is not; both still resolve
for owner in user organization; do
    sync doing FAKE_OWNER="$owner"
    check "$owner-owned project: sets the Status and reports updated" \
        "$rc|$(grep -c 'oid=O_doing' "$TMP/lgh.log")|$(lout outcome)|$(printf '%s\n' "$out" | grep -c "Updated issue #5")" "0|1|updated|1"
done
sync review
check "a board option matches its folder in any letter case" \
    "$rc|$(grep -c 'oid=O_rev' "$TMP/lgh.log")|$(grep -c -- '--input' "$TMP/lgh.log")" "0|1|0"
# guards: the missing option is added, and the request keeps every existing
# option by id (an option sent without its id clears the cards that use it)
sync qa
check "a folder with no board option adds it and sets it" \
    "$rc|$(grep -c 'oid=O_new' "$TMP/lgh.log")|$(lout outcome)" "0|1|updated"
check "the add-option request carries every existing option, then the new one in gray" \
    "$(python3 -I -c 'import json,sys
v = json.load(open(sys.argv[1]))["variables"]
print(v["fieldId"], json.dumps(v["options"], sort_keys=True))' "$TMP/lgh.log.input")" \
    'F_1 [{"color": "GREEN", "description": "Work in progress", "id": "O_doing", "name": "doing"}, {"color": "BLUE", "description": "", "id": "O_rev", "name": "Review"}, {"color": "GRAY", "description": "", "name": "qa"}]'
sync qa FAKE_FAIL_FIELD=1
check "a failed add-option is a red run naming the token, with no Status set" \
    "$rc|$(printf '%s\n' "$out" | grep -c '^::error::Could not add the status option.*GH_PROJECT_TOKEN')|$(grep -c updateProjectV2ItemFieldValue "$TMP/lgh.log")|$(lout outcome)" "1|1|0|failed"
sync doing GH_TOKEN=
check "no token: stops with a line naming GH_PROJECT_TOKEN" \
    "$rc|$(printf '%s\n' "$out" | grep -c '^::error::.*GH_PROJECT_TOKEN')|$(lout outcome)" "1|1|failed"
# guards: a token that cannot see the repo read as "Issue #N not found"
sync doing FAKE_ISSUE_ERR="GraphQL: Could not resolve to a Repository with the name 'a/b'."
check "an issue access error names the token" \
    "$rc|$(printf '%s\n' "$out" | grep -c '^::error::GH_PROJECT_TOKEN could not read issue #5')" "1|1"
sync doing FAKE_ISSUE_ERR="GraphQL: Could not resolve to an issue or pull request with the number of 5."
check "a missing issue reads as not found" \
    "$rc|$(printf '%s\n' "$out" | grep -c '^::error::Issue #5 not found')" "1|1"

echo "=== label workflow: cleanup and summary ==="
clean_step="$(step_run "$LABEL_WF" "Remove conflicting status labels")"
# clean LABELS_JSON [EDIT_RC] — run the cleanup on an issue carrying those labels; sets rc, out
clean() {
    : > "$TMP/lgh.log"; rc=0
    out="$(PATH="$TMP/lbin:$PATH" FAKE_LOG="$TMP/lgh.log" FAKE_LABELS="$1" FAKE_EDIT_RC="${2:-0}" GH_TOKEN=t LABEL_NAME=Doing STATUSES="$(printf 'backlog\ndoing\nreview')" \
        ISSUE_NUM=5 REPO=a/b bash -c "$clean_step" 2>&1)" || rc=$?
}
# guards: one edit per status spent 6-7 calls on every label applied
clean '{"labels":[{"name":"doing"},{"name":"backlog"},{"name":"Review"},{"name":"completed"},{"name":"bug"},{"name":"needs-review"}]}'
check "cleanup removes the other status labels present, by their own names, in one edit" \
    "$(grep -c '^issue edit' "$TMP/lgh.log")|$(grep '^issue edit' "$TMP/lgh.log")" \
    "1|issue edit 5 --repo a/b --remove-label backlog --remove-label Review --remove-label completed"
check "a successful cleanup edit prints the success line and no warning" \
    "$rc|$(printf '%s\n' "$out" | grep -c '^Cleaned up conflicting status labels$')|$(printf '%s\n' "$out" | grep -c '^::')" "0|1|0"
# guards: `|| true` then an unconditional success line read a failed edit as done
clean '{"labels":[{"name":"doing"},{"name":"backlog"},{"name":"Review"}]}' 1
check "a failed cleanup edit warns once naming the labels left, no success line, green" \
    "$rc|$(printf '%s\n' "$out" | grep -c '^::')|$(printf '%s\n' "$out" | grep -c '^::warning::Could not remove status labels from #5: backlog, Review; remove them by hand.$')|$(printf '%s\n' "$out" | grep -c 'Cleaned up')" \
    "0|1|1|0"
clean '{"labels":[{"name":"doing"},{"name":"bug"}]}'
check "cleanup with no other status label makes no edit and no warning" "$(grep -c '^issue edit' "$TMP/lgh.log")|$rc|$(printf '%s\n' "$out" | grep -c '^::')" "0|0|0"
summary_step="$(step_run "$LABEL_WF" "Summary")"
# said FOLDER CHECK SYNC OUTCOME REASON SKIP — the summary line
said() {
    : > "$TMP/lsum"
    GITHUB_STEP_SUMMARY="$TMP/lsum" LABEL_NAME=doing ISSUE_NUM=5 FOLDER="$1" CHECK_RESULT="$2" SYNC_RESULT="$3" \
        SYNC_OUTCOME="$4" SYNC_REASON="$5" SKIP_REASON="$6" bash -c "$summary_step" >/dev/null 2>&1
    sed 's/^### Label sync: #5 .doing. //' "$TMP/lsum"
}
# guards: the summary wrote "#N → label" on if: always(), even when the sync failed
check "summary: updated" "$(said doing success success updated '' '')" "updated (board Status set to doing)"
check "summary: skipped, with why" "$(said '' success skipped '' '' 'PROJECT_NUMBER is not set')" "skipped (PROJECT_NUMBER is not set)"
check "summary: a missing token reads as skipped, naming it" "$(said '' success skipped '' '' 'GH_PROJECT_TOKEN is not set')" "skipped (GH_PROJECT_TOKEN is not set)"
check "summary: failed, with the sync step's reason" "$(said doing success failure failed 'Project not found' '')" "failed (Project not found)"
check "summary: a cancelled sync names the newer label" "$(said doing success cancelled '' '' '')" "skipped (a newer status label on #5 took over)"
check "summary: a failed folder check reads as failed" "$(said '' failure skipped '' '' '')" "failed (the folder check did not finish; see its log)"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
