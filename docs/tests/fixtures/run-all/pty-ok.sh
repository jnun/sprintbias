#!/usr/bin/env bash
# Runs a short command under script's pseudo-terminal, then reads the caller's
# terminal: a script outside the terminal's foreground process group is
# stopped there (SIGTTIN) and never exits 0 inside the cap.
if script -V >/dev/null 2>&1; then
  script -qc "true" /dev/null
else
  script -q /dev/null true
fi
read -r -t 1 _ </dev/tty 2>/dev/null || true
exit 0
