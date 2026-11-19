Create a new feature document in docs/features/.

Usage:
  ./sprint.sh newfeature                       # AI-guided Q&A
  ./sprint.sh newfeature "User authentication" # quick template
  ./sprint.sh -g newfeature                    # AI Q&A via Grok Build this run
  ./sprint.sh -c newfeature                    # AI Q&A via Claude Code this run

Without a name, starts a live interactive session that asks who uses it,
what they can do, and how you'll know it works, then writes the feature (same
interactive contract as chat / newidea). With a name, creates a blank template
you fill in yourself. Leading `-g` / `-c` pick the AI provider for the Q&A path
only (they do not rewrite config).
