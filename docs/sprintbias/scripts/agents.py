#!/usr/bin/env python3
"""agents.py — list the AI sessions running on this machine and on remote hosts.

Called by agents.sh (./sprint.sh agents). Python 3 stdlib only, so the same
file runs on a remote host fed through ssh: `ssh HOST python3 - --collect`.

Reads what Claude Code already writes: one registry file per live session in
~/.claude/sessions/<pid>.json (name, status, cwd, start time) and the session
transcript ~/.claude/projects/<cwd-slug>/<sessionId>.jsonl (topic, last
prompt, model, context size). Adds process facts from `ps` (uptime, CPU and
memory summed over the session's child processes) and where it runs (terminal
app, tty, or tmux window). Nothing is written except by --label,
--hook-note and --hook-handoff.

  agents.py [--json] [--local] [--host H]...   collect and print
  agents.py --collect                          print this machine's sessions as JSON
  agents.py --label [--local] [--host H]...    title each session's terminal with its name
  agents.py --context NAME [--parent PID]      context tokens of the live session NAME
                                               started in this folder (only the one
                                               under PID, with --parent), or nothing
  agents.py --contexts NAME [--parent PID]     the same session as "main N", then one
                                               "<agent id> N" line per live subagent
  agents.py --hook-note FILE                   Claude Code hook: hand a note to the session
                                               (FILE) or a subagent (FILE.sub/<agent id>)
                                               once (crew's context handoff)
  agents.py --hook-handoff MARK LIMIT STEPS    Claude Code hook: once the session's own
                                               transcript passes LIMIT tokens, hand it the
                                               handoff note (STEPS) once; MARK records it

Claude Code keeps a subagent's transcript beside the session's:
projects/<cwd-slug>/<sessionId>/subagents/agent-<agentId>.jsonl, and a
subagent's hook events carry agent_id (Claude Code 2.1.310).
"""

import json
import os
import re
import socket
import subprocess
import sys
import time

CLAUDE_DIR = os.environ.get("CLAUDE_CONFIG_DIR") or os.path.expanduser("~/.claude")
TAIL_BYTES = 512 * 1024  # how much of a transcript to scan from the end

# Ancestor process names that tell us which app holds the session.
TERMINALS = {
    "ghostty": "Ghostty", "terminal": "Terminal", "iterm2": "iTerm", "wezterm-gui": "WezTerm",
    "alacritty": "Alacritty", "kitty": "kitty", "warp": "Warp", "code": "VS Code",
    "cursor": "Cursor", "gnome-terminal-server": "GNOME Terminal", "konsole": "Konsole",
    "sshd": "ssh", "sshd-session": "ssh", "tmux": "tmux", "screen": "screen",
}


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


def terminal_app(pid, table):
    """Name of the first known app among the session's ancestors."""
    seen = set()
    p = table.get(pid, (0,))[0]
    while p > 1 and p not in seen and p in table:
        seen.add(p)
        name = os.path.basename(table[p][4]).lstrip("-").lower()
        name = name.split()[0] if name else name
        if name in TERMINALS:
            return TERMINALS[name]
        p = table[p][0]
    return ""


def tmux_panes():
    """tty -> 'session:window' for every tmux pane on this machine."""
    panes = {}
    out = run(["tmux", "list-panes", "-a", "-F", "#{pane_tty}\t#{session_name}:#{window_index}"])
    for line in out.splitlines():
        tty, _, where = line.partition("\t")
        panes[tty.replace("/dev/", "")] = where
    return panes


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


def transcript_facts(cwd, session_id):
    """Topic, last prompt, model, context tokens and last-write time from the transcript."""
    path = os.path.join(project_dir(cwd), session_id + ".jsonl")
    facts = {"topic": "", "last_prompt": "", "model": "", "context_tokens": 0, "last_write": 0}
    try:
        facts["last_write"] = int(os.path.getmtime(path))
        with open(path, "rb") as fh:
            lines = tail_lines(fh, os.path.getsize(path))
    except OSError:
        return facts
    for line in reversed(lines):
        if all(facts[k] for k in ("topic", "last_prompt", "model")):
            break
        try:
            entry = json.loads(line)
        except ValueError:
            continue
        kind = entry.get("type")
        if kind == "ai-title" and not facts["topic"]:
            facts["topic"] = entry.get("aiTitle", "")
        elif kind == "custom-title" and not facts["topic"]:
            facts["topic"] = entry.get("customTitle", "")
        elif kind == "last-prompt" and not facts["last_prompt"]:
            facts["last_prompt"] = entry.get("lastPrompt", "")
        elif kind == "assistant" and not facts["model"] and not entry.get("isSidechain"):
            msg = entry.get("message") or {}
            usage = msg.get("usage") or {}
            if msg.get("model") and usage:
                facts["model"] = msg["model"]
                facts["context_tokens"] = usage_tokens(usage)
    return facts


def crew_role(cwd, name):
    """**Role** line from docs/crew/<name>.md when the session is a crew member."""
    try:
        with open(os.path.join(cwd, "docs", "crew", name + ".md")) as fh:
            for line in fh:
                if line.startswith("**Role**:"):
                    return line.split(":", 1)[1].strip()
    except OSError:
        pass
    return ""


def git_branch(cwd):
    return run(["git", "-C", cwd, "branch", "--show-current"], timeout=3).strip()


def text(value):
    return value if isinstance(value, str) else ""


def secs(ms):
    return int(ms / 1000) if isinstance(ms, (int, float)) and not isinstance(ms, bool) else 0


def collect():
    """Every live session on this machine, as dicts."""
    host = socket.gethostname().split(".")[0]
    table = process_table()
    panes = tmux_panes()
    sessions = []
    sdir = os.path.join(CLAUDE_DIR, "sessions")
    try:
        files = sorted(f for f in os.listdir(sdir) if f.endswith(".json"))
    except OSError:
        files = []
    for fname in files:
        try:
            with open(os.path.join(sdir, fname)) as fh:
                reg = json.load(fh)
            pid = int(reg["pid"])
        except (OSError, ValueError, KeyError, TypeError):
            continue
        path = os.path.join(sdir, fname)
        if not alive(pid) or pid not in table or started_after(pid, path, table):
            continue  # registry file left behind by a session that ended
        family = [pid] + descendants(pid, table)
        tty = table[pid][3]
        cwd, sid = text(reg.get("cwd")), text(reg.get("sessionId"))
        name = text(reg.get("name")) or sid[:8] or "claude-%d" % pid
        where = ("tmux " + panes[tty]) if tty in panes else " ".join(
            x for x in (terminal_app(pid, table), tty if tty not in ("??", "?") else "") if x)
        sessions.append(dict(
            name=name, host=host, pid=pid, tty=tty, where=where,
            tmux=panes.get(tty, ""), status=text(reg.get("status")), kind=text(reg.get("kind")),
            status_since=secs(reg.get("statusUpdatedAt")), started=secs(reg.get("startedAt")),
            cwd=cwd, project=os.path.basename(cwd), branch=git_branch(cwd) if cwd else "",
            cpu=round(sum(table[p][1] for p in family if p in table), 1),
            mem_mb=round(sum(table[p][2] for p in family if p in table) / 1024),
            children=len(family) - 1, version=text(reg.get("version")),
            role=crew_role(cwd, name), session_id=sid,
            **transcript_facts(cwd, sid),
        ))
    if not os.path.isdir(sdir):
        sessions += unregistered(table, panes, host)
    return sessions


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


def context_of(name, cwd, parent=0):
    """Context tokens of the live session NAME (see session_of), or 0."""
    reg = session_of(name, cwd, parent)
    if not reg:
        return 0
    return transcript_facts(reg.get("cwd", ""), reg.get("sessionId", ""))["context_tokens"]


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


def process_cwd(pid):
    link = "/proc/%d/cwd" % pid
    if os.path.exists(link):
        try:
            return os.readlink(link)
        except OSError:
            return ""
    for line in run(["lsof", "-a", "-p", str(pid), "-d", "cwd", "-Fn"]).splitlines():
        if line.startswith("n"):
            return line[1:]
    return ""


def unregistered(table, panes, host):
    """`claude` processes on a host whose build keeps no registry: name them by pid."""
    found = []
    for pid, (ppid, _, _, tty, comm, _) in table.items():
        if os.path.basename(comm) != "claude" or not alive(pid):
            continue
        if os.path.basename(table.get(ppid, (0, 0, 0, "", "", None))[4]) == "claude":
            continue  # a helper the session spawned, not a session
        family = [pid] + descendants(pid, table)
        cwd = process_cwd(pid)
        found.append(dict(
            name="claude-%d" % pid, host=host, pid=pid, tty=tty, tmux=panes.get(tty, ""),
            where=("tmux " + panes[tty]) if tty in panes else " ".join(
                x for x in (terminal_app(pid, table), tty if tty not in ("??", "?") else "") if x),
            status="", kind="", status_since=0, cwd=cwd,
            started=int(time.time() - table[pid][5]) if table[pid][5] is not None else 0,
            project=os.path.basename(cwd), branch=git_branch(cwd) if cwd else "",
            cpu=round(sum(table[p][1] for p in family if p in table), 1),
            mem_mb=round(sum(table[p][2] for p in family if p in table) / 1024),
            children=len(family) - 1, version="", role="", session_id="",
            topic="", last_prompt="", model="", context_tokens=0, last_write=0,
        ))
    return found


def label(sessions):
    """Title each session's terminal tab (or tmux window) with its name."""
    for s in sessions:
        title = s["name"] + (" · " + s["project"] if s["project"] else "")
        if s["tmux"]:
            run(["tmux", "rename-window", "-t", s["tmux"], s["name"]])
            print("  %-18s tmux window %s" % (s["name"], s["tmux"]))
        elif s["tty"] not in ("??", "?", ""):
            try:
                with open("/dev/" + s["tty"], "w") as tty:
                    tty.write("\033]2;%s\007" % title)
                print("  %-18s %s" % (s["name"], s["where"]))
            except OSError as err:
                print("  %-18s could not title %s (%s)" % (s["name"], s["tty"], err.strerror))


def remote(host, mode="--collect"):
    """Run this file on HOST over ssh; returns (sessions, error)."""
    with open(os.path.abspath(__file__), "rb") as src:
        code = src.read()
    cmd = ["ssh", "-T", "-o", "BatchMode=yes", "-o", "ConnectTimeout=10",
           "-o", "ClearAllForwardings=yes", "--", host, "python3", "-", mode]
    try:
        out = subprocess.run(cmd, input=code, stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=60)
    except subprocess.TimeoutExpired:
        return [], "timed out"
    except OSError as err:
        return [], err.strerror
    if mode == "--label":
        sys.stdout.write(out.stdout.decode("utf-8", "replace"))
    if out.returncode != 0:
        lines = out.stderr.decode("utf-8", "replace").strip().splitlines()
        return [], lines[-1] if lines else "ssh exited %d" % out.returncode
    if mode == "--label":
        return [], ""
    try:
        # A host's shell rc files may print first; --collect's JSON is the last line.
        reply = out.stdout.decode("utf-8", "replace").strip().splitlines()
        sessions = json.loads(reply[-1] if reply else "[]")
        if not isinstance(sessions, list) or not all(isinstance(s, dict) for s in sessions):
            raise ValueError
    except ValueError:
        return [], "unreadable reply"
    for s in sessions:
        s["host"] = host
    return sessions, ""


# ── Rendering ────────────────────────────────────────────────────────

COLOR = sys.stdout.isatty() and not os.environ.get("NO_COLOR")


def paint(code, text):
    return "\033[%sm%s\033[0m" % (code, text) if COLOR and text else text


def ago(ts, now):
    if not ts:
        return "-"
    secs = max(0, int(now - ts))
    d, rem = divmod(secs, 86400)
    h, rem = divmod(rem, 3600)
    m = rem // 60
    if d:
        return "%dd%02dh" % (d, h)
    if h:
        return "%dh%02dm" % (h, m)
    return "%dm" % m if m else "%ds" % secs


def tokens(n):
    return "-" if not n else ("%.1fM" % (n / 1e6) if n >= 1e6 else "%dk" % round(n / 1000))


def short_model(model):
    return re.sub(r"^claude-", "", re.sub(r"-\d{8}$", "", model or "")) or "-"


STATUS_COLOR = {"busy": "1;32", "waiting": "1;33", "idle": "2"}


def render(groups, now):
    total, counts = 0, {}
    for host, sessions, error in groups:
        head = paint("1;34", host) + paint("2", "  %d agent%s" % (len(sessions), "" if len(sessions) == 1 else "s"))
        print(head + (paint("31", "  unreachable: " + error) if error else ""))
        if not sessions:
            print(paint("2", "  none running") if not error else "")
            print()
            continue
        rows = []
        for s in sorted(sessions, key=lambda s: s["started"]):
            total += 1
            counts[s["status"] or "?"] = counts.get(s["status"] or "?", 0) + 1
            proj = s["project"] + ("@" + s["branch"] if s["branch"] else "")
            rows.append([
                s["name"],
                # The registry's status time lags; the transcript write is the fresher clock.
                "%s %s" % (s["status"] or "?", ago(max(s["status_since"], s["last_write"]), now)),
                s["where"] or "-",
                proj or "-",
                "up " + ago(s["started"], now),
                "last " + ago(s["last_write"], now),
                short_model(s["model"]),
                "ctx " + tokens(s["context_tokens"]),
                "%.1f%% %dM" % (s["cpu"], s["mem_mb"]),
                "pid %d" % s["pid"],
            ])
        widths = [max(len(r[i]) for r in rows) for i in range(len(rows[0]))]
        for s, r in zip(sorted(sessions, key=lambda s: s["started"]), rows):
            cells = [c.ljust(w) for c, w in zip(r, widths)]
            cells[0] = paint("1", cells[0])
            cells[1] = paint(STATUS_COLOR.get(s["status"], "0"), cells[1])
            cells[3] = paint("36", cells[3])
            print("  " + "  ".join(cells).rstrip())
            about = " — ".join(x for x in (
                s["role"] and "[%s]" % s["role"], s["topic"],
                s["last_prompt"] and '"%s"' % s["last_prompt"]) if x)
            about = re.sub(r"[\x00-\x1f\x7f-\x9f]+", " ", about)
            if about:
                width = max(40, _columns() - 6)
                print(paint("2", "    ↳ " + (about if len(about) <= width else about[:width - 1] + "…")))
        print()
    summary = ", ".join("%d %s" % (n, k) for k, n in sorted(counts.items(), key=lambda kv: -kv[1]))
    print(paint("1", "%d agent%s running" % (total, "" if total == 1 else "s")) + (" · " + summary if summary else ""))


def _columns():
    try:
        return os.get_terminal_size().columns
    except OSError:
        return 120


def main(argv):
    hosts, as_json, local_only, labelling = [], False, False, False
    i = 0
    while i < len(argv):
        arg = argv[i]
        if arg == "--collect":
            print(json.dumps(collect()))
            return 0
        if arg in ("--context", "--contexts", "--hook-note", "--hook-handoff") and i + 1 < len(argv):
            # Helpers beside a live session: any surprise means "no answer", never a crash.
            try:
                if arg == "--hook-handoff":
                    if i + 3 < len(argv):
                        return hook_handoff(*argv[i + 1:i + 5])
                    return 0
                if arg == "--hook-note":
                    return hook_note(argv[i + 1])
                parent = 0
                if argv[i + 2:i + 3] == ["--parent"] and i + 3 < len(argv):
                    parent = int(argv[i + 3])
                if arg == "--contexts":
                    for who, n in contexts_of(argv[i + 1], os.getcwd(), parent):
                        if n:
                            print("%s %d" % (who, n))
                    return 0
                n = context_of(argv[i + 1], os.getcwd(), parent)
                if n:
                    print(n)
            except Exception:  # noqa: BLE001
                pass
            return 0
        if arg == "--label":
            labelling = True
        elif arg == "--json":
            as_json = True
        elif arg == "--local":
            local_only = True
        elif arg == "--host" and i + 1 < len(argv):
            i += 1
            hosts.append(argv[i])
        else:
            print("agents.py: unknown option %s" % arg, file=sys.stderr)
            return 2
        i += 1

    hosts = [] if local_only else list(dict.fromkeys(hosts))
    if labelling:
        label(collect())
        for host in hosts:
            _, error = remote(host, "--label")
            if error:
                print("  %s: unreachable: %s" % (host, error))
        return 0

    now = time.time()
    groups = [(socket.gethostname().split(".")[0] + " (this machine)", collect(), "")]
    for host in hosts:
        sessions, error = remote(host)
        groups.append((host, sessions, error))
    if as_json:
        print(json.dumps([dict(s, host_error="") for _, ss, _ in groups for s in ss] +
                         [{"host": h, "host_error": e} for h, _, e in groups if e], indent=2))
        return 0
    render(groups, now)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
