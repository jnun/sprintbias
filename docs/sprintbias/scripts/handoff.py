#!/usr/bin/env python3
"""handoff.py — the context-handoff helpers beside a live Claude Code session.

Python 3 stdlib only. Reads what Claude Code already writes: one registry file
per live session in ~/.claude/sessions/<pid>.json (name, cwd, sessionId) and
the transcript ~/.claude/projects/<cwd-slug>/<sessionId>.jsonl, whose last
assistant entry carries the context size. Writes only the .sent / mark files
the hooks claim.

  handoff.py --contexts NAME [--parent PID]    "main N" for the live session NAME
                                               started in this folder (only the one
                                               under PID, with --parent), then one
                                               "<agent id> N" line per live subagent
  handoff.py --hook-note FILE                  Claude Code hook: hand a note to the session
                                               (FILE) or a subagent (FILE.sub/<agent id>)
                                               once (crew's context handoff)
  handoff.py --hook-handoff MARK LIMIT STEPS [SOURCE]
                                               Claude Code hook: once the session's own
                                               transcript passes LIMIT tokens, hand it the
                                               handoff note (STEPS) once; MARK records it

Claude Code keeps a subagent's transcript beside the session's:
projects/<cwd-slug>/<sessionId>/subagents/agent-<agentId>.jsonl, and a
subagent's hook events carry agent_id (Claude Code 2.1.310). Any surprise is
"no answer": each mode prints nothing and exits 0, never slowing the session.
"""

import json
import os
import re
import subprocess
import sys
import time

CLAUDE_DIR = os.environ.get("CLAUDE_CONFIG_DIR") or os.path.expanduser("~/.claude")
TAIL_BYTES = 512 * 1024  # how much of a transcript to scan from the end

def run(cmd, timeout=5):
    try:
        out = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                             universal_newlines=True, timeout=timeout)
        return out.stdout if out.returncode == 0 else ""
    except (OSError, subprocess.SubprocessError):
        return ""


def alive(pid):
    try:
        os.kill(pid, 0)
        return True
    except PermissionError:
        return True
    except OSError:
        return False


def etime_secs(etime):
    """Seconds in a ps etime ([[dd-]hh:]mm:ss), or None."""
    m = re.match(r"^(?:(\d+)-)?(?:(\d+):)?(\d+):(\d+)$", etime.strip())
    if not m:
        return None
    d, h, mi, sec = (int(x or 0) for x in m.groups())
    return ((d * 24 + h) * 60 + mi) * 60 + sec


def process_table():
    """pid -> (ppid, cpu%, rss KB, tty, comm, elapsed secs or None) for every process."""
    table = {}
    for line in run(["ps", "-axo", "pid=,ppid=,%cpu=,rss=,tty=,etime=,comm="]).splitlines():
        parts = line.split(None, 6)
        if len(parts) < 7:
            continue
        try:
            table[int(parts[0])] = (int(parts[1]), float(parts[2]), int(parts[3]), parts[4], parts[6],
                                    etime_secs(parts[5]))
        except ValueError:
            continue
    return table


def descendants(pid, table):
    kids = {}
    for p, row in table.items():
        kids.setdefault(row[0], []).append(p)
    out, stack = [], [pid]
    while stack:
        for child in kids.get(stack.pop(), []):
            out.append(child)
            stack.append(child)
    return out

def project_dir(cwd):
    return os.path.join(CLAUDE_DIR, "projects", re.sub(r"[^A-Za-z0-9]", "-", cwd))


def usage_tokens(usage):
    return sum(usage.get(k) or 0 for k in
               ("input_tokens", "cache_creation_input_tokens", "cache_read_input_tokens", "output_tokens"))


def tail_lines(fh, size):
    """The last TAIL_BYTES of FH as lines, without the first if the read cut it."""
    start = max(0, size - TAIL_BYTES)
    fh.seek(start)
    lines = fh.read().decode("utf-8", "replace").splitlines()
    return lines[1:] if start else lines


def last_context(path):
    """Context tokens of the last reply in a transcript (sidechain or not), or 0."""
    try:
        with open(path, "rb") as fh:
            lines = tail_lines(fh, os.path.getsize(path))
    except OSError:
        return 0
    for line in reversed(lines):
        try:
            entry = json.loads(line)
        except ValueError:
            continue
        msg = entry.get("message") if entry.get("type") == "assistant" else None
        if isinstance(msg, dict) and msg.get("usage"):
            return usage_tokens(msg["usage"])
    return 0



def started_after(pid, path, table):
    """True when PID's process began after PATH was last written: the pid was
    reused by an unrelated process after the session that wrote PATH ended."""
    secs = table.get(pid, (0, 0, 0, "", "", None))[5]
    if secs is None:
        return False
    try:
        return time.time() - secs > os.path.getmtime(path) + 2
    except OSError:
        return False


def session_of(name, cwd, parent=0):
    """Registry record of this machine's live session NAME started in CWD, or None.
    With PARENT (the crew.sh that launched it), only the session running under
    PARENT counts, so a session never reads another terminal's; else the newest."""
    sdir = os.path.join(CLAUDE_DIR, "sessions")
    want = os.path.realpath(cwd)
    found = []
    try:
        files = [f for f in os.listdir(sdir) if f.endswith(".json")]
    except OSError:
        return None
    table = process_table()
    for fname in files:
        path = os.path.join(sdir, fname)
        try:
            with open(path) as fh:
                reg = json.load(fh)
            pid = int(reg["pid"])
        except (OSError, ValueError, KeyError, TypeError):
            continue
        if reg.get("name") != name or not alive(pid) or pid not in table:
            continue
        if os.path.realpath(reg.get("cwd") or "") != want or started_after(pid, path, table):
            continue
        found.append((pid, reg))
    if parent:
        mine = set(descendants(parent, table))
        found = [f for f in found if f[0] in mine]
    if not found:
        return None
    return max(found, key=lambda f: f[1].get("startedAt") or 0)[1]


SUBAGENT_FRESH = 15 * 60  # a subagent transcript untouched this long has ended


def contexts_of(name, cwd, parent=0):
    """[("main", N), (agent_id, N), ...] for the live session NAME and each
    subagent whose transcript was written in the last SUBAGENT_FRESH seconds."""
    reg = session_of(name, cwd, parent)
    if not reg:
        return []
    sid = reg.get("sessionId", "")
    base = project_dir(reg.get("cwd", ""))
    out = [("main", last_context(os.path.join(base, sid + ".jsonl")))]
    sub = os.path.join(base, sid, "subagents")
    try:
        names = os.listdir(sub)
    except OSError:
        names = []
    now = time.time()
    for fname in sorted(names):
        m = re.match(r"^agent-([A-Za-z0-9_-]+)\.jsonl$", fname)
        path = os.path.join(sub, fname)
        try:
            if not m or now - os.path.getmtime(path) > SUBAGENT_FRESH:
                continue
        except OSError:
            continue
        out.append((m.group(1), last_context(path)))
    return out


def hook_note(path):
    """PostToolUse / UserPromptSubmit hook: hand a note once, as added context,
    to whoever fired the event. The session reads FILE; a subagent (its event
    carries agent_id) reads FILE.sub/<agent id>, so each gets only its own.
    Parallel tool calls fire hooks at once, so the first to create the .sent
    marker (O_EXCL) delivers; a failed print removes it for the next hook."""
    try:
        event = json.load(sys.stdin)
    except ValueError:
        return 0
    if not isinstance(event, dict):
        return 0
    agent = event.get("agent_id")
    if agent:
        if not re.match(r"^[A-Za-z0-9_-]+$", str(agent)):
            return 0
        path = os.path.join(path + ".sub", str(agent))
    if os.path.exists(path + ".sent"):
        return 0
    try:
        with open(path) as fh:
            note = fh.read().strip()
    except OSError:
        return 0
    if not note:
        return 0
    try:
        os.close(os.open(path + ".sent", os.O_CREAT | os.O_EXCL | os.O_WRONLY, 0o644))
    except OSError:
        return 0  # another hook claimed it
    try:
        print(json.dumps({"hookSpecificOutput": {
            "hookEventName": event.get("hook_event_name") or "PostToolUse",
            "additionalContext": note}}))
        sys.stdout.flush()
    except Exception:  # noqa: BLE001
        try:
            os.remove(path + ".sent")
        except OSError:
            pass
    return 0


def hook_handoff(mark, limit, steps, source="CREW_HANDOFF_TOKENS"):
    """PostToolUse / UserPromptSubmit hook for a session SprintBias started:
    read the context size from the event's transcript_path (the main
    session's) and, past LIMIT, hand the session its handoff note once. MARK
    is created (O_EXCL) by the one hook that delivers. A subagent's event
    (agent_id) gets nothing: the note is the session's. SOURCE names where
    the mark came from (the window or CREW_HANDOFF_TOKENS)."""
    try:
        event = json.load(sys.stdin)
    except ValueError:
        return 0
    if not isinstance(event, dict) or event.get("agent_id") or os.path.exists(mark):
        return 0
    limit = int(limit)
    n = last_context(str(event.get("transcript_path") or ""))
    if limit <= 0 or n < limit:
        return 0
    try:
        os.close(os.open(mark, os.O_CREAT | os.O_EXCL | os.O_WRONLY, 0o644))
    except OSError:
        return 0  # another hook claimed it
    note = ("SprintBias context handoff: this note comes from SprintBias, the tool "
            "that started this session. It carries %d tokens of context, past the "
            "handoff mark of %d (%s). Hand off now: %s" % (n, limit, source, steps))
    try:
        print(json.dumps({"hookSpecificOutput": {
            "hookEventName": event.get("hook_event_name") or "PostToolUse",
            "additionalContext": note}}))
        sys.stdout.flush()
    except Exception:  # noqa: BLE001
        try:
            os.remove(mark)
        except OSError:
            pass
    return 0



def main(argv):
    try:
        if argv[:1] == ["--hook-handoff"] and len(argv) >= 4:
            return hook_handoff(*argv[1:5])
        if argv[:1] == ["--hook-note"] and len(argv) >= 2:
            return hook_note(argv[1])
        if argv[:1] == ["--contexts"] and len(argv) >= 2:
            parent = int(argv[3]) if argv[2:3] == ["--parent"] and len(argv) >= 4 else 0
            for who, n in contexts_of(argv[1], os.getcwd(), parent):
                if n:
                    print("%s %d" % (who, n))
            return 0
    except Exception:  # noqa: BLE001
        return 0
    print("Usage: handoff.py --contexts NAME [--parent PID] | --hook-note FILE"
          " | --hook-handoff MARK LIMIT STEPS [SOURCE]", file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
