# Shared by the cli/ profiles: last_result(raw) -> (event, stream), the last result event
# or None; error_outcome(event) -> max_turns | budget | error; session_pick(text) -> the
# fenced JSON result in a final message (WORD, pairs); emit(outcome, turns, cost, text) -> the
# read a profile hands lib.sh (_sprintbias_read_run). lib.sh reads it into
# _SPRINTBIAS_RESULT_PICK_PY, which callers embed in single quotes, so it holds none.
import json
def last_result(raw):
    result = None
    stream = False
    for line in raw.splitlines():
        line = line.strip()
        if not line.startswith("{"):
            continue
        try:
            ev = json.loads(line)
        except ValueError:
            continue
        if isinstance(ev, dict) and "type" in ev:
            stream = True
            if ev.get("type") == "result":
                result = ev
    if result is not None:
        return result, True
    # Buffered objects, one or more (a continued pass adds its own): the last.
    dec, i, ev = json.JSONDecoder(), 0, None
    while not stream and i < len(raw):
        if raw[i].isspace():
            i += 1
            continue
        try:
            obj, i = dec.raw_decode(raw, i)
        except ValueError:
            ev = None
            break
        if isinstance(obj, dict):
            ev = obj
    if isinstance(ev, dict):
        return ev, False
    return None, stream
def error_outcome(ev):
    subtype = str(ev.get("subtype") or "error")
    if subtype == "error_max_turns":
        return "max_turns"
    if subtype.startswith("error_max_budget"):
        return "budget"
    return "error"
def session_pick(text):
    # The JSON object in the last fenced block of the final message (build.md ## Session
    # result): (WORD, [(key, one-line value)]), WORD stripped and upper-cased; ("", [])
    # without a fenced object carrying a string verdict.
    import re
    fences = re.findall(r"(?ms)^ {0,3}(`{3,}|~{3,})[^\n]*\n(.*?)^ {0,3}\1[`~]*[ \t]*$", text.replace("\r", ""))
    try:
        obj = json.loads(fences[-1][1]) if fences else None
    except ValueError:
        obj = None
    word = obj.get("verdict") if isinstance(obj, dict) else None
    word = word.strip().upper() if isinstance(word, str) else ""
    if not word:
        return "", []
    return word, [(str(k), one_line(v)) for k, v in obj.items()]
def one_line(v):
    # Each value lands on one Markdown line (**Summary**:, **Breaker**:): no NUL, no line break.
    v = "" if v is None else v if isinstance(v, str) else json.dumps(v)
    return " ".join(v.replace("\0", " ").split())
def emit(outcome, turns="", cost="", text=""):
    # NUL-separated: outcome, turns, cost, the final message (multiline, so NUL is the only
    # safe separator), then its fenced JSON result: the verdict word ("-" for none) and each
    # key and value. One python3 start reads the whole session result.
    import sys
    word, pairs = session_pick(text)
    out = [outcome, str(turns), str(cost), text, word or "-"]
    for k, v in pairs:
        out += [k, v]
    data = "\0".join(out) + "\0"
    # sprintbias_interpret_run passes where to save the read, so the next read loads it.
    import os
    side, key = os.environ.get("SB_READ_SIDE"), os.environ.get("SB_READ_KEY")
    if side and key:
        try:
            with open(side + ".tmp", "w", encoding="utf-8", errors="replace") as f:
                f.write(key + "\0" + data)
            os.replace(side + ".tmp", side)
        except OSError:
            pass
    sys.stdout.write(data)
    sys.exit(0)
