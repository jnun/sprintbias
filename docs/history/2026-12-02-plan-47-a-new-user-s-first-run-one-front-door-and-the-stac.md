# Plan 47: A new user's first run: one front door, and the stack lands in the guides

**Finished**: 2026-12-02 · **Members**: 3

## Goal

A new user's first run has one obvious next step, and the choices made in it
land where every later agent and developer looks. Setup hands an empty folder
to `start`, so the idea comes before the stack, and hands a project with code
to `profile` and then `start`. When a project has no code yet, the framework,
dependency and tooling choices go into `docs/guides/build.md`, and a short
`docs/project.md` points at it. Two tasks, small changes to text and prompts,
proven by the existing setup, start and profile tests.

## What changed

- #701 — Setup hands a new user one front door: start for an empty folder, profile then start for code: setup's last step now opens `start` for an empty folder and the project map (then `start`) for code, through one tested helper; profile, the Get started text and GETSTARTED.md name the same order. (docs/tasks/done/701-setup-hands-a-new-user-one-front-door-start-for-an.md)
- #702 — A new project's stack choices land in docs/guides/build.md, with docs/project.md pointing at them: A new project's stack choices now land in `docs/guides/build.md` as rules with reasons, with a short `docs/project.md` pointing at it, from both `start` and `profile`; a `docs/project.md` the person wrote is kept and the map goes after it. (docs/tasks/done/702-a-new-project-s-stack-choices-land-in-docs-guides.md)
- #753 — Human test for plan 47: A new user's first run: one front door, and the stack lands in the guides (docs/tasks/done/753-human-test-for-plan-47-a-new-user-s-first-run-one.md)
