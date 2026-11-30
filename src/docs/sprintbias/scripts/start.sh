#!/usr/bin/env bash
# start.sh — One front door: from what you want to a first small win.
# See: ./sprint.sh help start. The flow lives in ai/start.md; this script only
# launches it, so an agent already in a chat can follow the same file in place.

set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib.sh"

# After `start` come the person's words ("a booking page for my salon") and the
# files or folders they already have. An argument is a path when it exists, or
# when it reads like one (starts with / ./ ../ ~, or ends in a document or
# image extension) so a mistyped name is reported instead of read as words.
_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
_CALLER="${SPRINTBIAS_CALLER_DIR:-$PWD}"
[ -d "$_CALLER" ] || _CALLER="$_ROOT"
_words=() _paths=() _IDEA=""
_IDEAS_DIR="$(cd "$_ROOT/docs/ideas" 2>/dev/null && pwd -P || true)"
_sb_idea_of() {  # prints docs/ideas/<name>.md when $1 is an existing idea file, else nothing
  local a="$1" f d b
  while [ "${a#./}" != "$a" ]; do a="${a#./}"; done
  for f in "$a" "$_CALLER/$a" "$_ROOT/$a"; do
    case "$f" in /*) ;; *) continue ;; esac
    [ -f "$f" ] || continue
    d="$(cd "$(dirname "$f")" 2>/dev/null && pwd -P)" || continue
    b="$(basename "$f")"
    if [ -n "$_IDEAS_DIR" ] && [ "$d" = "$_IDEAS_DIR" ] && [[ "$b" == [!.]*.md ]]; then
      echo "docs/ideas/$b"; return 0
    fi
  done
  return 0
}
for _a in "$@"; do
  _p="$_a"
  [ "${_p#/}" = "$_p" ] && _p="$_CALLER/$_a"
  # The first existing idea file is the idea to resume; any other path,
  # a second idea included, is a source to bring in.
  if [ -z "$_IDEA" ]; then
    _IDEA="$(_sb_idea_of "$_a")"
    [ -n "$_IDEA" ] && continue
  fi
  _lc="$(printf '%s' "$_a" | tr '[:upper:]' '[:lower:]')"
  if [ -e "$_p" ] || [ -L "$_p" ] \
     || [[ "$_a" =~ ^(/|\./|\.\./|~/) ]] \
     || [[ "$_lc" =~ \.(docx?|odt|rtf|txt|md|markdown|html?|pdf|pages|png|jpe?g|gif|heic|webp)$ ]]; then
    _paths+=("$_a")  # as typed, so every line names it the way the person did
  else
    _words+=("$_a")
  fi
done
_SAID="${_words[*]+"${_words[*]}"}"

echo "▸ Starting: tell the AI what you want, in your own words."
echo ""

# Intake: every path goes through import-doc.py into one new folder under
# docs/ideas/sources/. Without a working python3 (a stock Mac's /usr/bin/python3
# stub exits non-zero), the originals are copied as-is into the same pattern.
# Resuming an idea, its own folder (the first docs/ideas/sources/ path on its
# **Sources:** line, when that folder exists) takes the new files instead.
_SOURCES="" _INTO=""
if [ -n "$_IDEA" ]; then
  # Only the session folder itself (one level under sources/), so a line that
  # names a file inside it, or ends in a Windows CR, still finds the folder.
  _INTO="$(grep -m1 '^\*\*Sources:\*\*' "$_ROOT/$_IDEA" | tr -d '\r' | grep -oE 'docs/ideas/sources/[^][/ `,;()"'"'"']+' | head -n 1 || true)"
  { [ -n "$_INTO" ] && [ -d "$_ROOT/$_INTO" ]; } || _INTO=""
fi
_sb_kept_as_is() {  # copy the paths into the sources folder; prints its path
  local base="$_ROOT/docs/ideas/sources" stamp dest n=1 src name target m came=0 rs rd
  if [ -n "$_INTO" ]; then
    dest="$_ROOT/$_INTO"
  else
    stamp="$(date +%Y-%m-%d-%H%M)"
    mkdir -p "$base" || return 1
    dest="$base/$stamp"
    while ! mkdir "$dest" 2>/dev/null; do
      n=$((n + 1)); dest="$base/$stamp-$n"
      [ "$n" -gt 99 ] && return 1
    done
  fi
  for src in "$@"; do
    name="$(basename "$src")"
    if [ ! -e "$src" ] && [ ! -L "$src" ]; then
      echo "  skipped    $src: no such file or folder" >&2; continue
    fi
    # A folder that holds dest (`start .`) would copy into itself.
    if [ -d "$src" ] && rs="$(cd "$src" 2>/dev/null && pwd -P)" && rd="$(cd "$dest" && pwd -P)"; then
      case "$rd/" in "${rs%/}"/*)
        echo "  skipped    $src: it holds the folder files are copied into" >&2; continue ;;
      esac
    fi
    target="$name"; m=1
    while [ -e "$dest/$target" ] || [ -L "$dest/$target" ]; do
      m=$((m + 1))
      case "$name" in
        ?*.*) target="${name%.*}-$m.${name##*.}" ;;
        *)    target="$name-$m" ;;
      esac
    done
    if cp -R "$src" "$dest/$target" 2>/dev/null; then
      came=$((came + 1))
    else
      echo "  skipped    $src: could not be read" >&2
    fi
  done
  if [ "$came" -eq 0 ]; then [ -n "$_INTO" ] || rmdir "$dest" 2>/dev/null; return 1; fi
  echo "Kept $came of $# as-is (no working python3 to make readable copies) in ${dest#"$_ROOT"/}" >&2
  echo "${dest#"$_ROOT"/}"
}
if [ "${#_paths[@]}" -gt 0 ]; then
  echo "▸ Bringing in your files"
  if python3 -c 'import sys' >/dev/null 2>&1; then
    _into_args=()
    [ -n "$_INTO" ] && _into_args=(--into "$_ROOT/$_INTO")
    _rc=0
    _out="$(cd "$_CALLER" && python3 "$_ROOT/docs/sprintbias/scripts/import-doc.py" ${_into_args[@]+"${_into_args[@]}"} -- "${_paths[@]}" 2>&1)" || _rc=$?
    printf '%s\n' "$_out"
    _last="$(printf '%s\n' "$_out" | tail -n 1)"
    # Exit 0 means at least one file came in; the folder is then the last line.
    # On nothing-came-in it exits 1, and an --into folder stays though empty of new files.
    [ "$_rc" -eq 0 ] && [ -n "$_last" ] && (cd "$_ROOT" && [ -d "$_last" ]) && _SOURCES="$_last"
  else
    _SOURCES="$(cd "$_CALLER" && _sb_kept_as_is "${_paths[@]}")" || true
  fi
  [ -z "$_SOURCES" ] && echo "No files came in; the conversation starts without them."
  echo ""
fi

_MODEL="$(sprintbias_tier_model IDEA)"
_model_args=()
[ -n "$_MODEL" ] && _model_args=(--model "$_MODEL")

APPEND_PROMPT="You help a person go from what they want to a first small win they can see. They may know nothing about software.
$(sprintbias_orient session)

Read docs/sprintbias/ai/start.md and follow it: take in what they have, outline it, plan the smallest win, offer to build. Draft first, then ask one multiple-choice question at a time with a (suggested) pick.
$(sprintbias_consequence_rule)"

if [ -n "$_IDEA" ]; then
  APPEND_PROMPT="$APPEND_PROMPT

THEIR IDEA: they are coming back to $_IDEA. Read it${_INTO:+ and its sources folder $_INTO/} first and continue it, as ## Coming back to an idea in docs/sprintbias/ai/start.md says: work in that file instead of creating a new idea."
fi

if [ -n "$_SOURCES" ]; then
  APPEND_PROMPT="$APPEND_PROMPT

THEIR FILES: what the person brought came in to $_SOURCES/. Read everything there before you draft (beside each document sits <name>.md, its text). Files they drop in later go into the same folder, as ## Files they bring in docs/sprintbias/ai/start.md says."
elif [ "${#_paths[@]}" -gt 0 ]; then
  APPEND_PROMPT="$APPEND_PROMPT

THEIR FILES: none came in (each path they named was missing or unreadable). Tell them in one line and ask them to drop the files in again."
fi

# Live multi-turn Q&A needs an interactive-capable CLI on a real TTY. When exec
# cannot offer one, run the one pass in ai/start.md and say so (same contract as chat).
if [ "$(sprintbias_ai_mode)" = "exec" ] && ! sprintbias_interactive_ok; then
  echo -e "${YELLOW}Note: a live conversation needs an interactive-capable AI CLI (claude or grok) in a real terminal.${NC}"
  echo -e "${YELLOW}Drafting everything in one pass instead. For the full experience, see ./sprint.sh help chat${NC}"
  echo ""
  APPEND_PROMPT="$APPEND_PROMPT

ONE PASS: no one can answer questions in this run. Follow ## One pass in docs/sprintbias/ai/start.md: draft every step, take each (suggested) pick, record it as - Decided:, and end with a Next: line naming the command to run."
fi

if [ -n "$_SAID" ]; then
  _OPENING="The person said: $_SAID"
elif [ -n "$_IDEA" ]; then
  _OPENING="The person is back to continue $_IDEA. Say in one line where it stands, then go on from its first open gap."
elif [ -n "$_SOURCES" ]; then
  _OPENING="The person brought files to $_SOURCES/. Say in one line what came in, then draft from them."
else
  _OPENING="Greet the person in one line and ask what they want to make or change. Ask them to share any notes or documents they have."
fi

# In a terminal the build offer comes after the session, from this script, so
# `work` never runs nested inside the conversation; in a chat the agent asks.
_MODE="$(sprintbias_ai_mode)"
if [ "$_MODE" = "emit" ]; then
  APPEND_PROMPT="$APPEND_PROMPT

IN THIS CHAT: you are the session. Follow ## Already in a chat in docs/sprintbias/ai/start.md."
fi
if [ "$_MODE" = "exec" ] && sprintbias_interactive_ok; then
  APPEND_PROMPT="$APPEND_PROMPT

THE TERMINAL ASKS: this session runs in a terminal that offers to build the plan once the session ends. Skip step 4 in docs/sprintbias/ai/start.md: after the summary, tell them to exit the session (/exit) to be asked."
fi

_sb_plan_ids() {  # the plan ids in docs/plans/, one per line
  local f b
  for f in "$_ROOT"/docs/plans/[0-9]*.md; do
    [ -f "$f" ] || continue
    b="$(basename "$f")"; echo "${b%%[!0-9]*}"
  done
}
_PLANS_BEFORE="$(_sb_plan_ids)"

_rc=0
sprintbias_run_interactive \
  --append-system-prompt "$APPEND_PROMPT" \
  ${_model_args[@]+"${_model_args[@]}"} \
  --tools "Read,Edit,Write,Bash" \
  --name "start" \
  "$_OPENING" || _rc=$?
[ "$_MODE" = "emit" ] && exit "$_rc"
[ "$_rc" -eq 0 ] || exit "$_rc"

# The plan the session made: the highest-numbered plan id that is new.
_NEW_PLAN="$(_sb_plan_ids | grep -vxF -f <(printf '%s\n' "$_PLANS_BEFORE") | sort -n | tail -n 1 || true)"
echo ""
if [ -z "$_NEW_PLAN" ]; then
  echo "No plan yet. Next: ./sprint.sh status"
  exit 0
fi
if [ -t 0 ] && [ -t 1 ]; then
  _ans=""
  printf 'Build it now? [Y/n] '
  if read -r _ans; then
    case "$_ans" in
      ""|[Yy]|[Yy][Ee][Ss])
        exec bash "$_ROOT/sprint.sh" work plan "$_NEW_PLAN" ;;
    esac
  else
    echo ""
  fi
fi
echo "Next: ./sprint.sh work plan $_NEW_PLAN"
