Start here: say what you want, and the AI takes it to a first small win.

Usage:
  ./sprint.sh start                                # opens the conversation
  ./sprint.sh start "a booking page for my salon"  # your first words, said up front
  ./sprint.sh start [file or folder…]              # bring your files and folders
  ./sprint.sh start "a salon site" "My Brief (final).docx" notes/  # words and files together
  ./sprint.sh start docs/ideas/salon-site.md       # pick up an idea where it left off
  ./sprint.sh -g start                             # via Grok Build this run (-c = Claude)

The AI drafts a full first version from whatever you give it, even one
sentence, then asks one question at a time, each with a (suggested) pick. It
files an outline, the features, and one small plan ready to build. Each
outline point names its source (`(from: brief.docx)`, `(from: you)`,
`(assumed)`), sources that disagree go under Conflicts, and each assumption
is written as `Decided:` so you can change it later.

Name an idea file under docs/ideas/ to continue it instead of starting over;
files named with it join that idea's sources folder.

Your files are copied into a new docs/ideas/sources/<date-time>/ folder;
Word, OpenDocument, web page, RTF and text files get a readable .md beside
them (with python3). Files dropped in or text pasted later join that folder.

From Google Docs, export first: File, Download, then Microsoft Word (.docx) or Markdown (.md).

In a new folder with no code, the AI picks a simple stack for the win. The
framework, tools and commands land in docs/guides/build.md, one rule each with
its reason, after any rules you have, and a short docs/project.md points at it.
A docs/project.md you wrote stays as written, the map after it.

The first plan holds at most three tasks: the least work that gives you
something to see or use. At the end the terminal asks `Build it now? [Y/n]`;
yes runs `./sprint.sh work plan <id>`. With no AI CLI, it prints the prompt
for the AI chat you are in; off a terminal, it drafts everything in one pass
and ends with a `Next:` line.

Not `plan start`: `start` begins from an idea; `plan start <id>` commits a
finished plan's tasks to next/.

The flow: docs/sprintbias/ai/start.md
