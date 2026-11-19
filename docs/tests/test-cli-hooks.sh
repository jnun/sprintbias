#!/usr/bin/env bash
# Test: the harness keeps a project's hooks (task 543). Crew and headless agents
# run with --dangerously-skip-permissions (Claude) or --always-approve (Grok), so
# a project's PreToolUse hook is its only hard stop. This reads every place the
# framework builds an AI CLI command or passes it args (cli/*.sh, lib.sh,
# scripts/*.sh, sprint.sh) and fails on a flag or setting that drops project
# hooks. Each case has a planted-bad fixture copy that must fail; the shipped
# files must pass. The live run (does a hook really block?) is the tier-3 hook
# step in docs/guides/dual-provider-smoke.md.
#
# Pure text checks plus one python3 render; no live AI. Discovered by run-all.sh.

set -euo pipefail

PASS=0
FAIL=0
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SB="$ROOT/docs/sprintbias"

ok()  { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }

SBX="$(mktemp -d)"
trap 'rm -rf "$SBX"' EXIT

echo "=== test-cli-hooks.sh ==="

# cli_lines FILE -> the code lines of FILE, comments dropped. Every framework
# shell file counts: any line may build a CLI command or pass args through
# sprintbias_run's passthrough, and a call or array often spans lines.
cli_lines() { grep -vE '^[[:space:]]*#' "$1" || true; }

# hook_violations FILE -> one line per flag or setting that drops project hooks.
hook_violations() {
    local f="$1" lines
    lines="$(cli_lines "$f")"
    [ -n "$lines" ] || return 0
    python3 - "$f" "$lines" <<'PY'
import re, sys
path, lines = sys.argv[1], sys.argv[2].splitlines()
src = open(path).read()
# Flags and settings that skip or ungate project hooks, with the reason.
fixed = [
    (r'--bare\b', 'Claude --bare skips settings hooks'),
    (r'--safe-mode\b|CLAUDE_CODE_SAFE_MODE', 'Claude safe mode disables hooks'),
    (r'--restricted\b', 'Claude --restricted ignores project settings'),
    (r'disableAllHooks', 'Claude disableAllHooks turns hooks off'),
    (r'allowManagedHooksOnly|allow_managed_hooks_only', 'managed-hooks-only skips project hooks'),
    (r'hooks\s*=\s*false', 'Grok [compat.*] hooks = false skips vendor hooks'),
    (r'GROK_FOLDER_TRUST|folder_trust', 'Grok folder trust is the person\'s call per folder'),
    (r'GROK_(CLAUDE|CURSOR|CODEX)_HOOKS_ENABLED', 'Grok compat hook scan turned off'),
    (r'--no-hooks\b|--disable-hooks\b', 'a flag that disables hooks'),
]
# The framework's own --bare (sprintbias_plan_args, which reads it and never
# passes it on) is not a CLI flag; drop those spans before matching.
framework = re.compile(r'sprintbias_plan_args\s+--bare\b|"\$\{1:-\}"\s*=\s*"--bare"')
for n, line in enumerate(lines, 1):
    line = framework.sub('', line)
    for pat, why in fixed:
        if re.search(pat, line):
            print("%s: %s: %s" % (why, path.split('/docs/')[-1], line.strip()))
    m = re.search(r'--setting-sources(?:[ =]+)["\']?([A-Za-z,$_{}]*)', line)
    if m and 'project' not in m.group(1).split(','):
        print("Claude --setting-sources without project: %s" % line.strip())
    for m in re.finditer(r'--settings(?:[ =]+)(\S+)', line):
        val = m.group(1).rstrip(')')
        if re.match(r'^["\']?\{', val):
            continue  # inline JSON: its hooks run alongside the project's (KK-46)
        v = re.match(r'^"?\$\{?([A-Za-z_][A-Za-z0-9_]*)', val)
        if v and re.search(r'\b%s="\$\((handoff_hook_settings|sprintbias_handoff_settings)\b' % v.group(1), src):
            continue  # crew's or lib's handoff JSON; each render is checked below
        print("Claude --settings given a file path or unknown value: %s" % line.strip())
PY
}

# check LABEL FILE EXPECT(pass|fail)
check() {
    local label="$1" f="$2" want="$3" out
    out="$(hook_violations "$f")"
    if [ "$want" = pass ]; then
        if [ -z "$out" ]; then ok "$label"; else bad "$label"; echo "$out" | sed 's/^/    /'; fi
    else
        if [ -n "$out" ]; then ok "$label"; else bad "$label (no violation found)"; fi
    fi
}

# plant NAME SRC LINE -> a fixture copy of SRC with LINE appended; prints its path.
plant() {
    local dir="$SBX/$1"
    mkdir -p "$dir"
    local dst="$dir/$(basename "$2")"
    case "$2" in */cli/*) mkdir -p "$dir/cli"; dst="$dir/cli/$(basename "$2")" ;; esac
    cp "$2" "$dst"
    printf '%s\n' "$3" >> "$dst"
    printf '%s' "$dst"
}

CL="$SB/cli/claude.sh"; GR="$SB/cli/grok.sh"; CR="$SB/scripts/crew.sh"

echo "Shipped files keep project hooks"
check "cli/claude.sh passes" "$CL" pass
check "cli/grok.sh passes" "$GR" pass
check "scripts/crew.sh extra args pass" "$CR" pass
# Every other framework shell file: any script can reach the CLI through
# sprintbias_run's passthrough args.
for f in "$ROOT/sprint.sh" "$SB/lib.sh" "$SB"/cli/*.sh "$SB"/scripts/*.sh; do
    case "$f" in "$CL"|"$GR"|"$CR") continue ;; esac
    check "${f#$ROOT/} passes" "$f" pass
done

echo "Claude: planted-bad copies fail"
check "--bare" "$(plant bare "$CL" '    cmd+=(--bare)')" fail
check "--setting-sources without project" "$(plant ss "$CL" '    cmd+=(--setting-sources user,local)')" fail
check "--setting-sources=user" "$(plant ss2 "$CL" '    cmd+=(--setting-sources=user)')" fail
check "--settings file path" "$(plant sf "$CL" '    cmd+=(--settings /tmp/hooks.json)')" fail
check "--safe-mode" "$(plant safe "$CL" '    cmd+=(--safe-mode)')" fail
check "--restricted" "$(plant rs "$CL" '    cmd+=(--restricted)')" fail
check "crew: --settings file path in hook_args" "$(plant crs "$CR" '    hook_args=(--settings "$PWD/docs/tmp/hooks.json")')" fail
check "crew: --bare in the interactive call" "$(plant crb "$CR" '    sprintbias_run_interactive --bare "go"')" fail
check "crew: --bare in a sprintbias_run call" "$(plant crr "$CR" '  sprintbias_run --bare -p "x"')" fail
check "crew: --setting-sources on a continuation line" "$(plant crc "$CR" '  sprintbias_run -p "$p" \
    --model haiku \
    --setting-sources user')" fail
check "crew: --bare inside a multi-line array" "$(plant cra "$CR" '  local -a hook_args=(
    --bare
  )')" fail
check "crew: safe-mode env on the call" "$(plant cre "$CR" '  CLAUDE_CODE_SAFE_MODE=1 sprintbias_run -p x')" fail
check "work.sh: --settings file path" "$(plant wsf "$SB/scripts/work.sh" '  sprintbias_run -p "$p" --settings /tmp/h.json')" fail

echo "Claude: allowed forms pass"
check "--setting-sources with project" "$(plant ssok "$CL" '    cmd+=(--setting-sources user,project,local)')" pass
check "--settings inline JSON" "$(plant sj "$CL" "    cmd+=(--settings '{\"hooks\":{}}')")" pass
check "a comment naming --bare" "$(plant cm "$CL" '# never pass --bare: it skips hooks')" pass
check "crew: framework flag sprintbias_plan_args --bare" "$(plant crp "$CR" '    sprintbias_plan_args --bare --cmd "crew x" "$@"')" pass

echo "Grok: planted-bad copies fail"
check "[compat.claude] hooks = false" "$(plant gh "$GR" '  printf "[compat.claude]\nhooks = false\n" >> "$cfg"')" fail
check "GROK_FOLDER_TRUST" "$(plant gt "$GR" '  export GROK_FOLDER_TRUST=0')" fail
check "GROK_CLAUDE_HOOKS_ENABLED" "$(plant gc "$GR" '  GROK_CLAUDE_HOOKS_ENABLED=0 "${cmd[@]}"')" fail
check "allow_managed_hooks_only" "$(plant gm "$GR" '  printf "allow_managed_hooks_only = true\n" >> "$cfg"')" fail
check "crew: exported GROK_FOLDER_TRUST" "$(plant crg "$CR" 'export GROK_FOLDER_TRUST=0')" fail

echo "Crew handoff --settings renders inline JSON"
fn="$(sed -n '/^handoff_hook_settings() {/,/^}/p' "$CR")"
if [ -z "$fn" ]; then
    bad "handoff_hook_settings found in crew.sh"
else
    json="$(SCRIPTS_DIR="$SB/scripts" bash -c "$fn"'; handoff_hook_settings "$1"' _ "$SBX/flag")"
    if python3 -c 'import json,sys; d=json.loads(sys.argv[1]); assert "PostToolUse" in d["hooks"]' "$json" 2>/dev/null; then
        ok "handoff settings is JSON with hooks"
    else
        bad "handoff settings is JSON with hooks (got: ${json:0:80})"
    fi
    case "$json" in "{"*) ok "handoff settings is inline, not a path" ;; *) bad "handoff settings is inline, not a path" ;; esac
fi

echo "Every-session handoff --settings renders inline JSON"
fn="$(sed -n '/^sprintbias_handoff_settings() {/,/^}/p' "$SB/lib.sh")"
if [ -z "$fn" ]; then
    bad "sprintbias_handoff_settings found in lib.sh"
else
    json="$(_SPRINTBIAS_LIB_DIR="$SB" bash -c "$fn"'; sprintbias_handoff_settings "$1" 100000 "hand off."' _ "$SBX/mark")"
    if python3 -c 'import json,sys; d=json.loads(sys.argv[1]); assert "PostToolUse" in d["hooks"] and "UserPromptSubmit" in d["hooks"]' "$json" 2>/dev/null; then
        ok "session handoff settings is JSON with hooks"
    else
        bad "session handoff settings is JSON with hooks (got: ${json:0:80})"
    fi
    case "$json" in "{"*) ok "session handoff settings is inline, not a path" ;; *) bad "session handoff settings is inline, not a path" ;; esac
fi

echo "Audit guide names the hard stops"
AUDIT="$(cat "$SB/guides/audit.md")"
for item in "## Hard stops" "hooks and git hooks" "test each change against them" "trust the project folder"; do
    if grep -qF -- "$item" <<<"$AUDIT"; then ok "audit.md: $item"; else bad "audit.md: $item"; fi
done

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
