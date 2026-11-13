Clear scratch files from docs/tmp/.

Usage:
  ./sprint.sh cleanup              # show stale files, then prompt to delete
  ./sprint.sh cleanup --force      # delete stale files (no prompt)

Stale = AI session logs (log-*.json) plus anything older than 7 days.
Recent files are always kept. No answer at the prompt means no, so a run with
no one at the keyboard deletes nothing; --force skips the y/N prompt for
scripts and CI. Any other flag stops before a file is touched. Exits 1 if a
stale file could not be deleted. To wipe everything, rm -rf docs/tmp/.
