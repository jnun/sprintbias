#!/usr/bin/env python3
"""
SprintBias in twenty seconds: start → work → review → ship.

Say what you want, and the AI files a first small plan and builds it. Each
task moves backlog → next → doing → review as a file between folders, so git
already knows the status. You review the change, then ship signs it off
into done/. A recording: your project stays exactly as it is.

No dependencies. Just:  ./sprint.sh learn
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

# Stable jitter so a recording lands near 20s every time.
random.seed(42)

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
GREY   = _c("\033[38;5;245m")
PURPLE = _c("\033[38;5;177m")
WHITE  = _c("\033[97m")

WIDTH = min(shutil.get_terminal_size((80, 24)).columns, 78)

# ── timing helpers ────────────────────────────────────────────────────────────
def nap(seconds):
    if not FAST:
        time.sleep(seconds)

def type_out(text, color=WHITE, cps=(0.014, 0.028)):
    """Typewriter effect, char by char, with tiny human jitter."""
    sys.stdout.write(color)
    for ch in text:
        sys.stdout.write(ch)
        sys.stdout.flush()
        if not FAST:
            time.sleep(random.uniform(*cps))
    sys.stdout.write(RESET + "\n")
    sys.stdout.flush()

def line(text="", color="", delay=0.04):
    sys.stdout.write(color + text + RESET + "\n")
    sys.stdout.flush()
    nap(delay)

def prompt_and_type(cmd):
    """Render a shell prompt, a thinking beat, then type the cmd."""
    sys.stdout.write(f"{GREEN}➜{RESET}  {CYAN}~/my-app{RESET} {DIM}${RESET} ")
    sys.stdout.flush()
    nap(random.uniform(0.45, 0.70))
    type_out(cmd, color=WHITE)
    nap(0.22)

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

# ── output atoms (recorded SprintBias responses) ──────────────────────────────
def ok(text):    line(f"  {GREEN}✓{RESET} {text}")
def moved(a, b): line(f"    {GREY}{a}{RESET} {DIM}→{RESET} {BLUE}{b}{RESET}")
def note(text):  line(f"  {YELLOW}› {text}{RESET}")

def ai(text):
    """A streamed line from the AI in the start conversation."""
    sys.stdout.write(f"  {PURPLE}ai{RESET}  {DIM}│{RESET} ")
    sys.stdout.flush()
    type_out(text, color=WHITE, cps=(0.010, 0.022))
    nap(0.18)

def you(text):
    """The person's reply in the start conversation."""
    sys.stdout.write(f"  {GREEN}you{RESET} {DIM}│{RESET} ")
    sys.stdout.flush()
    nap(random.uniform(0.45, 0.70))
    type_out(text, color=CYAN, cps=(0.014, 0.028))
    nap(0.18)

# ── the run ───────────────────────────────────────────────────────────────────
def banner():
    # Clean stage for a TTY watch. --fast and non-TTY skip it so tests and
    # pipes get plain output.
    if not FAST and sys.stdout.isatty():
        sys.stdout.write("\033[2J\033[H")
        sys.stdout.flush()
    print()
    line(f"   {BOLD}{WHITE}Sprint{BLUE}Bias{RESET}   {DIM}twenty seconds{RESET}", delay=0)
    line(f"   {GREEN}▪{RESET} {WHITE}A recording: your project stays exactly as it is.{RESET}")
    print()
    nap(1.1)

def go():
    prompt_and_type('./sprint.sh start "a booking page for my salon"')
    ai("Drafted: a page that lists open slots and books one. Email confirmation? (suggested: yes)")
    you("yes")
    ok(f"outline, 2 features, plan 1 with 3 tasks  {DIM}docs/plans/1-first-booking-page.md{RESET}")
    line(f"  {WHITE}Build it now? [Y/n]{RESET} {CYAN}y{RESET}", delay=0.5)

    note("work plan 1 — 3 tasks READY in next/")
    moved("next/1", "doing/1")
    spinner(f"working 1  {DIM}list open slots{RESET}", ticks=10, done="tests pass")
    moved("doing/1", "review/1")
    spinner(f"working 2  {DIM}book a slot{RESET}", ticks=10, done="tests pass")
    moved("doing/2", "review/2")
    spinner(f"working 3  {DIM}email the confirmation{RESET}", ticks=10, done="tests pass")
    moved("doing/3", "review/3")
    ok(f"{BOLD}3 tasks in review/.{RESET}  Ready for you: look at the change.")
    nap(0.8)

    prompt_and_type("git status --short")
    line(f"{GREEN}R  docs/tasks/next/1-list-open-slots.md -> docs/tasks/review/1-list-open-slots.md{RESET}", delay=0.10)
    line(f"{GREEN}A  src/booking/slots.py{RESET}", delay=0.10)
    line(f"{GREEN}A  src/booking/confirm.py{RESET}", delay=0.10)
    line(f"{GREY}   …the task files moved and the code changed: one git diff to review{RESET}", delay=0.10)
    nap(1.0)

    prompt_and_type("./sprint.sh ship plan:1")
    spinner("each task's Tests", ticks=10, done="green")
    moved("review/1 2 3", "done/1 2 3")
    ok(f"{BOLD}plan 1 signed off.{RESET}  The booking page is done.")
    nap(0.8)

def outro():
    print()
    rule("═")
    line(f"  {DIM}the loop:{RESET} {CYAN}start → work → review → ship{RESET}")
    line(f"  {DIM}status is a folder, so git always knows where work stands.{RESET}")
    print()
    line(f"  {DIM}your turn:{RESET} {CYAN}./sprint.sh start{RESET}")
    print()
    rule("═")
    print()
    nap(2.0)

def main():
    try:
        banner()
        go()
        outro()
    except KeyboardInterrupt:
        sys.stdout.write(RESET + "\n" + DIM + "  …demo stopped.\n" + RESET)
        sys.exit(130)

if __name__ == "__main__":
    main()
