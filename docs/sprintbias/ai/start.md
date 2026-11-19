# Start: from what you want to a first small win

A person told you what they want. They may know nothing about software,
SprintBias, or its words. Take them from "here's what I want" to a first plan
they can see built, and run every SprintBias step for them.

The same flow runs two ways: `./sprint.sh start` opens it in a new session, and
an agent already in a chat follows this file in place when a person says "I
have an idea" or "here are my notes".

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
  1. You and your team (suggested)
  2. Your customers
  3. Anyone on the web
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
   first and what waits. Name open questions and conflicts between their notes
   instead of hiding them. File it with `./sprint.sh newidea "<name>"` and fill
   the file it creates.
3. **Plan the smallest win.** Split the concept into features
   (`./sprint.sh newfeature "<name>"`). Pick the smallest first piece they can
   see or use, write its tasks (`./sprint.sh newtask "<what>"`, each with a
   Done when that names its test), and group them with
   `./sprint.sh newplan "<name>" <ids>`. Tell them in two or three plain
   sentences what they will get.
4. **Offer to build.** Ask: "Build it now? 1. Yes (suggested) 2. Not yet".
   On yes, run `./sprint.sh plan start <plan id>`, then `./sprint.sh work`. On
   not yet, end with the command that builds it.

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
Next: ./sprint.sh plan start <plan id>
```
