# Plan 34: Consequences first: the calls that change the product lead every report

**Finished**: 2026-11-17 · **Members**: 2

## Goal

G1. A call that changes what people read, what is stored or published, or what
a person can do is written as a `- Consequence:` line where the call is made,
and every end report lists those lines first. (#452)

## Why

A product owner should see the few calls that change the product before the
many technical ones, and change one with one command. Requirement owner: jnun.

## Decided

- Decided: a person's call ends `Owner: <name>` and an agent's stays a plain
  `- Decided:` line, because step 1 ties each requirement to a named person
  and the plain form is pinned across the prompts and tests.
- Decided: each member's manual change is one sentence, offset by trims,
  because the manual is at its 3,900-word cap.

## What changed

- #452 — A product-facing call is a Consequence line, listed first in every end report: A call that changes a word people read, a stored or public name, or what a person can do is now recorded as a `- Consequence: X, was Y, because Z` line, and the plan think, work and crew plan-close reports list those lines first. (docs/tasks/done/452-plan-think-work-and-crew-surface-consequences-call.md)
- #539 — Human test for plan 34: Consequences first: the calls that change the product lead every report (docs/tasks/done/539-human-test-for-plan-34-decide-by-written-rules-the.md)
