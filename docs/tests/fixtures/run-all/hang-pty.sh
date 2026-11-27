#!/usr/bin/env bash
# Hangs on "$RA_SLEEP" under script's pseudo-terminal (its child runs in a new
# session). util-linux script answers -V; BSD script does not.
if script -V >/dev/null 2>&1; then
  script -qc "$RA_SLEEP 300" /dev/null
else
  script -q /dev/null "$RA_SLEEP" 300
fi
