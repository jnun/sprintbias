#!/usr/bin/env python3
"""The session-result pick behind sprintbias_session_result (lib.sh).

session-result.py WORDS [FIELD...] -- the session's final message on stdin.
Prints verdict, summary, then each FIELD, NUL-separated, from the JSON object
in its last fenced block (build.md ## Session result; session_pick in
result_pick.py). A word outside WORDS (|-separated; empty accepts any), or no
fenced JSON object with a "verdict", prints empty fields: no verdict. Each value
prints on one line; a non-string value prints as JSON (true, 3).
"""
import sys
from result_pick import session_pick

word, pairs = session_pick(sys.stdin.read())
words = [w for w in sys.argv[1].upper().split("|") if w] if len(sys.argv) > 1 else []
if words and word not in words:
    word, pairs = "", []
vals = dict(pairs)
out = [word] + [vals.get(k, "") for k in ["summary"] + sys.argv[2:]]
sys.stdout.write("\0".join(out) + "\0")
