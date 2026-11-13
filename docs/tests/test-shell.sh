#!/usr/bin/env bash
# Each check is a string run by eval, so its $vars expand at check time.
# shellcheck disable=SC2016,SC2034
# Test: shell prompt files (docs/sprintbias/shell/) and `sprint shell`
# (scripts/shell.sh), plus the AI status line and reply-done hook fed sample
# Claude Code and Grok Build JSON, and install --statusline against fixture
# settings. Renders the prompt in a temp git repo for zsh and bash,
# and runs install / install / remove against a temp HOME checking one block,
# a byte-exact restore, and that nothing outside our block changes.

set -euo pipefail

PASS=0
FAIL=0
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SHELL_DIR="$ROOT/docs/sprintbias/shell"
SCRIPT="$ROOT/docs/sprintbias/scripts/shell.sh"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

ok()   { echo "  PASS: $1"; PASS=$((PASS + 1)); }
bad()  { echo "  FAIL: $1"; FAIL=$((FAIL + 1)); }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }

# ── Syntax ───────────────────────────────────────────────────────────
echo "Syntax"
check "prompt.bash parses"  'bash -n "$SHELL_DIR/prompt.bash"'
check "shell.sh parses"     'bash -n "$SCRIPT"'
check "statusline.sh parses" 'bash -n "$SHELL_DIR/statusline.sh"'
check "reply-done.sh parses" 'bash -n "$SHELL_DIR/reply-done.sh"'
check "shell_ai.py compiles" 'python3 -c "import ast,sys; ast.parse(open(sys.argv[1]).read())" "$ROOT/docs/sprintbias/scripts/shell_ai.py"'
if command -v zsh >/dev/null 2>&1; then
  check "prompt.zsh parses" 'zsh -n "$SHELL_DIR/prompt.zsh"'
fi

# ── A git repo to render in ──────────────────────────────────────────
REPO="$TMP/repo"
mkdir -p "$REPO"
(
  cd "$REPO"
  # A fresh repo whose (unborn) branch is main — no commit needed.
  git init -q
  printf 'ref: refs/heads/main\n' > .git/HEAD
)

# ── bash ─────────────────────────────────────────────────────────────
echo "bash prompt"
render_bash() {  # render_bash "<extra env>" → __sb_branch|PS1
  # shellcheck disable=SC2086  # $1 is "" or one NAME=value word
  env -u NO_COLOR TERM=dumb $1 bash --norc --noprofile -i -c '
    . "'"$SHELL_DIR"'/prompt.bash"
    . "'"$SHELL_DIR"'/prompt.bash"      # twice: must not double-register
    cd "'"$REPO"'"; __sb_precmd
    printf "%s|%s|%s\n" "$__sb_branch" "$PROMPT_COMMAND" "$PS1"
  ' 2>/dev/null
}
out="$(render_bash "")"
check "clean repo shows (main)"           '[[ "$out" == " (main)|"* ]]'
check "PROMPT_COMMAND has hook once"      '[ "$(printf "%s" "$out" | grep -o __sb_precmd | wc -l | tr -d " ")" = 1 ]'
check "PS1 has host, path, clock"         '[[ "$out" == *"\\h"*"\\w"*"\\D{"* ]]'
check "PS1 has color codes"               '[[ "$out" == *"\\e["* ]]'
out_nc="$(render_bash "NO_COLOR=1")"
check "NO_COLOR drops color codes"        '[[ "$out_nc" != *"\\e["* ]]'
out_ssh="$(render_bash "SSH_CONNECTION=1.2.3.4")"
check "SSH turns host bold red"           '[[ "$out_ssh" == *"1;31m"* ]]'
echo change > "$REPO/file.txt"; (cd "$REPO" && git add file.txt)
out="$(render_bash "")"
check "dirty repo shows (main*)"          '[[ "$out" == " (main*)|"* ]]'
check "hook keeps the last exit status" \
  '[ "$(TERM=dumb bash --norc -i -c ". \"$SHELL_DIR/prompt.bash\"; (exit 7); __sb_precmd; echo \$?" 2>/dev/null)" = 7 ]'
check "non-interactive bash: no effect" \
  '[ "$(bash --norc -c ". \"$SHELL_DIR/prompt.bash\"; type __sb_precmd >/dev/null 2>&1 && echo yes || echo no")" = no ]'

# Breaker edges: odd settings, look-alike home folders, branch names with prompt codes.
check "bash: bad SPRINTBIAS_SLOW is silent, falls back to 3" \
  '[ "$(TERM=dumb SPRINTBIAS_SLOW=abc bash --norc -i -c ". \"$SHELL_DIR/prompt.bash\"; __sb_start=\$((SECONDS-1)); __sb_precmd; echo \"[\$__sb_slow]\"" 2>&1 | grep -v "job control")" = "[]" ]'
mkdir -p "$TMP/home" "$TMP/homeless/sub"
check "bash title: ~ only inside home, not a look-alike folder" \
  '[ "$(cd "$TMP/homeless" && HOME="$TMP/home" TERM=xterm bash --norc -i -c ". \"$SHELL_DIR/prompt.bash\"; __sb_title" 2>/dev/null)" = $'"'"'\e]0;'"'"'"${USER:-}@${HOSTNAME%%.*}: $TMP/homeless"$'"'"'\a'"'"' ]'
check "bash title: ~ inside home" \
  '[[ "$(cd "$TMP/home" && HOME="$TMP/home/" TERM=xterm bash --norc -i -c ". \"$SHELL_DIR/prompt.bash\"; __sb_title" 2>/dev/null)" == *": ~"$'"'"'\a'"'"' ]]'
check "bash clock: day without leading zero (Oct 4)" '[[ "$out" == *"%a %b %-d %H"* ]]'

# ── zsh ──────────────────────────────────────────────────────────────
if command -v zsh >/dev/null 2>&1; then
  echo "zsh prompt"
  zout="$(TERM=dumb zsh -f -i -c '
    source "'"$SHELL_DIR"'/prompt.zsh"
    source "'"$SHELL_DIR"'/prompt.zsh"
    cd "'"$REPO"'"; __sb_precmd
    print -r -- "${__sb_branch}|${(j: :)precmd_functions}|${(j: :)preexec_functions}"
    print -rP -- "$PROMPT"
  ' 2>/dev/null)"
  check "dirty repo shows (main*)"        '[[ "$zout" == " (main*)|"* ]]'
  check "precmd hook registered once"     '[ "$(printf "%s" "$zout" | head -1 | grep -o __sb_precmd | wc -l | tr -d " ")" = 1 ]'
  check "rendered prompt has branch"      '[[ "$zout" == *"repo"*"(main*)"* ]]'
  check "zsh clock: day without leading zero (Oct 4)" '[[ "$(TERM=dumb zsh -f -i -c "source \"$SHELL_DIR/prompt.zsh\"; print -r -- \$RPROMPT" 2>/dev/null)" == *"%a %b %f %H"* ]]'
  # User options that change how zsh code runs must not change the prompt.
  zopt() {  # zopt "<setopt options>" "<code after sourcing>"
    TERM=xterm zsh -f -i -c "${1:+setopt $1;} source \"$SHELL_DIR/prompt.zsh\"; cd \"$REPO\"; $2" 2>&1
  }
  check "zsh nounset + warn_create_global: no errors, hook registered" \
    '[ "$(zopt "nounset warn_create_global" "__sb_preexec x >/dev/null; __sb_precmd >/dev/null; print -r -- \"\$__sb_branch|\${(j: :)precmd_functions}\"")" = " (main*)|__sb_precmd" ]'
  check "zsh ksh_arrays: title keeps the whole command" \
    '[[ "$(zopt ksh_arrays "__sb_preexec \"sleep 1\"")" == *"— sleep 1"$'"'"'\a'"'"' ]]'
  check "zsh sh_word_split: branch still found" \
    '[ "$(zopt sh_word_split "__sb_precmd >/dev/null; print -r -- \"\$__sb_branch\"")" = " (main*)" ]'
  check "zsh multi-line command: title shows the first line only" \
    '[ "$(zopt "" "__sb_preexec \"echo a"$'"'"'\n'"'"'"echo b\"" | grep -c "echo b")" = 0 ]'
  check "zsh bad SPRINTBIAS_SLOW: falls back to 3, no 0s on every command" \
    '[ "$(SPRINTBIAS_SLOW=abc zopt "" "__sb_start=\$((SECONDS-1)); __sb_precmd >/dev/null; print -r -- \"[\$__sb_slow]\"")" = "[]" ]'
  check "zsh branch with prompt codes and \$(...) prints literally" \
    '[[ "$(cd "$REPO" && printf "ref: refs/heads/x%%F{red}\$(id)\n" > .git/HEAD && TERM=dumb zsh -f -i -c "source \"$SHELL_DIR/prompt.zsh\"; __sb_precmd; print -rP -- \"\$PROMPT\"" 2>/dev/null; printf "ref: refs/heads/main\n" > .git/HEAD)" == *"(x%F{red}\$(id)*)"* ]]'
  check "non-interactive zsh: no effect" \
    '[ "$(zsh -f -c "source \"$SHELL_DIR/prompt.zsh\"; (( \$+functions[__sb_precmd] )) && echo yes || echo no")" = no ]'
fi

# ── install / install / remove ───────────────────────────────────────
echo "install and remove"
run() { env -u CLAUDE_CONFIG_DIR -u GROK_HOME HOME="$1" XDG_CONFIG_HOME='' ZDOTDIR='' SHELL=/bin/zsh bash "$SCRIPT" "${@:2}" >/dev/null 2>&1; }
blocks() { grep -c '^# >>> sprintbias shell >>>$' "$1" 2>/dev/null || true; }

for sh in zsh bash; do
  H="$TMP/home-$sh"; mkdir -p "$H"
  rc="$H/.zshrc"; [ "$sh" = bash ] && rc="$H/.bashrc"
  printf 'export FOO=1\nalias ll="ls -l"\n' > "$rc"
  printf 'set -g mouse off' > "$H/.tmux.conf"     # no trailing newline on purpose
  cp "$rc" "$TMP/orig-rc"; cp "$H/.tmux.conf" "$TMP/orig-tmux"

  run "$H" install "--$sh" --tmux --yes
  run "$H" install "--$sh" --tmux --yes
  check "$sh: one block after two installs"  '[ "$(blocks "$rc")" = 1 ]'
  check "$sh: tmux one block"                '[ "$(blocks "$H/.tmux.conf")" = 1 ]'
  check "$sh: tmux user line kept intact"    'grep -qx "set -g mouse off" "$H/.tmux.conf"'
  check "$sh: files copied"                  '[ -f "$H/.config/sprintbias/shell/prompt.$sh" ]'
  check "$sh: backup made"                   'cmp -s "$TMP/orig-rc" "$rc.sprintbias-bak"'
  check "$sh: block uses \$HOME, not a fixed path" 'grep -qF "\$HOME/.config/sprintbias/shell/prompt.$sh" "$rc"'
  if command -v "$sh" >/dev/null 2>&1; then
    check "$sh: block loads in a real shell" \
      '[ "$(HOME="$H" TERM=dumb $sh -i -c "echo \${__sb_host_c+loaded}" 2>/dev/null </dev/null)" = loaded ]'
  fi

  echo "# added by the user later" >> "$rc"
  printf '# added by the user later\n' >> "$TMP/orig-rc"
  echo "set -g history-limit 9" >> "$H/.tmux.conf"   # after our block, in a file we newline-fixed
  printf '\nset -g history-limit 9\n' >> "$TMP/orig-tmux"
  run "$H" remove --yes
  check "$sh: rc restored byte for byte"     'cmp -s "$TMP/orig-rc" "$rc"'
  check "$sh: tmux restored byte for byte"   'cmp -s "$TMP/orig-tmux" "$H/.tmux.conf"'
  check "$sh: copied files gone"             '[ ! -d "$H/.config/sprintbias" ]'
  check "$sh: backup kept (file changed since)" '[ -e "$rc.sprintbias-bak" ]'
done

# A shell file we had to create is removed again.
H="$TMP/home-new"; mkdir -p "$H"
run "$H" install --bash --yes
check "new: .bashrc created with block"  '[ "$(blocks "$H/.bashrc")" = 1 ]'
check "new: only picked parts installed" '[ ! -e "$H/.zshrc" ] && [ ! -e "$H/.tmux.conf" ]'
run "$H" remove --yes
check "new: created .bashrc removed"     '[ ! -e "$H/.bashrc" ] && [ ! -e "$H/.bash_profile" ]'

# Login file: a ~/.profile that loads ~/.bashrc (Ubuntu) needs no block; one
# that does not gets the block itself — and no ~/.bash_profile is created to
# hide it.
H="$TMP/home-ubuntu"; mkdir -p "$H"
printf '. "$HOME/.bashrc"\n' > "$H/.profile"; cp "$H/.profile" "$TMP/orig-profile"
run "$H" install --bash --yes
check "login: .profile that loads .bashrc untouched" 'cmp -s "$TMP/orig-profile" "$H/.profile" && [ ! -e "$H/.bash_profile" ]'
run "$H" remove --yes
H="$TMP/home-profile"; mkdir -p "$H"
printf 'export PATH="$HOME/bin:$PATH"\n' > "$H/.profile"; cp "$H/.profile" "$TMP/orig-profile"
run "$H" install --bash --yes
check "login: other .profile gets the block" '[ "$(blocks "$H/.profile")" = 1 ] && [ ! -e "$H/.bash_profile" ]'
run "$H" remove --yes
check "login: .profile restored, backup cleaned" 'cmp -s "$TMP/orig-profile" "$H/.profile" && [ ! -e "$H/.profile.sprintbias-bak" ]'

# Several picks at once: zsh + bash + tmux in one go, one block each.
H="$TMP/home-all"; mkdir -p "$H"
run "$H" install --zsh --bash --tmux --yes
check "all: zsh, bash, tmux each one block" \
  '[ "$(blocks "$H/.zshrc")$(blocks "$H/.bashrc")$(blocks "$H/.tmux.conf")" = 111 ]'
run "$H" remove --yes
check "all: everything removed" '[ ! -e "$H/.zshrc" ] && [ ! -e "$H/.bashrc" ] && [ ! -e "$H/.tmux.conf" ]'

# --yes with no picks: the login shell only (plus tmux when installed).
H="$TMP/home-default"; mkdir -p "$H"
run "$H" install --yes      # run() sets SHELL=/bin/zsh
check "default: login shell (zsh) set up" '[ "$(blocks "$H/.zshrc")" = 1 ] && [ ! -e "$H/.bashrc" ]'

# Asks first: without a terminal and without --yes, nothing changes.
H="$TMP/home-ask"; mkdir -p "$H"
HOME="$H" XDG_CONFIG_HOME='' bash "$SCRIPT" install --bash </dev/null >/dev/null 2>&1 && rc_ask=0 || rc_ask=$?
check "no tty, no --yes: refuses"        '[ "$rc_ask" != 0 ] && [ ! -e "$H/.bashrc" ]'

# ── AI status line (statusline.sh + reply-done.sh) ───────────────────
echo "AI status line"
SL="$SHELL_DIR/statusline.sh"; RD="$SHELL_DIR/reply-done.sh"
SH="$TMP/sl-home"; mkdir -p "$SH/.claude/sessions"
HOSTN="$(uname -n)"; HOSTN="${HOSTN%%.*}"
CSID="7a267199-e3ca-4d36-919c-7cb6928af40c"
GSID="019a2b3c-4d5e-7f80-9a1b-2c3d4e5f6a7b"
printf '{"pid":4242,"sessionId":"%s","cwd":"/tmp/p","name":"orcha","kind":"interactive"}\n' "$CSID" > "$SH/.claude/sessions/4242.json"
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
    '[[ "$out_c" =~ ^orcha\ \ $HOSTN\ \ ctx:43%\ \ \$1\.37\ session\ \ done\ $STAMP_RE$ ]]'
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
  '[ "$(sl "$P" "{\"session_id\":\"$CSID\"}")" = "orcha  $HOSTN" ]'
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

# ── install --statusline / remove ────────────────────────────────────
echo "status line install and remove"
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
run "$H" install --statusline --yes
run "$H" install --statusline --yes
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
check "status names both tools" '[[ "$(env -u CLAUDE_CONFIG_DIR -u GROK_HOME HOME="$H" XDG_CONFIG_HOME="" NO_COLOR=1 bash "$SCRIPT")" == *"Claude Code Grok Build"* ]]'
check "installed command runs and prints a line" \
  '[ -n "$(printf "%s" "$GROK_IN" | HOME="$H" XDG_CONFIG_HOME="" bash -c "$(jget "$CS" "d[\"statusLine\"][\"command\"]")")" ]'
run "$H" remove --yes
check "remove: Claude settings restored byte for byte" 'cmp -s "$TMP/c0" "$CS" && [ ! -e "$CS.sprintbias-bak" ]'
check "remove: Grok config restored byte for byte"     'cmp -s "$TMP/g0" "$GC" && [ ! -e "$GC.sprintbias-bak" ]'
check "remove: user's Grok hook file kept"             '[ -e "$H/.grok/hooks/user.json" ]'

# A hand edit after install survives remove; only our entries go.
H="$TMP/ai-edit"; ai_home "$H"; CS="$H/.claude/settings.json"
run "$H" install --statusline --yes
python3 -c 'import json,sys; p=sys.argv[1]; d=json.load(open(p)); d["theme"]="dark"; json.dump(d,open(p,"w"))' "$CS"
echo 'extra = 1' >> "$H/.grok/config.toml"
run "$H" remove --yes
check "edit: Claude keeps the later key, loses only ours" \
  '[ "$(jget "$CS" "d[\"theme\"], \"statusLine\" in d, len(d[\"hooks\"][\"Stop\"])")" = "('"'"'dark'"'"', False, 1)" ]'
check "edit: Grok keeps the later line, block gone" 'grep -qx "extra = 1" "$H/.grok/config.toml" && [ "$(grok_blocks "$H/.grok/config.toml")" = 0 ]'

# Keep what is there: each tool's own status line stays under --yes.
H="$TMP/ai-keep"; ai_home "$H"; CS="$H/.claude/settings.json"; GC="$H/.grok/config.toml"
python3 -c 'import json,sys; p=sys.argv[1]; d=json.load(open(p)); d["statusLine"]={"type":"command","command":"~/mine.sh"}; json.dump(d,open(p,"w"),indent=2)' "$CS"
printf '\n[ui.status_line]\ntype = "builtin"\nitems = ["cwd", "model"]\n' >> "$GC"
cp "$CS" "$TMP/c0"; cp "$GC" "$TMP/g0"
keep_out="$(env -u CLAUDE_CONFIG_DIR -u GROK_HOME HOME="$H" XDG_CONFIG_HOME='' bash "$SCRIPT" install --statusline --yes 2>&1)"
check "keep: install says each already has its own" \
  '[[ "$keep_out" == *"Claude Code already has its own status line"* && "$keep_out" == *"Grok Build already has its own status line"* ]]'
check "keep: both files untouched" 'cmp -s "$TMP/c0" "$CS" && cmp -s "$TMP/g0" "$GC" && [ ! -e "$CS.sprintbias-bak" ]'

# Replace on a typed yes, and remove puts theirs back (a real terminal via pty).
answer_yes() {  # answer_yes HOME args… → runs shell.sh in a pty, answering y to every question
  python3 - "$SCRIPT" "$@" <<'PY'
import os, pty, sys, select
script, home, args = sys.argv[1], sys.argv[2], sys.argv[3:]
env = {k: v for k, v in os.environ.items() if k not in ("CLAUDE_CONFIG_DIR", "GROK_HOME")}
env.update(HOME=home, XDG_CONFIG_HOME="", NO_COLOR="1")
pid, fd = pty.fork()
if pid == 0:
    os.execvpe("bash", ["bash", script] + args, env)
buf = b""
while True:
    r, _, _ = select.select([fd], [], [], 10)
    if not r:
        break
    try:
        chunk = os.read(fd, 1024)
    except OSError:
        break
    if not chunk:
        break
    buf += chunk
    if buf.rstrip().endswith((b"[y/N]", b"[Y/n]")):
        os.write(fd, b"y\n")
        buf = b""
os.waitpid(pid, 0)
PY
}
answer_yes "$H" install --statusline >/dev/null 2>&1
check "replace: Claude status line is ours" '[[ "$(jget "$CS" "d[\"statusLine\"][\"command\"]")" == *sprintbias* ]]'
check "replace: Grok's own section set aside, ours in" \
  'grep -q "^# sprintbias-off: \[ui.status_line\]" "$GC" && [ "$(grok_blocks "$GC")" = 1 ]'
check "replace: Grok config still valid TOML" 'toml_ok "$GC"'
run "$H" remove --yes
check "replace: remove restores both files byte for byte" 'cmp -s "$TMP/c0" "$CS" && cmp -s "$TMP/g0" "$GC"'

# Grok only: it gets its own hook file; remove takes it away.
H="$TMP/ai-grok"; mkdir -p "$H/.grok"
run "$H" install --statusline --yes
check "grok only: config created with block, own Stop hook file" \
  '[ "$(grok_blocks "$H/.grok/config.toml")" = 1 ] && [ "$(ours_stop "$H/.grok/hooks/sprintbias-reply-done.json")" = 1 ] && [ ! -e "$H/.claude" ]'
run "$H" remove --yes
check "grok only: config and hook file gone" '[ ! -e "$H/.grok/config.toml" ] && [ ! -e "$H/.grok/hooks" ]'

# Grok told to skip Claude hooks: it needs its own hook even with Claude set up.
H="$TMP/ai-compat"; ai_home "$H"
printf '\n[compat.claude]\nhooks = false\n' >> "$H/.grok/config.toml"
run "$H" install --statusline --yes
check "compat off: Grok gets its own Stop hook file" '[ -e "$H/.grok/hooks/sprintbias-reply-done.json" ]'
run "$H" remove --yes
check "compat off: remove takes the hook file back" '[ ! -e "$H/.grok/hooks/sprintbias-reply-done.json" ] && [ -e "$H/.grok/hooks/user.json" ]'

# Claude folder with no settings file yet: created, then removed again.
H="$TMP/ai-new"; mkdir -p "$H/.claude"
run "$H" install --statusline --yes
check "new: settings.json created with ours" '[ "$(ours_stop "$H/.claude/settings.json")" = 1 ]'
run "$H" remove --yes
check "new: created settings.json removed" '[ ! -e "$H/.claude/settings.json" ]'

# Broken JSON is left alone; the other tool still gets set up.
H="$TMP/ai-bad"; mkdir -p "$H/.claude" "$H/.grok"; printf '{ "model": ' > "$H/.claude/settings.json"
cp "$H/.claude/settings.json" "$TMP/c0"
run "$H" install --statusline --yes
check "bad JSON: left byte for byte, Grok still set up" \
  'cmp -s "$TMP/c0" "$H/.claude/settings.json" && [ "$(grok_blocks "$H/.grok/config.toml")" = 1 ]'

# No AI tool here: nothing changes.
H="$TMP/ai-none"; mkdir -p "$H"
run "$H" install --statusline --yes
check "no AI tools: nothing written" '[ ! -e "$H/.config" ] && [ ! -e "$H/.claude" ] && [ ! -e "$H/.grok" ]'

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
  run "$H" install --statusline --yes; run "$H" remove --yes
  check "remove restores $shape byte for byte, no backup left" \
    'cmp -s "$TMP/c0" "$H/.claude/settings.json" && [ ! -e "$H/.claude/settings.json.sprintbias-bak" ]'
done

# Grok inline ui table: a [ui.status_line] header would break it, so it is left alone.
H="$TMP/brk-inline"; mkdir -p "$H/.grok"; printf 'ui = { yolo = false }\n' > "$H/.grok/config.toml"
cp "$H/.grok/config.toml" "$TMP/g0"
run "$H" install --statusline --yes
check "grok inline ui = {...}: config left byte for byte, still valid" \
  'cmp -s "$TMP/g0" "$H/.grok/config.toml" && [ ! -e "$H/.grok/config.toml.sprintbias-bak" ] && toml_ok "$H/.grok/config.toml"'

# Claude hooks in an unknown shape: Claude is skipped, Grok still set up.
H="$TMP/brk-shape"; mkdir -p "$H/.claude" "$H/.grok"; printf '{"hooks": []}\n' > "$H/.claude/settings.json"
cp "$H/.claude/settings.json" "$TMP/c0"
run "$H" install --statusline --yes
check "claude hooks as a list: Claude untouched, Grok still set up with its own hook" \
  'cmp -s "$TMP/c0" "$H/.claude/settings.json" && [ "$(grok_blocks "$H/.grok/config.toml")" = 1 ] && [ -e "$H/.grok/hooks/sprintbias-reply-done.json" ]'

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" = 0 ]
