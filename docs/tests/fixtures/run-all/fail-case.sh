#!/usr/bin/env bash
# A unit script that fails two cases; the first carries expected and actual.
echo "  PASS: a case that holds"
echo "  FAIL: sum of 2 and 2"
echo "        expected: 4"
echo "        got: 5"
echo "  FAIL: a second case"
echo "Results: 1 passed, 2 failed"
exit 1
