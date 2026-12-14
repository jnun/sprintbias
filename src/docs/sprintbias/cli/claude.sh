#!/usr/bin/env bash
# docs/sprintbias/cli/claude.sh — Claude Code CLI profile for SprintBias
#
# Defines sprintbias_provider_exec(), which maps the provider-neutral interface used by
# SprintBias scripts to Claude Code's actual CLI flags.
#
# Sourced automatically by config.sh when SPRINTBIAS_CLI=claude (the default).
#
# Live progress: when a script requests buffered --output-format json but
# stderr is still a terminal, the run is upgraded to stream-json and each
# tool call is narrated on stderr as it happens, while stdout receives the
# same single result-JSON object the caller expected. Call sites that
# redirect stderr (parallel runners, captured audit output) automatically
# fall back to the quiet buffered path — no call-site changes needed.
# Control with SPRINTBIAS_STREAM: unset = auto (TTY), 1 = force on, 0 = off.
#
# Transient-failure recovery: a dropped connection mid-run ("API Error:
# Connection closed mid-response") wastes every turn already spent. When a
# non-interactive run fails transiently, this profile waits and RESUMES the
# same session ("pick up where you left off"), falling back to a fresh
# rerun when no session id is recoverable. Sessions are persisted for this
# reason. Control with SPRINTBIAS_RETRIES (default 2, 0 = off) and
# SPRINTBIAS_RETRY_WAIT (seconds between attempts, default 60).
#
# Wedged-stream recovery: the retry loop above only fires once the CLI call
# RETURNS a failure — it cannot rescue a request whose streaming response
# stalls mid-flight and never closes the socket. That failure mode has hung a
# single request for hours (one accepted request, zero events, no teardown).
# So every attempt runs under a silence watchdog: each stream event resets its
# clock, and an attempt that sends no event for SPRINTBIAS_ATTEMPT_TIMEOUT
# seconds (default 1800 = 30 min, 0 = off) is stopped with everything under it
# and returns 124, which the retry loop treats as transient and resumes. The
# limit is silence, not wall clock: a healthy worker running one long command
# keeps sending tool_progress heartbeats and is never stopped (#647). Bash +
# python3 only; without python3 the attempt runs unwatched.

# The watchdog: python3 -c "$_SPRINTBIAS_WATCH_PY" LIMIT MODE NARRATE ERRFILE CMD…
# Runs CMD with its stderr appended to ERRFILE and relays its stdout:
#   MODE raw    — every byte as it arrives (a caller that asked for stream-json)
#   MODE result — only the final type=="result" line, the shape of
#                 --output-format json; the whole stream when it has none, so a
#                 stopped attempt still shows its session id
# NARRATE 1 prints each tool call on stderr as it happens (live progress).
# Any output from CMD resets the clock; LIMIT seconds of silence (LIMIT > 0)
# stops CMD and its tree (TERM, SPRINTBIAS_KILL_GRACE seconds, KILL) and exits
# 124. Otherwise exits with CMD's status (128+N for a signal). INT, TERM and
# HUP are passed on to CMD. A CMD that ends while something it started still
# holds its stdout open ends the relay at once.
# No single quotes in this code — it is embedded in one.
_SPRINTBIAS_WATCH_PY="$(cat <<'PYEOF'
import json, os, select, signal, subprocess, sys, time
limit = int(sys.argv[1]); mode = sys.argv[2]; narrate = sys.argv[3] == "1"
err = open(sys.argv[4], "ab")
child = subprocess.Popen(sys.argv[5:], stdout=subprocess.PIPE, stderr=err)
err.close()

def pass_on(sig, frame):
    try:
        child.send_signal(sig)
    except OSError:
        pass
for s in (signal.SIGINT, signal.SIGTERM, signal.SIGHUP):
    if signal.getsignal(s) != signal.SIG_IGN:
        signal.signal(s, pass_on)

out = sys.stdout.buffer
def write(b):
    global out
    if out is None:
        return
    try:
        out.write(b); out.flush()
    except (BrokenPipeError, OSError):
        out = None

def tell(line):
    try:
        ev = json.loads(line)
    except ValueError:
        return
    if not isinstance(ev, dict):
        return
    t = ev.get("type")
    if t == "system" and ev.get("subtype") == "init" and ev.get("model"):
        print("  . session started (%s)" % ev["model"], file=sys.stderr, flush=True)
    elif t == "assistant":
        for blk in (ev.get("message") or {}).get("content") or []:
            if isinstance(blk, dict) and blk.get("type") == "tool_use":
                inp = blk.get("input") or {}
                detail = (inp.get("file_path") or inp.get("path")
                          or inp.get("pattern") or inp.get("command")
                          or inp.get("description") or "")
                detail = " ".join(str(detail).split())
                if len(detail) > 100:
                    detail = detail[:97] + "..."
                name = blk.get("name", "?")
                print("  . %s: %s" % (name, detail) if detail else "  . %s" % name,
                      file=sys.stderr, flush=True)

raw = bytearray(); part = b""; result = None
def take(data):
    global part, result
    if mode == "raw":
        write(data)
        if not narrate:
            return
    else:
        raw.extend(data)
    lines = (part + data).split(b"\n")
    part = lines.pop()
    for ln in lines:
        ln = ln.strip()
        if not ln:
            continue
        if narrate:
            tell(ln.decode("utf-8", "replace"))
        if mode == "result" and b"result" in ln:
            try:
                ev = json.loads(ln)
            except ValueError:
                continue
            if isinstance(ev, dict) and ev.get("type") == "result":
                result = ln

def tree(root):
    try:
        ps = subprocess.run(["ps", "-A", "-o", "pid=,ppid="], capture_output=True, text=True).stdout
    except OSError:
        return [root]
    kids = {}
    for row in ps.split("\n"):
        f = row.split()
        if len(f) == 2 and f[0].isdigit() and f[1].isdigit():
            kids.setdefault(int(f[1]), []).append(int(f[0]))
    found, todo = [], [root]
    while todo:
        p = todo.pop()
        found.append(p)
        todo.extend(kids.get(p, []))
    return found[::-1]

def stop():
    pids = tree(child.pid)
    for p in pids:
        try:
            os.kill(p, signal.SIGTERM)
        except OSError:
            pass
    try:
        grace = int(os.environ.get("SPRINTBIAS_KILL_GRACE", "2"))
    except ValueError:
        grace = 2
    end = time.monotonic() + grace
    while time.monotonic() < end and child.poll() is None:
        time.sleep(0.1)
    for p in pids:
        try:
            os.kill(p, signal.SIGKILL)
        except OSError:
            pass
    child.wait()

fd = child.stdout.fileno()
last = time.monotonic(); silent = False
while True:
    wait = 1.0
    if limit > 0:
        wait = max(0.0, min(wait, last + limit - time.monotonic()))
    r = select.select([fd], [], [], wait)[0]
    if r:
        data = os.read(fd, 65536)
        if not data:
            break
        last = time.monotonic()
        take(data)
        continue
    if child.poll() is not None:
        break
    if limit > 0 and time.monotonic() - last >= limit:
        silent = True
        stop()
        break

if part:
    take(b"\n")
if mode == "result":
    write(result + b"\n" if result is not None else bytes(raw))
if silent:
    sys.exit(124)
rc = child.wait()
sys.exit(128 - rc if rc < 0 else rc)
PYEOF
)"

# Terminal-result parser — the single authority on whether a run failed AND on
# the error text used to classify that failure. $out is NOT always just the
# terminal result object: work.sh requests --output-format stream-json directly,
# so the stream filter above never runs (it only fires on the json→stream-json
# auto-upgrade) and $out receives the RAW NDJSON event stream — intermediate
# tool_result blocks (a failed grep, a missing file), assistant prose across
# every turn, whole task files echoed by tools. Scanning that raw stream is the
# root of two bugs: a mid-task tool_result is_error:true fails a SUCCESSFUL run,
# and task prose that happens to contain "credit balance" / "API Error" /
# "max turns" misclassifies a GENUINE failure's retry disposition. So this parser
# reads the LAST type=="result" object alone:
#   exit status — 0 when that object reports is_error true, else 1 (the failed?
#     gate reads this).
#   stdout — the authoritative classification text, emitted ONLY when the result
#     actually errored: a reconstructed "subtype": "<subtype>" line (the retry
#     gate decides a cap from it) followed by the result string, or the errors
#     list when there is none (a spent budget). The caller greps THIS + the
#     CLI's own stderr, never the raw stream, so task content can't skew it.
# The result pick (NDJSON, single-line buffered json, pretty-printed object) is
# last_result in lib.sh's _SPRINTBIAS_RESULT_PICK_PY, run ahead of this code.
# No single quotes in this code — it is embedded in one.
_SPRINTBIAS_RESULT_PARSE_PY="$(cat <<'PYEOF'
import sys
raw = open(sys.argv[1], encoding="utf-8", errors="replace").read()
result, _ = last_result(raw)
if result is not None and result.get("is_error"):
    subtype = result.get("subtype") or "error"
    text = result.get("result") or ""
    # A spent budget carries no result text, only an errors list.
    errors = result.get("errors")
    if not text and isinstance(errors, list):
        text = "\n".join(str(e) for e in errors)
    sys.stdout.write("\"subtype\": \"%s\"\n%s" % (subtype, text))
    sys.exit(0)
sys.exit(1)
PYEOF
)"

# Canonical transient strings — the errors we KNOW a resume can clear. Retry is a
# denylist now (retry unless fatal or a deterministic cap, see below), so this is
# no longer the gate; it is a known-good short-circuit checked before the
# non-retry denylist, so a clear transient ("API Error: 500 …") always resumes
# even if its text happens to brush a denylist word.
_SPRINTBIAS_TRANSIENT_RE='API Error|Connection (closed|error|reset)|overloaded|rate.?limit|timed? ?out|50[023]|529'

# Failures a human must fix — expired/invalid credentials, a required re-login,
# an exhausted balance. These take PRECEDENCE over the transient check: the
# CLI often prefixes them with "API Error: 401 …", which would otherwise match
# the broad transient pattern above and burn the whole retry budget re-running
# something retrying can never repair. Matching here surfaces them at once.
_SPRINTBIAS_FATAL_RE='invalid.{0,12}(api.?key|token)|authentication_error|unauthoriz|/login|please (run|log|sign).{0,4}(in|/login)|OAuth|token (has )?expired|re-?authenticat|credit balance'

# Deterministic caps and malformed-invocation failures. Unlike a transient blip,
# the NEXT attempt of this loop would hit the identical wall (a turn cap continues
# in the run layer instead, lib.sh _sprintbias_continue) — a turn limit is still a turn
# limit, a budget cap still a budget cap, a bad flag still a bad flag — so
# retrying only wastes time and tokens. These are the ONLY non-fatal failures
# that skip the retry; every other observed failure (including novel crash
# strings like error_during_execution) is treated as transient and resumed. Kept
# tight and mostly keyed to the CLI's own structured/usage output so a task whose
# result merely mentions "budget" can't be mistaken for a budget cap. When the
# result carries a subtype the gate decides from that alone (see the classify
# step); this text pattern covers a run that died with no result object.
_SPRINTBIAS_NONRETRY_RE='max.?turns (reached|exceeded|limit)|reached.{0,8}max.?turns|max.?budget|maximum budget|budget (cap|limit|exceeded)|cost limit|[Uu]nknown (option|argument|flag)|[Uu]nrecognized (option|argument)|^[Uu]sage:'

sprintbias_provider_exec() {
  # ── Parse provider-neutral arguments ──────────────────────────────
  local prompt="" model="" max_turns="" tools="" permissions=""
  local output_format="" budget="" name="" system_prompt=""
  local skip_permissions=0 resume_from="" deny_commands=""
  local -a extra_args=()
  # What stopped the pass, for the run layer's turn-limit continuation (lib.sh
  # _sprintbias_continue): max_turns | budget | empty; and its session id.
  SPRINTBIAS_EXEC_STOP="" SPRINTBIAS_EXEC_SESSION=""

  while [ $# -gt 0 ]; do
    case "$1" in
      -p)                    prompt="$2";        shift 2 ;;
      --model)               model="$2";         shift 2 ;;
      --max-turns)           max_turns="$2";     shift 2 ;;
      --tools)               tools="$2";         shift 2 ;;
      --permissions)         permissions="$2";   shift 2 ;;
      --output-format)       output_format="$2"; shift 2 ;;
      --budget)              budget="$2";        shift 2 ;;
      --name)                name="$2";          shift 2 ;;
      --append-system-prompt) system_prompt="$2"; shift 2 ;;
      --resume-session)      resume_from="$2";   shift 2 ;;
      --deny-commands)       deny_commands="$2"; shift 2 ;;
      --skip-permissions)    skip_permissions=1; shift ;;
      # Callers must not need Claude-only flags; profiles own them. Drop if
      # a legacy call site still passes --verbose (we re-add when stream-json).
      --verbose)             shift ;;
      --)                    shift; extra_args+=("$@"); break ;;
      *)                     extra_args+=("$1"); shift ;;
    esac
  done

  # Normalize Grok-oriented format names to Claude's stream-json so dual-host
  # call sites and shared logs stay one contract.
  case "$output_format" in
    streaming-json|streaming-messages-json) output_format="stream-json" ;;
  esac

  # ── Decide on live streaming ──────────────────────────────────────
  # SPRINTBIAS_STREAM: 0 = never, 1 = always, unset/other = auto (stderr TTY).
  # With python3, buffered json reads stream-json under the hood, so the silence
  # watchdog sees each event; the watchdog hands back the one result line json
  # would have given, narrating tool calls on stderr when streaming is on.
  # Callers that already request stream-json (work.sh) keep the raw NDJSON path;
  # this profile still adds --verbose below (required for Claude stream-json + -p).
  local stream=0 have_py=0 watch_mode=raw
  # A python3 that exists but cannot run (macOS's xcode-select stub exits 1)
  # counts as none: the attempt runs unwatched rather than through a relay
  # that drops every byte. Probed once per process.
  if [ -z "${_SPRINTBIAS_PY_OK:-}" ]; then
    _SPRINTBIAS_PY_OK=0
    python3 -c 'import sys' >/dev/null 2>&1 && _SPRINTBIAS_PY_OK=1
  fi
  have_py="$_SPRINTBIAS_PY_OK"
  if [ "$output_format" = "json" ] && [ "$have_py" -eq 1 ]; then
    watch_mode=result
    case "${SPRINTBIAS_STREAM:-auto}" in
      0) stream=0 ;;
      1) stream=1 ;;
      *) [ -t 2 ] && stream=1 ;;
    esac
  fi
  local effective_format="$output_format"
  [ "$watch_mode" = result ] && effective_format="stream-json"

  # ── Retry policy ──────────────────────────────────────────────────
  # Resume only makes sense for non-interactive prompt runs.
  local max_retries="${SPRINTBIAS_RETRIES:-2}"
  local wait_s="${SPRINTBIAS_RETRY_WAIT:-60}"
  [ -n "$prompt" ] || max_retries=0
  # --setting-sources leaves auto-memory on; this keeps it out of a headless
  # pass, for this call and what it starts only (KK-50).
  if [ -n "$prompt" ]; then local -x CLAUDE_CODE_DISABLE_AUTO_MEMORY=1; fi

  # ── Removed tools (KK-37) ─────────────────────────────────────────
  # The session-scheduling tools do nothing in -p and spend turns waiting. A
  # headless pass also leaves commit and push to the person (#905 drops user
  # hooks); git mv, add and rm stay. Each --deny-commands line (a command a
  # shell would run, e.g. the whole suite) becomes a Bash prefix pattern.
  local deny="ScheduleWakeup,CronCreate,CronDelete,CronList,Monitor,RemoteTrigger" dc g
  if [ -n "$prompt" ]; then
    deny="$deny,Bash(git commit:*),Bash(git push:*)"
    for g in "-C" "-c"; do
      deny="$deny,Bash(git $g * commit),Bash(git $g * commit *),Bash(git $g * push),Bash(git $g * push *)"
    done
  fi
  while IFS= read -r dc; do
    case "$dc" in ''|*,*|*'('*|*')'*) continue ;; esac
    deny="$deny,Bash($dc:*)"
  done <<< "$deny_commands"

  local resume_prompt="Our connection broke mid-response and this session has been resumed. Review the conversation above and pick up exactly where you left off — do not redo completed work. If no prior progress is visible, start the task from the beginning using the original instructions. The original output requirements still apply."

  local attempt=0 rc=0 session="$resume_from" live=0
  local out errf errtext
  out="$(mktemp)" || return 1
  errf="$(mktemp)" || { rm -f "$out"; return 1; }
  # Authoritative error text of the terminal result event — the ONLY task-derived
  # text classification is allowed to see (built each attempt by the parser).
  errtext="$(mktemp)" || { rm -f "$out" "$errf"; return 1; }

  # ── Silence watchdog (every attempt) ──────────────────────────────
  # Seconds with no stream event before an attempt is stopped and resumed;
  # 0 = off. A malformed value reads 1800.
  local attempt_timeout="${SPRINTBIAS_ATTEMPT_TIMEOUT:-1800}"
  case "$attempt_timeout" in ''|*[!0-9]*) attempt_timeout=1800 ;; esac

  while :; do
    attempt=$((attempt + 1))

    # ── Build the command for this attempt ──────────────────────────
    local -a cmd=("$SPRINTBIAS_CLI")
    if [ "$attempt" -gt 1 ] && [ -n "$session" ]; then
      cmd+=(--resume "$session" -p "$resume_prompt")
    elif [ -n "$session" ] && [ -n "$prompt" ]; then
      # A turn-limit continuation: the same session, told to finish.
      cmd+=(--resume "$session" -p "$prompt")
    elif [ -n "$prompt" ]; then
      cmd+=(-p "$prompt")
    fi
    # A fresh pass carries the system prompt beside its opening message.
    [ -z "$session" ] && [ -n "$system_prompt" ] && cmd+=(--append-system-prompt "$system_prompt")
    # A headless pass loads the project's settings and CLAUDE.md only: the
    # person's ~/.claude/CLAUDE.md, user settings, user hooks and auto-memory
    # stay out (KK-50), so a run behaves the same on every machine.
    [ -n "$prompt" ] && cmd+=(--setting-sources project,local)

    # Coerce Grok-only model ids if a caller bypassed lib resolve.
    if declare -F sprintbias_coerce_model >/dev/null 2>&1; then
      model="$(sprintbias_coerce_model "$model")"
    fi
    # Empty → the Claude tier default, as cli/grok.sh fills grok-4.5.
    [ -n "$model" ] || model="opus"
    cmd+=(--model "$model")
    [ -n "$max_turns" ]        && cmd+=(--max-turns "$max_turns")
    [ -n "$tools" ]            && cmd+=(--allowedTools "$tools")
    # --allowedTools only pre-approves; --disallowedTools removes, under
    # --dangerously-skip-permissions too.
    cmd+=(--disallowedTools "$deny")
    [ -n "$effective_format" ] && cmd+=(--output-format "$effective_format")
    [ -n "$budget" ]           && cmd+=(--max-budget-usd "$budget")
    [ -n "$name" ]             && cmd+=(--name "$name")
    # stream-json in -p mode requires --verbose — whether auto-upgraded from
    # json or requested by the call site (work). Never require callers to know.
    [ "$effective_format" = "stream-json" ] && cmd+=(--verbose)

    if [ "$skip_permissions" -eq 1 ]; then
      cmd+=(--dangerously-skip-permissions)
    elif [ -n "$permissions" ]; then
      cmd+=(--permission-mode "$permissions")
    fi

    if [ ${#extra_args[@]} -gt 0 ]; then
      cmd+=("${extra_args[@]}")
    fi

    # ── Execute ─────────────────────────────────────────────────────
    # The watchdog runs the CLI with its stderr in $errf (captured for the
    # transient check and replayed at the end). A caller that asked for raw
    # stream-json (work, plan think, breaker) gets each event as it happens, so
    # its log grows during the run and its filter shows each step; $out keeps
    # this attempt's copy for the result parse and the retry probe. Otherwise
    # $out holds the result line, replayed once the attempt is final. Dots tick
    # on the TTY unless the caller claimed the line (_SPRINTBIAS_HEARTBEAT_ON=1)
    # or narration shows progress itself.
    : > "$out"; : > "$errf"
    local -a _ps watch=()
    [ "$have_py" -eq 1 ] && watch=(python3 -c "$_SPRINTBIAS_WATCH_PY" "$attempt_timeout" "$watch_mode" "$stream" "$errf")
    [ "$stream" -eq 1 ] || _sprintbias_heartbeat_start
    if [ "$output_format" = "stream-json" ]; then
      live=1
      if [ "$have_py" -eq 1 ]; then
        "${watch[@]}" "${cmd[@]}" | tee "$out" && _ps=("${PIPESTATUS[@]}") || _ps=("${PIPESTATUS[@]}")
      else
        "${cmd[@]}" 2>"$errf" | tee "$out" && _ps=("${PIPESTATUS[@]}") || _ps=("${PIPESTATUS[@]}")
      fi
      rc="${_ps[0]}"
    elif [ "$have_py" -eq 1 ]; then
      "${watch[@]}" "${cmd[@]}" > "$out" && rc=0 || rc=$?
    else
      "${cmd[@]}" > "$out" 2>"$errf" && rc=0 || rc=$?
    fi
    [ "$stream" -eq 1 ] || _sprintbias_heartbeat_stop

    # ── Evaluate: success, hard failure, or transient? ──────────────
    # Parse the terminal result event ONCE: exit status says whether it errored,
    # and $errtext receives the authoritative error text for classification (empty
    # unless the result truly errored). Everything downstream keys off these two,
    # never the raw $out stream — see the parser's header for why.
    # A clean exit whose log holds no "is_error": true anywhere cannot hold an errored
    # result, so the parser starts only for a failed exit or a possible error.
    : > "$errtext"
    local result_errored=1
    if { [ "$rc" -ne 0 ] || grep -qE '"is_error": *true' "$out" 2>/dev/null; } \
      && python3 -c "$_SPRINTBIAS_RESULT_PICK_PY
$_SPRINTBIAS_RESULT_PARSE_PY" "$out" > "$errtext" 2>/dev/null; then
      result_errored=0
    fi
    # The structured subtype of an errored result, when the CLI gave one.
    local subtype=""
    subtype="$(sed -n '1s/^"subtype": "\(.*\)"$/\1/p' "$errtext" 2>/dev/null)" || subtype=

    local failed=0
    if [ "$rc" -ne 0 ]; then
      # Non-zero exit: the CLI itself failed or the watchdog stopped it. Its diagnostics are in
      # $errf; a terminal result may or may not exist.
      failed=1
    elif [ "$result_errored" -eq 0 ]; then
      # Exit 0 but the TERMINAL result event reports an error — the mid-response
      # connection-drop signature. Reading the last result object alone keeps an
      # intermediate tool_result is_error:true (a failed grep, a missing file mid
      # task) from failing an otherwise successful run.
      failed=1
    fi

    # Classify the failure. The failure-string space is open-ended, so this is a
    # DENYLIST, not an allowlist: retry unless the error is one a retry cannot
    # repair. An allowlist here is what let a novel string (error_during_execution)
    # fall through to "surface silently, never retry" and cost a whole task run.
    # Every regex scans $errtext (the terminal result's own error text) and $errf
    # (the CLI's own stderr) — never the raw $out stream, whose task content would
    # misclassify a genuine failure (a task naming "credit balance" reads as fatal;
    # one naming "API Error" reads as transient).
    local transient=0 timed_out=0
    if [ "$failed" -eq 1 ]; then
      if grep -qiE "$_SPRINTBIAS_FATAL_RE" "$errtext" "$errf" 2>/dev/null; then
        # Re-auth / expired-token / exhausted-balance: a human must act.
        # Checked FIRST so an "API Error: 401 …" prefix can't be mistaken for
        # a transient blip and silently retried. Leave transient=0 → surface.
        :
      elif [ "$rc" -eq 124 ]; then
        # The silence watchdog stopped a wedged/stalled stream. Always
        # retryable, and note it explicitly since the stopped CLI may have
        # printed nothing to match the regex.
        transient=1; timed_out=1
      elif [ -n "$subtype" ]; then
        # The result says what stopped it. A turn or budget cap is the same
        # wall for this attempt loop (a turn cap continues in the run layer,
        # lib.sh _sprintbias_continue); any other subtype
        # (error_during_execution, …) is resumed, whatever words its text
        # happens to contain.
        case "$subtype" in
          error_max_turns|error_max_budget*) ;;
          *) transient=1 ;;
        esac
      elif grep -qiE "$_SPRINTBIAS_TRANSIENT_RE" "$errtext" "$errf" 2>/dev/null; then
        # A known-transient string — resume clears it. Checked before the
        # denylist so a clear transient always wins over an incidental word.
        transient=1
      elif grep -qE "$_SPRINTBIAS_NONRETRY_RE" "$errtext" "$errf" 2>/dev/null; then
        # Deterministic caps (turn/budget) and malformed flags: the next attempt
        # hits the identical wall, so retrying is pure waste. Leave transient=0.
        :
      elif [ -s "$out" ] || [ -s "$errf" ]; then
        # Every OTHER observed failure — an is_error result under a 0 exit, a
        # novel crash string, an unclassified error — defaults to transient and
        # is resumed once. A crash must fall toward "try again", never toward a
        # silently-surfaced dead end. This resumability probe keeps $out: any
        # captured stream means the session likely started and can be resumed.
        transient=1
      fi
      # Empty out AND empty errf (silent startup death) stays transient=0:
      # nothing to resume from, no evidence a retry would differ.
    fi

    if [ "$failed" -eq 0 ] || [ "$transient" -eq 0 ] || [ "$attempt" -gt "$max_retries" ]; then
      # A failure the result JSON reported under a 0 exit code (is_error:true —
      # the mid-response-drop signature) must NOT be handed back as success.
      # Promote it to a non-zero status so the caller routes it as the failure it
      # is, never as "ran clean but wrote nothing". This is the single
      # highest-value guard here: it stops a crash from being laundered into a
      # "badly defined task" and parked for a human decision it never needed.
      if [ "$failed" -eq 1 ] && [ "$rc" -eq 0 ]; then
        rc=1
      fi
      if [ "$failed" -eq 1 ]; then
        case "$subtype" in
          error_max_turns)   SPRINTBIAS_EXEC_STOP=max_turns ;;
          error_max_budget*) SPRINTBIAS_EXEC_STOP=budget ;;
          "")
            # No result object (text output): the CLI's own turn-cap line.
            if tail -n 3 "$out" "$errf" 2>/dev/null | grep -qiE 'max.?turns (reached|exceeded|limit)|reached.{0,8}max.?turns'; then
              SPRINTBIAS_EXEC_STOP=max_turns
            fi ;;
        esac
        SPRINTBIAS_EXEC_SESSION=$(grep -oE '"session_id" *: *"[^"]*"' "$out" 2>/dev/null | tail -1 | sed 's/.*"\([^"]*\)"$/\1/') || SPRINTBIAS_EXEC_SESSION=""
      fi
      [ "$live" -eq 1 ] || cat "$out"
      [ -s "$errf" ] && cat "$errf" >&2
      rm -f "$out" "$errf" "$errtext"
      return "$rc"
    fi

    # ── Transient failure with retries left: pause, then resume ─────
    local found
    found=$(grep -oE '"session_id" *: *"[^"]*"' "$out" 2>/dev/null | head -1 | sed 's/.*"\([^"]*\)"$/\1/') || true
    [ -n "$found" ] && session="$found"

    local cause="Transient API failure"
    [ "$timed_out" -eq 1 ] && cause="Attempt stopped: no stream event for ${attempt_timeout}s (wedged stream)"
    if [ -n "$session" ]; then
      echo "⚠ ${cause} (attempt $attempt/$((max_retries + 1))) — waiting ${wait_s}s, then resuming session ${session:0:8}…" >&2
    else
      echo "⚠ ${cause} (attempt $attempt/$((max_retries + 1))) — waiting ${wait_s}s, then retrying from scratch…" >&2
    fi
    sleep "$wait_s"
  done
}

# This provider can host a live interactive session (see sprintbias_interactive_ok
# in lib.sh, which gates on this flag). Set at source time so the gate sees it.
SPRINTBIAS_PROVIDER_INTERACTIVE=1
# A pass stopped at its turn limit resumes its own session (--resume-session ID);
# the run layer reads this flag (lib.sh _sprintbias_continue).
SPRINTBIAS_PROVIDER_RESUME=1

# sprintbias_provider_interactive — launch an INTERACTIVE Claude Code session.
#
# sprintbias_provider_exec (above) redirects the CLI's stdout to a temp file so it
# can capture JSON and retry on a dropped connection. That capture is exactly
# what makes it one-shot: with stdout on a pipe the CLI sees a non-TTY, prints
# a single response and exits. A `chat`-style dialogue needs the opposite — the
# CLI must inherit the real terminal so the user can reply turn by turn. This
# function provides that: no stdout capture, no -p/--output-format, no retry
# loop (a human is present to rerun). The initial message is passed as a bare
# positional, NOT via -p, because -p forces non-interactive print mode.
#
# Precondition: only ever reached via sprintbias_run_interactive, which calls
# sprintbias_interactive_ok first — so exec mode and a real TTY are guaranteed here
# and need no re-check. Same argument surface as sprintbias_provider_exec.
sprintbias_provider_interactive() {
  local prompt="" model="" tools="" permissions="" name="" system_prompt=""
  local skip_permissions=0
  local -a extra_args=()

  while [ $# -gt 0 ]; do
    case "$1" in
      -p)                     prompt="$2";        shift 2 ;;
      --model)                model="$2";         shift 2 ;;
      --tools)                tools="$2";         shift 2 ;;
      --permissions)          permissions="$2";   shift 2 ;;
      --name)                 name="$2";          shift 2 ;;
      --append-system-prompt) system_prompt="$2"; shift 2 ;;
      --skip-permissions)     skip_permissions=1; shift ;;
      # Print-only / one-shot flags are meaningless in a live session — consume
      # them so they never leak onto the interactive command line.
      --max-turns|--output-format|--budget|--deny-commands) shift 2 ;;
      --verbose)              shift ;;
      --)                     shift; extra_args+=("$@"); break ;;
      *)                      extra_args+=("$1"); shift ;;
    esac
  done

  # Coerce Grok-only model ids if a caller bypassed lib resolve.
  if declare -F sprintbias_coerce_model >/dev/null 2>&1; then
    model="$(sprintbias_coerce_model "$model")"
  fi
  # Empty → the Claude tier default, as cli/grok.sh fills grok-4.5.
  [ -n "$model" ] || model="opus"

  local -a cmd=("$SPRINTBIAS_CLI")
  [ -n "$system_prompt" ] && cmd+=(--append-system-prompt "$system_prompt")
  cmd+=(--model "$model")
  [ -n "$tools" ]         && cmd+=(--allowedTools "$tools")
  [ -n "$name" ]          && cmd+=(--name "$name")
  if [ "$skip_permissions" -eq 1 ]; then
    cmd+=(--dangerously-skip-permissions)
  elif [ -n "$permissions" ]; then
    cmd+=(--permission-mode "$permissions")
  fi
  [ ${#extra_args[@]} -gt 0 ] && cmd+=("${extra_args[@]}")
  # The opening message rides in as a positional so the session starts on it
  # yet stays interactive. -p here would print one answer and exit.
  [ -n "$prompt" ] && cmd+=("$prompt")

  "${cmd[@]}"
}

# The Claude result reader, kept in a variable and run with `python3 -c` after
# lib.sh's _SPRINTBIAS_RESULT_PICK_PY (the shared last-result pick and emit). It reads
# the result event once and emits outcome, turns, cost and the final message with its
# fenced JSON result, so one python3 start reads the whole session result.
# Kept out of a here-doc-in-process-substitution because that
# nesting mis-parses under set -e. No single quotes in this code.
_SPRINTBIAS_INTERPRET_PY="$(cat <<'PYEOF'
import json, sys

raw = open(sys.argv[1], encoding="utf-8", errors="replace").read()
d, stream = last_result(raw)
if d is None:
    if stream:
        # A stream with no result event: the run died mid-stream.
        emit("error")
    # Non-JSON log: finished, the raw text as the final message.
    emit("finished", "", "", raw)

turns = d.get("num_turns", "")
cost = d.get("total_cost_usd", "")
result = d.get("result", "") or ""

if d.get("is_error"):
    emit(error_outcome(d), turns, cost, result)

emit("finished", turns, cost, result)
PYEOF
)"

# profile_interpret_run LOG [rc] — the Claude reading of a run's result.
# Called by sprintbias_interpret_run (lib.sh). Parses the Claude Code result
# JSON exactly once and fills the normalized record the audits consume:
#   SPRINTBIAS_RUN_OUTCOME  finished | max_turns | budget | no_start | error
#   SPRINTBIAS_RUN_TURNS / _COST / _VERDICT_TEXT
# The result is the LAST "type":"result" event of a stream log (or the one
# buffered object). Mapping: subtype error_max_turns -> max_turns,
# error_max_budget* -> budget, any other is_error subtype -> error, a stream
# with no result event -> error, empty/absent log -> no_start, a clean result
# -> finished. A non-JSON log is treated as finished, its raw text the message. This is where the Claude JSON shape
# lives — lib.sh's fallback is only a bridge for providers not yet ported.
profile_interpret_run() {
  local log="$1"
  SPRINTBIAS_RUN_OUTCOME="" SPRINTBIAS_RUN_TURNS="" SPRINTBIAS_RUN_COST=""
  SPRINTBIAS_RUN_VERDICT_TEXT=""
  if [ ! -s "$log" ]; then
    SPRINTBIAS_RUN_OUTCOME="no_start"
    return 0
  fi
  _sprintbias_read_run "$_SPRINTBIAS_INTERPRET_PY" "$log"
  return 0
}
