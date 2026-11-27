#!/usr/bin/env python3
"""
SprintBias — polish fixes what the second look finds, before you sign off.

A pretend, cinematic run: three tasks of a plan sit in review/ looking
finished. `polish` runs the full suite (red), one fixing run per area fixes the
failure in place and records it as a Decided line, and the suite runs green
again. Nothing is filed: only a person's step or a fix that still fails would
be. Pure theater: it touches nothing in your project — no files written, no
tasks moved, no network.

No dependencies. Just:  python3 polish.py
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

def type_out(text, color=WHITE, cps=(0.009, 0.022)):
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
    """Render a shell prompt, pause like a thinking human, then type the cmd."""
    sys.stdout.write(f"{GREEN}➜{RESET}  {CYAN}~/my-app{RESET} {DIM}${RESET} ")
    sys.stdout.flush()
    nap(random.uniform(0.35, 0.75))
    type_out(cmd, color=WHITE)
    nap(0.25)

def spinner(label, ticks=8, done="done", tone=GREEN, mark="✓"):
    frames = "⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏"
    if FAST:
        line(f"  {GREY}{label}… {tone}{done}{RESET}")
        return
    for i in range(ticks):
        sys.stdout.write(f"\r  {PURPLE}{frames[i % len(frames)]}{RESET} {GREY}{label}…{RESET}")
        sys.stdout.flush()
        time.sleep(0.08)
    sys.stdout.write(f"\r  {tone}{mark}{RESET} {GREY}{label} — {tone}{done}{RESET}        \n")
    sys.stdout.flush()

def rule(char="─"):
    line(f"{GREY}{char * WIDTH}{RESET}")

def act(title, subtitle):
    print()
    line(f"{BOLD}{ORANGE}{title}{RESET}")
    line(f"{DIM}{subtitle}{RESET}", delay=0.15)
    rule()
    nap(0.25)

def beat(text):
    """A narrator aside — the 'why' between commands."""
    nap(0.15)
    line(f"  {DIM}{PURPLE}❯ {text}{RESET}", delay=0.25)
    nap(0.2)

# ── output atoms (fake SprintBias responses) ───────────────────────────────────
def ok(text):    line(f"  {GREEN}✓{RESET} {text}")
def moved(a, b): line(f"    {GREY}{a}{RESET} {DIM}→{RESET} {BLUE}{b}{RESET}")
def note(text):  line(f"  {YELLOW}› {text}{RESET}")
def held(text):  line(f"  {RED}⊘ {text}{RESET}")
def nextstep(t): line(f"  {DIM}next:{RESET} {CYAN}{t}{RESET}")

# ── the show ──────────────────────────────────────────────────────────────────
def banner():
    print()
    line(f"   {BOLD}{WHITE}Sprint{BLUE}Bias{RESET}   {DIM}fix before sign-off{RESET}", delay=0)
    print()
    line(f"   {DIM}a pretend run — polish fixes what the second look finds{RESET}")
    if not FAST:
        line(f"   {DIM}(run with --fast to skip the pauses){RESET}")
    print()
    nap(0.5)
    line(f"   {GREEN}▪{RESET} {WHITE}This demo touches nothing in your project.{RESET}")
    line(f"     {DIM}No files written, no tasks moved, no network — just the flow, played back.{RESET}")
    print()
    nap(0.9)

def act1():
    act("ACT 1  ·  work looked done",
        "plan 9's three tasks landed in review/ — ready to sign off, or so it seems.")

    beat("Every member landed. `work` runs polish next on its own; here we run it "
         "by hand: the full suite first, before anyone signs off.")
    prompt_and_type("./sprint.sh polish plan 9")
    print()
    line(f"  {CYAN}▸ Polish plan 9{RESET}  {DIM}3 task(s){RESET}")
    line(f"  {GREY}Suite: npm test{RESET}")
    held("Suite red (exit 1): 429 response has no Retry-After value")
    nap(0.5)

def act2():
    act("ACT 2  ·  one fixing run per area",
        "each area audits its change, tries to break it, and fixes the failure it owns.")

    print()
    spinner("area api  " + f"{DIM}#71 #74 — share src/limit.ts{RESET}", ticks=12, done="1 fixed")
    ok(f"fixed #74: Retry-After carries the reset window in seconds")
    line(f"      {GREY}its test re-runs green · - Decided: fixed …, because clients sleep on it{RESET}")
    print()
    nap(0.25)
    spinner("area cache  " + f"{DIM}#80{RESET}", ticks=9, done="0 fixed")
    ok(f"#80 holds: 6 cases tried, nothing broke")
    print()
    line(f"  {GREY}Suite: npm test{RESET}")
    ok("Suite green")
    nap(0.4)
    beat("The failure was clear, so polish fixed it — no task, no second run. A finding "
         "that still fails after 2 repair rounds is put back and filed once.")
    nap(0.5)

def act3():
    act("ACT 3  ·  after polish",
        "the plan is stamped green; only your sign-off is left.")

    line(f"  {DIM}summary{RESET}  {GREEN}1 fixed{RESET}  ·  {GREY}0 filed{RESET}  ·  {GREEN}suite green{RESET}")
    print()
    nextstep("./sprint.sh promote plan:9   → your one sign-off")
    nap(0.4)
    beat("--safe reports and files instead of fixing; --code audits one task; "
         "--break runs the breaker alone.")
    nap(0.5)

def outro():
    print()
    rule("═")
    line(f"{BOLD}{GREEN}  done — polish fixed what \"done\" missed.{RESET}")
    print()
    line(f"  {DIM}what you just watched:{RESET}")
    line(f"    {PURPLE}•{RESET} {WHITE}suite first{RESET}            "
         f"{GREY}the whole plan, once every member landed{RESET}")
    line(f"    {PURPLE}•{RESET} {WHITE}fix in place{RESET}           "
         f"{GREY}each fix re-runs its test and is a Decided line{RESET}")
    line(f"    {PURPLE}•{RESET} {WHITE}file only what is yours{RESET} "
         f"{GREY}a person's step, or a fix that still fails{RESET}")
    print()
    line(f"  {DIM}the spine:{RESET} "
         f"{CYAN}work → {BOLD}polish{RESET}{CYAN} → promote{RESET}")
    print()
    rule("═")
    print()

def main():
    try:
        banner()
        act1()
        act2()
        act3()
        outro()
    except KeyboardInterrupt:
        sys.stdout.write(RESET + "\n" + DIM + "  …demo interrupted.\n" + RESET)
        sys.exit(130)

if __name__ == "__main__":
    main()
