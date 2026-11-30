# AI Feature Documentation Protocol

## Core Principle

**Write in plain English throughout. Focus on what people experience.** Technical details wait until the work begins.

**Plain text, no decoration.** Skip emoji, color, badges, and drawn ASCII art — they add no data and cost the next reader context. A tool's own output line is data; keep it in backticks. Full rule: `docs/sprintbias/guides/doc-style.md`.

## Status Values

`BACKLOG` → `DOING` → `DONE`

## Writing a Good Feature Document

### What it is

2-3 sentences on what this feature is and why it matters. Write for someone new to the project.

### Who uses it

The real people or roles and their situation: "Store owners who update prices daily from a phone."

### What they can do

One line per thing a person can do, each one you could check:
- "A customer can export their orders as CSV"
- "An admin can reset a user's password"

### How we'll know it works

What a person sees or can do when it works, including speed, security and accessibility needs:
- "The dashboard loads within 2 seconds"
- "An error message names the field that's wrong"

Each line is checkable, so it carries straight into a task's Done when.

### Not in this version

What the feature leaves out on purpose, so nobody builds it by accident.

## Tasks

Link tasks as they're created using: `Task #ID - Brief description`

Create tasks with `./sprint.sh newtask "Description" <feature-name>` (the feature file's name without `.md`), which sets the task's **Feature**: line. Carry the "What they can do" and "How we'll know it works" lines a task delivers into its Done when, word for word where they fit.
