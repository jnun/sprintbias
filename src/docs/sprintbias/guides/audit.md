# How We Audit

What is checked before work moves to review/ and before a release. The
project's own audit doc, named on the map's **Audit:** line, adds to these and
wins where they differ. Write each answer in the task's ## Completed.

## Before review

- The task's Done when is met by the change that landed, and its **Proof**: line passed.
- The change keeps the build and test rules, each `Check:` passes, and each `Break:` was tried.
- Each Decided: line holds up against the project's goals and sources of truth.

## Hard stops

- Hard stops: list the project's hooks and git hooks that block an action (a remote database write, a push to main) in the project's audit doc, and test each change against them.
- On Grok Build, trust the project folder (`/hooks-trust`, or launch with `--trust`) so its hooks run; an untrusted folder skips project hooks.

## Before release

- Data and schema migrations: each one is named, runs forward on a copy of real data, and has a way back.
- Configuration and secrets: each new name is listed with where it is set; values never appear.
- Existing users: what changes for people already using the product is written in plain words, with any step they take.
- Person steps: each step only a person can take is listed. A deploy or a key is its own `**Owner**: human` task; a device check joins the plan's human test, as does the check that the live thing works.

## Baseline

- When a project first writes its policy docs, file one task, "Audit the code against our policy docs." Its first step runs every `Check:` line over the whole tree; then it judges the code that already exists against each rule. It is done when each finding is a fix task naming a `file:line` and the rule it breaks, all grouped under one plan.
