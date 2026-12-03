#!/usr/bin/env bash
# Fails once the hang-tree marker ("$RA_SLEEP") is running (up to 10s), so a
# --fail-fast stop has a live tree to stop.
i=0
while [ $i -lt 50 ] && ! pgrep -f "$RA_SLEEP" >/dev/null 2>&1; do sleep 0.2; i=$((i + 1)); done
echo "  FAIL: fails beside a running hang"
exit 1
