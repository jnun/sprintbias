#!/usr/bin/env bash
# Fails its first run, passes the next: a race lost beside the others.
m="$(dirname "$0")/.flaky-ran"
if [ -f "$m" ]; then echo "flaky fixture: second run passes"; exit 0; fi
: > "$m"; echo "  FAIL: flaky fixture lost its race"; exit 1
