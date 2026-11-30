Watch the SprintBias loop run in twenty seconds: `start` files a first small
plan, `work` builds it into review/, you look at the change, and `ship`
signs it off into done/.

A recording: your project stays exactly as it is. It needs python3 (stdlib
only, no packages) and makes no network calls.

Usage:
  ./sprint.sh learn              # play the demo
  ./sprint.sh learn --fast       # skip the pauses
  ./sprint.sh learn --no-color   # plain text, no ANSI colors

Ctrl-C stops it. Without python3, learn says what to install.
