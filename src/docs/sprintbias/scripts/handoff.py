#!/usr/bin/env python3
"""handoff.py — the context-handoff hook beside a live Claude Code session.

Python 3 stdlib only. Reads what Claude Code already writes: the session's
transcript (the hook event's transcript_path), whose last assistant entry
carries the context size. Writes only the mark file the hook claims.

  handoff.py --hook-handoff MARK LIMIT STEPS [SOURCE]
                                               Claude Code hook: once the session's own
                                               transcript passes LIMIT tokens, hand it the
                                               handoff note (STEPS) once; MARK records it

Any surprise is "no answer": it prints nothing and exits 0, never slowing the
session.
"""

import json
import os
import sys

TAIL_BYTES = 512 * 1024  # how much of a transcript to scan from the end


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
    except Exception:  # noqa: BLE001
        return 0
    print("Usage: handoff.py --hook-handoff MARK LIMIT STEPS [SOURCE]", file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
