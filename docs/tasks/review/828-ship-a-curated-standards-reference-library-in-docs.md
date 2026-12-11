# Task 828: Ship a curated standards reference library in docs/sprintbias/standards

**Feature**: none
**Created**: 2026-12-10
**Plan**: none
**From plan**: none
**Depends on**: none
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: none
**Refined**: 0
**Reworked**: 0

<!-- sb:hint  Task rules, for anyone who writes a task:
     - Name the problem: who is stuck, what is wrong, why it matters.
     - Name what done looks like, each outcome with the test that proves it.
     - Name the guides and standards the work rests on, under References.
     - Point at code by file or function; the worker reads it and decides how.
     - Write positive, simple, direct sentences. -->

## Problem

<!-- sb:hint  2-5 plain sentences at user-story height. -->

A developer or agent starting a layer (auth, an API, a database, a client app) re-researches the same best practice every project. SprintBias ships a curated reference of researched rules, one folder per technology layer, refreshed each release. It is a reference, not policy: a project copies the rules it adopts into docs/guides/, where its own guide wins.

## Done when (automated)

<!-- sb:hint  Each outcome is an observable check that names the test or
     command proving it in backticks (`bash docs/tests/test-login.sh`). An
     example stands for its class (other formats, re-runs, empty input). -->

- [x] docs/sprintbias/standards/_index.md routes by layer and states the Use steps and the file shape (`bash docs/tests/test-docs.sh`)
- [x] _cross-cutting holds security, config-and-secrets, errors-and-logging and dependencies, one atomic rule per line with Why and dated Sources (`bash docs/tests/test-positive-language.sh`)
- [x] build.md's Standards line and the manual's Standards loop name the library, and the manual stays under its word cap (`bash docs/tests/test-manual-lean.sh`)

## Signoff (human)

<!-- sb:hint  What only a person can judge (a screen, real hardware). In a
     plan these move into one human test at the end. Empty when a machine
     proves everything. -->

- [ ] Each layer's rules match the decisions made in the source build, and the RFC 9457 and Argon2id calls stand

## Notes

<!-- sb:hint  Optional: constraints, edge cases, gotchas, answered-question
     guidance that shapes how. -->

## References

<!-- sb:hint  Related docs or files, one path per line. -->

<!-- sb:hint  The readiness check adds ## Grounding here. Keep one line in it
     current with the files you expect to change, for example
     **Touching:** src/auth/login.ts, src/auth/session.ts -->

<!-- sb:hint  After work only: copy these headings to column 0 (indented so an
     unworked task reads unfinished), then run ./sprint.sh proof <id> "<test>".

       ## Completed

       **Summary**: <one plain sentence: what changed>

       ### Files changed
       <one repo-relative product path per line>

       ### Decided
       - Decided: X, because Y

       ### Assumptions
       ### Doc follow-ups
-->

## Completed

**Summary**: Added docs/sprintbias/standards/, a shipped best-practice reference: a routing index, cross-cutting rules, and ten layers (auth, permissions, fastapi, db, storage, nextjs, sync, mobile, ios, android) drawn from a production FastAPI, Next.js, iOS and Android build's guides and code plus published best practice; pointed the build guide and the manual at it.

### Files changed
docs/sprintbias/standards/_index.md
docs/sprintbias/standards/_cross-cutting/security.md
docs/sprintbias/standards/_cross-cutting/config-and-secrets.md
docs/sprintbias/standards/_cross-cutting/errors-and-logging.md
docs/sprintbias/standards/_cross-cutting/dependencies.md
docs/sprintbias/standards/_cross-cutting/contracts.md
docs/sprintbias/standards/{auth,permissions,fastapi,db,storage,nextjs,sync,mobile,ios,android}/*.md
docs/sprintbias/guides/build.md
DOCUMENTATION.md
CHANGELOG.md

### Decided
- Decided: the library lives in docs/sprintbias/standards/, because only files under docs/sprintbias/ ship with content and each update refreshes them.
- Decided: standards are a reference that projects copy into docs/guides/, because the person chose reference over policy and the project guide must win.
- Decided: layers get a folder only when their content exists, because empty stubs cost context and say nothing.
- Decided: API errors are RFC 9457 Problem Details with a stable code in every layer, because it is the published standard and keeps the field lesson (one shape, clients branch on the code); the source build used a success/data/error envelope.
- Decided: password hashing is Argon2id at OWASP parameters with bcrypt for legacy hashes only, because the OWASP Password Storage cheat sheet says so; the source build chose bcrypt.
- Decided: published best practice from reliable third parties (RFCs, NIST, OWASP, W3C, official docs) leads and field decisions yield where they conflict, because the person ruled our own code can mislead; a second pass audited every rule against fetched sources.
- Decided: a source line says checked only when its page was fetched and confirmed, and cited otherwise.
- Decided: rules are one-line bullets ending in Why:, because long table cells pad badly and a single line copies cleanly into a guide.

### Assumptions
- The cross-cutting rules come from OWASP, RFC 9457, W3C Trace Context, 12-Factor and OpenSSF guidance as of 2026-12-10.
- Project-specific names, domain nouns, hosts and secrets were stripped; a grep for them comes back clean.

### Doc follow-ups

