#!/usr/bin/env bash
# Exits 0 only when it can trap SIGINT, as a test that sends Ctrl-C to what it
# starts needs: a script that starts with SIGINT ignored cannot trap it.
trap 'echo "INT trapped"; exit 0' INT
kill -INT $$
sleep 1
echo "INT ignored"
exit 1
