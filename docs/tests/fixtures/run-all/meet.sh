#!/usr/bin/env bash
# Signs in under "$RA_MEET", then waits (RA_MEET_TRIES tenths of a second, 30s
# by default) until two scripts have: it passes only when another script ran
# at the same time.
touch "$RA_MEET/$(basename "$0")"
i=0
while [ "$(ls "$RA_MEET" | wc -l)" -lt 2 ]; do
    [ $i -ge "${RA_MEET_TRIES:-300}" ] && { echo "met no one"; exit 1; }
    sleep 0.1; i=$((i + 1))
done
echo "met"
