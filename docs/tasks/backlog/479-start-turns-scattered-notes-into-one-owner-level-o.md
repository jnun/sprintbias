# Task 479: start turns scattered notes into one owner-level outline

**Feature**: none
**Created**: 2026-10-22
**Docs**: docs/ideas/super-newb-get-started.md
**Plan**: 36
**From plan**: none
**Depends on**: 478, 481
**Dependents**: 480
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: docs/tests/test-start.sh
**Refined**: 0
**Reworked**: 0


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
  the folder (`bash docs/tests/test-start.sh` greps the protocol).
- [ ] The protocol requires each point in the outline to carry a short source tag
  (`(from: brief.docx)`, `(from: you)`, `(assumed)`), and requires a
  `## Conflicts` list whenever sources disagree, each conflict with a
  `(suggested)` resolution (`test-start.sh`).
- [ ] The protocol has the AI show the full draft outline first, then walk the
  person through the gaps one question at a time, most important first, each
  with two to four lettered options and one `(suggested)`, and stop when the
  outline answers who, what, why and the first version (`test-start.sh`).
- [ ] `start docs/ideas/<name>.md` reopens that idea and continues instead of
  starting over: `start.sh` treats an existing file directly under
  `docs/ideas/` as the idea to resume and any other path as a source to bring
  in (`test-start.sh`, stub CLI sees the idea file in the prompt and intake does
  not copy it).

## Signoff (human)

- [ ] Give it a messy notes file and two docs that disagree. The outline reads
  like your idea, every conflict shows up, and the questions are ones you can
  answer.

## Notes

- Keep the rigor from `ai/feynman-method.md` inside the AI: it still tests the
  problem, offers options the person missed, names a failure mode and cuts
  scope. It shows conclusions in plain words and never makes the person work
  through the framework.
- Multiple choice is the stand-in for point and click: two to four options and a
  suggested pick, so the person can answer with one letter.

## References

docs/sprintbias/ai/feynman-method.md
docs/ideas/.TEMPLATE-idea.md
docs/ideas/super-newb-get-started.md

## Plan Think

- Verdict: KEEP. No outline step exists: `ai/feynman-method.md` and the
  `create-idea.sh:83-144` prompt run an eight-phase quiz that asks before it
  drafts and ends with "gates not met", the exact stall the concept names.
- Platform Architect: `start <idea-file>` and `start <file>…` (task 478) shared
  one argument slot with no rule to tell them apart. The rule is now explicit
  and tested, so resuming can never copy the idea file into its own sources.
  Creating the file through `newidea` keeps ID-free naming and templating in
  one place (DOCUMENTATION rule 2).
- Experience Officer: draft first, then lettered choices, is the point-and-click
  stand-in. Moving "two to four options" from Notes into Done when makes it a
  checked rule.
- Tension and resolution: rigor versus friction. The Feynman checks run inside
  the AI and surface as plain conclusions.
- Lens: elegant design (one argument rule, one creation path) and best
  practice (reuse `newidea`).

