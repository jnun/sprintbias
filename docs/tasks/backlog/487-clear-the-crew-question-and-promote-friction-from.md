# Task 487: Clear the crew, question and promote friction from cold read 3

**Feature**: none
**Created**: 2026-10-25
**Docs**: DOCUMENTATION.md, docs/sprintbias/guides/crew.md
**Plan**: none
**From plan**: none
**Depends on**: 485
**Dependents**: none
**Parent**: none
**Fixes**: none
**Crew**: none
**Tests**: none
**Refined**: 0
**Reworked**: 0

## Problem

A third cold-read test (fresh agent, docs only) found solo work, landing,
promote rights and command output clear, and no development-rule leaks. Crew
topology, where open questions live, what "blocked" means in tool output, and
bare `promote` versus plan sign-off still send an agent the wrong way.

## Done when (automated)

- [ ] One crew topology everywhere: the orcha runs members as subagents;
      `crew <name>` in its own terminal is only to watch or steer
      (GETSTARTED.md:73, guides/crew.md:118, help/crew.md, manual agree).
- [ ] Fast-mode takeover never takes a task from a live session the tool cannot
      see (Grok): takeover needs the holder's own release or a stale claim (no
      task-file change for a set time), not only "agents shows nothing".
- [ ] `status`, help/status.md and help/chat.md describe blocked/ as "cannot
      start" (no reasonable reading, or access only the person holds), never
      "has a question"; matches DOCUMENTATION.md "a question never blocks".
- [ ] Open questions have one home and one name in the task template, gate,
      chat, plan and ai/conversation.md, with its `(Suggestion: …)`.
- [ ] Bare `promote` skips members of a started plan (they close through
      `promote plan:N` with the full suite); its output says so; status's
      `Next:` prefers `promote plan:N` for a LANDED plan. Test proves it.
- [ ] The handoff mark reads as one number: `CREW_HANDOFF_TOKENS`, with the
      self-estimate phrased as "about a quarter of your window used by work"
      or dropped where a count exists.
- [ ] Manual rule 5 lists `promote --audit --move` among the person's actions;
      gate.md COMPLETE wording says promote moves to done/.
- [ ] `bash docs/tests/run-all.sh` green; validate --commands and --docs clean;
      CHANGELOG bullets.

## Signoff (human)

<!-- sb:hint  What only a person can judge: user stories to try, screens to
     look at, real hardware to try. Never holds the work: in a plan these
     gather into one human test, run at the end. Leave empty when a machine
     proves everything. -->

- [ ]

## Notes

Findings (cold read 3, 2026-10-25), ranked:
1. Crew topology: GETSTARTED.md:73 `crew orcha plan:7  # one terminal per
   member` vs DOCUMENTATION.md:329-332 and help/crew.md:38-42 (subagents;
   terminals to watch/steer) vs guides/crew.md:118 ("You start those terminals").
2. Fast takeover keys on `agents` showing no live session, but `agents` reads
   only Claude Code records (help/agents.md:35-36); a live Grok holder looks dead.
3. Status labels blocked/ "needs an answer before it can start / answer its
   questions in a chat" (also help/status.md:8; chat.md:49-51) vs
   DOCUMENTATION.md:155-157 "A question never blocks."
4. Questions have five homes: `(Suggestion: …)` (manual :79), `## Questions`
   (gate.md:14), `### Questions for the developer` (chat.md:143, plan.md:108),
   `## Notes` (ai/conversation.md:30-34), `docs/tmp/*_discuss.md`. Template has none.
5. Bare `promote` (agent-allowed, status's Next:) closes plan members one at a
   time without the plan-close suite; promote.sh has no plan-member exclusion.
6. "CREW_HANDOFF_TOKENS (100000) or about a quarter of its window, whichever
   comes first" — a quarter of 200k (50k) always comes first; guides/crew.md:204
   means work added after ~40k start.
7. `--audit --move` is the person's (promote.md:5) but missing from manual rule 5.
8. gate.md:22-23 "you approve and move to done/ later" vs "Only promote moves
   work to done/" (manual :149).
9. doing/ described two ways: manual :88 "every task in doing/ is an agent at
   work" vs work.md:16-18 (may be an interrupted run).
10. Unproven plan members (review/, no Proof) have no stated recovery; plan
    check says "add the proof line once the targeted tests pass" — say
    `work <id>` re-runs it to add proof.
11. DOCUMENTATION.md:118 "the one framework file you own" (DOC_STATE.md) vs
    :60-61, :112 (DOC_STATE.md and project.md).
12. Orcha's `promote plan:N </dev/null` suite run is only in guides/crew.md:157.
13. Template lacks fields the docs reference: `**Owner**`, `**Held**`,
    `## Test log`, `## Outcome` — mention them in the hints or drop the refs.
14. "crew" glossary bullet (manual :44) defines May touch and wave, not crew;
    `polish` used at :19 before explained; "goal question" never defined
    (define: a question about what to build or why, not how).
15. Stale version markers: DOCUMENTATION.md:1 v0.0.77, GETSTARTED.md:1 v0.0.134
    (setup restamps; consider dropping the marker from the source copies).
16. doc-style.md:4 binds the user's own docs/guides to tab tables + prettydoc;
    scope it to SprintBias's shipped guides, or make it a suggestion.

Not real (stale context in the subagent): Pass B items about `talk` in CLAUDE.md,
"pointers only when wanted", and the old CONTRIBUTING setup command — disk is
already fixed. Memory "talk absorbs triage" still says `talk`; the product name
is `chat`.

Decided:
- Decided: bare `promote` skips started-plan members, because plan close runs
  the full suite once and a one-by-one close bypasses it.
- Decided: takeover of a held task needs a stale claim, not just an invisible
  session, because `agents` cannot see every provider and taking live work is
  the costly mistake.

## References

<!-- sb:hint  Direct paths to docs or files known to be related. One path per
     line. Leave empty if none. -->

<!-- sb:hint  The gate adds ## Grounding here before work (sources, standards,
     terms, conflicts). The worker keeps one line in it current: the files it
     expects to change, full repo-relative paths, comma-separated, so
     parallel runs let tasks that share a file take turns,
     for example **Touching:** src/auth/login.ts, src/auth/session.ts -->

<!-- sb:hint  After work only — audit trail of what was touched. Helps committers,
     later audits, and "what broke?" recovery. List the product files you
     edited to complete the task — one repo-relative path per line. Leave this
     task file out: its folder location and git history already track it. Copy
     the two headings below to column 0
     (UNINDENTED — they are indented here only so a fresh, unworked task is not
     mistaken for a finished one), then list the paths under "Files changed":

       ## Completed

       **Summary**: <one plain sentence: what changed, for someone reading
       the project's history>

       ### Files changed
       src/auth/login.ts
       docs/tests/test-login.sh

       **Proof**: 2026-10-25 · <targeted test commands> · pass

     The **Proof** line means the task has landed: its tests passed and the
     tasks waiting on it may start. Leave it out while a test still fails.

     Each call you made while working (a format, a limit, a reading of the
     task) goes under ## Completed; the person sees it at the end of the run:

       ### Decided
       one bullet per call: - Decided: X, because Y

     What only a person can confirm (a device, a live account) goes under
     ## Completed too; it joins the plan's human test:

       ### Assumptions
       - The scanner sends one line per barcode

     When the work made a source of truth wrong and updating it is out of
     scope (or it is a governing source), add under ## Completed:

       ### Doc follow-ups
       - `docs/GLOSSARY.md` — add "plan"; the code now uses it

     Keep the headings and **Proof** wording exact: the runner reads them
     word for word. Fill this in after work. -->

<!-- sb:hint
AI: Full task-writing guidance is in docs/sprintbias/ai/task-creation.md
Keep it plain text — no emoji, color, or ASCII art. See docs/sprintbias/guides/doc-style.md
-->
