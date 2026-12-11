Print the installed SprintBias release: check it before an update, and put it
in a bug report.

Usage:
  ./sprint.sh version            # SprintBias 0.0.169
  ./sprint.sh --version          # the same

The version is the `VERSION=` line `setup.sh` writes to
`docs/sprintbias.state` at every install and update. With no such line it
prints `SprintBias unknown`. `status` names the version in its header.
