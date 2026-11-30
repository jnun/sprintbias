#!/usr/bin/env python3
"""import-doc — bring a person's files into the project as readable .md.

  python3 docs/sprintbias/scripts/import-doc.py [--into DIR] <file|folder>...

Every path is copied, byte-identical, into one folder: by default a new
docs/ideas/sources/<YYYY-MM-DD-HHMM>/ (then -2, -3 when that minute is taken),
or DIR with --into. Beside each .docx, .odt, .html, .rtf, .txt and .md copy
sits <name>.md, opening with one line naming the original and the date it came
in. PDFs, images, code and folders are copied as-is and listed by kind.

A taken name gets -2 (then -3); nothing is overwritten. A file that cannot be
read costs one line and the rest still come in. The last line printed is the
folder's path. Exit 0 when at least one path came in, 1 when none did.

Standard library only; runs on Python 3.9.
"""
import datetime
import html.parser
import os
import re
import shutil
import sys
import zipfile
import xml.etree.ElementTree as ET

USAGE = "usage: import-doc.py [--into DIR] <file|folder>..."
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
CONVERT = {".docx", ".odt", ".html", ".htm", ".rtf", ".txt", ".md", ".markdown"}
CODE = {
    ".py", ".js", ".mjs", ".cjs", ".ts", ".tsx", ".jsx", ".rb", ".go", ".rs", ".java",
    ".kt", ".swift", ".c", ".h", ".cc", ".cpp", ".hpp", ".cs", ".php", ".sh", ".bash",
    ".zsh", ".sql", ".css", ".scss", ".vue", ".svelte", ".json", ".yaml", ".yml",
    ".toml", ".xml", ".ipynb", ".r", ".lua", ".pl", ".scala", ".dart", ".ex", ".exs",
}
MAX_XML = 64 * 1024 * 1024  # a document part bigger than this is not a document


class Unreadable(Exception):
    """A file that cannot be converted; the message is the plain reason."""


# ── text helpers ────────────────────────────────────────────────────────

def decode(data):
    for enc in ("utf-8-sig", "cp1252"):
        try:
            return data.decode(enc)
        except UnicodeDecodeError:
            pass
    return data.decode("latin-1")


def tidy(text):
    lines = [ln.rstrip() for ln in text.replace("\r\n", "\n").replace("\r", "\n").split("\n")]
    return re.sub(r"\n{3,}", "\n\n", "\n".join(lines)).strip("\n")


BULLET = re.compile("^[\u2022\u00b7\u25aa\u25e6\u2023\u2043\u25cf\uf0b7]\\s*")


def blocks_to_md(blocks):
    """blocks: (kind, level, text) with kind in h, li, ol, p, raw."""
    out, prev, prev_level = [], None, 0
    for kind, level, text in blocks:
        text = text.strip() if kind != "raw" else text.rstrip()
        if not text:
            continue
        if kind in ("p", "li", "ol") and BULLET.match(text):
            # a typed or exported bullet glyph ("•\tTake payments") is a list item
            kind, text = ("li" if kind == "p" else kind), BULLET.sub("", text)
            if not text:
                continue
        if kind == "h":
            line = "#" * min(max(level, 1), 6) + " " + " ".join(text.split())
        elif kind in ("li", "ol"):
            line = "  " * level + ("- " if kind == "li" else "1. ") + text
        else:
            line = text
        # a list stays one block; a new list kind at the top level starts a new one
        same_list = kind in ("li", "ol") and prev in ("li", "ol") and (
            prev == kind or level > 0 or prev_level > 0)
        if out and not same_list:
            out.append("")
        out.append(line)
        prev, prev_level = kind, level
    return "\n".join(out)


def read_part(zf, name):
    try:
        info = zf.getinfo(name)
    except KeyError:
        return None
    if info.file_size > MAX_XML:
        raise Unreadable("%s is too large to read" % name)
    return ET.fromstring(zf.read(info))


def open_zip(path, kind):
    try:
        return zipfile.ZipFile(path)
    except (zipfile.BadZipFile, OSError):
        raise Unreadable("not a readable %s file (damaged zip)" % kind)


# ── .docx ───────────────────────────────────────────────────────────────

W = "{http://schemas.openxmlformats.org/wordprocessingml/2006/main}"


MC = "{http://schemas.openxmlformats.org/markup-compatibility/2006}"


def docx_children(el):
    """el's children, with each mc:AlternateContent read as one branch: its
    first mc:Choice, else its mc:Fallback (how Office resolves the pair)."""
    for child in el:
        if child.tag == MC + "AlternateContent":
            branch = child.find(MC + "Choice")
            if branch is None:
                branch = child.find(MC + "Fallback")
            if branch is not None:
                yield from docx_children(branch)
        else:
            yield child


def docx_walk(el):
    for child in docx_children(el):
        yield child
        yield from docx_walk(child)


def docx_outer(el, tag):
    """The outermost tag elements under el, through content controls and other
    wrappers; a text box's paragraphs ride inside their anchor paragraph."""
    for child in docx_children(el):
        if child.tag == tag:
            yield child
        else:
            yield from docx_outer(child, tag)


def docx_text(el):
    parts = []
    for node in docx_walk(el):
        tag = node.tag
        if tag == W + "p" and parts and not parts[-1][-1:].isspace():
            parts.append(" ")  # a cell's or text box's next paragraph is a new word
        elif tag == W + "t":
            parts.append(node.text or "")
        elif tag == W + "tab":
            parts.append("\t")
        elif tag in (W + "br", W + "cr"):
            parts.append("\n")
    return "".join(parts)


def docx_styles(zf):
    """styleId -> heading level, from styles.xml names ('heading 1', 'Title')."""
    levels = {}
    root = read_part(zf, "word/styles.xml")
    if root is None:
        return levels
    for st in root.iter(W + "style"):
        sid = st.get(W + "styleId", "")
        name_el = st.find(W + "name")
        name = (name_el.get(W + "val", "") if name_el is not None else "").lower()
        m = re.match(r"heading\s*(\d)$", name)
        if m:
            levels[sid] = int(m.group(1))
        elif name == "title":
            levels[sid] = 1
    return levels


def docx_numbering(zf):
    """(numId, ilvl) -> True when the list level is a bullet."""
    root = read_part(zf, "word/numbering.xml")
    if root is None:
        return {}
    abstract = {}
    for an in root.iter(W + "abstractNum"):
        aid = an.get(W + "abstractNumId")
        for lvl in an.iter(W + "lvl"):
            fmt = lvl.find(W + "numFmt")
            abstract[(aid, lvl.get(W + "ilvl"))] = fmt is None or fmt.get(W + "val") == "bullet"
    bullets = {}
    for num in root.iter(W + "num"):
        ref = num.find(W + "abstractNumId")
        if ref is None:
            continue
        aid = ref.get(W + "val")
        for (a, lvl), is_bullet in abstract.items():
            if a == aid:
                bullets[(num.get(W + "numId"), lvl)] = is_bullet
    return bullets


def docx_para(p, styles, bullets):
    text = docx_text(p)
    ppr = p.find(W + "pPr")
    if ppr is not None:
        sty = ppr.find(W + "pStyle")
        sid = sty.get(W + "val", "") if sty is not None else ""
        level = styles.get(sid)
        if level is None:
            m = re.match(r"(?i)heading\s*(\d)$", sid)
            level = int(m.group(1)) if m else (1 if sid.lower() == "title" else None)
        outline = ppr.find(W + "outlineLvl")
        if level is None and outline is not None and outline.get(W + "val", "9").isdigit():
            lv = int(outline.get(W + "val")) + 1
            level = lv if lv <= 6 else None
        if level:
            return ("h", level, text)
        numpr = ppr.find(W + "numPr")
        if numpr is not None:
            ilvl_el, num_el = numpr.find(W + "ilvl"), numpr.find(W + "numId")
            ilvl = ilvl_el.get(W + "val", "0") if ilvl_el is not None else "0"
            num = num_el.get(W + "val") if num_el is not None else None
            if num != "0":
                kind = "li" if bullets.get((num, ilvl), True) else "ol"
                return (kind, int(ilvl) if ilvl.isdigit() else 0, text)
    return ("p", 0, text)


def table_md(rows):
    rows = [[" ".join(c.split()).replace("|", "\\|") for c in r] for r in rows if any(c.strip() for c in r)]
    if not rows:
        return ""
    width = max(len(r) for r in rows)
    rows = [r + [""] * (width - len(r)) for r in rows]
    lines = ["| " + " | ".join(rows[0]) + " |", "|" + " --- |" * width]
    lines += ["| " + " | ".join(r) + " |" for r in rows[1:]]
    return "\n".join(lines)


def convert_docx(path, data):
    if not data:
        return ""
    with open_zip(path, ".docx") as zf:
        try:
            doc = read_part(zf, "word/document.xml")
            if doc is None:
                raise Unreadable("not a Word document (no word/document.xml)")
            styles, bullets = docx_styles(zf), docx_numbering(zf)
        except ET.ParseError as e:
            raise Unreadable("damaged document XML (%s)" % e)
        except zipfile.BadZipFile as e:
            raise Unreadable("not a readable .docx file (%s)" % e)
    body = doc.find(W + "body")
    blocks = []
    docx_blocks(body if body is not None else [], styles, bullets, blocks)
    return blocks_to_md(blocks)


def docx_blocks(el, styles, bullets, blocks):
    """Paragraphs and tables in document order; content controls (tables of
    contents, forms) and other wrappers are read through."""
    for child in docx_children(el):
        if child.tag == W + "p":
            blocks.append(docx_para(child, styles, bullets))
        elif child.tag == W + "tbl":
            rows = [[docx_text(tc) for tc in docx_outer(tr, W + "tc")] for tr in docx_outer(child, W + "tr")]
            blocks.append(("raw", 0, table_md(rows)))
        elif child.tag != W + "sectPr":
            docx_blocks(child, styles, bullets, blocks)


# ── .odt ────────────────────────────────────────────────────────────────

TX = "{urn:oasis:names:tc:opendocument:xmlns:text:1.0}"
TB = "{urn:oasis:names:tc:opendocument:xmlns:table:1.0}"
OF = "{urn:oasis:names:tc:opendocument:xmlns:office:1.0}"


def odt_text(el):
    parts = [el.text or ""]
    for child in el:
        tag = child.tag
        if tag == TX + "s":
            parts.append(" " * int(child.get(TX + "c", "1") or 1))
        elif tag == TX + "tab":
            parts.append("\t")
        elif tag == TX + "line-break":
            parts.append("\n")
        elif tag in (TX + "note", OF + "annotation"):
            pass
        else:
            parts.append(odt_text(child))
        parts.append(child.tail or "")
    return "".join(parts)


def odt_blocks(el, blocks, depth=-1):
    for child in el:
        tag = child.tag
        if tag == TX + "h":
            lvl = child.get(TX + "outline-level", "1")
            blocks.append(("h", int(lvl) if lvl.isdigit() else 1, odt_text(child)))
        elif tag == TX + "p":
            blocks.append(("li" if depth >= 0 else "p", max(depth, 0), odt_text(child)))
        elif tag == TX + "list":
            odt_blocks(child, blocks, depth + 1)
        elif tag in (TX + "list-item", TX + "list-header", TX + "section"):
            odt_blocks(child, blocks, depth)
        elif tag == TB + "table":
            rows = [[odt_text(c) if not list(c) else "\n".join(odt_text(p) for p in c)
                     for c in r.iter(TB + "table-cell")] for r in child.iter(TB + "table-row")]
            blocks.append(("raw", 0, table_md(rows)))


def convert_odt(path, data):
    if not data:
        return ""
    with open_zip(path, ".odt") as zf:
        try:
            root = read_part(zf, "content.xml")
        except ET.ParseError as e:
            raise Unreadable("damaged document XML (%s)" % e)
        except zipfile.BadZipFile as e:
            raise Unreadable("not a readable .odt file (%s)" % e)
    if root is None:
        raise Unreadable("not an OpenDocument text (no content.xml)")
    blocks = []
    for text_el in root.iter(OF + "text"):
        odt_blocks(text_el, blocks)
    return blocks_to_md(blocks)


# ── .html ───────────────────────────────────────────────────────────────

class HtmlToMd(html.parser.HTMLParser):
    BLOCK = {"p", "div", "section", "article", "blockquote", "tr", "table", "header",
             "footer", "main", "aside", "nav", "figure", "dl", "dt", "dd", "hr", "form"}
    SKIP = {"script", "style", "title", "template", "noscript", "svg"}
    # A head ends at </head>, <body>, or any tag a head cannot hold, as browsers parse it.
    HEAD = {"meta", "link", "base", "title", "style", "script", "noscript", "template"}

    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.blocks, self.buf, self.kind, self.level = [], [], "p", 0
        self.lists, self.skip, self.pre, self.head = [], 0, 0, False

    def flush(self):
        text = "".join(self.buf)
        if self.pre:
            self.blocks.append(("raw", 0, "```\n" + text.strip("\n") + "\n```"))
        else:
            self.blocks.append((self.kind, self.level, " ".join(text.split())))
        self.buf, self.kind, self.level = [], "p", 0

    def handle_starttag(self, tag, attrs):
        if tag == "head":
            self.head = True
            return
        if self.head and tag not in self.HEAD:
            self.head = False
        if tag in self.SKIP:
            self.skip += 1
        elif self.skip:
            return
        elif re.match(r"h[1-6]$", tag):
            self.flush()
            self.kind, self.level = "h", int(tag[1])
        elif tag in ("ul", "ol"):
            self.flush()
            self.lists.append(tag)
        elif tag == "li":
            self.flush()
            self.kind = "ol" if self.lists and self.lists[-1] == "ol" else "li"
            self.level = max(len(self.lists) - 1, 0)
        elif tag == "pre":
            self.flush()
            self.pre += 1
        elif tag == "br":
            self.buf.append("\n" if self.pre else " ")
        elif tag in ("td", "th"):
            self.buf.append(" ")
        elif tag in self.BLOCK:
            self.block()

    def block(self):
        # a block inside a list item (loose lists: <li><p>…</p></li>) or a
        # heading (<h1><div>…</div></h1>) joins it
        if self.kind in ("li", "ol", "h"):
            self.buf.append(" ")
        else:
            self.flush()

    def handle_startendtag(self, tag, attrs):
        if tag in self.SKIP:
            return
        self.handle_starttag(tag, attrs)

    def handle_endtag(self, tag):
        if tag == "head":
            self.head = False
        elif tag in self.SKIP:
            self.skip = max(self.skip - 1, 0)
        elif self.skip:
            return
        elif tag in ("ul", "ol"):
            self.flush()
            if self.lists:
                self.lists.pop()
        elif tag == "pre":
            self.flush()
            self.pre = max(self.pre - 1, 0)
        elif tag in self.BLOCK:
            self.block()
        elif tag == "li" or re.match(r"h[1-6]$", tag):
            self.flush()

    def handle_data(self, data):
        if self.head and not self.skip and data.strip():
            self.head = False
        if not self.skip and not self.head:
            self.buf.append(data)


def convert_html(path, data):
    parser = HtmlToMd()
    parser.feed(decode(data))
    parser.close()
    parser.flush()
    return blocks_to_md(parser.blocks)


# ── .rtf ────────────────────────────────────────────────────────────────

RTF_SKIP = {
    "fonttbl", "colortbl", "stylesheet", "info", "pict", "header", "footer", "headerl",
    "headerr", "footerl", "footerr", "listtable", "listoverridetable", "rsidtbl",
    "generator", "xmlnstbl", "themedata", "colorschememapping", "datastore", "latentstyles",
    "fldinst", "object", "listtext", "pntext", "pn", "filetbl", "revtbl", "expandedcolortbl",
}
RTF_TOKEN = re.compile(r"\\([a-zA-Z]+)(-?\d+)? ?|\\'([0-9a-fA-F]{2})|\\(.)|([{}])|([^\\{}\r\n]+)|[\r\n]+", re.S)


def convert_rtf(path, data):
    text = data.decode("latin-1")
    if text and not text.lstrip().startswith("{\\rtf"):
        raise Unreadable("not an RTF file (no {\\rtf header)")
    blocks, buf = [], []
    state = {"skip": False, "uc": 1, "outline": None, "list": False}
    stack, pending_skip, ucskip = [], False, 0
    para = {"outline": None, "list": False}

    def end_para():
        kind = "p"
        if para["outline"] is not None and para["outline"] < 6:
            kind = "h"
        elif para["list"]:
            kind = "li"
        line = "".join(buf)
        blocks.append((kind, (para["outline"] or 0) + 1 if kind == "h" else 0, line))
        del buf[:]

    for m in RTF_TOKEN.finditer(text):
        word, arg, hexch, sym, brace, plain = m.groups()
        if brace == "{":
            stack.append(dict(state))
            pending_skip = False
            continue
        if brace == "}":
            if stack:
                state = stack.pop()
            continue
        if state["skip"]:
            continue
        if word:
            if pending_skip or word in RTF_SKIP:
                state["skip"] = True
                pending_skip = False
                if word in ("listtext", "pntext"):
                    para["list"] = True
                continue
            if word in ("par", "sect", "page"):
                end_para()
            elif word == "pard":
                para["outline"], para["list"] = None, False
            elif word == "outlinelevel":
                para["outline"] = int(arg or 0)
            elif word == "ls":
                para["list"] = True
            elif word == "line":
                buf.append("\n")
            elif word == "tab":
                buf.append("\t")
            elif word == "cell":
                buf.append(" | ")
            elif word == "row":
                end_para()
            elif word == "uc":
                state["uc"] = int(arg or 1)
            elif word == "u":
                n = int(arg or 0)
                buf.append(chr(n + 65536 if n < 0 else n))
                ucskip = state["uc"]
            elif word in ("emdash", "endash"):
                buf.append("\u2014" if word == "emdash" else "\u2013")
            elif word in ("lquote", "rquote"):
                buf.append("'")
            elif word in ("ldblquote", "rdblquote"):
                buf.append('"')
            elif word == "bullet":
                buf.append("\u2022")
            continue
        if hexch:
            if ucskip:
                ucskip -= 1
                continue
            buf.append(bytes([int(hexch, 16)]).decode("cp1252", "replace"))
            continue
        if sym:
            if sym == "*":
                pending_skip = True
            elif sym in "\\{}":
                buf.append(sym)
            elif sym == "~":
                buf.append(" ")
            elif sym in "\n\r":
                end_para()
            continue
        if plain:
            if ucskip:
                drop = min(ucskip, len(plain))
                plain, ucskip = plain[drop:], ucskip - drop
            buf.append(plain)
    end_para()
    return blocks_to_md(blocks)


# ── .txt / .md ──────────────────────────────────────────────────────────

def convert_text(path, data):
    return tidy(decode(data))


CONVERTERS = {
    ".docx": convert_docx, ".odt": convert_odt, ".html": convert_html, ".htm": convert_html,
    ".rtf": convert_rtf, ".txt": convert_text, ".md": convert_text, ".markdown": convert_text,
}


# ── intake ──────────────────────────────────────────────────────────────

def free_name(dest, name, extra=()):
    """name, or name-2, name-3 … so neither it nor any name+suffix in extra exists."""
    stem, ext = os.path.splitext(name)
    if name.startswith(".") and stem == name:
        stem, ext = name, ""
    n = 1
    while True:
        cand = name if n == 1 else "%s-%d%s" % (stem, n, ext)
        if not any(os.path.lexists(os.path.join(dest, cand + s)) for s in ("",) + tuple(extra)):
            return cand
        n += 1


def session_folder(into):
    if into:
        dest = os.path.abspath(into)
        os.makedirs(dest, exist_ok=True)
        return dest
    base = os.path.join(ROOT, "docs", "ideas", "sources")
    os.makedirs(base, exist_ok=True)
    stamp = datetime.datetime.now().strftime("%Y-%m-%d-%H%M")
    n = 1
    while True:
        dest = os.path.join(base, stamp if n == 1 else "%s-%d" % (stamp, n))
        try:
            os.mkdir(dest)
            return dest
        except FileExistsError:
            n += 1


def show(path):
    rel = os.path.relpath(path, ROOT)
    return path if rel.startswith("..") else rel


def kind_of(name):
    ext = os.path.splitext(name)[1].lower()
    return "example code" if ext in CODE else "read it yourself"


def import_one(src, dest, today):
    """Bring one path in; returns the summary line. Raises Unreadable."""
    if not os.path.lexists(src):
        raise Unreadable("no such file or folder")
    name = os.path.basename(os.path.normpath(src)) or "source"
    if os.path.isdir(src):
        real_src, real_dest = os.path.realpath(src), os.path.realpath(dest)
        if real_dest == real_src or real_dest.startswith(real_src.rstrip(os.sep) + os.sep):
            raise Unreadable("it holds the folder files are copied into")
        target = free_name(dest, name)
        shutil.copytree(src, os.path.join(dest, target), symlinks=True)
        return "  copied     %s/ (example code)" % target
    ext = os.path.splitext(name)[1].lower()
    try:
        with open(src, "rb") as fh:
            data = fh.read()
    except OSError as e:
        raise Unreadable(e.strerror or str(e))
    if ext in CONVERTERS:
        try:
            body = CONVERTERS[ext](src, data)
        except Unreadable:
            raise
        except Exception as e:  # one bad file costs one line, never the batch
            raise Unreadable("could not convert (%s: %s)" % (e.__class__.__name__, e))
        target = free_name(dest, name, extra=(".md",))
        out = os.path.join(dest, target)
        shutil.copyfile(src, out)
        shutil.copystat(src, out)
        header = "> Brought in from `%s` on %s." % (name, today)
        with open(out + ".md", "w", encoding="utf-8") as fh:
            fh.write(header + "\n" + ("\n" + body.strip("\n") + "\n" if body.strip() else ""))
        return "  converted  %s → %s.md" % (target, target)
    target = free_name(dest, name)
    out = os.path.join(dest, target)
    shutil.copyfile(src, out)
    shutil.copystat(src, out)
    return "  copied     %s (%s)" % (target, kind_of(name))


def main(argv):
    into, paths, i = None, [], 0
    while i < len(argv):
        arg = argv[i]
        if arg in ("-h", "--help"):
            print(__doc__.strip())
            return 0
        if arg == "--into":
            if i + 1 >= len(argv):
                print(USAGE, file=sys.stderr)
                return 1
            into, i = argv[i + 1], i + 2
            continue
        if arg.startswith("--into="):
            into = arg.split("=", 1)[1]
        elif arg == "--":
            paths.extend(argv[i + 1:])
            break
        else:
            paths.append(arg)
        i += 1
    if not paths or into == "":
        print(USAGE, file=sys.stderr)
        return 1
    try:
        dest = session_folder(into)
    except OSError as e:
        print("import-doc: cannot make %s: %s" % (into or "the sources folder", e.strerror or e), file=sys.stderr)
        return 1
    today = datetime.date.today().isoformat()
    came_in = 0
    for src in paths:
        try:
            print(import_one(src, dest, today))
            came_in += 1
        except Unreadable as e:
            print("  skipped    %s: %s" % (src, e))
        except OSError as e:
            print("  skipped    %s: %s" % (src, e.strerror or e))
    print("%d of %d came in." % (came_in, len(paths)))
    if not came_in and not into:
        try:
            os.rmdir(dest)  # a default run that brought nothing leaves no empty folder
        except OSError:
            pass
    print(show(dest))
    return 0 if came_in else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
