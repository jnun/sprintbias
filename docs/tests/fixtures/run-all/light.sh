#!/usr/bin/env bash
# A light script: prints how many heavy scripts were running and how many had
# finished when it started (see heavy.sh).
mkdir -p "$RA_HEAVY/run" "$RA_HEAVY/done"
echo "LIGHT_START running=$(ls "$RA_HEAVY/run" | wc -l | tr -d ' ') done=$(ls "$RA_HEAVY/done" | wc -l | tr -d ' ')"
