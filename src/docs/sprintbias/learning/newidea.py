#!/usr/bin/env python3
"""
SprintBias — capture a half-formed idea and shape it into features.

A pretend, cinematic run: a fuzzy "what if" lands as a named scaffold in one
line, then bare `newidea` walks the same idea through each section — who it's
for, the problem today, what exists, ways we could do it, what we'll try first,
what could go wrong, first version, pieces to build — and writes the idea file
at the end. Pure theater: it touches nothing in your
project — no files written, no tasks moved, no network.

No dependencies. Just:  python3 newidea.py
Flags:  --fast (no delays)   --no-color   -h/--help
"""

import sys
import time
import shutil
import random

# ── flags ────────────────────────────────────────────────────────────────────
FAST = "--fast" in sys.argv
NO_COLOR = "--no-color" in sys.argv or not sys.stdout.isatty()
if "-h" in sys.argv or "--help" in sys.argv:
    print(__doc__)
    sys.exit(0)

# ── ansi palette ──────────────────────────────────────────────────────────────
def _c(code):
    return "" if NO_COLOR else code

RESET  = _c("\033[0m")
BOLD   = _c("\033[1m")
DIM    = _c("\033[2m")
GREEN  = _c("\033[38;5;42m")
CYAN   = _c("\033[38;5;44m")
BLUE   = _c("\033[38;5;39m")
YELLOW = _c("\033[38;5;220m")
ORANGE = _c("\033[38;5;208m")
RED    = _c("\033[38;5;203m")
GREY   = _c("\033[38;5;245m")
PURPLE = _c("\033[38;5;177m")
WHITE  = _c("\033[97m")

WIDTH = min(shutil.get_terminal_size((80, 24)).columns, 78)

# ── timing helpers ────────────────────────────────────────────────────────────
def nap(seconds):
    if not FAST:
        time.sleep(seconds)

def type_out(text, color=WHITE, cps=(0.012, 0.03)):
    """Typewriter effect, char by char, with tiny human jitter."""
    sys.stdout.write(color)
    for ch in text:
        sys.stdout.write(ch)
        sys.stdout.flush()
        if not FAST:
            time.sleep(random.uniform(*cps))
    sys.stdout.write(RESET + "\n")
    sys.stdout.flush()

def line(text="", color="", delay=0.05):
    sys.stdout.write(color + text + RESET + "\n")
    sys.stdout.flush()
    nap(delay)

def prompt_and_type(cmd):
    """Render a shell prompt, pause like a thinking human, then type the cmd."""
    sys.stdout.write(f"{GREEN}➜{RESET}  {CYAN}~/my-app{RESET} {DIM}${RESET} ")
    sys.stdout.flush()
    nap(random.uniform(0.4, 0.9))
    type_out(cmd, color=WHITE)
    nap(0.35)

def spinner(label, ticks=8, done="done"):
    frames = "⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏"
    if FAST:
        line(f"  {GREY}{label}… {GREEN}{done}{RESET}")
        return
    for i in range(ticks):
        sys.stdout.write(f"\r  {PURPLE}{frames[i % len(frames)]}{RESET} {GREY}{label}…{RESET}")
        sys.stdout.flush()
        time.sleep(0.09)
    sys.stdout.write(f"\r  {GREEN}✓{RESET} {GREY}{label} — {GREEN}{done}{RESET}        \n")
    sys.stdout.flush()

def rule(char="─"):
    line(f"{GREY}{char * WIDTH}{RESET}")

def act(title, subtitle):
    print()
    line(f"{BOLD}{ORANGE}{title}{RESET}")
    line(f"{DIM}{subtitle}{RESET}", delay=0.2)
    rule()
    nap(0.3)

def beat(text):
    """A narrator aside — the 'why' between commands."""
    nap(0.2)
    line(f"  {DIM}{PURPLE}❯ {text}{RESET}", delay=0.3)
    nap(0.3)

# ── output atoms (fake SprintBias responses) ───────────────────────────────────
def ok(text):    line(f"  {GREEN}✓{RESET} {text}")
def moved(a, b): line(f"    {GREY}{a}{RESET} {DIM}→{RESET} {BLUE}{b}{RESET}")
def note(text):  line(f"  {YELLOW}› {text}{RESET}")
def nextstep(t): line(f"  {DIM}next:{RESET} {CYAN}{t}{RESET}")

def claude(text):
    """A streamed line from the assistant in a chat session."""
    sys.stdout.write(f"  {PURPLE}claude{RESET} {DIM}│{RESET} ")
    sys.stdout.flush()
    type_out(text, color=WHITE, cps=(0.006, 0.016))
    nap(0.2)

def you(text):
    """The user's reply in a chat session."""
    sys.stdout.write(f"  {GREEN}you{RESET}    {DIM}│{RESET} ")
    sys.stdout.flush()
    nap(random.uniform(0.5, 1.0))
    type_out(text, color=CYAN, cps=(0.01, 0.028))
    nap(0.2)

def card(path, path_color, rows):
    """Render a small file preview: a header path and dim key/value rows."""
    line(f"    {DIM}┌─{RESET} {path_color}{path}{RESET}")
    for k, v in rows:
        line(f"    {DIM}│{RESET}  {GREY}{k}{RESET} {DIM}{v}{RESET}")
    line(f"    {DIM}└─{RESET}")

# ── the show ──────────────────────────────────────────────────────────────────
def banner():
    print()
    line(f"   {BOLD}{WHITE}Sprint{BLUE}Bias{RESET}   {DIM}a hunch becomes a plan you can build{RESET}", delay=0)
    print()
    line(f"   {DIM}a pretend run — a half-formed idea becomes a file, section by section{RESET}")
    if not FAST:
        line(f"   {DIM}(run with --fast to skip the pauses){RESET}")
    print()
    nap(0.6)
    line(f"   {GREEN}▪{RESET} {WHITE}This demo touches nothing in your project.{RESET}")
    line(f"     {DIM}No files written, no tasks moved, no network — just the flow, played back.{RESET}")
    print()
    nap(1.0)

def act1():
    act("ACT 1  ·  name it fast",
        "you already know the title — stamp the scaffold and move on.")

    beat("A fuzzy thought just landed: what if failed webhooks auto-retried with "
         "backoff? Don't lose it — name it in one line.")
    prompt_and_type('./sprint.sh newidea "Webhook auto-retry"')
    ok(f"Created idea: {BLUE}docs/ideas/webhook-auto-retry.md{RESET}")
    nextstep("Fill the sections top to bottom — open the idea up first, then close it down.")
    nap(0.4)
    beat("That's the fast path: a titled file with empty sections. Useful when you "
         "want the slot now and the thinking later. The deeper path is bare "
         "`newidea` — a guided walk that fills every section before it writes.")
    nap(0.7)

def act2():
    act("ACT 2  ·  bare newidea — section by section",
        "no title yet. talk the idea open, then close it into a pick and a first version.")

    beat("Same idea, live this time. Bare `newidea` opens a session: open it up "
         "first (who it's for, the problem today, what exists, ways we could do "
         "it), then close it down (what we'll try first, what could go wrong, "
         "first version, pieces to build).")
    prompt_and_type("./sprint.sh newidea")
    note("Starting idea refinement session…")
    print()

    # First sections: show a few real exchanges
    line(f"  {DIM}{GREY}What it is{RESET}", delay=0.1)
    claude("What's the idea? What triggered it — a frustration, a hunch, "
           "something you saw?")
    you("failed webhooks just die. what if they auto-retried with backoff?")
    nap(0.25)

    line(f"  {DIM}{GREY}Who it's for · The problem today{RESET}", delay=0.1)
    claude("That's a solution shape. Who hits this — and what does a silent "
           "drop cost them today?")
    you("ops oncalls. a missed billing webhook means a customer is paid and "
        "we never provision. hours of chase.")
    nap(0.25)

    # Spinner through the middle sections
    spinner("What already exists", ticks=6, done="existing queues, manual re-fire, vendors")
    spinner("Ways we could do it", ticks=6, done="3 approaches on the table")
    nap(0.2)

    line(f"  {DIM}{GREY}What we'll try first, and why{RESET}", delay=0.1)
    claude("Pick one way and say why: we think [way] will [fix the problem] for "
           "[people] because [reason].")
    you("we think exponential backoff with a dead-letter after 5 tries will "
        "stop silent drops for ops, because most failures are transient.")
    nap(0.25)

    spinner("What could go wrong", ticks=5, done="poison payloads named")
    spinner("First version / Later", ticks=5, done="first version = one endpoint, 5 retries")
    spinner("Pieces to build", ticks=6, done="features listed against the pick")
    nap(0.4)

    beat("Every section done. The session asks for a name, writes the file, and "
         "flags which ready-to-build checks are met.")
    spinner("writing idea file", ticks=8, done="docs/ideas/webhook-auto-retry.md")
    print()
    ok(f"Created idea: {BLUE}docs/ideas/webhook-auto-retry.md{RESET}")
    nextstep("Fill the sections top to bottom — open the idea up first, then close it down.")
    nap(0.3)
    card("docs/ideas/webhook-auto-retry.md", PURPLE, [
        ("What it is      ", "failed webhooks die silently — auto-retry with backoff?"),
        ("The problem     ", "ops oncalls chase missed billing provision for hours"),
        ("Try first       ", "exp. backoff + dead-letter after 5 → stop silent drops"),
        ("First version   ", "one endpoint, 5 retries, dead-letter queue"),
        ("Pieces to build ", "retry worker · dead-letter UI · metrics on drop rate"),
    ])
    nap(0.5)
    beat("A named scaffold is a sticky note. Bare `newidea` is the thinking that "
         "makes the note worth building from — problem, pick, small first version, "
         "features that serve the pick.")
    nap(0.7)

def outro():
    print()
    rule("═")
    line(f"{BOLD}{GREEN}  done — a hunch became features you can build.{RESET}")
    print()
    line(f"  {DIM}the through-line:{RESET}")
    line(f"    {PURPLE}•{RESET} {WHITE}name it when you know{RESET}   "
         f"{GREY}newidea \"Title\" stamps the scaffold now{RESET}")
    line(f"    {PURPLE}•{RESET} {WHITE}talk it when you don't{RESET}  "
         f"{GREY}bare newidea walks each section, then writes{RESET}")
    line(f"    {PURPLE}•{RESET} {WHITE}open up, then narrow{RESET}    "
         f"{GREY}options first, then pick, cut, and build{RESET}")
    print()
    line(f"  {DIM}what you just watched:{RESET} "
         f"{CYAN}newidea \"…\"  ·  newidea (Q&A) → docs/ideas/…{RESET}")
    print()
    rule("═")
    print()

def main():
    try:
        banner()
        act1()
        act2()
        outro()
    except KeyboardInterrupt:
        sys.stdout.write(RESET + "\n" + DIM + "  …demo interrupted.\n" + RESET)
        sys.exit(130)

if __name__ == "__main__":
    main()
