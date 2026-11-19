# Task 479: start turns scattered notes into one owner-level outline

**Feature**: none
**Created**: 2026-10-22
**Docs**: docs/ideas/super-newb-get-started.md
**Plan**: 36
**From plan**: none
**Depends on**: 477, 478, 481
**Dependents**: 480
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-start.sh
**Refined**: 0
**Reworked**: 0
**Touching:** docs/sprintbias/ai/start.md, docs/sprintbias/scripts/start.sh, docs/tests/test-start.sh


## Problem

A newcomer's material is scattered: half-thoughts, three docs that disagree, a
code sample with no explanation. `start` has to organize all of it into one
overarching concept the owner recognizes as theirs. The concept says what it is,
who it's for, what they can do with it, what "working" means, what comes first
and what waits, with open questions and conflicts named instead of hidden.

## Done when (automated)

- [ ] `ai/start.md`'s organize step reads every file in the session's sources
  folder (task 478) plus what was said in the session, then writes one idea
  file, `docs/ideas/<name>.md`, created with `./sprint.sh newidea "<name>"` from
  the owner-language template (task 481), with its `**Sources:**` line naming
  the folder. When `newidea` says the name is taken, the protocol has the AI
  offer to continue that idea or pick a distinct name (`bash
  docs/tests/test-start.sh` greps the protocol).
- [ ] The protocol requires each point in the outline to carry a short source tag
  (`(from: brief.docx)`, `(from: you)`, `(assumed)`), and requires a
  `## Conflicts` list whenever sources disagree, each conflict with a
  `(suggested)` resolution. A point the person later answers turns
  `(from: you)`; each point still `(assumed)` when the session ends gets one
  `- Decided: X, because Y` line under a closing `## Decided` in the idea file
  (`test-start.sh` greps the protocol for the three tags, `## Conflicts`,
  `(suggested)` and `## Decided`).
- [ ] The protocol has the AI show the full draft outline first, then walk the
  person through the gaps one question at a time, most important first, each
  with two to four lettered options and one `(suggested)`, and stop when the
  outline answers who, what, why and the first version (`test-start.sh`).
- [ ] `start docs/ideas/<name>.md` reopens that idea and continues instead of
  starting over: `start.sh` treats an existing file directly under
  `docs/ideas/` as the idea to resume and any other path as a source to bring
  in (`test-start.sh`, stub CLI sees the idea file in the prompt and intake does
  not copy it). Cases, each its own check: `./docs/ideas/x.md` resumes like
  `docs/ideas/x.md`; a missing `docs/ideas/x.md` goes to intake, which names it
  missing; `docs/ideas/.TEMPLATE-idea.md` and a file under `docs/ideas/sources/`
  are sources, never resumed; an idea plus a source file resumes the idea and
  imports the source `--into` the folder the idea's `**Sources:**` line names
  when that folder exists (a new folder otherwise); two idea files resume the
  first and bring the second in as a source.
- [ ] Neighbors: `bash docs/tests/test-start-intake.sh` and
  `bash docs/tests/test-create-idea.sh` still pass, and `bash
  docs/tests/run-all.sh` is green.

## Signoff (human)

- [ ] Give it a messy notes file and two docs that disagree. The outline reads
  like your idea, every conflict shows up, and the questions are ones you can
  answer.

## Notes

- Keep the rigor from `ai/feynman-method.md` inside the AI: it still tests the
  problem, offers options the person missed, names a failure mode and cuts
  scope. It shows conclusions in plain words and never makes the person work
  through the framework.
- Decided: a taken idea name is handled in the protocol (continue that idea,
  or a distinct name), because `create-idea.sh:26-28` exits 1 on a collision
  and the session must not stall on it.
- Multiple choice is the stand-in for point and click: two to four options and a
  suggested pick, so the person can answer with one letter.
- Decided: the protocol creates the idea with `./sprint.sh newidea "<name>"`
  (the named, no-AI path, `create-idea.sh:45-50`), never bare `newidea`,
  because bare `newidea` opens a second AI session inside this one.
- Decided: draft first, ask after, in `ai/start.md`; `feynman-method.md`'s
  "ask at least one question per phase before writing" stays for bare
  `newidea` only, because start's promise (task 477) is a full draft before the
  second question; start keeps feynman's checks (real people with a real cost,
  three options, one failure mode, a hard first-version line) as gaps to fill.
- Decided: an `(assumed)` point that survives the session is recorded once as
  a `- Decided:` line in the idea's closing `## Decided`, because task 477
  requires every assumption recorded as `Decided:` and the person must see
  every call at the end; the inline tag shows where it applies.
- Decided: resuming an idea with new sources imports them `--into` the idea's
  existing `**Sources:**` folder, because task 620 settled one folder per
  idea session and the `**Sources:**` line names one path.
- Decided: only a top-level, non-dot `.md` file directly in `docs/ideas/` is
  an idea to resume (leading `./` stripped), because that is exactly what
  `count_files` and `create-idea.sh` treat as an idea; the template and
  `sources/` files stay sources.
- Decided: the protocol stops asking when who, what, why and the first
  version are answered, or the person says "your call", which takes every
  remaining `(suggested)` pick, because rule 6 asks only what changes the
  result.

## References

docs/sprintbias/ai/feynman-method.md
docs/ideas/.TEMPLATE-idea.md
docs/ideas/super-newb-get-started.md
docs/sprintbias/scripts/create-idea.sh
docs/sprintbias/ai/conversation.md
docs/tasks/next/477-start-one-front-door-from-what-you-want-to-a-first.md
docs/tasks/next/478-start-brings-in-word-google-docs-pdf-notes-and-cod.md
docs/tasks/next/481-idea-and-feature-outlines-speak-owner-language.md
docs/tasks/next/620-import-doc-py-turns-word-odt-html-rtf-and-text-fil.md

## Grounding

**Sources:** `DOCUMENTATION.md` (manual: rule 6, chat asks; Decided/Consequence records), `docs/guides/running-tests.md` (test ladder, unit-script contract), `docs/sprintbias/help/_registry` (no new command; `start` row comes from #477), `CLAUDE.md` (## Human-owned actions)
**Standards:** `docs/sprintbias/ai/conversation.md` → one question at a time, multiple choice with a `(suggested)` pick, for the gap walk; `docs/sprintbias/guides/doc-style.md` → plain text, no decoration, for `ai/start.md` and the outline; `docs/sprintbias/guides/test.md` → ## Edge cases, for the resume cases
**Terms:**
- None.
**Conflicts:**
- `ai/feynman-method.md` says ask at least one question per phase before writing content; task 477 and this task say draft first → `ai/start.md` drafts first and keeps feynman's checks as the gap list; feynman's order stays for bare `newidea` (Decided in Notes).
- "outline", "source tag" and "sources folder" are not in the manual's **Words used here** → read as plain words (the idea file, its `(from: …)` tags, `docs/ideas/sources/<stamp>/` from #620); add "sources folder" to the glossary under #486 (LEXICON) if it reaches a person-facing page.
- `ai/start.md` and `scripts/start.sh` do not exist yet → built by #477 and #478, listed in Depends on; this task extends them.

## Questions

**Status: READY**

### Already complete
None — no matching implementation found.
- `docs/sprintbias/scripts/start.sh`, `docs/sprintbias/ai/start.md` and
  `docs/tests/test-start.sh` do not exist (#477, #478 build them).
- `docs/ideas/.TEMPLATE-idea.md` still has the eight phases and no
  `**Sources:**` line (#481 changes it).
- `create-idea.sh:26-28` exits 1 on a taken name; `create-idea.sh:45-50`
  creates from template with no AI when given a name.

### Remaining work
- `ai/start.md` organize step: read the sources folder and the conversation,
  create the idea with `newidea "<name>"` (taken name → continue or new name),
  fill `**Sources:**`.
- Source tags on every point, `## Conflicts` with `(suggested)` resolutions,
  surviving `(assumed)` points as `## Decided` lines.
- Full draft first, then gaps one at a time, most important first, 2–4
  lettered options with one `(suggested)`, stop at who/what/why/first version.
- `start.sh`: resume `docs/ideas/<name>.md`, other paths to intake, each resume
  case above, sources imported `--into` the idea's folder.
- `test-start.sh` assertions for each of the above.

### Questions for the developer
None — task is fully defined.

