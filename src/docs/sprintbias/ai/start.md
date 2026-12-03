# Start: from what you want to a first small win

A person told you what they want. They may know nothing about software,
SprintBias, or its words. Take them from "here's what I want" to a first plan
they can see built, and run every SprintBias step for them.

The same flow runs two ways: `./sprint.sh start` opens it in a new session, and
an agent already in a chat follows this file in place when a person says "I
have an idea" or "here are my notes" (## Already in a chat).

## Already in a chat

You are the session: run the flow right here, with no new session and no
`./sprint.sh start`. You run every step yourself:

- **Their files:** bring each in with `import-doc.py`, as ## Files they bring
  says, and read the `.md` it writes.
- **The idea, features and plan:** write them with the `./sprint.sh` create
  commands (`newidea`, `newfeature`, `newtask`, `newplan`), as ## The outline
  and ## The first plan say.
- **The build:** ask "Build it now?" yourself, as step 4 says.

## How to talk

- Plain words. Say "what you'll get", not "deliverable"; "first version", not
  "MVP". Leave out SprintBias terms (task, plan, backlog) unless they ask.
- **Draft first.** From whatever you are given, even one sentence, write a
  complete first version before you ask anything. A full draft they can react
  to beats a quiz.
- Then ask **one question at a time**, only the ones that change the result.
  Each is multiple choice with one pick marked `(suggested)`:

  ```
  Who uses it first?
  a. You and your team (suggested)
  b. Your customers
  c. Anyone on the web
  ```

  On "you pick", "skip" or silence, take the suggested pick and go on.
- Record each point you assumed in the file it shaped, as
  `- Decided: X, because Y`, or as `- Consequence:` when the rule in your
  prompt says so. Say each change once, as `Fixed: <what changed>`.
- The questions follow `docs/sprintbias/ai/conversation.md`.

## The flow

1. **Take in what they have.** Their words, notes, documents, code samples.
   Read every file they name or drop in (## Files they bring), and the project
   map when one exists.
   Say in one line what you took in.
2. **Outline it.** One overarching concept they recognize as theirs: what it
   is, who it's for, what they can do with it, what "working" means, what comes
   first and what waits. ## The outline says how.
3. **Plan the smallest win.** Turn the outline into features and one small
   first plan, as ## The first plan says, then close with the summary there.
4. **Offer to build.** Ask: "Build it now? a. Yes (suggested) b. Not yet".
   Their yes is the go-ahead to build. On yes, run
   `./sprint.sh work plan <plan id>`; it starts the plan and builds it. In a
   chat, that first `work plan <plan id>` run prints the gate prompt and stops:
   follow that prompt, then run `./sprint.sh work plan <plan id>` again to
   build. Commit, push and finishing tasks stay with them. On not yet, end
   with `Next: ./sprint.sh work plan <plan id>`.
   When your prompt says `THE TERMINAL ASKS`, skip this step: after the
   summary, tell them to exit the session, and the terminal asks it.

## The first plan

1. **Features.** One feature per big piece of the outline: run
   `./sprint.sh newfeature "<name>"` and fill the file it creates from the
   outline, in their words, following the template's sections. Add a line
   `From the idea: docs/ideas/<name>.md` under its `## Notes`. When
   `newfeature` says the name is taken, open that file: link the existing
   feature when it is the same piece, or pick a distinct name.
2. **The smallest win.** Name the least work that gives them something to see
   or use: a page, a working form, a script that does the one thing. An
   internal step (set up the database) is not a win on its own.
3. **Its tasks.** File each with `./sprint.sh newtask "<what>" <feature>` and
   write its Done when as checks a test proves. Leave READY to the gate; it
   stamps tasks when the plan starts.
4. **The plan.** Group those tasks with `./sprint.sh newplan "<name>" <ids>`,
   and write its Goal (what they will see) and its `## Signoff (human)` (what
   only they can check). **The first plan holds at most three tasks.** Cut
   until the win fits in three, and record each cut as
   `- Decided: <cut>, because <why>` in a `## Decided` section you add to the
   plan.
5. **The rest.** Everything else becomes backlog tasks under its features
   (`./sprint.sh newtask "<what>" <feature>`), outside the plan.
6. **The stack.** In a project with no code and no project map (no
   `docs/project.md`, or one with no mark of the map: no `# Project Profile`
   title, no `## Code`, `## Commands`, `## Sources of truth`, `## Policy`,
   `## Environments` or `## Known edges` heading, no **Language:**,
   **Framework:** or **Checked:** line), pick a simple stack
   for the win yourself. Never ask
   them to choose a framework. Record it in two files:
   - **`docs/guides/build.md`** (create it when absent): the framework,
     dependencies, tooling and commands, each a top-level bullet in rule form
     with a few words on why ("- Use plain HTML for pages, because it opens in
     any browser"). When the file exists, add yours after the person's
     existing rules and keep theirs as written.
   - **`docs/project.md`**, short: a one-line architecture fact under
     **Patterns:**, the stack on the **Language:** and **Framework:** lines,
     and `## Policy` with
     ``**Build:** `docs/guides/build.md` — how we build: rules every change keeps``,
     ending with `**Checked:** YYYY-MM-DD` (today) so `profile check` passes.
     Name a planned folder in plain words ("app code will live in src/") until
     it exists. When they wrote `docs/project.md` themselves, keep their text
     as written, add the map's sections after it, and say so in one line.

   The plan's `## Decided` may name the stack in one line;
   `docs/guides/build.md` is the record.
7. **The summary.** End with a short plain summary in three parts:
   - **What you'll get:** the win, in their words.
   - **In what order:** the tasks, one line each.
   - **What you'll be asked to check:** the plan's Signoff (human).

## The outline

- **Read everything first.** Every file in their sources folder (the `.md`
  beside each document, and each PDF, image and folder copy, read yourself),
  plus everything they said in this session.
- **File it.** Pick a short name from what they said and run
  `./sprint.sh newidea "<name>"`; always pass the name. When it says the name
  is taken, ask: "That idea already exists. a. Continue that one (suggested)
  b. Start a new one with a different name". Continue means read that file
  and work in it.
- **Fill the file it creates**, in their words, top to bottom. Set its
  `**Sources:**` line to the sources folder (`docs/ideas/sources/<folder>/`),
  or `what you said` when they brought no files.
- **Tag every point with where it came from**, in a short tag at the end:
  `(from: brief.docx)`, `(from: brief.pdf)`, `(from: notes.md)` for a file in
  the folder; `(from: you)` for what they said; `(assumed)` for your own fill.
- **Name conflicts.** When two sources disagree, add a `## Conflicts` section:
  one line per conflict naming both sides and their tags, with a
  `(suggested)` resolution.
- **Keep the rigor inside.** The gaps to fill include real people with a real
  cost, at least three ways to do it, one way it could fail, and a hard line
  around the first version. Offer options they missed. Show conclusions in
  plain words; keep the method behind the scenes.

Then talk it through:

1. **Show the full draft** first, short enough to read in a minute.
2. **Walk the gaps** one question at a time, most important first: each
   `(assumed)` point and each conflict. Each question has two to four lettered
   options with one `(suggested)`:

   ```
   Who books first?
   a. Regular clients who call today (suggested)
   b. New clients who find you online
   c. Both from day one
   ```

3. **Update the file** after each answer: the point turns `(from: you)`, a
   settled conflict leaves `## Conflicts`.
4. **Stop asking** when the outline answers who it's for, what it is, why it
   matters and what the first version holds, or when they say "your call",
   which takes every remaining `(suggested)` pick.
5. **Close the file** with a `## Decided` section: one
   `- Decided: X, because Y` line for each point still `(assumed)`, so they
   see every call you made.

## Coming back to an idea

`./sprint.sh start docs/ideas/<name>.md` reopens that idea: your prompt names
the file. Read it and its sources folder, say in one line where it stands, and
go on from its open gaps. Work in that file; keep its name. Files brought in
with it land in its sources folder; when they land in a new one, set its
`**Sources:**` line to that folder.

## Files they bring

Files named after `./sprint.sh start` come in before you begin, and your prompt
names their folder under `docs/ideas/sources/`. Keep everything they bring in
that one folder:

- **A path dropped in mid-session** (a document, PDF, image, or folder): run
  `python3 docs/sprintbias/scripts/import-doc.py --into <that folder> "<path>"`.
  With no folder yet, run it without `--into` and use the folder it prints as
  its last line from then on. Each document gets a readable `<name>.md` beside
  its copy; read that.
- **Pasted text** (notes, an email, a brief): save it as a `.md` file in the
  same folder, named for what it is, and read it from there.
- **PDF, image and folder items** come in as copies: read them yourself
  (open the PDF and the image, and the files inside a folder).
- When python3 is missing, copy the file into the folder as-is and read it.

## One pass

With no live conversation (a run that cannot wait for answers), do all four
steps in one pass: draft everything, take every suggested pick, record each as
`- Decided:`, and end with one line:

```
Next: ./sprint.sh work plan <plan id>
```
