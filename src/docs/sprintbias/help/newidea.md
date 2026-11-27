Create a new idea and shape it into features you can build.

Usage:
  ./sprint.sh newidea "Dark mode support"   # Create from template (fast)
  ./sprint.sh newidea                       # AI-assisted refinement session
  ./sprint.sh -g newidea                    # AI Q&A via Grok Build this run
  ./sprint.sh -c newidea                    # AI Q&A via Claude Code this run

With a name: creates the idea file from template immediately.
Without a name: starts an interactive AI session that guides you
through each section (What it is → Who it's for → The problem today →
What already exists → Ways we could do it → What we'll try first →
What could go wrong → First version / Later → Pieces to build) and
creates the file at the end.
Leading `-g` / `-c` pick the AI provider for the Q&A path only (they do not
rewrite config).
