#!/usr/bin/env bash
# Each check is a string run by eval, so its $vars expand at check time.
# shellcheck disable=SC2016,SC2034
# Test: the AI status line and reply-done hook (docs/sprintbias/shell/) fed
# sample Claude Code and Grok Build JSON, and scripts/shell_ai.py — the
# installer setup.sh calls — against fixture settings in a temp HOME: install
# twice (one line, one hook), keep the person's own line, remove restores byte
# for byte, refresh copies a changed script, and setup.sh's own glue.

set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib-src.sh"  # SB_SRC: src/, the framework under test

PASS=0
FAIL=0
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SHELL_DIR="$SB_SRC/docs/sprintbias/shell"
PY="$SB_SRC/docs/sprintbias/scripts/shell_ai.py"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

ok()   { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad()  { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }

# ── Syntax ───────────────────────────────────────────────────────────
echo "Syntax"
check "statusline.sh parses" 'bash -n "$SHELL_DIR/statusline.sh"'
check "reply-done.sh parses" 'bash -n "$SHELL_DIR/reply-done.sh"'
check "shell_ai.py compiles" 'python3 -c "import ast,sys; ast.parse(open(sys.argv[1]).read())" "$PY"'
check "shell/ holds only the status line pair" \
  '[ "$(cd "$SHELL_DIR" && ls | tr "\n" " ")" = "reply-done.sh statusline.sh " ]'

# ── AI status line (statusline.sh + reply-done.sh) ───────────────────
echo "AI status line"
SL="$SHELL_DIR/statusline.sh"; RD="$SHELL_DIR/reply-done.sh"
SH="$TMP/sl-home"; mkdir -p "$SH/.claude/sessions"
HOSTN="$(uname -n)"; HOSTN="${HOSTN%%.*}"
CSID="7a267199-e3ca-4d36-919c-7cb6928af40c"
GSID="019a2b3c-4d5e-7f80-9a1b-2c3d4e5f6a7b"
printf '{"pid":4242,"sessionId":"%s","cwd":"/tmp/p","name":"lead","kind":"interactive"}\n' "$CSID" > "$SH/.claude/sessions/4242.json"
# What Claude Code pipes (pretty-printed here, compact in life) and what Grok Build pipes.
CLAUDE_IN="$(printf '{\n  "session_id": "%s",\n  "transcript_path": "/tmp/t.jsonl",\n  "cwd": "/tmp/p",\n  "model": {"id": "claude-opus-5-5", "display_name": "Opus"},\n  "workspace": {"current_dir": "/tmp/p", "project_dir": "/tmp/p"},\n  "version": "2.1.322",\n  "cost": {"total_cost_usd": 1.374, "total_duration_ms": 9000},\n  "context_window": {"used_percentage": 42.6, "remaining_percentage": 57.4}\n}' "$CSID")"
GROK_IN="$(printf '{"cwd":"/tmp/p","session_id":"%s","session_name":"crew-api","model":{"id":"grok-4.5","display_name":"Grok 4.5"},"workspace":{"current_dir":"/tmp/p","branch":"main"},"schema_version":1,"cost":{"total_cost_usd":0.5},"context_window":{"context_window_size":200000,"context_tokens":102000,"used_percentage":51,"remaining_percentage":49},"trigger":"state"}' "$GSID")"

sl()  { printf '%s' "$2" | env -u CLAUDE_CONFIG_DIR HOME="$SH" XDG_CONFIG_HOME='' NO_COLOR=1 PATH="$1" bash "$SL" 2>&1; }
rd()  { printf '%s' "$2" | env -u CLAUDE_CONFIG_DIR -u GROK_SESSION_ID HOME="$SH" XDG_CONFIG_HOME='' PATH="$1" bash "$RD" 2>&1; }

# PATHs with one tool missing; npx and curl are stubs that leave a mark.
mkbin() {  # mkbin DIR tool… → DIR holds links to those tools + npx/curl stubs
  local d="$1" t p; shift; mkdir -p "$d"
  for t in "$@"; do p="$(command -v "$t" 2>/dev/null)" && ln -sf "$p" "$d/$t"; done
  for t in npx curl; do printf '#!/bin/sh\necho %s >> "%s/net-called"\n' "$t" "$TMP" > "$d/$t"; chmod +x "$d/$t"; done
}
BASE="bash sh cat sed grep tr date uname head mkdir mv rm find env"
# shellcheck disable=SC2086  # word lists on purpose
{ mkbin "$TMP/bin-full" $BASE jq git; mkbin "$TMP/bin-nojq" $BASE git; mkbin "$TMP/bin-nogit" $BASE jq; }
D="$SH/.config/sprintbias/shell/done"

STAMP_RE='[0-9][0-9]:[0-9][0-9]'
for kind in full nojq nogit; do
  P="$TMP/bin-$kind"
  if [ "$kind" != nojq ] && [ ! -e "$P/jq" ]; then continue; fi   # no jq here: the nojq run covers it
  rm -rf "${SH:?}/.config"
  rd "$P" "{\"session_id\":\"$CSID\",\"hook_event_name\":\"Stop\",\"stop_hook_active\":false}" >/dev/null
  rd "$P" "{\"sessionId\":\"$GSID\",\"session_id\":\"$GSID\",\"hook_event_name\":\"Stop\",\"hookEventName\":\"stop\"}" >/dev/null
  out_c="$(sl "$P" "$CLAUDE_IN")"; out_g="$(sl "$P" "$GROK_IN")"
  check "$kind: Claude line = name, machine, ctx, cost, done" \
    '[[ "$out_c" =~ ^lead\ \ $HOSTN\ \ ctx:43%\ \ \$1\.37\ session\ \ done\ $STAMP_RE$ ]]'
  check "$kind: Grok line = session_name, machine, ctx, cost, done" \
    '[[ "$out_g" =~ ^crew-api\ \ $HOSTN\ \ ctx:51%\ \ \$0\.50\ session\ \ done\ $STAMP_RE$ ]]'
  check "$kind: unknown session falls back to the short id" \
    '[ "$(sl "$P" "{\"session_id\":\"deadbeefcafe0001\"}")" = "deadbeef  $HOSTN" ]'
  check "$kind: malformed input still prints the machine" '[ "$(sl "$P" "not json {")" = "$HOSTN" ]'
  check "$kind: empty input still prints the machine"     '[ "$(sl "$P" "")" = "$HOSTN" ]'
done
check "no npx or curl ran"                 '[ ! -e "$TMP/net-called" ]'
check "scripts name no npx, curl, or wget" '! grep -nwE "npx|curl|wget" "$SL" "$RD"'

P="$TMP/bin-nojq"
CC="$TMP/cc-dir"; mkdir -p "$CC/sessions"
printf '{"pid":1,"sessionId":"%s","name":"from-config-dir"}\n' "$CSID" > "$CC/sessions/1.json"
check "CLAUDE_CONFIG_DIR sessions are read" \
  '[[ "$(printf "%s" "$CLAUDE_IN" | HOME="$SH" XDG_CONFIG_HOME="" CLAUDE_CONFIG_DIR="$CC" NO_COLOR=1 PATH="$P" bash "$SL")" == from-config-dir\ \ * ]]'
printf '20000101 09:15 Sat\n' > "$D/$CSID"
check "done from another day shows the day name" '[[ "$(sl "$P" "$CLAUDE_IN")" == *"done Sat 09:15" ]]'
rm -f "${D:?}/${CSID:?}"
check "no reply yet: no done segment" '[[ "$(sl "$P" "$CLAUDE_IN")" != *done* ]]'
check "no context or cost yet: those segments drop" \
  '[ "$(sl "$P" "{\"session_id\":\"$CSID\"}")" = "lead  $HOSTN" ]'
rd "$P" '{"session_id":"../../escape"}' >/dev/null
check "hook ignores an id that is not a plain name" '[ ! -e "$SH/.config/sprintbias/escape" ] && [ ! -e "$D/../../escape" ]'
touch -t 200001010000 "$D/old-session"
rd "$P" "{\"session_id\":\"$CSID\"}" >/dev/null
check "hook prunes week-old session notes" '[ ! -e "$D/old-session" ] && [ -e "$D/$CSID" ]'
check "hook falls back to GROK_SESSION_ID" \
  '(printf "{}" | HOME="$SH" XDG_CONFIG_HOME="" GROK_SESSION_ID=g-env-1 PATH="$P" bash "$RD") && [ -e "$D/g-env-1" ]'
color_c="$(printf '%s' "$GROK_IN" | env -u NO_COLOR HOME="$SH" XDG_CONFIG_HOME='' PATH="$P" bash "$SL")"
check "colors on by default; red ctx at half"  '[[ "$color_c" == *$'"'"'\033[31mctx:51%'"'"'* ]]'
check "SSH turns the machine bold red" \
  '[[ "$(printf "%s" "$GROK_IN" | env -u NO_COLOR SSH_CONNECTION=1 HOME="$SH" XDG_CONFIG_HOME="" PATH="$P" bash "$SL")" == *$'"'"'\033[1;31m'"'"'"$HOSTN"* ]]'
check "NO_COLOR drops every escape" '[[ "$(sl "$P" "$GROK_IN")" != *$'"'"'\033'"'"'* ]]'

# ── shell_ai.py install / remove ─────────────────────────────────────
echo "status line install and remove"
# inst HOME: what setup.sh runs. rem HOME: the take-back modes, run per tool;
# Grok's own hook file is ours alone, so a person deletes it whole.
aienv() { env -u CLAUDE_CONFIG_DIR -u GROK_HOME HOME="$1" XDG_CONFIG_HOME='' "${@:2}"; }
inst() { aienv "$1" python3 "$PY" install "$SHELL_DIR" >/dev/null 2>&1 || true; }
rem() {
  local s="$1/.config/sprintbias/shell"
  aienv "$1" python3 "$PY" claude-remove "$1/.claude/settings.json" "$s" >/dev/null 2>&1 || true
  aienv "$1" python3 "$PY" grok-remove "$1/.grok/config.toml" "$s" >/dev/null 2>&1 || true
}
ai_home() {  # ai_home DIR → fixture Claude + Grok settings, each with an unrelated key and hook
  local h="$1"; mkdir -p "$h/.claude" "$h/.grok/hooks"
  cat > "$h/.claude/settings.json" <<'JSON'
{
  "model": "opus",
  "hooks": {
    "PreToolUse": [{"matcher": "Bash", "hooks": [{"type": "command", "command": "bash ~/guard.sh"}]}],
    "Stop": [{"hooks": [{"type": "command", "command": "bash ~/my-stop.sh"}]}]
  }
}
JSON
  printf '[ui]\nyolo = false\n\n[[hooks.PreToolUse]]\nmatcher = "Bash"\nhooks = [ { type = "command", command = "/opt/guard.sh" } ]\n' > "$h/.grok/config.toml"
  printf '{"hooks":{"Stop":[{"hooks":[{"type":"command","command":"mine.sh"}]}]}}\n' > "$h/.grok/hooks/user.json"
}
jget() { python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(eval(sys.argv[2]))' "$@"; }
ours_stop() { jget "$1" 'sum("reply-done.sh" in h["command"] for g in d.get("hooks",{}).get("Stop",[]) for h in g["hooks"])'; }
grok_blocks() { grep -c '^# >>> sprintbias shell >>>$' "$1" 2>/dev/null || true; }
toml_ok() { ! python3 -c "import tomllib" 2>/dev/null || python3 -c "import tomllib,sys; tomllib.load(open(sys.argv[1],'rb'))" "$1"; }

H="$TMP/ai-both"; ai_home "$H"
cp "$H/.claude/settings.json" "$TMP/c0"; cp "$H/.grok/config.toml" "$TMP/g0"
inst "$H"
inst "$H"
CS="$H/.claude/settings.json"; GC="$H/.grok/config.toml"
check "claude: statusLine is ours"                '[[ "$(jget "$CS" "d[\"statusLine\"][\"command\"]")" == *sprintbias/shell/statusline.sh* ]]'
check "claude: one Stop hook of ours after two installs" '[ "$(ours_stop "$CS")" = 1 ]'
check "claude: unrelated key and hooks kept" \
  '[ "$(jget "$CS" "d[\"model\"], d[\"hooks\"][\"PreToolUse\"][0][\"matcher\"], d[\"hooks\"][\"Stop\"][0][\"hooks\"][0][\"command\"]")" = "('"'"'opus'"'"', '"'"'Bash'"'"', '"'"'bash ~/my-stop.sh'"'"')" ]'
check "claude: backup made"                       'cmp -s "$TMP/c0" "$CS.sprintbias-bak"'
check "grok: one status line block after two installs" '[ "$(grok_blocks "$GC")" = 1 ] && grep -q "^\[ui.status_line\]$" "$GC"'
check "grok: unrelated key and hook kept"         'grep -qx "yolo = false" "$GC" && grep -qx "\[\[hooks.PreToolUse\]\]" "$GC" && [ -e "$H/.grok/hooks/user.json" ]'
check "grok: still valid TOML"                    'toml_ok "$GC"'
check "grok: no second Stop hook (Grok runs the Claude one)" '[ ! -e "$H/.grok/hooks/sprintbias-reply-done.json" ]'
check "installed command runs and prints a line" \
  '[ -n "$(printf "%s" "$GROK_IN" | HOME="$H" XDG_CONFIG_HOME="" bash -c "$(jget "$CS" "d[\"statusLine\"][\"command\"]")")" ]'
rem "$H"
check "remove: Claude settings restored byte for byte" 'cmp -s "$TMP/c0" "$CS" && [ ! -e "$CS.sprintbias-bak" ]'
check "remove: Grok config restored byte for byte"     'cmp -s "$TMP/g0" "$GC" && [ ! -e "$GC.sprintbias-bak" ]'
check "remove: user's Grok hook file kept"             '[ -e "$H/.grok/hooks/user.json" ]'

# A hand edit after install survives remove; only our entries go.
H="$TMP/ai-edit"; ai_home "$H"; CS="$H/.claude/settings.json"
inst "$H"
python3 -c 'import json,sys; p=sys.argv[1]; d=json.load(open(p)); d["theme"]="dark"; json.dump(d,open(p,"w"))' "$CS"
echo 'extra = 1' >> "$H/.grok/config.toml"
rem "$H"
check "edit: Claude keeps the later key, loses only ours" \
  '[ "$(jget "$CS" "d[\"theme\"], \"statusLine\" in d, len(d[\"hooks\"][\"Stop\"])")" = "('"'"'dark'"'"', False, 1)" ]'
check "edit: Grok keeps the later line, block gone" 'grep -qx "extra = 1" "$H/.grok/config.toml" && [ "$(grok_blocks "$H/.grok/config.toml")" = 0 ]'

# Keep what is there: each tool's own status line stays under --yes.
H="$TMP/ai-keep"; ai_home "$H"; CS="$H/.claude/settings.json"; GC="$H/.grok/config.toml"
python3 -c 'import json,sys; p=sys.argv[1]; d=json.load(open(p)); d["statusLine"]={"type":"command","command":"~/mine.sh"}; json.dump(d,open(p,"w"),indent=2)' "$CS"
printf '\n[ui.status_line]\ntype = "builtin"\nitems = ["cwd", "model"]\n' >> "$GC"
cp "$CS" "$TMP/c0"; cp "$GC" "$TMP/g0"
keep_out="$(aienv "$H" python3 "$PY" install "$SHELL_DIR" 2>&1)"
check "keep: install says each already has its own" \
  '[[ "$keep_out" == *"Claude Code already has its own status line"* && "$keep_out" == *"Grok Build already has its own status line"* ]]'
check "keep: both files untouched" 'cmp -s "$TMP/c0" "$CS" && cmp -s "$TMP/g0" "$GC" && [ ! -e "$CS.sprintbias-bak" ]'

# Grok only: it gets its own hook file; remove takes it away.
H="$TMP/ai-grok"; mkdir -p "$H/.grok"
inst "$H"
check "grok only: config created with block, own Stop hook file" \
  '[ "$(grok_blocks "$H/.grok/config.toml")" = 1 ] && [ "$(ours_stop "$H/.grok/hooks/sprintbias-reply-done.json")" = 1 ] && [ ! -e "$H/.claude" ]'
rem "$H"
check "grok only: created config gone again" '[ ! -e "$H/.grok/config.toml" ]'

# Grok told to skip Claude hooks: it needs its own hook even with Claude set up.
H="$TMP/ai-compat"; ai_home "$H"
printf '\n[compat.claude]\nhooks = false\n' >> "$H/.grok/config.toml"
inst "$H"
check "compat off: Grok gets its own Stop hook file" '[ -e "$H/.grok/hooks/sprintbias-reply-done.json" ]'
rem "$H"
check "compat off: remove keeps the user's Grok hook file" '[ -e "$H/.grok/hooks/user.json" ] && [ "$(grok_blocks "$H/.grok/config.toml")" = 0 ]'

# Claude folder with no settings file yet: created, then removed again.
H="$TMP/ai-new"; mkdir -p "$H/.claude"
inst "$H"
check "new: settings.json created with ours" '[ "$(ours_stop "$H/.claude/settings.json")" = 1 ]'
rem "$H"
check "new: created settings.json removed" '[ ! -e "$H/.claude/settings.json" ]'

# Broken JSON is left alone; the other tool still gets set up.
H="$TMP/ai-bad"; mkdir -p "$H/.claude" "$H/.grok"; printf '{ "model": ' > "$H/.claude/settings.json"
cp "$H/.claude/settings.json" "$TMP/c0"
inst "$H"
check "bad JSON: left byte for byte, Grok still set up" \
  'cmp -s "$TMP/c0" "$H/.claude/settings.json" && [ "$(grok_blocks "$H/.grok/config.toml")" = 1 ]'

# No AI tool here: nothing changes.
H="$TMP/ai-none"; mkdir -p "$H"
inst "$H"
check "no AI tools: nothing written" '[ ! -e "$H/.config" ] && [ ! -e "$H/.claude" ] && [ ! -e "$H/.grok" ]'

# A re-run keeps the true original as the backup, so remove still restores it.
H="$TMP/ai-rerun"; mkdir -p "$H/.claude" "$H/.grok"
inst "$H"; inst "$H"
check "re-run: no backup of our own created files" \
  '[ ! -e "$H/.claude/settings.json.sprintbias-bak" ] && [ ! -e "$H/.grok/config.toml.sprintbias-bak" ]'
rem "$H"
check "re-run: remove leaves no created file behind" '[ ! -e "$H/.claude/settings.json" ] && [ ! -e "$H/.grok/config.toml" ]'

# Refresh: a framework update reaches the copied scripts; settings stay.
H="$TMP/ai-refresh"; ai_home "$H"; inst "$H"
S="$H/.config/sprintbias/shell"; CS="$H/.claude/settings.json"; cp "$CS" "$TMP/c1"
echo "# stale" >> "$S/statusline.sh"; rm -f "$S/reply-done.sh"
ref_out="$(aienv "$H" python3 "$PY" refresh "$SHELL_DIR" 2>&1)"
check "refresh: both scripts match the framework again" \
  'cmp -s "$SHELL_DIR/statusline.sh" "$S/statusline.sh" && cmp -s "$SHELL_DIR/reply-done.sh" "$S/reply-done.sh"'
check "refresh: says so, settings untouched" '[[ "$ref_out" == *refreshed* ]] && cmp -s "$TMP/c1" "$CS"'
check "refresh: quiet when current" '[ -z "$(aienv "$H" python3 "$PY" refresh "$SHELL_DIR" 2>&1)" ]'

# setup.sh's glue: offer, install and refresh call shell_ai.py, never shell.sh.
glue() {  # glue HOME 'commands' → run them with setup.sh sourced
  aienv "$1" TARGET_PATH="$ROOT" bash -c 'source "$0" >/dev/null 2>&1; '"$2" "$ROOT/setup.sh"
}
H="$TMP/ai-setup"; ai_home "$H"
check "setup: offerable with a Claude folder and no line yet" 'glue "$H" sb_statusline_offerable'
glue "$H" sb_statusline_install >/dev/null 2>&1
check "setup: install adds one line and one hook" \
  '[ "$(ours_stop "$H/.claude/settings.json")" = 1 ] && [ "$(grok_blocks "$H/.grok/config.toml")" = 1 ]'
check "setup: not offered again once the line is in" '! glue "$H" sb_statusline_offerable'
echo "# stale" >> "$H/.config/sprintbias/shell/reply-done.sh"
glue "$H" sb_statusline_refresh >/dev/null 2>&1
check "setup: refresh on a re-run brings the scripts current" \
  'cmp -s "$SHELL_DIR/reply-done.sh" "$H/.config/sprintbias/shell/reply-done.sh"'
check "setup: a re-run with the line calls refresh" \
  'grep -qx "if sb_statusline_on; then sb_statusline_refresh; fi" "$ROOT/setup.sh"'
check "setup: names no shell.sh install" '! grep -n "shell\.sh install\|sprint\.sh shell" "$ROOT/setup.sh"'

# Task 733: a past `shell install` keeps its prompt files; setup.sh says so once.
echo "retired shell prompt note"
note() { glue "$1" 'unset ZDOTDIR; sb_shell_prompt_note' 2>&1; }
blk() { printf '# mine\n# >>> sprintbias shell >>>\nsource x\n# <<< sprintbias shell <<<\n' > "$1"; }
H="$TMP/pn-full"; S="$H/.config/sprintbias/shell"; mkdir -p "$S" "$H/.config/tmux"
for f in prompt.zsh prompt.bash tmux.conf statusline.sh; do echo "$f" > "$S/$f"; done
blk "$H/.zshrc"; blk "$H/.profile"; blk "$H/.config/tmux/tmux.conf"; echo "# no block" > "$H/.bashrc"
snap() { for f in "$S"/* "$H/.zshrc" "$H/.profile" "$H/.bashrc" "$H/.config/tmux/tmux.conf"; do cat "$f"; echo "|$f"; done; }
snap > "$TMP/pn0"
out="$(note "$H")"
check "note: one line naming the prompt files" \
  '[ "$(printf "%s\n" "$out" | wc -l | tr -d " ")" = 1 ] && [[ "$out" == *"yours to keep"*"delete prompt.zsh, prompt.bash, tmux.conf from"* ]]'
check "note: names exactly the rc files holding the block" \
  '[[ "$out" == *"block in ~/.zshrc, ~/.profile, ~/.config/tmux/tmux.conf, then delete prompt.zsh, prompt.bash, tmux.conf from ~/.config/sprintbias/shell "* ]] && [[ "$out" != *bashrc* ]]'
check "note: names the files to delete, never \"delete them\"" '[[ "$out" != *"delete them"* ]]'
check "note: keeps only the status-line file present, and says why" \
  '[[ "$out" == *"~/.config/sprintbias/shell (keep statusline.sh: your AI status line uses it)." ]]'
check "note: prompt and rc files byte-identical after" 'snap | cmp -s "$TMP/pn0" -'
H="$TMP/pn-norc"; mkdir -p "$H/.config/sprintbias/shell"; echo z > "$H/.config/sprintbias/shell/prompt.zsh"
check "note: no rc block → just delete the files" \
  '[[ "$(note "$H")" == *"To drop them, delete prompt.zsh from ~/.config/sprintbias/shell." ]]'
check "note: no status-line files → no keep clause" '[[ "$(note "$H")" != *keep\ * ]]'
H="$TMP/pn-keep"; S="$H/.config/sprintbias/shell"; mkdir -p "$S"; blk "$H/.zshrc"
for f in prompt.zsh tmux.conf statusline.sh reply-done.sh; do echo "$f" > "$S/$f"; done
check "note: common case keeps both status-line files" \
  '[[ "$(note "$H")" == *"block in ~/.zshrc, then delete prompt.zsh, tmux.conf from ~/.config/sprintbias/shell (keep statusline.sh, reply-done.sh: your AI status line uses them)." ]]'
rm "$H/.zshrc"
check "note: no rc block → delete the files, keep clause still applies" \
  '[[ "$(note "$H")" == *"To drop them, delete prompt.zsh, tmux.conf from ~/.config/sprintbias/shell (keep statusline.sh, reply-done.sh: your AI status line uses them)." ]]'
H="$TMP/pn-none"; mkdir -p "$H"; blk "$H/.zshrc"
check "note: quiet with no prompt files" '[ -z "$(note "$H")" ]'
H="$TMP/pn-ai"; mkdir -p "$H/.config/sprintbias/shell"; blk "$H/.zshrc"
echo s > "$H/.config/sprintbias/shell/statusline.sh"; echo r > "$H/.config/sprintbias/shell/reply-done.sh"
check "note: quiet with only statusline.sh and reply-done.sh" '[ -z "$(note "$H")" ]'
# Breaker (733): HOME with glob characters or a trailing slash; ZDOTDIR and XDG elsewhere.
for H in "$TMP/pn x*z" "$TMP/pn-b[1]" "$TMP/pn-tr/"; do
  mkdir -p "$H/.config/sprintbias/shell"; echo z > "$H/.config/sprintbias/shell/prompt.zsh"; blk "$H/.zshrc"
  check "note: HOME '${H##*/pn}' prints ~ paths" \
    '[[ "$(note "$H")" == *"block in ~/.zshrc, then delete prompt.zsh from ~/.config/sprintbias/shell." ]]'
done
H="$TMP/pn-zd"; X="$TMP/pn-xdg"; mkdir -p "$H/zd" "$X/sprintbias/shell" "$X/tmux"
echo t > "$X/sprintbias/shell/tmux.conf"; blk "$H/zd/.zshrc"; blk "$X/tmux/tmux.conf"; blk "$H/.zshrc"
out="$(glue "$H" "ZDOTDIR='$H/zd' XDG_CONFIG_HOME='$X' sb_shell_prompt_note" 2>&1)"
check "note: follows ZDOTDIR and XDG_CONFIG_HOME" \
  '[[ "$out" == *"block in ~/zd/.zshrc, $X/tmux/tmux.conf, then delete tmux.conf from $X/sprintbias/shell." ]]'
# Breaker (735): only reply-done.sh kept; bash rc files; XDG with a trailing slash;
# a folder named statusline.sh is no file to keep.
H="$TMP/pn-rd"; S="$H/.config/sprintbias/shell"; mkdir -p "$S" "$H/.config/tmux"
echo b > "$S/prompt.bash"; echo r > "$S/reply-done.sh"; blk "$H/.bashrc"; blk "$H/.bash_profile"
check "note: keeps only reply-done.sh when it is the one present" \
  '[[ "$(note "$H")" == *"block in ~/.bashrc, ~/.bash_profile, then delete prompt.bash from ~/.config/sprintbias/shell (keep reply-done.sh: your AI status line uses it)." ]]'
blk "$H/.config/tmux/tmux.conf"
out="$(glue "$H" "unset ZDOTDIR; XDG_CONFIG_HOME='$H/.config/' sb_shell_prompt_note" 2>&1)"
check "note: XDG_CONFIG_HOME with a trailing slash prints one slash" \
  '[[ "$out" == *"~/.config/tmux/tmux.conf, then delete prompt.bash from ~/.config/sprintbias/shell ("* ]] && [[ "$out" != *//* ]]'
H="$TMP/pn-zds"; mkdir -p "$H/zd" "$H/.config/sprintbias/shell"; echo z > "$H/.config/sprintbias/shell/prompt.zsh"
blk "$H/zd/.zshrc"; blk "$H/.zshrc"
check "note: ZDOTDIR with a trailing slash prints one slash" \
  '[[ "$(glue "$H" "ZDOTDIR='"'"'$H/zd/'"'"' sb_shell_prompt_note" 2>&1)" == *"block in ~/zd/.zshrc, then delete"* ]] && [[ "$(glue "$H" "ZDOTDIR='"'"'$H/'"'"' sb_shell_prompt_note" 2>&1)" == *"block in ~/.zshrc, then delete"* ]]'
H="$TMP/pn-dir"; S="$H/.config/sprintbias/shell"; mkdir -p "$S/statusline.sh"; echo t > "$S/tmux.conf"
check "note: a folder named statusline.sh gets no keep clause" \
  '[[ "$(note "$H")" == *"To drop them, delete tmux.conf from ~/.config/sprintbias/shell." ]]'
# The real run: the line comes only on the run that retires the project's copy.
H="$TMP/pn-run"; P="$TMP/pn-proj"; mkdir -p "$H/.config/sprintbias/shell" "$P"
echo z > "$H/.config/sprintbias/shell/prompt.zsh"; blk "$H/.zshrc"; cp "$H/.zshrc" "$TMP/pz0"
# shellcheck source=/dev/null
source "$ROOT/docs/tests/lib-release-src.sh"; sb_release_src "$TMP/rel"
runset() { aienv "$H" bash -c 'unset ZDOTDIR; bash "$0" "$1" --yes </dev/null 2>&1' "$TMP/rel/setup.sh" "$P"; }
r1="$(runset)"
mkdir -p "$P/docs/sprintbias/shell"; echo old > "$P/docs/sprintbias/shell/prompt.zsh"
r2="$(runset)"; r3="$(runset)"
check "run: quiet on an install with no project prompt files" '[[ "$r1" != *"yours to keep"* ]]'
check "run: the retiring run prints the line once" \
  '[ "$(printf "%s\n" "$r2" | grep -c "yours to keep")" = 1 ] && [ ! -e "$P/docs/sprintbias/shell/prompt.zsh" ]'
check "run: quiet on a later run" '[[ "$r3" != *"yours to keep"* ]]'
check "run: rc and prompt files byte-identical after" \
  'cmp -s "$TMP/pz0" "$H/.zshrc" && [ "$(cat "$H/.config/sprintbias/shell/prompt.zsh")" = z ]'

# ── Breaker edges (task 395): odd ids, odd names, odd settings ───────
echo "status line breaker edges"
H="$TMP/brk-ids"; mkdir -p "$H"
for bad_id in . .. ...; do
  printf '{"session_id":"%s"}' "$bad_id" | HOME="$H" XDG_CONFIG_HOME='' bash "$RD" 2>/dev/null
done
check "hook: ids . .. ... write nothing, inside done/ or out" '[ ! -e "$H/.config" ]'
check "line: id .. is not shown as a name" \
  '[ "$(printf "{\"session_id\":\"..\"}" | HOME="$H" XDG_CONFIG_HOME="" NO_COLOR=1 bash "$SL")" = "$HOSTN" ]'
for kind in full nojq; do
  P="$TMP/bin-$kind"
  if [ "$kind" = full ] && [ ! -e "$P/jq" ]; then continue; fi
  check "$kind: a newline in session_name keeps ctx and cost" \
    '[[ "$(sl "$P" "{\"session_id\":\"abc1\",\"session_name\":\"crew\\nfix\",\"context_window\":{\"used_percentage\":10},\"cost\":{\"total_cost_usd\":0.5}}")" == *"ctx:10%  \$0.50 session" ]]'
  check "$kind: an escape code in session_name is not printed" \
    '[[ "$(sl "$P" "{\"session_id\":\"abc1\",\"session_name\":\"x\\u001b]0;pwn\\u0007y\"}")" != *$'"'"'\033'"'"'* ]]'
  inf_in='{"session_id":"abc1","session_name":"n","context_window":{"used_percentage":1e400},"cost":{"total_cost_usd":1e400}}'
  check "$kind: non-finite ctx and cost drop out" '[ "$(sl "$P" "$inf_in")" = "n  $HOSTN" ]'
done
printf '{"pid":7,"sessionId":"abc2","name":"bad\033[31mname"}\n' > "$SH/.claude/sessions/7.json"
check "registry name with an escape code is printed without it" \
  '[ "$(sl "$TMP/bin-nojq" "{\"session_id\":\"abc2\"}")" = "bad[31mname  $HOSTN" ]'
rm -f "$SH/.claude/sessions/7.json"

# Claude settings with empty hook shells come back byte for byte.
for shape in '{"hooks": {}}' '{"hooks": {"Stop": []}}' '{"statusLine": null, "model": "x"}'; do
  H="$TMP/brk-empty"; rm -rf "$H"; mkdir -p "$H/.claude"; printf '%s\n' "$shape" > "$H/.claude/settings.json"
  cp "$H/.claude/settings.json" "$TMP/c0"
  inst "$H"; rem "$H"
  check "remove restores $shape byte for byte, no backup left" \
    'cmp -s "$TMP/c0" "$H/.claude/settings.json" && [ ! -e "$H/.claude/settings.json.sprintbias-bak" ]'
done

# Grok inline ui table: a [ui.status_line] header would break it, so it is left alone.
H="$TMP/brk-inline"; mkdir -p "$H/.grok"; printf 'ui = { yolo = false }\n' > "$H/.grok/config.toml"
cp "$H/.grok/config.toml" "$TMP/g0"
inst "$H"
check "grok inline ui = {...}: config left byte for byte, still valid" \
  'cmp -s "$TMP/g0" "$H/.grok/config.toml" && [ ! -e "$H/.grok/config.toml.sprintbias-bak" ] && toml_ok "$H/.grok/config.toml"'

# Claude hooks in an unknown shape: Claude is skipped, Grok still set up.
H="$TMP/brk-shape"; mkdir -p "$H/.claude" "$H/.grok"; printf '{"hooks": []}\n' > "$H/.claude/settings.json"
cp "$H/.claude/settings.json" "$TMP/c0"
inst "$H"
check "claude hooks as a list: Claude untouched, Grok still set up with its own hook" \
  'cmp -s "$TMP/c0" "$H/.claude/settings.json" && [ "$(grok_blocks "$H/.grok/config.toml")" = 1 ] && [ -e "$H/.grok/hooks/sprintbias-reply-done.json" ]'

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" = 0 ]
