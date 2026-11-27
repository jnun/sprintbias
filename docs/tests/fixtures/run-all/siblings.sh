#!/usr/bin/env bash
# Prints how many other children run-all ($PPID: env execs this bash) has
# right now: WATCHDOGS=1 when a watchdog runs beside this script, 0 when none.
echo "WATCHDOGS=$({ pgrep -P "$PPID" || true; } | grep -cvx "$$" || true)"
