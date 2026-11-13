#!/usr/bin/env python3
"""
SprintBias — look first, then clear stale scratch files from docs/tmp/.

A pretend, cinematic run: docs/tmp/ is full of stale AI logs and scratch
files after many runs. Bare `cleanup` lists what is stale and what is recent,
then asks y/N before deleting the stale set; no answer means no. `--force`
skips the question for scripts and CI. Recent files always stay. Pure
theater: it touches nothing in your project — no files deleted, no disk
changed, no network.

No dependencies. Just:  python3 cleanup.py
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

def spinner(label, ticks=8, done="done", tone=GREEN, mark="✓"):
    frames = "⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏"
    if FAST:
        line(f"  {GREY}{label}… {tone}{done}{RESET}")
        return
    for i in range(ticks):
        sys.stdout.write(f"\r  {PURPLE}{frames[i % len(frames)]}{RESET} {GREY}{label}…{RESET}")
        sys.stdout.flush()
        time.sleep(0.09)
    sys.stdout.write(f"\r  {tone}{mark}{RESET} {GREY}{label} — {tone}{done}{RESET}        \n")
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
def bad(text):   line(f"  {RED}✗{RESET} {text}")
def note(text):  line(f"  {YELLOW}› {text}{RESET}")
def nextstep(t): line(f"  {DIM}next:{RESET} {CYAN}{t}{RESET}")

# ── the show ──────────────────────────────────────────────────────────────────
def banner():
    print()
    line(f"   {BOLD}{WHITE}Sprint{BLUE}Bias{RESET}   {DIM}clear the scratch pile safely{RESET}", delay=0)
    print()
    line(f"   {DIM}a pretend run — see the list, then say yes{RESET}")
    if not FAST:
        line(f"   {DIM}(run with --fast to skip the pauses){RESET}")
    print()
    nap(0.6)
    line(f"   {GREEN}▪{RESET} {WHITE}This demo is a simulation. It touches nothing.{RESET}")
    line(f"     {DIM}No files deleted, no disk changed, no network — just the flow, played back.{RESET}")
    print()
    nap(1.0)

STALE = [
    ("log-work-71.json", "12 days ago"),
    ("log-work-74.json", "9 days ago"),
    ("audit-deps-raw.20260301-143022.8841.md", "14 days ago"),
    ("gate-session-old.json", "8 days ago"),
]
RECENT = [
    ("notes-draft.md", "today"),
    ("audit-deps-raw.20260328-091102.2201.md", "2 days ago"),
]

def show_list():
    line(f"  {CYAN}=== docs/tmp/ cleanup ==={RESET}")
    print()
    line(f"  {RED}Stale ({len(STALE)} files):{RESET}", delay=0.1)
    for name, age in STALE:
        bad(f"{name} {DIM}({age}){RESET}")
    print()
    line(f"  {GREEN}Recent ({len(RECENT)} files — keeping):{RESET}", delay=0.1)
    for name, age in RECENT:
        ok(f"{name} {DIM}({age}){RESET}")
    print()

def show_deletes():
    for name, _ in STALE:
        line(f"  {DIM}[sim]{RESET} {RED}Deleted{RESET} {name}")
    print()
    ok(f"{BOLD}Cleared {len(STALE)} files from docs/tmp/{RESET}  "
       f"{GREY}— simulated, nothing removed{RESET}")

def act1():
    act("ACT 1  ·  look, then say yes",
        "bare cleanup lists stale and recent files, then asks before deleting.")

    beat("After a busy week, docs/tmp/ holds AI session logs and old audit dumps. "
         "Stale means a session log, or anything older than seven days.")
    prompt_and_type("./sprint.sh cleanup")
    print()
    spinner("sorting scratch files", ticks=8,
            done=f"{len(STALE)} stale · {len(RECENT)} recent")
    print()
    show_list()
    # Simulated answer: the demo never reads real stdin.
    line(f"  Delete {len(STALE)} stale files? [y/N] {CYAN}y{RESET}  {DIM}(simulated answer){RESET}")
    nap(0.3)
    print()
    show_deletes()
    nap(0.4)
    beat("Anything but y keeps everything, and so does no answer at all. "
         "Recent files are never on the list, so a yes cannot touch them.")
    nap(0.6)

def act2():
    act("ACT 2  ·  no one at the keyboard",
        "--force clears the same stale set without asking: for scripts and CI.")

    beat("A nightly job cannot answer y/N. --force deletes exactly what the "
         "question would have, and nothing more.")
    prompt_and_type("./sprint.sh cleanup --force")
    print()
    show_list()
    show_deletes()
    nap(0.4)
    beat("A mistyped flag stops before any file is touched; cleanup takes only --force.")
    note("To wipe everything, recent files too: rm -rf docs/tmp/")
    nextstep("./sprint.sh cleanup            # look again anytime")
    nap(0.6)

def outro():
    print()
    rule("═")
    line(f"{BOLD}{GREEN}  done — look first; only stale files ever go.{RESET}")
    print()
    line(f"  {DIM}the through-line:{RESET}")
    line(f"    {PURPLE}•{RESET} {WHITE}bare cleanup asks{RESET}     "
         f"{GREY}lists the piles; no answer deletes nothing{RESET}")
    line(f"    {PURPLE}•{RESET} {WHITE}--force for machines{RESET}  "
         f"{GREY}same stale set, no question{RESET}")
    line(f"    {PURPLE}•{RESET} {WHITE}recent always stays{RESET}   "
         f"{GREY}a week of scratch is kept every time{RESET}")
    print()
    line(f"  {DIM}what you just watched:{RESET} "
         f"{CYAN}cleanup → cleanup --force{RESET}  {DIM}(simulated){RESET}")
    print()
    line(f"   {GREEN}▪{RESET} {WHITE}Simulation complete. Nothing in your project was touched.{RESET}")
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
