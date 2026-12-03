#!/usr/bin/env bash
# Fails both runs, each with its own FAIL line: the batch run, then alone.
m="$(dirname "$0")/.twice-ran"
if [ -f "$m" ]; then echo "  FAIL: alone run"; exit 1; fi
: > "$m"; echo "  FAIL: batch run"; exit 1
