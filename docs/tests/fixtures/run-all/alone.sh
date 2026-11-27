#!/usr/bin/env bash
# A run-alone script: says whether the batch had finished when it started.
if [ -f "$RA_DIR/batch-end" ]; then echo "ALONE_AFTER_BATCH=1"; else echo "ALONE_AFTER_BATCH=0"; fi
