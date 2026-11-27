#!/usr/bin/env bash
# A batch script: after a second, marks "$RA_DIR/batch-end".
sleep 1
: > "$RA_DIR/batch-end"
