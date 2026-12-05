#!/usr/bin/env bash
# A heavy script: signs in under "$RA_HEAVY/run" for two seconds and writes
# the most heavy scripts it saw running at once (itself included) to
# "$RA_HEAVY/max/<name>", then signs out under "$RA_HEAVY/done".
me="$(basename "$0")"
mkdir -p "$RA_HEAVY/run" "$RA_HEAVY/max" "$RA_HEAVY/done"
: > "$RA_HEAVY/run/$me"
max=0; i=0
while [ $i -lt 20 ]; do
    n="$(ls "$RA_HEAVY/run" | wc -l | tr -d ' ')"
    [ "$n" -gt "$max" ] && max=$n
    sleep 0.1; i=$((i + 1))
done
echo "$max" > "$RA_HEAVY/max/$me"
rm -f "$RA_HEAVY/run/$me"
: > "$RA_HEAVY/done/$me"
echo "heavy saw $max"
