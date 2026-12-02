Start here: say what you want, and the AI takes it to a first small win.

Usage:
  ./sprint.sh start                                # opens the conversation
  ./sprint.sh start "a booking page for my salon"  # your first words, said up front
  ./sprint.sh start [file or folder…]              # bring your files and folders
  ./sprint.sh start "a salon site" "My Brief (final).docx" notes/  # words and files together
  ./sprint.sh start docs/ideas/salon-site.md       # pick up an idea where it left off
  ./sprint.sh -g start                             # via Grok Build this run
  ./sprint.sh -c start                             # via Claude Code this run

The AI drafts a full first version from whatever you give it, even one
sentence, then asks one question at a time, each with a (suggested) pick. It
files an outline, the features, and one small plan whose tasks are ready to
build, then offers to build it. Each point in the outline says where it came from
(`(from: brief.docx)`, `(from: you)`, `(assumed)`), sources that disagree are
listed under Conflicts, and every point it assumed is written down as
`Decided:` so you can change it later.

Name an idea file under docs/ideas/ to continue it instead of starting over;
files named with it join that idea's sources folder.

Your files come in first: each Word, OpenDocument, web page, RTF or text
file is copied into a new docs/ideas/sources/<date-time>/ folder with a readable
.md beside it; PDFs, images and folders are copied for the AI to read. Drop more
in or paste text during the conversation and they join the same folder. Without
python3, the originals are kept as-is in that folder.

From Google Docs, export first: File, Download, then Microsoft Word (.docx) or Markdown (.md).

In a new folder with no code, the AI picks a simple stack for the win. The
framework, tools and commands land in docs/guides/build.md, one rule each with
its reason, after any rules you have, and a short docs/project.md points at it.
A docs/project.md you wrote stays as written, the map after it.

The first plan holds at most three tasks: the least work that gives you
something to see or use. When the conversation ends, the terminal asks
`Build it now? [Y/n]`; yes runs `./sprint.sh work plan <id>`.

With no AI CLI installed, it prints the prompt for the AI chat you are already
in, and the AI asks the same question. Off a terminal, it drafts everything in
one pass and ends with a `Next:` line.

Not `plan start`: `start` begins from an idea; `plan start <id>` commits a
finished plan's tasks to next/.

The flow: docs/sprintbias/ai/start.md
