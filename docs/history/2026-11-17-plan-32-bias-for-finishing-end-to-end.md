# Plan 32: Bias for finishing, end to end

**Finished**: 2026-11-17 · **Members**: 11

## Goal

Agents finish the work. Every prompt and script that can stop work or ask the
person follows one rule (a live chat is the exception: it interviews): take the most reasonable pick, record it as
`Decided: X, because Y`, and keep going. The person is informed, not waited on:
each call shows up at the end of the run with one command to change it, and
every message ends in an action, meaning what to check and the exact command to
run next.

## Why

An audit of gate-lib.sh, work.sh, chat*.sh, plan-think.sh, plan-start.sh,
crew.sh, polish.sh, promote.sh and ai/ found the rule stated in one place
(`sprintbias_assume_rule`) and contradicted in a dozen: fork-stop lines in work,
a 60-line question loop in the gate, a plan start that aborts on one blocked
member, chat sessions that wait per question, and summaries that end on counts.

## Decided

- Decided: run the gate as one parallel reviewer per member (as plan start's emitted prompt directs), because the reviews are independent.
- Decided: work the nine members in this one session, in dependency order, instead of one subagent per task, because every member edits lib.sh, work.sh or gate-lib.sh and the rule's wording has to match across them.
- Decided: `settle` is retired; successor `work <id>` / `chat <id>`, because the gate, work and demote take every suggestion themselves.
- Decided: the no-Tests close is `./sprint.sh promote --accept <id>`, because it pairs with `--reject <id>`.
- Decided: plan start gates blocked/ members with the rest instead of stopping, because one blocked member should not hold the plan.
- Decided: a plan's calls live under `## Decided` (this section), because the plan template has no Policy section.
- Decided: where an incomplete run (no ## Completed) lands stays as is, filed as #433, because changing it touches loop's retry behavior.
- Decided: add #436 as a member, because the `chat <folder>` sweep prompt (chat-folder.sh:119, :184) still marks a task BLOCKED for an open choice, and status, gate, work and loop still print "needs decision or clarification" (sprint.sh:226, gate.sh:398/:442, work.sh:1789, loop.sh:289), so blocked/ still means two things and the Goal ("every prompt and script") is unmet.
- Decided: #436 is a new delta task, not a reopening of #426/#427/#431, because those landed against their own Done when and the leftover surfaces were never on their lists.
- Decided: #433 stays out of the plan (From plan 32), because it changes loop's retry route, and the plan's Goal is met by naming the reason on that route (#436) without moving it.
- Decided: live chats keep "One question at a time; wait for the answer." (chat.sh:439, chat-plan.sh:187), because a live conversation is the one place the finishing rule allows a goal question and test-finish-rule.sh:186/:194 pins it. #431's Done when line "chat plan … carry no wait-per-question line" reads as "no wait on questions the agent can decide", which its Completed delivers.
- Decided: #436's person-only check (a real `chat blocked` sweep) is check 11 of #434, because one human pass per plan is the rule and a second sign-off list would be missed.
- Decided (2026-10-10 audit): #430 and #431's chat bullets are rewritten to what shipped, because 0.0.137 brought the chat interview back after they landed; work, the gate, plan think and crew decide, and live chats interview.
- Decided (2026-10-10 audit): the leftover old-meaning blocked/ lines (gate's chat queue, work's gate summary, help/loop, help/work, help/chat, use_chat, GETSTARTED, command-matrix) are fixed in place and the guard now reads wrapped lines and those files, because they were the same leak #436 targeted.
- Decided (2026-10-10 audit): the folder sweep's [w] now writes its `- Decided:` pick into the task's ## Notes, and the crew lead closes with the crew's calls and `./sprint.sh promote plan:<N>`, because the Policy says decide *and record* and every message ends in a command.

- Decided (2026-10-12): membership is closed at the eleven members above, because every member has landed.

## What changed

- #424 — One finishing rule: default decides, fast adds only fast-specific reach (docs/tasks/done/424-one-finishing-rule-default-decides-fast-adds-only.md)
- #425 — Shorten the gate question procedure to the finishing rule (docs/tasks/done/425-shorten-the-gate-question-procedure-to-the-finishi.md)
- #426 — Work prompts follow the finishing rule end to end: Rework 1: the work prompts, retry nudge, `help work`, `help loop`, the manual's folder table and code comments now say a blocked Outcome means the task cannot start, and the banned-phrase guard catches "needs a person's decision" and "needs your decision". (docs/tasks/done/426-work-prompts-follow-the-finishing-rule-end-to-end.md)
- #427 — Retire settle now that gate and work take suggestions (docs/tasks/done/427-retire-settle-now-that-gate-and-work-take-suggesti.md)
- #428 — Close a task with no Tests in one command: promote --accept (docs/tasks/done/428-close-a-task-with-no-tests-in-one-command-promote.md)
- #429 — Plan start, promote, polish and the gate end every message in an action (docs/tasks/done/429-plan-start-promote-polish-and-the-gate-end-every-m.md)
- #430 — AI guidance decides by default and closes with the calls (docs/tasks/done/430-ai-guidance-decides-by-default-and-closes-with-the.md)
- #431 — Chat, plan think and crew sessions decide and close with the calls (docs/tasks/done/431-chat-plan-think-and-crew-sessions-decide-and-close.md)
- #432 — Learning demos show the end-of-run checklist (docs/tasks/done/432-learning-demos-show-the-end-of-run-checklist.md)
- #436 — blocked/ means cannot start on every surface: folder sweep, status, gate, work, loop and help: Every shipped surface now gives blocked/ one meaning: work that cannot start. (docs/tasks/done/436-blocked-means-cannot-start-on-every-surface-folder.md)
- #434 — Human test for plan 32: Bias for finishing, end to end (docs/tasks/done/434-human-test-for-plan-32-bias-for-finishing-end-to-e.md)

## Follow-ups

- #435 — validate --commands --docs runs only the first check (docs/tasks/backlog/435-validate-commands-docs-runs-only-the-first-check.md)
