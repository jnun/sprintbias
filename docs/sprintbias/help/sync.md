Push task changes to GitHub.

Commits and pushes task file changes to the default branch, triggering
the GitHub Actions workflow that creates/updates issues.

Usage:
  ./sprint.sh sync            # sync changed task files
  ./sprint.sh sync --all      # sync all task files (needs the gh CLI)

Requirements:
  - A git repository on its default branch (origin/HEAD or main)
  - An 'origin' remote to push to
  - GitHub sync installed (./setup.sh, under More options)
  - For --all: the gh CLI, logged in (gh auth login), and the
    sync-tasks-to-issues.yml workflow already on GitHub

Every requirement is checked before anything is staged, so a run either
completes or changes nothing. The sync commit holds only task files and
docs/sprintbias.state; other staged work stays staged. A commit left by a
rejected push is pushed by the next run.

Exit codes:
  0   success, or nothing to sync
  1   a requirement is missing, or the push was rejected. Each error is
      one line naming the command that fixes it.
