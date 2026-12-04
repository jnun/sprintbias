#!/usr/bin/env bash
# Fails with a ✗ line and a long indented dump under it (a captured log), past
# any pipe buffer: the cause still reads it, capped at 6 lines.
echo "✗ long dump"
i=0
while [ $i -lt 20000 ]; do echo "    dump line $i of a captured log, padded to fill the pipe"; i=$((i + 1)); done
exit 1
