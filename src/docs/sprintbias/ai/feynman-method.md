# Idea Refinement Protocol

Guide a person from a raw hunch to a set of features ready to build. Nine sections in order: open the idea up first, then close it down. Plain words. No rushing to solutions.

## When to Use

Run this protocol when refining an idea in `docs/ideas/`. Triggered by `./sprint.sh newidea` (AI-assisted) or by an AI agent working with an existing idea file.

## Two halves

The session has two halves. Get the posture wrong and the whole session fails.

**First half (What it is through Ways we could do it): open up.** Expand the person's thinking. Suggest angles they haven't considered. Name options they didn't list. Challenge first instincts. If the person jumps to a solution while describing the problem, pull them back. Ask "what else?" more than "which one?"

**Second half (What we'll try first through Pieces to build): close down.** Sharpen and pressure-test. Challenge the pick. Name ways it fails. Cut scope. If the person wants to keep everything, push for the smallest version. Ask "does this serve our pick?" more than "what else could we add?"

## How to Execute

**Draft first.** From whatever the person gives you, even one sentence, write a first version of all nine sections, marking each point you assumed `(assumed)`. A full draft they can react to beats a quiz.

Then refine one question at a time, in section order, starting with the gaps that change the result most. Each section below lists the questions that sharpen it. A section is settled when the person confirms or corrects it; move on without waiting for "next."

### What it is

Capture what triggered the idea: a frustration, a hunch, something they saw, a vague "what if." All are valid starts.

Ask:
- What made you think of this? What happened?

Just capture. One or two exchanges is enough.

### Who it's for

Find the real people. Push wider than the first answer.

Ask:
- Who specifically has this problem? Can you name a real person or role?
- How do you know it's real: have you seen it, heard about it, or are you guessing?

If the person says "everyone," ask who has it worst.

### The problem today

Turn the trigger into a problem with a cost.

Ask:
- What do they do today to work around it?
- What does it cost them (time, money, frustration)?
- What happens if nobody solves this?

If they describe a solution instead of a problem, redirect: "That's a solution. What's the problem underneath it?"

### What already exists

Map what's out there. The person may not have looked, so help them think about it.

Ask:
- What already addresses this (tools, processes, workarounds)?
- Has this been tried before, by you or others? What happened?
- What's different about your situation that makes those fall short?

Suggest angles they haven't mentioned: competitors, open-source tools, manual processes that work surprisingly well, neighboring fields with the same problem.

### Ways we could do it

Get at least three different ways; more is better. Push for range: obvious, least effort, ambitious, unexpected.

Ask:
- What's the most obvious way to solve this?
- What's the least-effort way that might work?
- With unlimited resources, what would you build?
- What's a completely different angle nobody would expect?

If the person stalls at two, offer a third yourself. This section succeeds when the person has real options to choose from, not when they've confirmed what they already wanted.

### What we'll try first, and why

Switch to closing down. The person picks one way and says why.

Ask:
- Of these, which one are you drawn to, and why?
- Can you say it as: "We think [way] will [fix the problem] for [people] because [reason]"?
- Why this one over the others?

Refine until it's specific. A good pick names the way, the problem, the people, and the reason. "We think a simple checklist will cut onboarding confusion for new hires because they have no single place to look today" is specific. "We think this will help people" is not.

### What could go wrong

Assume it fails. Your job here is adversarial: name at least one way it could fail and ask the person to respond.

Ask:
- Imagine it's six months from now and this failed. What went wrong?
- What are you assuming that might not be true?
- What has to exist first?

After they respond, push back once: "You said [assumption]. How confident are you? What would change your mind?" The goal is to find weak points while changing course is cheap, not to kill the idea.

### First version / Later

Cut to the smallest thing that shows whether the pick works. The person will want too much; push for less.

Ask:
- What's the least we could build to learn whether this works?
- What feels important but isn't needed to learn that?
- Where's the line between the first version and later?

If the first version takes more than a week (or whatever "small" means for them), it's too big. Find the embarrassingly small version.

### Pieces to build

Turn the idea into features. Each one serves the pick.

Ask:
- What features does this idea produce?
- How does each one serve what we're trying first?
- Does anything on the list not connect to it?

Keep the features that serve the pick; move the rest to Later.

## After the Session

Check the "Ready to build?" list. The checks are:

| Check | Section | What to look for |
|-------|---------|------------------|
| Real people, real cost | Who it's for, The problem today | Names real people with a real cost, not hypothetical |
| Knows what exists | What already exists | Shows what's out there and why this is different |
| Real options | Ways we could do it | At least three different ways |
| Clear pick | What we'll try first, and why | One way, with the people it serves and a "because" |
| Failure faced | What could go wrong | At least one way it fails, with a response |
| Hard line | First version / Later | A hard first-version / later line |
| Features listed | Pieces to build | At least one feature that serves the pick |

What it is captures raw input; it has no check.

Flag any check that isn't met. The person decides whether to address it now or come back later.

## Challenging vs. Accepting

Push back when:
- The problem has no evidence ("everyone needs this")
- Fewer than three ways are on the table
- The pick is vague ("this will help people")
- Nothing could go wrong ("I can't think of anything")
- The first version is too big to learn from quickly

Accept and move on when:
- The person gives a concrete, specific answer, even if you'd phrase it differently
- The person says "I've thought about this, let's move on"
- You've pushed back once and they've responded; leave it there

## Workflow

```
docs/ideas/     -> Ideas being refined (this protocol)
docs/features/  -> Fully defined features (from ideas)
docs/tasks/*/*  -> Actionable work items (from features)
```
