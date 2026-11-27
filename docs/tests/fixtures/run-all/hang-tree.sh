#!/usr/bin/env bash
# Hangs on "$RA_SLEEP" under a subshell (the trailing : keeps the subshell).
( "$RA_SLEEP" 300; : ) &
wait
