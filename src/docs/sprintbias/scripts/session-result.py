#!/usr/bin/env python3
"""The session-result pick behind sprintbias_session_result (lib.sh).

session-result.py WORDS [FIELD...] -- the session's final message on stdin.
Prints verdict, summary, then each FIELD, NUL-separated, from the JSON object
in its last fenced block (build.md ## Session result). A word outside WORDS
(|-separated; empty accepts any), or no fenced JSON object with a "verdict",
prints empty fields: no verdict. Each value prints on one line; a non-string
value prints as JSON (true, 3).
"""
import json, re, sys

fences = re.findall(r"(?ms)^ {0,3}(`{3,}|~{3,})[^\n]*\n(.*?)^ {0,3}\1[`~]*[ \t]*$", sys.stdin.read().replace("\r", ""))
words = [w for w in sys.argv[1].upper().split("|") if w] if len(sys.argv) > 1 else []
try:
    obj = json.loads(fences[-1][1]) if fences else None
except ValueError:
    obj = None
word = obj.get("verdict") if isinstance(obj, dict) else None
word = word.strip().upper() if isinstance(word, str) else ""
if not word or (words and word not in words):
    obj, word = {}, ""
def one_line(v):
    # Each value lands on one Markdown line (**Summary**:, **Breaker**:): no NUL, no line break.
    v = "" if v is None else v if isinstance(v, str) else json.dumps(v)
    return " ".join(v.replace("\0", " ").split())
out = [word] + [one_line(obj.get(k)) for k in ["summary"] + sys.argv[2:]]
sys.stdout.write("\0".join(out) + "\0")
