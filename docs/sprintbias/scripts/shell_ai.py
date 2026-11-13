#!/usr/bin/env python3
"""shell_ai.py — add or take back the SprintBias status line and reply-done
hook in the AI tools' own settings files. Called by shell.sh; no AI.

  shell_ai.py claude-other   SETTINGS            prints the user's own status line command, if any
  shell_ai.py claude-has     SETTINGS            exit 0 when our status line is in
  shell_ai.py claude-install SETTINGS DEST STATE  [--hook]
  shell_ai.py claude-remove  SETTINGS STATE
  shell_ai.py grok-other     CONFIG              prints the user's own [ui.status_line] lines, if any
  shell_ai.py grok-has       CONFIG              exit 0 when our block is in
  shell_ai.py grok-compat-off CONFIG             exit 0 when Grok skips ~/.claude hooks
  shell_ai.py grok-install   CONFIG DEST STATE [--replace]
  shell_ai.py grok-remove    CONFIG STATE
  shell_ai.py grok-hook      FILE DEST           write our Grok hook file

The files are the user's: back up before the first change (<file>.sprintbias-bak),
change only our entries, and on remove put the backup's bytes back when nothing
else changed since. STATE is the per-user folder that remembers what we replaced.
"""

import json
import os
import re
import shlex
import sys

STATUS = "statusline.sh"
HOOK = "reply-done.sh"
MARK = "sprintbias/shell/"            # every command we write runs a file under it
BEGIN = "# >>> sprintbias shell >>>"
END = "# <<< sprintbias shell <<<"
OFF = "# sprintbias-off: "           # prefix on a user line we set aside


def ours(cmd, script):
    return isinstance(cmd, str) and MARK + script in cmd


def command(dest, script):
    return "bash " + shlex.quote(os.path.join(dest, script))


def read(path):
    try:
        with open(path, "rb") as f:
            return f.read()
    except FileNotFoundError:
        return None


def write(path, data):
    """Write through, keeping the file's owner and mode."""
    os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
    with open(path, "wb") as f:
        f.write(data)


def backup(path):
    data = read(path)
    if data is not None and not os.path.exists(path + ".sprintbias-bak"):
        write(path + ".sprintbias-bak", data)
        print("  backup: %s.sprintbias-bak" % path.replace(os.path.expanduser("~"), "~", 1))


def fail(msg):
    print(msg, file=sys.stderr)
    sys.exit(2)


# ── Claude Code: ~/.claude/settings.json ─────────────────────────────

def load_json(path):
    data = read(path)
    if data is None or not data.strip():
        return {}
    try:
        obj = json.loads(data)
    except ValueError as err:
        fail("%s is not valid JSON (%s); left as it is." % (path, err))
    if not isinstance(obj, dict):
        fail("%s is not a JSON object; left as it is." % path)
    return obj


def dump_json(obj):
    return (json.dumps(obj, indent=2, ensure_ascii=False) + "\n").encode()


def stop_handlers(obj):
    hooks = obj.get("hooks")
    groups = hooks.get("Stop") if isinstance(hooks, dict) else None
    for group in groups if isinstance(groups, list) else []:
        handlers = group.get("hooks") if isinstance(group, dict) else None
        for h in handlers if isinstance(handlers, list) else []:
            yield h


def claude_other(path):
    sl = load_json(path).get("statusLine")
    if isinstance(sl, dict) and not ours(sl.get("command"), STATUS):
        print(sl.get("command") or json.dumps(sl))
    elif sl is not None and not isinstance(sl, dict):
        print(json.dumps(sl))


def claude_has(path):
    sl = load_json(path).get("statusLine")
    sys.exit(0 if isinstance(sl, dict) and ours(sl.get("command"), STATUS) else 1)


def claude_install(path, dest, state, hook):
    obj = load_json(path)
    hooks = obj.get("hooks", {})
    if not isinstance(hooks, dict) or not isinstance(hooks.get("Stop", []), list):
        fail("%s has hooks in a shape we do not know; left as it is." % path)
    existed = read(path) is not None
    backup(path)
    if not existed:
        os.makedirs(state, exist_ok=True)
        open(os.path.join(state, "claude-created"), "w").close()
    sl = obj.get("statusLine")
    if sl is not None and not (isinstance(sl, dict) and ours(sl.get("command"), STATUS)):
        os.makedirs(state, exist_ok=True)   # theirs, replaced on their say-so: keep it for remove
        with open(os.path.join(state, "claude-statusline.json"), "w") as f:
            json.dump(sl, f)
    obj["statusLine"] = {"type": "command", "command": command(dest, STATUS)}
    if hook and not any(ours(h.get("command"), HOOK) for h in stop_handlers(obj) if isinstance(h, dict)):
        obj.setdefault("hooks", {}).setdefault("Stop", []).append(
            {"hooks": [{"type": "command", "command": command(dest, HOOK), "timeout": 5}]})
    write(path, dump_json(obj))


def bare(obj):
    """The settings minus the empty shells install fills or remove empties
    ("hooks": {}, "Stop": [], "statusLine": null), so a file whose only change
    is ours compares equal to its backup and gets its exact bytes back."""
    obj = dict(obj)
    if obj.get("statusLine", 0) is None:
        del obj["statusLine"]
    hooks = obj.get("hooks")
    if isinstance(hooks, dict):
        hooks = {k: v for k, v in hooks.items() if not (k == "Stop" and v == [])}
        obj["hooks"] = hooks
        if not hooks:
            del obj["hooks"]
    return obj


def claude_remove(path, state):
    if read(path) is None:
        return
    obj = load_json(path)
    sl = obj.get("statusLine")
    mine = isinstance(sl, dict) and ours(sl.get("command"), STATUS)
    if not mine and not any(isinstance(h, dict) and ours(h.get("command"), HOOK) for h in stop_handlers(obj)):
        return
    if mine:
        del obj["statusLine"]
        prev = os.path.join(state, "claude-statusline.json")
        if os.path.exists(prev):
            with open(prev) as f:
                obj["statusLine"] = json.load(f)
    hooks = obj.get("hooks")
    if isinstance(hooks, dict) and isinstance(hooks.get("Stop"), list):
        groups = []
        for g in hooks["Stop"]:
            if isinstance(g, dict) and isinstance(g.get("hooks"), list):
                kept = [h for h in g["hooks"] if not (isinstance(h, dict) and ours(h.get("command"), HOOK))]
                if not kept and g["hooks"]:
                    continue              # the group held only our hook
                g = dict(g, hooks=kept)
            groups.append(g)
        if groups or not hooks["Stop"]:
            hooks["Stop"] = groups
        else:
            del hooks["Stop"]
            if not hooks:
                del obj["hooks"]
    bak = read(path + ".sprintbias-bak")
    try:
        same = bak is not None and bare(json.loads(bak) if bak.strip() else {}) == bare(obj)
    except ValueError:
        same = False
    if same:
        write(path, bak)                  # nothing else changed: their exact bytes
        os.remove(path + ".sprintbias-bak")
    elif not obj and os.path.exists(os.path.join(state, "claude-created")):
        os.remove(path)
    else:
        write(path, dump_json(obj))
    print("  removed from %s" % path.replace(os.path.expanduser("~"), "~", 1))


# ── Grok Build: ~/.grok/config.toml (text, a marked block) ───────────

HEADER = re.compile(r"^\s*\[\[?\s*([^\]]+?)\s*\]\]?\s*(#.*)?$")


def lines_of(path):
    data = read(path)
    return [] if data is None else data.decode().splitlines(True)


def strip_ours(lines):
    out, skip = [], False
    for ln in lines:
        s = ln.rstrip("\r\n")
        if s == BEGIN:
            skip = True
        elif skip:
            skip = s != END
        else:
            out.append(ln)
    return out


def theirs(lines):
    """Indexes of the user's status line settings: a [ui.status_line] table,
    a status_line key in [ui], or a dotted ui.status_line key at the top."""
    table, hits = "", []
    for i, ln in enumerate(lines):
        m = HEADER.match(ln)
        if m:
            table = re.sub(r"\s+", "", m.group(1)).replace('"', "")
            if table == "ui.status_line":
                hits.append(i)
            continue
        key = ln.split("=", 1)[0].strip().replace(" ", "") if "=" in ln else ""
        if table == "ui.status_line" and not ln.lstrip().startswith("#"):
            hits.append(i)
        elif (table == "ui" and re.match(r"status_line(\.|$)", key)) or \
             (table == "" and re.match(r"ui\.status_line(\.|$)", key)):
            hits.append(i)
    return hits


def grok_other(path):
    lines = strip_ours(lines_of(path))
    print("".join(lines[i] for i in theirs(lines)).rstrip())


def grok_has(path):
    sys.exit(0 if any(ln.rstrip("\r\n") == BEGIN for ln in lines_of(path)) else 1)


def grok_compat_off(path):
    table, off = "", False
    for ln in strip_ours(lines_of(path)):
        m = HEADER.match(ln)
        if m:
            table = re.sub(r"\s+", "", m.group(1))
            continue
        if re.match(r"\s*hooks\s*=\s*false\b", ln) and table == "compat.claude":
            off = True
        if re.match(r"\s*compat\.claude\.hooks\s*=\s*false\b", ln) and table == "":
            off = True
    env = os.environ.get("GROK_COMPAT_CLAUDE_HOOKS", "").lower()
    sys.exit(0 if off or env in ("0", "false", "off", "no") else 1)


def toml_breaks(before, after):
    """True when our edit would turn a config that parses into one that does
    not (an inline `ui = { ... }` table forbids a [ui.status_line] header).
    Needs Python 3.11+ tomllib; older Pythons skip the check."""
    try:
        import tomllib
    except ImportError:
        return False
    try:
        tomllib.loads(before)
    except ValueError:
        return False                      # already broken: not ours to judge
    try:
        tomllib.loads(after)
    except ValueError:
        return True
    return False


def grok_install(path, dest, state, replace):
    existed = read(path) is not None
    lines = strip_ours(lines_of(path))
    hits = theirs(lines)
    if hits and not replace:
        fail("%s already has a status line; left as it is." % path)
    before = "".join(lines)
    for i in hits:
        lines[i] = OFF + lines[i]
    if lines and not lines[-1].endswith("\n"):
        lines[-1] += "\n"
    block = [BEGIN + "\n",
             "# Status line from SprintBias. Take it out with: ./sprint.sh shell remove\n",
             "[ui.status_line]\n",
             'type = "command"\n',
             "command = %s\n" % json.dumps(command(dest, STATUS)),
             END + "\n"]
    after = "".join(lines + block)
    if toml_breaks(before, after):
        fail("%s sets [ui] in a way a [ui.status_line] table cannot join "
             "(an inline ui = { ... }?); left as it is. Add the status line by hand: "
             "%s" % (path, command(dest, STATUS)))
    backup(path)
    write(path, after.encode())
    if not existed:
        os.makedirs(state, exist_ok=True)
        open(os.path.join(state, "grok-created"), "w").close()


def grok_remove(path, state):
    if not any(ln.rstrip("\r\n") == BEGIN or ln.startswith(OFF) for ln in lines_of(path)):
        return
    lines = [ln[len(OFF):] if ln.startswith(OFF) else ln for ln in strip_ours(lines_of(path))]
    text = "".join(lines).encode()
    bak = read(path + ".sprintbias-bak")
    if bak is not None and text.rstrip(b"\n") == bak.rstrip(b"\n"):
        text = bak                        # nothing else changed: their exact bytes
        os.remove(path + ".sprintbias-bak")
    if not text.strip() and os.path.exists(os.path.join(state, "grok-created")):
        os.remove(path)
    else:
        write(path, text)
    print("  removed from %s" % path.replace(os.path.expanduser("~"), "~", 1))


def grok_hook(path, dest):
    hook = {"hooks": {"Stop": [{"hooks": [
        {"type": "command", "command": command(dest, HOOK), "timeout": 5}]}]}}
    write(path, dump_json(hook))


def main(argv):
    if len(argv) < 2:
        fail(__doc__)
    cmd, args = argv[0], argv[1:]
    flags = {a for a in args if a.startswith("--")}
    args = [a for a in args if not a.startswith("--")]
    table = {
        "claude-other": lambda: claude_other(args[0]),
        "claude-has": lambda: claude_has(args[0]),
        "claude-install": lambda: claude_install(args[0], args[1], args[2], "--hook" in flags),
        "claude-remove": lambda: claude_remove(args[0], args[1]),
        "grok-other": lambda: grok_other(args[0]),
        "grok-has": lambda: grok_has(args[0]),
        "grok-compat-off": lambda: grok_compat_off(args[0]),
        "grok-install": lambda: grok_install(args[0], args[1], args[2], "--replace" in flags),
        "grok-remove": lambda: grok_remove(args[0], args[1]),
        "grok-hook": lambda: grok_hook(args[0], args[1]),
    }
    if cmd not in table:
        fail(__doc__)
    table[cmd]()


if __name__ == "__main__":
    main(sys.argv[1:])
