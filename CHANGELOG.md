# Changelog

All notable changes to SprintBias are recorded here, newest first. Versions
follow `src/VERSION` (`X.Y.Z`). This file is repo-only — it is not distributed
into user installs.

Add entries under `## Unreleased` as you finish user-facing work; `./release.sh`
renames that section to the new version and date on each bump.

## Unreleased

## 0.0.177 — 2026-12-16

### Changed
- `setup.sh` installs only released code: each release records its files in `src/.release-manifest`, and installing from a source folder changed since its last release stops with one line and writes nothing. `--unreleased` (also passed through `install.sh`) installs it anyway.
- The curl one-liner installs the latest GitHub release instead of `main` (falling back to `main`, with one line, when the lookup fails); `SPRINT_REF` still pins a ref. A curl install that refuses unreleased code now names a release to install (`SPRINT_REF=<tag>`) or `--unreleased`, not `./release.sh`; one from a clone names a release tag to check out first (`git -C <clone> checkout <tag>`).

### Fixed
- A plan's test task that passed stays in review when plan check adds a command it already ran, and the run's summary no longer counts its first failed pass as skipped.
- In a plan run, a fix the breaker or proof files on another member now joins the run, so tasks waiting on that member are no longer stranded.

## 0.0.176 — 2026-12-15

## 0.0.175 — 2026-12-15

## 0.0.174 — 2026-12-15

### Added

- `./sprint.sh profile` offers each fast check the project already has (a lint, a grep guard, a registry or contract test, a compile of about a minute) as a `Check:` line under the policy rule it enforces, so `work` runs it as every task lands. It writes the line once you confirm; a one-shot pass, or a map with no policy doc, lists the offers and writes none. The full suite and simulator or device runs stay with `TEST_SUITE`.

- The run journal (`docs/tmp/run-work-*.jsonl`) records each landing step: one `step` event per result line with the task, the step (`proof`, `checks`, `breaker`, `files`, `new files`), its result (`pass`, `findings`, `held`, `skipped`, `timed out`) and its seconds, so a slow proof or a repair round that changed nothing reads from the journal instead of the worker logs.

### Changed

- `ship plan:N` on a plan with members or fix tasks still in backlog/, next/ or doing/ now ends with `Next: ./sprint.sh work plan N, then ./sprint.sh ship plan:N` instead of only telling you to re-run `ship plan:N`. When only held, unproven, missing or person-owned members or fixes are open, it keeps the plain re-run line.
- `work plan N` now runs its tasks in parallel by default at 2 jobs, as the manual says; `--steady` runs it one task at a time, `--jobs N` sets the count and fast mode keeps 4. A plain `work` queue and `work <id>` still run one task at a time.
- A task whose harness proof fails on missing local setup (an unset variable such as `SEED_PASSWORD is not set`, `command not found`, a refused connection, no simulator or device) skips the repair round it cannot win: `work` holds it in doing/ with that line named and points at `./sprint.sh proof <id>`. Once the setting is in place, `work <id>` reruns its proof with no session and lands it.
- A task whose harness proof fails only in files another member of its plan (in review/ or done/) changed (named in that member's ### Files changed, not in its own) no longer gets a repair round it cannot win: `work` files a fix task on that member, holds the task in doing/ with `held: fix #N on #B`, and adds the fix to its **Depends on**, so it waits with no session and is proven and moved to review once the fix is. A failure in its own files, in no member's files, or on a task outside a plan keeps its repair round.
- `work <id>` on any task held in doing/ for failing **Tests** (with its ## Completed written and no Done when box left open) now runs its proof first, with no session, and lands it when it passes; a session starts only if the proof still fails, and its nudge carries the failing command and lines. The hold's resume line says so: `Resume: ./sprint.sh work <id> (proves it first; a session starts only if it still fails)`.
- A task whose **Tests** line names only the whole suite no longer slips through to run the full suite as its proof. `plan start`'s organize check sends it back to the repair turn (with the map's **Test one:** form when there is one); a line still suite-only after it prints a ⚠ and the start goes on. The readiness gate's one resume asks for a targeted **Tests** line too, and `validate` reports a suite-only line. A plan's test task and a human test stay exempt.

### Fixed

- A **Tests** entry that names a script your suite wrapper runs (`TEST_SUITE="bash docs/tests/suite.sh"`, where `suite.sh` runs `ios_test.sh`), with no filter arguments, now counts as the whole suite: `plan start`'s organize check, the readiness gate and `validate` send a line naming only such scripts back for a targeted test, and the Test runs line counts such a run as whole-codebase, not targeted. A suite command with no readable script (`npm test`) or one that names no other script changes nothing.
- The Test runs line counts a looped test script (`for t in …; do bash docs/tests/$t.sh; done`, `${dir}/x.sh`, `$(pwd)/x.sh`, `pytest tests/test_$f.py`) under one `(script loop)` key, in neither the targeted nor the whole total, instead of naming a script called `$t`; a suite run through a variable folder (`bash "$PWD/docs/tests/run-all.sh"`) still counts whole.
- A plan's test task now runs only once every other member has landed, read from the plan's member list at launch: a follow-on that joins mid-run is built and lands first, and a member with no task file holds it. The run's wait line and `plan check` name each member it waits on, a missing one as `(missing/)`.
- A breaker that ended without its result now reads `· Breaker: skipped — not run …` at landing, and the run journal records it as skipped, instead of `✓ Breaker: pass`.
- `work` inside an agent session (emit mode) now hands a plan's test task back to the harness as one shell command, listed after the tasks it builds, instead of giving it to a worker subagent and a breaker. The command runs the plan's tests with no AI session, waits while a member has not landed, and when tests fail files the fix tasks and points to the next `./sprint.sh work plan N`, whose subagents build them.
- `work plan N` on a plan whose members are still in backlog/ now runs the plan's test task in the same run, after the members land, instead of ending with it untouched in next/ and needing a second `work plan N`.
- Runs at once on one machine (`work N` beside a queue run, two projects) no longer share a `SPRINTBIAS_SLOT`, so their tests stop colliding on one database or simulator; a lone run still uses the default test setup. Slot locks live in a per-user temp folder; `SPRINTBIAS_SLOT_DIR` moves it.
- Runs starting together after a crash no longer sometimes share a `SPRINTBIAS_SLOT`: a lock is cleared only when it holds a dead pid, an empty one is left in place, and a run that crashed while clearing one no longer lets two later runs take the same slot.

## 0.0.173 — 2026-12-14

### Fixed

- A breaker's outside failure always becomes a fix task whose **Tests** can run: the breaker names the existing test script for that area and puts its probe in a fenced block under the line. The fix task gets the script as **Tests** and the probe whole, backticks included, and its Done when asks for a case for this failure. A command that is not a test script is filed whole in a fenced block, with **Tests** left for the fix worker to name, so a plan no longer stalls on a fix that can never pass.

## 0.0.172 — 2026-12-13

### Changed

- The manual's Structure map now shows where the docs live: the manual, the project map, the framework's guides, help and standards, and your own docs.
- `DOCUMENTATION.md` now opens with the SprintBias philosophy: the mantra "Agents finish it. People judge it. Every change leaves it smaller." and three Bias for done points, so every agent reads it. The five steps in `docs/sprintbias/guides/build.md` are reworded as Question, Delete, Simplify, Speed up and Automate, each with one concrete rule. Manual rule 6 now points at Bias for done point 1 for the `Decided:` record.

## 0.0.171 — 2026-12-13

### Added

- `plan start` first organizes the plan: one AI pass reads every backlog/ and next/ member together beside the plan's shape, sets **Depends on** so each area is built once and foundation first, merges a member that would rebuild another's, gives each member a targeted check, ties each Done when to the part of the Goal it delivers, and turns each Signoff (human) item a machine can prove (a simulated flow, an emulated device, a rendered page) into a Done when line with its test. Each change is a `- Decided:` line in the plan. The shell then checks the result (no **Depends on** cycle, a targeted check per member); a failure gets one repair turn, then plan start stops, names the check and moves nothing. A re-run on unchanged members prints `Organized: unchanged since <time>`, and `--commit-only` skips the pass. `plan think` stays the deeper, optional pass, and both read the same architect questions.
- `plan start` adds one test task per plan, `Tests for plan N: <plan title>`, listed last. Once every other member lands, `work` runs it with no AI session and alone: each member's **Tests** once, prerequisites first, then the full suite, only after they all pass. Each failing or flaky command goes to the fix pass; its fix tasks join the run, and the test task runs again starting with what failed. `plan check N` keeps it in step with the members, and `ship plan:N` closes a plan only when its test task passed on the files as they are, running it first when needed. `validate` reads a **Tests** file that open work has not written yet as `→ new: the task writes it`, with no warning.
- Every `work` session and breaker now gets its own scratch folder, `docs/tmp/scratch/<task id or lane>/`, passed as `SPRINTBIAS_SCRATCH` and removed when the task lands; `./sprint.sh cleanup` clears stale ones. A new landing step, **New files**, holds a task in doing/ when its session left a new file outside `docs/tmp/` that the task does not name, after one repair round, so trial files stop reaching commits.
- The project map gains a **Test one:** line under ## Commands: how to run one test file, class or case. `profile` finds it, or writes `none` and records under ## Known edges the test script that takes no filter, and workers use it to rerun one test while fixing. Maps without the line still pass `profile check`.

- `work` prints a **Test runs** line as each task lands: how many times the worker's session ran a targeted test (a test script, one run with a filter, `./sprint.sh proof`) and the whole-codebase suite, for example `· Test runs: counted — 7 targeted · 1 whole-codebase (ios_test.sh ×1)`. A whole-codebase run inside a plan task reads as a finding (`⚠`), and the task still lands. The run journal records each count as a `test_runs` event.

### Changed

- The human test comes last. `plan start` creates none and leaves each Signoff (human) item in its member, printing `Human test after the plan's tests: N checks` or `Human test: none needed`; the run makes the plan's one human test once every member has landed and the plan's test task is green. Only Signoff (human) items become checks: a worker's `### Assumptions` now print with its Decided calls, and an empty `- [ ]` is never a check.
- `polish` is retired; a plan closes one way. `work plan N` and a queue `work` end once the plan's test task lands, and the sign-off list names its result and the fix tasks it filed; `ship plan:N` closes on the test task alone, with no polish lanes, undo or second suite run. `./sprint.sh polish` now names its successors and exits 1, and `work --safe` (which only steered polish) exits 1 too.
- The breaker runs as each task lands, plan members included: `BREAK` takes `on` (the default) or `off`, and an older `BREAK=plan` reads as `on`. It attacks real use first, then the edge-case classes, keeps its probes in `SPRINTBIAS_SCRATCH`, fixes defects in its own task's files, and lists each failure outside them, and each flaky test, under `### Outside failures`, which the fix pass files as fix tasks. Run it by hand with `./sprint.sh ship <id>`: a `**Breaker**: not run` line now reads as unchecked, so ship tries again, and in emit mode ship prints the breaker prompt itself.
- Every failure found after a task lands goes through one fix pass: a plan's failing test commands, a flaky test at `./sprint.sh proof`, the human test's `- fail:` lines and `ship --reject`. Each failing command gets one fix task with the command as its **Tests**, on the plan member whose **Tests** runs it (else whose changed files the failure names); a failure no member owns also gets a bug report in `docs/bugs/` that `proof` removes once its fix lands. A command an open fix task already runs adds a dated note there instead of a second task. A flaky test now gets a fix task (pass every run, or delete it) in place of a `Flaky test:` bug, and a hang at `proof` is a failure like any other. Each call is one round in the plan's `## Fix pass` section; after round 10 a command still failing gets a `Research:` task in backlog/ instead. A `--reject` fix task is titled for the report's first line.
- `./sprint.sh proof` stops rerunning a failing test when a rerun fails with the same failure lines as the run before, and logs it as deterministic in `## Test log`, so a steady failure in a slow test costs two runs, not three. A failure that names a file another `doing/` task is changing stops at once and names that task (`fails in docs/tests/x.sh, which #182 is changing`).

- `work` now runs each task's proof itself: every task's **Tests** run as it lands, whether or not the worker wrote a **Proof** line, with each run stopped at TEST_TIMEOUT. A failing proof goes back to the worker once with the failing command and its output, then runs again; a task that still fails stays in doing/ with the failure in its ## Test log. The work prompt lists the task's targeted checks by command and gives three test steps: check each piece as it is built, fix and rerun what fails, end the session. A session that ends without its JSON result but with ## Completed and every Done when item ticked now goes straight to the proof, with no resume.
- The test guide says where throwaway work goes: trial runs, scratch scripts and one-off fixtures live in the gitignored `docs/tmp/`, and the project's test folder keeps only tests that prove a Done when line or a fixed defect.
- `work` and the breaker send their rules as the system prompt and the task as the opening message, so the harness rules hold however a project's instruction files are written. Every headless Claude Code run (work, gate, polish, the breaker) loads only the project's settings and `CLAUDE.md`: your `~/.claude/CLAUDE.md`, user settings, user hooks and auto-memory stay out, so a run behaves the same on every machine. Put a hook every run needs in the project's `.claude/settings.json`, and sign in with OAuth or `ANTHROPIC_API_KEY` (an `apiKeyHelper` or `env` key in user settings no longer reaches headless runs). Headless Grok runs leave out cross-session memory. Interactive commands keep your own setup.
- Each Done when line now names the targeted test that proves it (the test file, class or case, with its filter arguments, such as `docs/tests/ios_test.sh --only RetryAfterTests`); the whole-codebase suite runs on its own, outside the task. The task template and the test guide say so, and `./sprint.sh validate` warns, report only, when a Done when line or **Tests** cites the whole suite (TEST_SUITE, else the map's **Test:** command) with no filter arguments. `./sprint.sh proof` with no command leaves a whole-suite **Tests** entry beside a targeted one to the platform suite and names it on the Proof line (`left to the platform suite: <cmd>`); a task whose only entry is the suite still runs it.
- A task in review/ with no **Proof** line now points at `./sprint.sh proof <id>`, never `work <id>`, in `plan check` (its Needs you line and `Next:`) and `status <id>`: finished work gets its tests run, not a second agent session. With **Tests** none, the command carries one quoted test per test backticked on the task's Done when lines, or the `"<cmd>"` placeholder you fill.
- The doc style guide gains ## Instructions: how to write any instruction an agent or person follows (prompts, guides, help, the manual, task templates). Each rule states one positive action with what it acts on and when, names exact commands and paths, gives steps in order, lives in one place, and uses a negation only when it has no positive form, naming the path on the same line. Instructions are judged by whether a reader can act on them, not by a word count.
- On Claude Code, every headless run (work, gate, polish, the breaker) leaves `git commit` and `git push` to you, including the `git -C <path>` and `git -c <key>=<value>` forms; `git mv`, `git add`, `git rm` and read-only git still run. Every `work` session also leaves the whole-codebase test commands to the harness: TEST_SUITE, the map's **Test:** command, `docs/tests/run-all.sh`, and a **Tests** script the map marks as taking no filter. The work prompt names what the harness runs for the task: its proof when it lands, and the whole suite on its own. Interactive commands keep your own setup. On Grok, the **Test runs** landing line reports such runs instead.
- A `work` session now tests and fixes only the code its task changes: the test guide says to fix each bug in that code and file each bug found elsewhere with `./sprint.sh newtask` (with `--fixes N` when task N's work caused it), and to test the edge-case classes the task's Done when names. The class list (round trips, again and after, empty/one/many/malformed, neighbors) now guides writing a Done when and the breaker's attack. `plan think` asks each member for a test on each way its own change can fail, puts a failure that spans members in the **Tests** of the member that completes the flow, and leaves a suite-only failure to the plan's test task. The guide also says to wait on every command a session starts before it ends.

### Fixed
- Merging a doc follow-up task into a broader task and deleting it no longer re-files its items: a follow-up counts as filed when any task quotes it with its `(from #N)` tag.
- The testing guide (`guides/test.md`) points at `./sprint.sh help work` for the optional suite summary, in place of the retired `help polish`.
- A `work` session that starts its tests in the background and ends its turn to wait for them no longer loses them. The run lets the command finish (within WORK_TIMEOUT) and resumes the session with the command's exit code and the last lines of its output, so a nearly finished task lands in one run instead of starting the slow suite again in a new session. A session gets up to 3 such resumes, each logged as a `proof_waiting` event in the run journal; a fourth holds the task in doing/, stamped incomplete. The work prompt now tells the worker to wait for every command it starts, because ending the turn ends the session.
- `./sprint.sh ship plan:N` for a plan that already closed names its `docs/history/` record and exits 0, in place of "No plan #N".
- `./sprint.sh profile check` reads a glob in the project map (`docs/lib/*-lib.sh`) as present when it matches a file, and a glob under Sources of truth or Policy now tracks the files it matches for staleness; a glob that matches nothing is still named missing.
- A task held in doing/ by an `## Outcome` stamp now lands on the next `work` (named, plan or queue) once it has ## Completed, every Done when item ticked and a passing **Proof** line, with no new session: the landing steps rerun its proof and drop the stamp. `./sprint.sh proof` on such a task names `./sprint.sh work <id>`, and `plan check` lists it as "proven, held in doing/" in place of abandoned.

## 0.0.170 — 2026-12-11

### Added

- A `work` or `ship` run now keeps the Mac awake (caffeinate) until it ends, so an idle timer no longer freezes it halfway; a closed lid or battery power can still sleep. `./sprint.sh config set KEEP_AWAKE off` turns it off.
- `./sprint.sh config set` now takes the team keys TEST_SUITE, PROOF_RERUNS, TEST_RUN, BREAK, WORK_TIMEOUT and TEST_TIMEOUT, checks each value, and writes them to `docs/sprintbias.conf`; `""` clears one back to its default, and `config show` lists them. `profile` sets TEST_SUITE once you confirm the full test command, and a fresh install's `docs/sprintbias.conf` carries a commented TEST_SUITE example.
- `./sprint.sh version` (or `--version`) prints the installed SprintBias release, and the `status` header names it, so checking the version before an update or in a bug report takes one command.

### Changed

- Polish copies the project's code for its revert snapshot in one pass, and `setup.sh` starts fewer processes per installed file, so both run faster on large projects.
- Work runs start fewer processes, so each step is faster: a one-task run starts about half as many as before.
- Each AI session's result is now read once (one python3 start, shared by every step that reads it), `work`'s progress lines read each session's log in one start, and the cleanup after each step reads the process list once, so `work` uses less CPU per task.
- Doc follow-ups now file into one backlog task per document ("Bring `docs/guides/auth.md` in step with finished work"), 15 items each, so each one fits a single work session; items naming no path share one general task. The next `work` or `ship` splits an existing oversized or mixed follow-up task in `backlog/` by document, and drops items whose file is gone or whose task is already in review or done, naming each one it drops.
- `./sprint.sh work plan N` names everything it will build before any task launches, grouped by each task's own plan (`plan 10: #140 · prerequisites from other plans: plan 3: #25, #167`), with a rough time when past runs give one. A backlog prerequisite it pulls in is named with its plan and the task that needs it (`#25 (plan 3), needed by #140`); it runs in the run and stays in its own plan. Each fix, decision or follow-on a run adds to a plan prints one line as it joins (`+ #57 joins plan 10 (fix for #12)`), its member line in the plan file ends with that reason, the sign-off list names every task added, and `plan check N` shows planned and added members apart.
- The manual and help pages are shorter: each detail lives once, on the help page that owns it, so an agent loads less to find the same answer.
- Profile writes a ## Sources of truth line for every standards layer on your stack, including `**<Layer>:** later — not adopted yet` for one you defer or skip, and a refresh offers missing and later layers again. Its one-time audit offer now also covers adopted layers and layers pointed at your own documents, and files the "Audit the code against our policy docs" task already filled in.
- Polish reads any test suite by its exit code (pytest, jest, go test or your own script) and sends a failure to the fixing run whose files the output names, including go's `file_test.go:12:` lines and package paths; `help polish` now documents the optional suite summary that names each failing script.
- `./sprint.sh work` shows each task's own time on its `▸ Finished` and `▸ Landing steps done` lines, with its AI time beside it (`(5m, 4m AI · at +5h 27m)`); the run's clock appears only labelled `at +…`, there and on the progress pulse. A task resumed or relaunched in the run shows its last attempt's time.

- `./sprint.sh work` runs your full suite once per run, after every polish area of every plan has finished, instead of before and after each plan. Polish takes only plans and tasks the run built: a plan already green on unchanged files is skipped with one line, and a run that built nothing polishes nothing. A red suite sends only its failing scripts to repair and reruns just those, then the suite once more. A plan still reads green, and `ship plan:N` still closes it, only on a full suite that passed on the files as they are now. `./sprint.sh polish` run by hand keeps its suite before and after.

- A hung test no longer holds a run for an hour: each `./sprint.sh proof` command and polish's full suite stop after `TEST_TIMEOUT` seconds (new team setting in `default.conf`, default 900, `0` = no limit). The hang is killed with everything it started, never rerun, logged as `test hung: <cmd> (<N>m)`, and filed as a flaky-test bug; polish reads the suite red with that cause.

- Polish with `TEST_SUITE` empty now runs the **Test:** command under `## Commands` in `docs/project.md` as the full suite and says so (`Suite: <cmd> (from docs/project.md; set TEST_SUITE to keep it)`). With no suite anywhere it says `Suite: none — no full suite ran`, and the task's **Polished** line, the plan's `## Polish`, `work`'s sign-off list and `ship plan:N` read `no full suite ran` where they read `suite green`; the plan still closes.

- Tests stay few and fast: the test guide asks for the fewest, fastest checks that prove each Done when line (a new test runs in seconds), each one able to fail when its behavior breaks. Polish and the breaker try each attack by running the changed code and add a test only to lock in a defect they fixed, so the suite stops growing every pass.

### Fixed

- `./sprint.sh profile check` no longer reads the map as out of date after ordinary code edits: paths in the stack header (Tests, Style, Patterns) and code folders named again under Environments count as code, so only sources of truth, Policy docs, manifests and CI config are watched.
- A polish fix that still fails after its repair rounds now undoes only its own lane's change, so another lane's good fix to the same file stays; when that cannot apply cleanly, polish keeps the file, says why, and files the failure naming both lanes.
- The baseline audit offered in a chat conversation now files the task filled in, the same as `profile`: `./sprint.sh newtask "Audit the code against our policy docs"` writes its Problem from the layers the project map records and its Done when from the audit routines.
- `profile check` again flags a dead path written just before a closing bracket, as in `[see docs/x.md]`.
- Updating SprintBias while a `work` or `ship` run is live no longer breaks the run: `setup.sh` waits for it with one line naming the run, `setup.sh --force` (also through `install.sh`) goes ahead, and every framework file now lands whole by rename, so a running script keeps reading its old copy. Installed files keep their read permissions.
- `./sprint.sh profile check` no longer flags another repo's paths or globs as dead pointers: write `repo:path` (`api:docs/guides/auth.md`) or put a `Paths are relative to <name>` line in a file's first 10 lines, and globs such as `ios/.env.*` stay silent.

- `SPRINTBIAS_MODE=exec` alone now runs every AI command headless from inside an agent session: the AI CLI starts as a fresh session, without the agent's session markers (`CLAUDECODE` and the rest), so the `env -u …` prefix is no longer needed.

- Headless workers on Claude Code no longer spend turns on wake-ups, schedules or monitors that never fire in a background run: those tools are removed from every headless session, and the test guide says how to wait on a long command (a long foreground timeout, or a background run checked in a short loop).

- When a policy Check fails during `./sprint.sh ship plan:N`, the next command it names is now `./sprint.sh ship plan:N`, not bare `ship`. `help ship` now lists the plan's full order: the live-run and outside-prerequisite holds, then the Checks, then polish.

- `./sprint.sh work --jobs N` now runs tasks that file follow-up tasks side by side: a task folder such as `docs/tasks/backlog/` and the ID-counter state files no longer hold tasks apart, and a task file is matched by its id in any folder, so only the task that edits another task's file waits for that task's run.

## 0.0.169 — 2026-12-10

### Added

- `./sprint.sh status` shows what is running now: the queue `work` or `ship` run in this checkout, with its plan, start time and pid, and any single-task run. Each task in `doing/` reads `running now` or `no live run` with its resume command, so you can tell whether an agent has a run going in the background before you start another.
- `docs/sprintbias/standards/`: a researched best-practice reference, one folder per technology layer, refreshed with each update. It covers cross-cutting rules (security, config and secrets, errors and logging, dependencies, contracts) and layers for auth, permissions, FastAPI, PostgreSQL, file storage, Next.js, offline sync, mobile, iOS and Android, drawn from decisions made building a production app plus published best practice; `_index.md` says which to read. Copy the rules your project adopts into `docs/guides/`, where your guide wins. Agents writing a missing standard start from it.
- `./sprint.sh profile` offers the standards that match your stack (FastAPI API, Next.js web, an API with native iOS and Android clients) in its one round of questions: adopt a layer, point at your team's own document, or decide later. An adopted layer becomes `docs/guides/<layer>.md` and a line in your project map. You can also ask any agent to adopt a standard at any time, for example "adopt the auth standard".
- `./sprint.sh profile check` names each adopted guide whose standard has been updated since you copied it (and a standard that no longer ships), without changing its exit code; the next `./sprint.sh profile` shows what changed and offers to merge the new rules or keep your guide as written.
- Ask any agent to "audit us against our standards" (for example in `./sprint.sh chat`): it compares your code and guides with each standards layer your project map records, adopted or your team's own, and files one task per gap under one plan, naming the rule, its source, the current choice and the files. Where the published standard and your guide disagree, it files a decision for your team and your guide stays the rule; with no layer recorded, it offers `./sprint.sh profile` or adopting a standard first.
- `./sprint.sh newtask "<the defect>" --fixes N` files a fix task linked to task N: it writes **Fixes**: #N and **Found by**: `agent` when an AI agent runs it, `person` otherwise, so the field trial counts a defect an agent caught as caught. An unknown or non-numeric id stops with one line and creates nothing.

### Changed

- `./sprint.sh plan check <id>` now says `in review` in its Standing column for a proven task in review/, and `in review, unproven` for one without a proof line, matching the Counts line above it; it used to say `landed` and `unproven`.
- The manual's **Words used here** now defines **exec** (sprint.sh running the AI CLI itself, beside **emit**) and **Consequence** (a call that changes words people read, a stored name or what a person can do).
- `./sprint.sh help` at a terminal now shows the five main commands (start, chat, work, ship, status) and asks one question: 1 list all commands, 2 search for a command, 3 walk me through the whole process (the `learn` demo). It replaces the full list followed by a free-text prompt. Off a terminal (agents, scripts, CI) bare help prints the full list as before.
- Inside an AI session, each prompt that `work`, `plan start` and `ship` print now ends with the command that runs the same step as its own process, flags and arguments kept (`SPRINTBIAS_MODE=exec ./sprint.sh work …`), so an agent asked to run work in the background starts a real run and watches it with `./sprint.sh status`. With no AI CLI installed, the line says to install one or pick another with `./sprint.sh config`. `help work` says how to start and watch such a run.
- Agents grounding a task now follow the standards choice in your project map: a layer named under ## Sources of truth (an adopted guide or your team's own document) is the rule, and a layer the map leaves out is grounded in the shipped standard, named on the task's **Standards:** line, with the project rule written from it.

### Fixed
- The `work` cost line's waiting split now adds up to its total (it read `12m waiting (3m shared files, 8m dependencies)`).

- A first `setup.sh` install no longer reports removing `docs/sprintbias/ai/.gitkeep` it had just made, and installs leave no `.gitkeep` inside `docs/sprintbias/`; an upgrade removes the old `ai/` and `scripts/` ones.
- With `SPRINTBIAS_CLI` set to a CLI that has no SprintBias profile, `chat`, `chat plan`, `newidea`, `newfeature` and `start` now hand that CLI the session's full instructions (modes, rules and files to write) ahead of the opening turn, instead of the opening turn alone.
- `./sprint.sh work 12 13` now claims each task the moment it moves it into doing/, so a second `work` started during a slow readiness check leaves that task alone, and a run that ends early releases its claim at once. Ids also run in **Depends on** order, so `work 13 12` and `work 12 13` give the same result.
- A subagent that `chat`, `work`, `plan` (fast mode) or the bug sweep starts now always does its work itself and reports the next task back, instead of being told in the same prompt to launch further subagents, which fails under Grok.
- A one-run `-g` or `-c` switch no longer warns about a model you never chose: a saved `opus` under Grok, or `grok-4.5` under Claude, now quietly uses the other provider's default, and choosing "(tier default)" in the `./sprint.sh config` walk saves no model pin. Any other model you pinned for the other provider still converts with its warning.

## 0.0.168 — 2026-12-09

## 0.0.167 — 2026-12-08

### Changed

- GitHub sync is on exactly when SprintBias's `.github/workflows/sync-tasks-to-issues.yml` is installed, because that workflow is what GitHub runs. Setup no longer writes `docs/.platform-config` and removes an old one on update; to turn sync off, answer no to **Keep GitHub Issues sync?** or delete that workflow. When your own workflow holds that name, `./sprint.sh sync` stops with one line asking you to rename it, instead of pushing and promising issue updates that never run.
- GitHub sync works on your repository's default branch (`master`, `trunk`, …), not only `main`: `./sprint.sh sync` pushes to the branch `origin/HEAD` names, and the task-sync workflow runs on pushes to the default branch.
- The sync workflows setup installs now call SprintBias at the release you installed (`@v<version>`) instead of `@main`, so a bad change to SprintBias never breaks your sync unasked; re-run `./setup.sh` to take newer workflows. When that release's tag is not on GitHub, setup writes `@main` and says so.
- GitHub sync runs faster and makes fewer API calls: the task sync matches every task to its issue in one pass and reuses its issue list for the board, and the label workflow removes conflicting status labels in one edit.
- `./sprint.sh validate` runs faster on projects with many finished tasks: a `done/` task gets the duplicate-ID check only, and every other folder keeps every check.
- Setup no longer asks "Add all AI instructions (Cursor, Windsurf, Copilot)?" and no longer writes or edits `.cursorrules`, `.windsurfrules` or `.github/copilot-instructions.md`. Cursor, Windsurf and GitHub Copilot read `AGENTS.md`, which setup already points at the manual. Pointer blocks earlier installs wrote into those files stay where they are.

### Fixed

- `./sprint.sh sync` no longer pushes a commit of your own when there are no task changes; your unpushed commits go out only alongside task changes, as a plain `git push` would send them. A task moved between folders now counts once in its summary.
- Setup warns when a project keeps its own workflow under a SprintBias sync workflow's name, since GitHub sync cannot run until that file is renamed.
- GitHub task sync closes a deleted task's issue even when an earlier run had already labelled it `unknown`; before, such an issue stayed open.
- `./sprint.sh ship 012` signs off a task whose file is named `012-…` again, and an id too long to be a number no longer wraps around to another task.
- `ship` and `work` read task ids the same way: `ship 012` and `work 012` find the task whether its file is `012-…` or `12-…`, `12 012` runs it once, and `work` no longer wraps an id longer than 19 digits onto another task.
- `./sprint.sh validate --fix` now repairs duplicate task IDs instead of stopping with "need a human". The older task keeps the ID; each other copy moves to the next free ID with a `**Renumbered from**: N (duplicate ID)` line, and links only it can mean follow it. Links that could mean either task are listed for you to decide. `--fix --dry-run` shows the plan first; a doing/ task a live run holds waits for the next run.
- GitHub task sync now warns when two or more task files share an ID, naming every file and `./sprint.sh validate --fix`, and leaves that ID's issue and board card untouched until the files are fixed. Before, it silently kept one file and the other task never got an issue. Every other task syncs as usual.
- A zero-padded task file (`012-…`) and `12-…` are now one task ID everywhere: `validate` reports them as a duplicate and `--fix` renumbers one, GitHub sync files `012-…` as task 12, and a lookup that finds both stops with one line naming the two files and `./sprint.sh validate --fix` instead of quietly picking one.
- The GitHub label workflow now skips green with one warning when `GH_PROJECT_TOKEN` is not set, as the task sync does, instead of failing red. When it cannot remove the other status labels from an issue, it warns naming them instead of reporting them cleaned up.

## 0.0.166 — 2026-12-07

### Changed

- `./sprint.sh ship 12 13` signs off every id named, one at a time with a prerequisite before its dependent, prints a result line per id and one tally, and exits non-zero naming any id left out of done/. It used to close only the first id. `--accept` and `--reject` take one id and print their usage line when given two.
- `./sprint.sh work 12 13` works every id named, with each one's prerequisites, as one queue: tasks that share a file take turns and the rest run in parallel. Each id gets a result line that says why when it waits, the run ends on one tally line, and it exits non-zero naming any id short of review/. It used to stop with "work takes one task id". A word after an id prints the usage line.
- Every fix task now carries a `**Found by**: agent | person` line: `agent` when polish or `work`'s checks filed it, `person` for `ship --reject` and failed human-test lines. The field-trial counts read it, so defects the agents caught no longer count as escaped. Fix tasks filed before this carry no line and count as escaped.
- `./sprint.sh sync` now checks everything it needs before it stages or commits: GitHub sync installed, an `origin` remote, and for `--all` that `gh` is logged in and the sync workflow is on GitHub. A missing one stops the run with one line naming the fix, so a run completes or changes nothing; before, it could push and then fail, and without sync installed it pushed and promised an issue update. The sync commit holds only task files and the state file, so your other staged work stays staged. After a rejected push, rerunning `sync` pushes the waiting commit instead of saying there is nothing to sync. A commit your git hook stops leaves your staged files as they were, a task file with a non-ASCII name syncs, and `PLATFORM=github-issues` without quotes in `docs/.platform-config` counts as installed.

### Fixed

- `./setup.sh` leaves your own `.github/` files in place. With GitHub sync on, it writes an issue or PR template or a sync workflow only when the file is absent or is SprintBias's own, and names each one it keeps; declining sync removes only SprintBias's own sync workflows. On an upgrade with sync on, More options asks "Keep GitHub Issues sync?" (Enter keeps it), and no turns sync off and says so; before, no printed "Skipped" and left sync on. The Copilot pointer is written on the run that turns sync on, and setup's closing lines name committing and pushing `.github/` and `docs/.platform-config` before the first `./sprint.sh sync --all`. A hand-edited `PLATFORM=none` without quotes (or in single quotes) in `docs/.platform-config` now turns sync off; before, setup kept sync on and wrote `PLATFORM="PLATFORM=none"`.
- Applying a status label on GitHub now moves the issue on the Project board every time. A folder with no Status option on the board gets one added, gray, with every existing option and its cards kept; before, the run said it could not create the option and stayed green. A `bug` or priority label added with `doing` no longer cancels the board update. Labels match folders in any letter case. A repo with no `docs/tasks/` folder or no `PROJECT_NUMBER` skips with one notice instead of failing every label red. A token that cannot see the repo is named in the error, the other status labels come off only once the board is set, and the run summary reads updated, skipped (with why) or failed.
- GitHub task sync now brings every task's issue to its file's state on each run, so a run GitHub cancelled or skipped, or a force-push, no longer loses a change: the next run catches it. An issue that already matches its file gets no write. A deleted task's issue is labelled `unknown` and closed as not planned once. A first sync of hundreds of tasks paces its writes and, before the job timeout, stops and logs how many tasks are left for the next run. The run summary is one table of created, updated, closed, unknown, errors and left.
- GitHub task sync now brings every task's Project board card to its folder on each run, so a card a missed run left behind, or one for an issue the run just created, lands in the right column. A task whose issue is not on the board gets its card added. Only cards in the wrong column are written, so a re-run on a settled board writes nothing. Status options match folders in any letter case, so a default board's `Done` column serves `done/`.
- GitHub task sync no longer opens duplicate issues or drops tasks. A failed issue listing stops the run with one error line. Before, every task got a new issue. Repos with more than 1000 issues, or more than 30 labels, are read in full. A task whose issue fails to open gets one warning naming it, and the rest of the run still finishes. A task file with no `# Task N:` title is skipped with a warning. Issues are matched to tasks by the tag line in their body, so renaming an issue keeps its board card, and an issue that quotes another task's tag no longer takes that task's place. Your own issue titled `Task N: ...` with no tag never outranks the task's tagged issue and is never closed, and an issue whose labels include `needs-review`, a title-case `Doing`, or a task title with trailing spaces settles after one run instead of being edited on every run.
- GitHub sync moves Project board cards for projects outside the SprintBias owner's account: the installed `sync-tasks-to-issues.yml` passes `GH_PROJECT_TOKEN` by name, since `secrets: inherit` reaches only a workflow in your own organization. Re-run `./setup.sh` to take the updated caller.
- `./sprint.sh sync` stages a moved task's old path too, so a task moved with plain `mv` no longer ends up in two folders on GitHub.
- The shipped pull request template no longer says `Closes #[TASK_ID]`, which closed the issue whose number matched the task ID rather than the task's own issue.
- The shipped GitHub task issue template no longer lists a `blocked` stage, and the pull request template names `./sprint.sh ship` for sign-off. `./sprint.sh ship 12 012` signs #12 off once.
- Answering yes to "Map this project now?" after `curl -fsSL …/install.sh | bash` on macOS now opens the profile session. Before, Claude crashed with `EINVAL: invalid argument, kqueue`: the installer handed it the terminal through `/dev/tty`, which macOS cannot watch for input. The installer now uses the terminal's own device. A first `./sprint.sh profile` also no longer prints `docs/project.md: No such file or directory` twice.
- `curl -fsSL …/install.sh | bash` now installs when run from a terminal. Before, it printed nothing, installed nothing and exited 0: it moved its own input to the keyboard so setup could ask questions, and bash then read its next commands from the terminal instead of the download. Now only setup reads the terminal, and the whole script is read before any of it runs.
- Subagents launched by `polish --break`, the `chat` dependency chain and the backlog-dependency handoff now carry the rule to do their work themselves, so under Grok (nesting depth one) they no longer fail by spawning their own subagents. A chain subagent reports the next task id back, and the session that launched it starts the next one.
- `./sprint.sh newtask` now names the task's Done when checks in its closing hint, matching the task template.
- A Grok pass still at its turn limit after two continuations now exits non-zero, as Claude's does, so plan start, gate, polish and plan think treat it as unfinished instead of finished.
- A one-run `-g` switch to Grok on a default install no longer warns that `opus` is not a Grok model: the shipped config leaves `MODEL_DEFAULT` empty and each provider fills its own default (`opus` on Claude, `grok-4.5` on Grok). A model you pinned yourself still converts with its warning.
- `chat`, `chat plan`, `crew`, `help` questions, `newidea`, `newfeature`, `profile` and `start` run from CI or a pipe on Claude now send their opening message. Before, the one-shot fallback dropped it whenever the command carried a system prompt, so the run failed or hung.
- GitHub task sync passes its structure check on a current install: the reusable workflow reads `docs/sprintbias.state` by default, and the `sync-tasks-to-issues.yml` caller triggers on `docs/tasks/**/*.md` only and names `docs/sprintbias.state` in its comments.
- GitHub task sync follows the current task layout. Each issue body now shows the task's Problem text and its Done when checklist (it used to read "No criteria" and an empty Problem). Tasks written before Done when show their Success criteria, task files with Windows line endings read the same, and a code block in the Problem stays whole. The sync no longer uses a `blocked` status. The body's Status row shows the folder name (`review`, not "In Review"), matching the label and the Project column.
- Moving a task file now moves its card on the GitHub Project board in the same sync run. Set the `PROJECT_NUMBER` variable and the `GH_PROJECT_TOKEN` secret: the `sync-tasks-to-issues.yml` caller passes the project number, and both sync workflows read the one secret name (it was `project_token`). Projects owned by an organization resolve as well as user ones. With no token, the run log says so in one line naming `GH_PROJECT_TOKEN`, and a card that fails to move logs a warning naming its task. Projects with the sync installed take the two updated caller files, `sync-tasks-to-issues.yml` and `sync-status-to-label.yml`, from this release. Projects installed earlier keep working unchanged: the label workflow still reads a `project_token` their caller passes.

## 0.0.165 — 2026-12-05

### Changed

- Plain `./sprint.sh work` works only what is committed: doing/ and next/. It no longer starts plans waiting in backlog/. Commit a plan with `./sprint.sh work plan N`, which starts its backlog/ members through the readiness check first, or with `./sprint.sh plan start N`.
- `status`, `plan check`, `plan think`, `chat plan` and the `chat backlog` summary now name `./sprint.sh work plan N` as the next step for a plan waiting in backlog/: one command starts it and works it.
- `work` orders a long queue faster: it reads each task's Touching, Uses and Tests once and ranks every pair in one pass, so the processes a launch starts grow with the number of tasks instead of the number of task pairs.
- Each flaky-test bug from polish quotes only its own script's output and exit code. When several scripts fail together and pass alone in one suite run, polish files one "Flaky suite run: N scripts failed together and passed alone" bug listing each script and its first failing line, and later loaded runs add a note to it. Every flaky-bug note now carries the time of day, and from polish how many scripts failed in that run.

### Fixed

- `work` in an agent session now repeats `--safe`, `--hours` and `--model` in its emit line's `SPRINTBIAS_MODE=exec ./sprint.sh work …` command, as you typed them; before, the command dropped them, so a pasted `--safe` run could let polish change code.
- A `work` run's cost line counts only the run's own AI sessions: a test the run starts in its own project no longer adds its stub sessions, and a session's journaled pid is the shell running it on macOS bash too. A session's JSON summary with a line break or an odd value now stays on its one Markdown line.
- Polish follows the full suite's own verdict: with `docs/tests/run-all.sh` it sends the scripts run-all lists under Failed to the fix and files flaky-test bugs only for those under Flaky, with no reruns of its own. A script that timed out stays a failure and is never filed as flaky.
- Two runs filing the same flaky-test bug at once on a busy machine both keep their note: a run now waits while the one filing is still alive instead of taking its lock after about 10 seconds.
- A polish finding whose text or test command holds a pipe (`awk … | head`) now keeps its whole text, because clause and command: only a `| test:` or `| files:` field ends a part. Before, the Decided line it wrote was cut at the first pipe.

## 0.0.164 — 2026-12-04

### Added

- `./sprint.sh work` checks each landed task's `### Files changed` against the files it declared (Touching, Uses, Tests) and prints a `Files` line naming any extra path. When another running task declares that file, the worker gets one round to declare its change or undo it before the task lands.
- `./sprint.sh status <id>` shows how far a task's automated checks are (`Done when: 6/6 checked`) and what only you can check (`Signoff: 2 for you: …`, naming the plan's human test that holds them), so one command answers whether a task needs your sign-off.

### Changed

- The task-writing rules now sit as five short lines at the top of the task template: name the problem, what done looks like and the guides it rests on, point at code by file or function, and write plain positive sentences. Every AI prompt that writes a task points there, and the readiness check notes finished work by file or function, not line numbers.
- `./sprint.sh plan start` now moves each `## Signoff (human)` check out of its task and into the plan's one human test, so each check has one home and agent tasks carry no person steps; before, the check was copied and kept in step in both places. A check added later moves on the next `plan start`, `work plan:N` or `plan check N`, and a line you edit in the human test stays as you wrote it. Assumptions are still copied. The start now ends with one `You need to do #ID <title> before plan N can close → ./sprint.sh ship --accept ID` line per person-only task, in place of a count, and `plan check N` lists the same lines while they are open. An agent task that depends on the human test no longer waits on it.
- The manual's agent rules now say a task in `done/` stays done: what you learn from it goes into a new task or plan.
- `./sprint.sh ship plan:N` now runs polish itself when the plan has no green polish on the current code (none yet, or the code changed since), then asks the close question in the same run; before, it stopped and asked you to run `polish plan:N` first. When polish files work or the suite stays red, ship names what it filed and `./sprint.sh work`, and moves nothing.
- A crew lead on a plan now sets **Crew** on every task that needs a member's power, all at once, then starts `work plan:N` for the rest, in place of running every task itself as subagents in waves. Each member takes its routed tasks once their **Depends on** land, with no word from the lead. `work` leaves a next/ task routed to a member (and a member's claim in doing/) to that member and names it at run end; `work plan:N` waits while one of its tasks waits on a routed one and starts it once that lands, so the plan's last landing, from either side, names `./sprint.sh ship plan:N`.
- Crew is now for members with different powers (production access, a provider CLI, credentials) and sessions you steer; `help crew`, the crew guide and the manual send a plan of clear tasks to `./sprint.sh work plan:N`. A crew lead past its context mark now hands off in place in every terminal, tmux included: it rewrites `### Lead notes` and names `./sprint.sh crew <lead> plan:N`, and the fresh lead resumes from the plan's `## Crew`. The `**Handoff:**` line on plan boards, the second lead opened beside the first in tmux, and the `CREW_HANDOFF_OVERLAP` setting are gone; an old board's `**Handoff:**` line reads as plain text. Crew sessions get the same context-handoff note as every other session SprintBias starts.

### Fixed

- An AI pass that stops at its turn limit (`plan start` and `refine` reviews, `plan think`, the `chat` folder and bug sweeps, the breaker) now continues from its saved work and finishes, up to two continuations, in place of leaving files half edited for you to finish by hand. Claude resumes the same session; Grok starts a fresh pass told its edits stand. A pass still stopped after two prints one line naming the work left, and the command's next run picks it up. A spent budget still stops at once.
- A `work` run's Cost line counts only the AI sessions the run started: commands an AI session runs (a test suite, a nested `chat` or `crew`) no longer inflate its AI time. A `work plan N` run's Cost line, and `status`'s Last run line, now end with the plan's fix-task count (`· 2 fix tasks`).
- `work` keeps a task apart from one changing a file its own **Tests** scripts name, even when its **Uses:** line misses it, and the readiness check now asks for the **Touching:** and **Uses:** lines like the rest of `## Grounding`.
- An AI session whose final message ends its lines with CRLF now has its JSON result read; before, the step read no verdict, so a finished `work` task took the resume path.
- The file hold runs both ways between `work` and crew members: `work` waits on a task a live crew member holds in doing/, and `crew <member> <id>` waits on one held by `work` or another member, each naming the task and its holder.

## 0.0.163 — 2026-12-02

### Changed

- `work` run from inside an agent session now opens with one line saying it is in emit mode (its prompts are for that session's agent) and the command that runs the pipeline yourself, `SPRINTBIAS_MODE=exec ./sprint.sh work …` with your own arguments. When no AI CLI is installed, the line names the missing CLI and `./sprint.sh config` instead. `help work` explains the two modes.
- A failing suite in `polish` now runs once, and each script its log names as failed reruns once, alone, in place of rerunning the whole suite up to `PROOF_RERUNS` times. A script that passes alone is filed as a flaky-test bug; one that fails again goes straight to the fix, and the filed fix task's **Tests** name only those scripts. A suite log that names no scripts goes straight to the fix. `PROOF_RERUNS` now governs `proof` only.
- Each new test case names the real failure or user step it guards: test.md ## Proving work holds the rule, and the worker, breaker and polish prompts point at it.
- A `work` session now ends the moment its worker reports a successful result. A worker that stays up afterwards (a background shell, a hook) is stopped within a few seconds with everything it started, so its task lands and its slot and files go to the next task at once instead of minutes later. An error result keeps the retry and resume path.
- A task now names the files its work relies on without changing, in a `**Uses:**` line right after `**Touching:**` (the readiness check writes it). A parallel `work` run keeps a task apart from one changing a file it uses (`⏸ #13 waits: uses lib.sh, which running #12 changes`), so no worker builds or tests against a half-finished edit, and launches first the task others rely on. Tasks that only use the same file still run side by side; a task with no `**Uses:**` line runs as before.
- The manual now names the rule SprintBias rests on: the file system is the source of truth. A task's folder is its status, git is yours to use by hand or automated, and agents pass on only their own moves and deletes, doing more in git when you ask. The `learn` demo says the folder is the status.
- A `work` worker now runs its task's **Tests** until they pass and leaves the full suite to plan close, in place of open-ended "targeted tests". The test guide says when each level runs: a task's **Tests** while it is built, the full suite at plan close and before a release.
- `./sprint.sh history --since` takes a date (YYYY-MM-DD) only; a tag or commit now prints one line naming the date form. `history record` writes its file without staging it in git, and reads a retired plan's title from its record in `docs/history/`.
- SprintBias commands no longer stage new files in your git index. `newtask`, `newbug`, `newplan`, `newidea`, `newfeature`, the bug inbox and `plan done`'s record now leave their new files untracked for you to add, so a change you staged stays only yours. Moves and removals still reach git (`git mv`, `git rm`), and a discarded bug report is deleted.
- The project map's **Checked:** stamp now holds the date and a fingerprint of the files the map tracks, in place of a git commit, so `profile check` gives the same answer with or without git and in a fresh copy of the project. A map stamped with a commit reads out of date once; `./sprint.sh profile` restamps it. In a plan's human test, a line tagged with a member id (`#12:`) follows that member's wording, and your own checks go in untagged.
- `polish` now copies your project's files before a pass and puts a failed fix back from that copy, instead of from a `git stash` snapshot. Tracked and untracked files return byte for byte, a file the fix added is removed, and ignored files, work items, the id counter and paths outside the project are left alone, however the path is spelled. Its lanes read the changed files directly.
- Setup no longer asks to replace a `DOCUMENTATION.md` you wrote: it keeps yours, installs the manual as `SPRINTDOCUMENTATION.md` and says so in one line. An upgrade moves an old `docs/sprintbias/config` whole to `docs/sprintbias.conf` (every line and comment kept) and stages nothing new in git. When both config files exist, setup keeps `docs/sprintbias.conf`, names the old one as a copy to delete, and carries on instead of stopping. A leftover 5daydocs submodule is removed with `git rm` (or a plain delete without git) and needs no clean-up from you.
- A `work` session now ends with one JSON result, `REVIEW` or `DECISION`, the same way the other AI steps do, and `work` lands the task by it. A worker that leaves out its `## Completed` or its decision `## Outcome` gets one written from the result's summary. A session that ends with no result gets one resume asking for it, then stays in doing/ marked incomplete; a task the worker already proved into review/ lands as before.

### Fixed

- A bare `./sprint.sh work` now prints each project-map warning (too many Known edges, map out of date) once, at the top of the run, instead of again at every plan start and work round. `work count N` and `plan start N` run on their own still warn once.
- `plan check` and `work` no longer read the example **Touching:** line in a new task's hint comment as files the task changes, so fresh tasks stop showing a false overlap.
- Settings saved with Windows line endings read cleanly, so an old config that setup moves whole keeps working.
- A `.DS_Store` or editor swap file in `.github/workflows/` no longer marks the project map out of date.
- A folder that holds only your own `CLAUDE.md` or `AGENTS.md` now counts as a new project, so setup opens `./sprint.sh start` there instead of the project map.
- `./sprint.sh profile` keeps your own text above the map on a second run even when that text opens with its own `##` heading.

## 0.0.162 — 2026-12-02

### Changed

- A plan's human test now ends by naming its close: `./sprint.sh ship plan:N`.
- Setup now hands a new user one first step. An empty folder goes straight to `./sprint.sh start`, so you say what you are building before choosing a stack. A folder with code is offered the project map first, and both setup and the map session end by naming `./sprint.sh start "what you want"`. GETSTARTED.md's First run shows the same order.
- A new project's stack choices now land in `docs/guides/build.md`, one rule per framework, dependency, tool and command with its reason, and a short `docs/project.md` points at it. Both `start` and `profile` write them there (before, `start` kept them in the first plan and `profile` wrote them into the map), add to a build guide you already have without changing your rules, and keep a `docs/project.md` you wrote as written, with the map's sections after it. `profile` in a new project now ends by naming `./sprint.sh start "what you want"`.

### Fixed

- A step only a person can take, found by polish, now joins the task's Signoff (human) and the plan's human test. Before, polish filed it as a separate task and held the original in review/, so the plan never reached sign-off.
- Ctrl-C now stops `./sprint.sh work`. Before, it stopped only the current round, and the run started the next round straight away.
- In an agent session, `./sprint.sh work` with queued work that Depends on a backlog/ task now prints that task's readiness check and stops, with the re-run lines, instead of also printing a work prompt that said the task stays in backlog/. A task the check kept in backlog/ is not checked again on later runs until its file changes.

## 0.0.161 — 2026-12-01

## 0.0.160 — 2026-12-01

### Changed

- A project's own files now sit beside the framework folder instead of inside it, so an update replaces `docs/sprintbias/` whole and never touches them: `docs/sprintbias.conf` (the team's settings, committed), `docs/sprintbias.local.conf` (yours, gitignored) and `docs/sprintbias.state` (ID counters and version, as `KEY=value` lines). `docs/sprintbias/default.conf` lists every setting with its default, and `docs/sprintbias.conf` now holds only the values your project changed. Re-running `setup.sh` moves the old `docs/sprintbias/config`, `config.local` and `DOC_STATE.md`, checks that every setting reads the same before removing the old file, and stops with the cause if anything would change (re-run it after fixing that). `./sprint.sh config set` now writes to `docs/sprintbias.local.conf`, since every key it takes (agent, provider, models, fast mode) is personal. A teammate who pulls the update gets their old `config.local` moved on their first `./sprint.sh` command. If the state file goes missing or a counter breaks, `newtask` rebuilds it from the files on disk and says so, instead of stopping. Running an older `setup.sh` after this update is harmless (it seeds counters from disk); re-run the new one to repair the layout.
- A machine that ran the retired `shell install` keeps its prompt files in `~/.config/sprintbias/shell`. On the upgrade that removes the project's copies, `setup.sh` now prints one line saying those files are yours to keep, and how to drop them: delete the `# >>> sprintbias shell >>>` block in the shell and tmux files it names, then the prompt files it names (`prompt.zsh`, `prompt.bash`, `tmux.conf`). `statusline.sh` and `reply-done.sh` in that folder stay: the AI status line uses them. It reads the files and changes nothing.
- Plain `./sprint.sh work` (and `work plan N`) now brings in a backlog/ task that queued work Depends on, such as one an upgrade moved out of the retired blocked/ folder: it goes through the readiness check once, READY works ahead of its dependent in the same run, and one the check kept in backlog/ is not checked again until its file changes. `work --dry-run` names those tasks.

## 0.0.159 — 2026-11-29

### Changed

- The prompts agents run under state their rules as the path to take: 48 prohibitions now read as positive directions, and a test holds the negation lines in that text under a fixed ceiling.
- `./sprint.sh work` runs every queue through one runner: without `--jobs` (or with one task) it runs one task at a time and shows each step live, as before; a tool failure now stops a `--jobs` queue from launching more tasks too.
- Shorter AI prompts: the `chat <id>` prompt is about half its old length and keeps its four modes (fill in, refine, split, stress-test). `chat` now raises a task's `**Refined**:` count itself when the session changed the task file, and adds no `## Refine (round N)` section. The readiness check's prompt states the shared finishing rule once and asks for a predicted `**Touching:**` line on every task it passes. `ai/task-creation.md` drops its question-and-answer process. One-shot passes (the readiness check, polish, audits, bug gleans) no longer carry the half-context handoff line. `docs/sprintbias/guides/use_chat.md` and `guides/sprint_command.md` are folded into `./sprint.sh help chat` and the manual, and `ai/provider-capabilities.md` moves to `guides/provider-capabilities.md`. Re-running `setup.sh` removes the three old files.

- One vocabulary: the manual now opens with `States: backlog → next → doing → review → done` and `Actions: idea → feature → task → plan → work → review → ship`, each action tied to its command. Help pages, prompts and command output say "in review" where they said "landed", and "in `next/`" where they said a task was READY or "the sprint". A plan's state now reads only from its members' folders: a plan whose members all sit in `backlog/` is one `work` starts, and one member past `backlog/` means it has started. New plan files carry no `**Status:**` line, and an old file's `DRAFT`/`READY`/`STARTED` line is ignored. `plan start` runs on any plan from a script too, and `newplan` no longer marks plans READY.
- `./sprint.sh promote` is now `./sprint.sh ship`, the last step of ideas → features → tasks → plans → work → review → ship. `ship <id>`, `ship plan:N`, `--accept`, `--reject` and `--test-later` do the same jobs. Bare `ship` lists what waits in `review/` and closes the tasks whose Tests pass, and leaves a started plan's members for `ship plan:N` so the plan closes as one unit. For one release `promote …` prints `promote is now ship: ./sprint.sh ship …` and runs it. Updating removes the old `promote.sh`, `promote-to-sprint.sh` (now `gate-to-next.sh`) and `help/promote.md`.
- A crew's coordinating member is now the **lead**: `./sprint.sh crew add <name> "<role>" --lead` writes `**Lead**: yes`, the crew template marks its sections `<!-- sb:lead -->`, and the plan board keeps `### Lead notes`. For one release the old forms still read as the lead, silently: `--orcha`, `**Orcha**: yes`, `<!-- sb:orcha -->` and `### Orcha notes`. Help pages, the manual and command output call the AI step a task passes to enter `next/` "the readiness check" (was "the gate") and `chat → work → ship plan:N` "the main path" (was "the spine").
- `./sprint.sh gate`, `polish --code` and `promote --audit [--move]` are retired, because `work`, `plan start`, polish and the breaker already judge every task. Typed, each prints its live form on one line: `gate is retired: use ./sprint.sh work <id>`, `polish --code is retired: use ./sprint.sh polish <id>`, `promote --audit is retired: use ./sprint.sh promote <id>`. `./sprint.sh work <id>` on a `next/` task with no READY stamp now gates it and works it when it grades READY, instead of pointing at `gate`. The `MODEL_CODE_AUDIT`, `MODEL_ACCEPT` and `AUDIT_MAX_PASSES` settings go with them. Re-running `setup.sh` removes the old gate script, its help page and the acceptance prompt, and strips those keys from `docs/sprintbias/config`.
- `./sprint.sh learn` plays one 20-second demo of `start` → `work` → review → `promote`, and leaves your project exactly as it is. The other 29 demos and `<command> --demo` are gone (updating removes them), because one current walk through the loop teaches more than 30 that drift; `learn <name>` with an old name plays the one demo and says so.
- `./sprint.sh config` is now the one settings command for provider, models and fast mode: bare `config` walks provider and default model as before, `config show` prints every setting with its value and where it comes from, `config set <KEY> <value>` writes one (`config set FAST on`, `config set MODEL_WORK opus`, `""` clears), and `config models` lists the provider's model ids. `show`, `set` and `models` also run in a script. `./sprint.sh model` and `./sprint.sh fast` are retired: typed, they print `model is retired: use ./sprint.sh config show` and `fast is retired: use ./sprint.sh config set FAST on`. `--fast` and `--steady` before a command still set fast mode for one run. Re-running `setup.sh` removes the old scripts and help pages.
- `./sprint.sh work --jobs N` progress now shows the actual work in plain words. Every 60 seconds it prints what each task did since the last time (`#12 edited checkout.tsx`, `#12 ran: Run the lint`, or the agent's own words), a `working (quiet 5m)` line for a task busy on one long step, and nothing when nothing changed. It no longer prints a cut-off raw command per task every 30 seconds. A single task's live lines use the same words, on Claude and Grok alike, and the provider banner prints once per run.
- The writing guide (`docs/sprintbias/guides/doc-style.md`) and the task-writing guide now state the full positive-instruction standard: each instruction is an explicit, simple direction to follow, with a negation only for a rule that has no positive form. A few remaining "do not" lines in the guides and the project-map prompt now say what to do instead.
- `./sprint.sh shell` is retired, with its zsh and bash prompt and tmux bar; typed, it prints `shell is retired: use ./setup.sh (it offers the AI status line)`. `setup.sh` is now the one place that adds the AI status line (context used, cost, last reply) to Claude Code and Grok Build, and every re-run refreshes its scripts so updates reach them. The manual's **AI status line** paragraph says how to take it back from the `.sprintbias-bak` copy. Re-running `setup.sh` removes the old shell script, prompt files and help page; a prompt you already set up keeps running from `~/.config/sprintbias/shell/` until you delete its block (between the `# >>> sprintbias shell >>>` markers) in `~/.zshrc`, `~/.bashrc` or `~/.tmux.conf`.
- `./sprint.sh agents` is retired; typed, it prints `agents is retired: use ./sprint.sh crew`. Bare `./sprint.sh crew` now shows each member as `running` (a live Claude Code session named after it in this folder, or a live `crew up` tmux window) or `not running`, beside the tasks it holds, and the crew rules, plan check and the manual point there. The context-handoff hooks moved to `docs/sprintbias/scripts/handoff.py` and work as before. Re-running `setup.sh` removes the old agents script and help page and the `AGENT_HOSTS` key from `docs/sprintbias/config` (`config.local` stays as you wrote it).
- `./sprint.sh validate --commands` and `validate --docs` are gone, because they checked SprintBias's own command catalog and help pages, which your project never edits; `validate` keeps checking your task files and now stops on an unknown option instead of ignoring it. The unused `MODEL_AUDIT` setting goes too. Re-running `setup.sh` removes the two check scripts and the unused plan-why script and prompt, and strips `MODEL_AUDIT` from `docs/sprintbias/config`.
- The `docs/tasks/blocked/` folder is retired: a task's state is one of five folders, `backlog`, `next`, `doing`, `review`, `done`. An agent fixes what it can within policy and permission, records a `Decided:` line and keeps going. A new problem it finds is filed as a filled task in `backlog/`, and `work`'s end report lists it under **Needs your attention**. A decision only you can make becomes an `**Owner**: human` decision task the work waits on in `next/`; `plan check` reads that plan as `next (held on #N: <question>)`, and you answer under the decision task's `## Decision`, then run `./sprint.sh promote --accept <N>`. A task stopped by its budget cap returns to `next/` and the next `work` resumes it. Re-running `setup.sh`, or `./sprint.sh validate --fix`, moves any files left in `docs/tasks/blocked/` to `backlog/` and removes the folder.

- Bare `./sprint.sh chat` (and `chat sprint`) now opens straight on the sprint walk, on a terminal and in a script alike: a quick structural check of `next/` (broken or one-way dependency edges, tasks in the wrong folder, stale markers, open questions, cycles) prints its findings, one conversation walks them, then the `chat next` card sweep follows. An empty `next/` says to run `./sprint.sh plan`. The bare-`chat` menu is gone, and `chat newtask` / `chat newplan` are retired: typed, they print `chat newtask is retired: use ./sprint.sh newtask` (newplan likewise). `./sprint.sh status --edges` is retired too and prints `status --edges is retired: use ./sprint.sh status`; the **Breaker**: line on each task stays. Re-running `setup.sh` removes the old scripts.
- Shorter help: each command in `./sprint.sh help` reads in one line (the index is under half its old length), and `help work`, `help plan`, `help chat` and `help ship` each fit on about two screens: what the command does, its inputs, usage and one example. Provider flags and the model order live once in `help config`. `newtask`'s usage now shows its optional feature argument.
- A leaner manual and config: `DOCUMENTATION.md` is about a third shorter (under 2,500 words), with one glossary, **Words used here**, that defines each term once (lands, in review, signed off, held, the card verdicts RELEVANT / OUTDATED / STALE, …). The Principles, Solo, Creating work, run journal and Installing sections are gone or one pointer line: installing lives in `GETSTARTED.md`, the test loop and edge cases in `docs/sprintbias/guides/test.md`, and the run journal's events beside `sprintbias_journal` in `docs/sprintbias/lib.sh`. A fresh `docs/sprintbias/config` gives each setting one comment line with its default; an existing config keeps its own text and still gains new keys. New tasks carry a shorter template with no `**Docs**` field (list guides under `## References`), new ideas a shorter template, and a new `DOC_STATE.md` a one-line header. Every AI pointer (`CLAUDE.md`, `AGENTS.md`, `.cursorrules`, `.windsurfrules`, `.github/copilot-instructions.md`) is now written from one text. The test-loop template `docs/tests/.TEMPLATE-test.md` is retired with `newtest`; re-running `setup.sh` removes it.

### Fixed

- A finished `work` or `ship` run removes its own `docs/tmp/run.lock`, so the next run starts without explaining a stale lock. The doc follow-up task lists the `./sprint.sh profile check` item only when the project has a map, so the task can close without one.

- `polish` reads a task's legacy **Proven by** line when it has no **Tests** line, as `ship` and `proof` already do; `--model <id>` now works on every AI command (`crew` and `ship` too) and reports a missing id the same way everywhere.
- `help config` again says fast mode is safest on a dev server or a clean git tree, advice lost when `fast` retired into `config set FAST`; the manual is trimmed of lines its help pages already hold.
- Tests that send Ctrl-C, and pipes that stop reading early, now pass when `work` or polish runs them from an agent's shell or a background step.
- Agent prompts now give one rule each: a task is blocked only when it has no reasonable reading, and missing access is built to a stub with the person's step filed as their task (`guides/build.md`); a source of truth is kept accurate, with `build.md` saying which docs to update and which to list as follow-ups; and `newidea` drafts every section first, then refines it with you one question at a time.
- `profile` writes every path in the map in full from the project root, so `profile check` no longer flags a short path like `ai/` as missing.
- A crew's outgoing lead marks its handoff done only while the successor's `online` line is still there, so it never overwrites a newer handoff; the board's Active: line names only the members with work they can start now.
- `crew` setup recommends `./sprint.sh work plan:N --fast` instead of a crew when a plan fits four jobs or mostly changes one file.
- The audit guide now matches task creation: a deploy or a key is its own person-only task, and a device check joins the plan's human test.

- A `work` or `promote` run goes on with a one-line warning when a follow-up task (doc tracker, fix task, human test) cannot be created, instead of stopping. A stalled crew task now points to `./sprint.sh plan check N`, the plan sign-off text and config say polish runs the full suite (`promote plan:N` runs none), and the quick start shows `crew up plan:7` for one terminal per member.
- `./sprint.sh model set crew <model>` now sets the crew session model; `model set excellence|polish|drift` is refused, because nothing used those roles. `setup.sh` removes the unused `MODEL_EXCELLENCE`, `MODEL_POLISH` and `MODEL_DRIFT` keys from an updated config and adds `MODEL_CREW`.
- `setup.sh` is safer to run: it refuses to install into the SprintBias source repo or any folder inside it, such as its `src/` (and says why), loading it with `source` only defines its functions (from zsh it prints the bash notice and leaves your shell open), an update keeps `docs/sprintbias/DOC_STATE.md` and never lowers an ID counter, and pressing nothing at the path prompt installs nothing (pass the project folder, or `.` for the current one).

## 0.0.158 — 2026-11-28

### Added

- Every AI session SprintBias starts now leaves the same record on Claude Code and Grok Build: `work`, `gate`, `polish`, `promote` and `chat` write a run journal in `docs/tmp/run-<command>-<time>-<pid>.jsonl` with each session's start and end (command, step, task, provider, model, pid, log, exit, seconds) and each task that lands with its proof line. `./sprint.sh agents` reads it, so a Grok worker now shows up with its task and step. `DOCUMENTATION.md` describes the file under The run journal.
- Every `./sprint.sh work` run now ends with one cost line, e.g. `▸ Cost: 1h 17m wall · 26m AI in 9 sessions · 2 reruns · 1 repair round · 4m waiting (3m shared files, 1m dependencies)`, totalled over every round and the polish pass (a `work count N` run prints it after `▸ Done:`). The same numbers go into the run journal as one `run_cost` event, and `./sprint.sh status` shows the newest as a `Last run:` line. The journal also records when a task waits on a shared file or a dependency (`task_waiting`), and marks reruns and repair rounds with the session steps `resume` and `repair`.
- Small tasks that share a file now run in one worker session. The gate marks a short task `**Size**: small` and writes its `**Touching:**` line. `./sprint.sh work`, sequential or `--jobs N`, then works up to 4 such tasks one after another in one session. Each lands on its own Proof line, and one left unfinished resumes alone. Their `task_started` journal events share a `batch` key, so the cost line counts one session.

### Changed

- The gate, the breaker, promote's done check and polish audits now end each AI session with one small JSON result that one reader parses for Claude Code and Grok Build; a session that leaves no result reads skipped, never pass, and the run journal's `session_ended` carries its result and summary.
- Four little-used commands are retired: `align` (use `./sprint.sh plan think`), `newtest` and `deps` (use `./sprint.sh newtask`) and `split` (use `./sprint.sh chat <id>`). Typed, each prints its replacement on one line. Re-running `setup.sh` removes their scripts and help pages and drops the `MODEL_SPLIT` and `MODEL_DEPS` keys from `docs/sprintbias/config`.
- A plan now gets one review: its members land on proof and checks, and the plan's one polish pass breaks, audits and fixes them all together. `work --audit` is removed (it now stops as an unknown flag); to audit one landed task by hand, run `./sprint.sh polish --code <task>`. A task in no plan still gets the breaker when it lands and bare polish's pass.
- The test guide (`docs/sprintbias/guides/test.md`) now says where a new test comes from: a real failure (a person's `- fail:` line, a breaker case, a bug report), named in the test, never a guess about what might break.

### Fixed

- A follow-up task a worker files during `work` is gated on the spot and joins the same run, so it no longer waits in backlog/ for a second run. A person's step stays for you.
- Closing the window during `./sprint.sh chat <folder>` no longer leaves a `sprintbias-sweep.*` temp folder behind on occasion; the cleanup now finishes even when the hang-up signal arrives as the sweep is already ending.
- `./sprint.sh work`'s Audit landing step now finds and strips polish's `✓`/`✗`/`⚠`/`?` marks in a C or POSIX locale (common on Linux servers and CI). A multibyte character-class match had left the mark on the Audit line, or missed the verdict, under byte-wise matching.
- Grok Build sessions get only the tools SprintBias asks for again. Grok 1.0.92 renamed its shell tool to `bash`, and the old name made it drop the whole tool list.
- A `./sprint.sh` command that fails at a terminal now ends with one line pointing at its help page (`Type './sprint.sh help plan' for helpful hints.`). Output a script reads keeps its own lines, and Ctrl-C stays quiet.

## 0.0.157 — 2026-11-27

### Fixed

- Running one command on the other provider (`./sprint.sh -g work`, `-c`) no longer tells you to clear your model pins. It now says which model this run uses, that a pin for the other provider is fine, and that `./sprint.sh config` switches for good.

## 0.0.156 — 2026-11-27

### Changed

- `./sprint.sh work` now runs everything forward until only your sign-off is left: it resumes `doing/`, starts every READY plan, works `next/`, looks again for work that became ready (at most 3 more rounds), polishes what landed, and ends with a sign-off list: what is ready for you, what needs you and why, and the exact commands. `work N` and `work plan N` do the same for one task or plan. A second AI CLI crash stops the run, `--hours N` caps it, `--safe` makes polish report instead of fix, and `--no-break` skips the breaker and polish. `count N` and `--dry-run` run only the queue, as before.
- `./sprint.sh polish` now fixes what it finds. For each plan whose tasks all landed (and each landed task in no plan) it runs the full suite, one fixing run per area of the change (audit, breaker, the suite failures it owns), then the suite again. Each fix re-runs its test and is recorded as `- Decided: fixed …, because …` in its task. It files a task only for a step only you can take, or for a fix that still fails after 2 repair rounds, which it puts back first; one task per finding, never one per task it touched. `polish plan N` and `polish <id>` target one; `--safe` reports and files without changing code.
- `./sprint.sh promote plan:N` is now your sign-off only: it closes a plan that polish left green on the current code, shows the human test and asks once. It runs no suite and no breaker, and `--fresh` is gone. Plan tasks no longer get a read-only audit while the plan is still being built; they land on their proof and checks.

- Telling any AI chat in your project "I have an idea", or handing it notes or files, now runs the start flow right there: the manual tells the agent to follow `docs/sprintbias/ai/start.md` in the chat, bring your files in, file the idea, features and plan, and ask "Build it now?". `GETSTARTED.md` now opens with this "New to this?" path, with `./sprint.sh start` as the terminal route.
- `./sprint.sh start` now ends with one feature per big piece of your idea and a first plan of at most three tasks that gives you something to see or use, plus a plain summary: what you'll get, in what order, and what you'll be asked to check. With no code yet, the AI picks a simple stack and writes down why. When the conversation ends, the terminal asks `Build it now? [Y/n]`; yes runs `./sprint.sh work plan <id>`. Off a terminal it prints that command as the `Next:` line.
- `./sprint.sh chat <id>` on a stub now drafts the brief from what your project already holds (its features, ideas, plans, project map and past decisions), says whether the work is small, one job or bigger, and asks only what that context cannot settle, as a numbered choice with a (suggested) pick. A small, obvious stub can finish in one confirm. Every `chat <id>` now also lists the project's features and ideas in its context.
- `./sprint.sh work` on macOS now costs less on a busy machine. After each step (worker, proof, checks, breaker, audit), it checks only the processes started during that step for anything left running. Before, it read the environment of every process you own about six times per task. Leftover processes are still stopped before the next step starts.

### Removed

- `./sprint.sh loop`: use `./sprint.sh work`, which now starts READY plans and runs to your sign-off.
- `./sprint.sh plan polish`, the `polish` review sweep (reopening tasks to `next/`), the `polish <id>` deep judge (filing enhancements to `backlog/`) and `work --excellence`: the polish fixing pass replaces them.
- The automatic "Write the check for rule: …" tasks the breaker filed when a rule failed twice.

### Fixed

- A flaky-test bug now always carries the failing run's output; when none was kept it says "(output not kept)". Before, a bug could be filed with only an exit code and counts.
- When `./sprint.sh proof` fails, the task's `## Test log` now keeps the lines that explain the failure (`FAIL`, `✗`, `not ok`, `Error`; the first 30, with a count of any left out) plus the output's last line, instead of only the last 20 lines, which often held just the summary. Output with no failure lines still logs its last 20 lines. A flaky-test bug carries the same lines.
- When `./sprint.sh work` force-stops what a run left behind, it now checks that each process is still the one it started (same start time) before sending KILL, so a process id the system handed to another program in the meantime is left alone.
- On macOS, `./sprint.sh work` now also stops a program a worker left running in the background that macOS hides from it, such as a `sleep` or a test suite run with `/bin/bash`. Each AI tool command now runs through a small shell prefix that records its process group, and `work` stops those groups when the task ends, never a group whose number another program has since taken. A shell prefix you set yourself (`CLAUDE_CODE_SHELL_PREFIX`) still runs, inside it.
- A `work` run started from inside another run's tool command, from another SprintBias copy such as a separate clone, no longer hangs on every tool command. Your own shell prefix still runs once around each command.
- A `chat backlog` (or `next`, `blocked`) sweep now ends when its input closes or its window is closed: Ctrl-D ends it like [q], says "Input closed, ending the sweep" and prints the summary, and a closed window stops the sweep and its background card check. Before, end of input skipped card after card, and a sweep could keep running after its terminal was gone.
- `./sprint.sh start docs/ideas/<name>.md <files>` where none of the files exist or can be read now tells the AI none came in, so it asks you to drop them in again; before, it was told your files arrived in the idea's sources folder and read the old sources as new.
- Importing an `.html` page with loose lists (`<li><p>…</p></li>`, as Markdown renderers, Notion and Confluence export them) now keeps its `- ` and `1. ` markers and nesting; before, each item came out as a plain paragraph.
- Importing an `.html` page that leaves out `</head>` (as many exports do) now keeps its whole body; before, the `.md` came out empty while the run still said `converted`.
- Importing a Word `.docx` with a text box now brings the box's text in once; before, each box came out doubled (tripled inside a content control).
- Importing a Word `.docx` now keeps every word of a table cell or text box that holds several paragraphs (`Name Jason`, not `NameJason`), keeps form fields placed in table cells and tables placed in content controls, and an `.html` heading that wraps its text in a `<div>` stays a heading.

## 0.0.155 — 2026-11-23

### Added

- A `work` session that runs past `WORK_TIMEOUT` seconds (new config key, default 7200; `0` turns it off) is now stopped with everything it started, and `work` prints one line naming the limit. It lands by what it wrote: `## Completed` with passing **Tests** goes to `review/`; otherwise it stays in `doing/` stamped failed (`timed out (WORK_TIMEOUT Ns)`) for `./sprint.sh work <id>`. Each parallel slot and each resume gets its own limit, so one hung task no longer holds up the whole run.

- `python3 docs/sprintbias/scripts/import-doc.py [--into DIR] <file|folder>…` brings a person's files into the project: each one is copied untouched into a new `docs/ideas/sources/<YYYY-MM-DD-HHMM>/` folder (or DIR), and every Word (`.docx`), OpenDocument (`.odt`), HTML, RTF, text and Markdown file gets a readable `<name>.md` beside it with its headings, lists and paragraphs. PDFs, images, code and folders come in as-is, listed as "read it yourself" or "example code". A file it cannot read costs one line, nothing is ever overwritten (`-2`, `-3`), and the last line printed is the folder. No installs: Python 3.9+ standard library only.

- `./sprint.sh start` now turns everything you bring into one outline you recognize: each point names where it came from (`(from: brief.docx)`, `(from: you)`, `(assumed)`), notes that disagree show up under Conflicts with a suggested fix, the AI shows the full draft before asking one lettered question at a time, and every assumption it kept is listed under Decided at the end. `./sprint.sh start docs/ideas/<name>.md` picks that idea up where it left off; files named with it join the idea's sources folder.
- `./sprint.sh start <file or folder>…` brings in what you already have before the conversation opens: Word docs, Google Docs exports, PDFs, notes, images and sample code land in a new `docs/ideas/sources/<YYYY-MM-DD-HHMM>/` folder, and the AI is told where. Mix them with your words (`./sprint.sh start "a salon site" "My Brief (final).docx" notes/`). Files you drop in or text you paste mid-conversation join the same folder. Without a working `python3`, the originals are kept as-is in that folder at the cost of one line; a path that is missing costs one line and the conversation still opens. `./sprint.sh help start` shows how to export from Google Docs.

- `./sprint.sh start` is the front door for newcomers: say what you want, in your own words (`./sprint.sh start "a booking page for my salon"` works too), and the AI drafts a full first version, asks one multiple-choice question at a time with a suggested pick, files the idea, its features and one small plan, then offers to build it. With no AI CLI installed it prints the prompt for the chat you are already in; off a terminal it drafts everything in one pass and ends with a `Next:` line. The setup summary now opens with it.

- One `work` queue run or full `promote` owns a checkout at a time: a second one stops at once and names the live run's pid, instead of racing it. `work <id>`, `promote <id>` and `--dry-run` still run beside it, and a lock left by a run that died is taken over. A task moved out of next/ while a run is going is now skipped (`↷ #N left the queue`) rather than launched on a missing file.

- `./sprint.sh proof <id> ["<cmd>" …]` runs a task's tests from the project root and writes its **Proof**: line for you: on a pass, one dated line last in `## Completed`, replacing any earlier one; on a failure, it removes the line, logs the command, exit code and last 20 output lines under `## Test log`, and exits with the command's code. With no command it runs the task's **Tests**; `--dry-run` shows what it would run and write.

- Each parallel `work` job now runs with `SPRINTBIAS_SLOT`, a number from 1 to `--jobs` that no other live job holds, shared by the job's worker, its proof run and its audit. Map it in your test setup (for example `TEST_ENV_NUMBER=$SPRINTBIAS_SLOT` for Rails, or a test-database name suffix) so parallel tasks stop breaking each other's test data. Sequential `work` and `promote`'s tests run with it unset; `promote`'s parallel breakers each get one.

- `plan check N` now prints a Shape block before the member table: how many members, the longest **Depends on** chain and the tasks in it, how many can run at once, a dependency loop if there is one, and which members share a file. A member too big for one session gets a flag line with its reason, such as `split, sweep: migration + rule change + UI + suite sweep (88 suites)`: `split` when it spans three or more of a migration, a rule change, a UI change and a test-suite update, or has more than 8 Done when items or 15 Touching paths; `sweep` when one item updates 10 or more existing suites. `plan start` prints the same flags as warnings and starts anyway. The block is advice only and changes no exit code.

### Changed

- With Claude Code, `SPRINTBIAS_ATTEMPT_TIMEOUT` now means seconds with no stream event before an attempt is stopped and resumed (default 1800, 0 = off). Before, it was seconds of wall clock per attempt, so a healthy worker running one long command (a full suite, a long build) was killed while its stream still sent heartbeats. GNU `timeout`/`gtimeout` is no longer needed, and its install warning is gone. Without a working `python3` (macOS's developer-tools stub counts as none), attempts run unwatched instead of failing.

- Every `./sprint.sh` command starts faster, and `promote`, `status` and `plan check` run faster on a big board: reading the config, a task's header fields and where a task file lives now happens inside the shell instead of starting `awk`, `grep`, `sed` and `find` each time (loading the shared helpers went from about 100 ms to 30 ms on macOS).

- A finished `work` task now goes through one landing path, in a fixed order: proof, checks, breaker, audit, excellence. Each step prints one line the same way (`✓ Checks: pass — 3 passed`, `⚠ Excellence: findings — BLOCKER …`, `· Breaker: skipped — off (--no-break or BREAK=off)`), writes its output to `docs/tmp/log-<step>-<task>-*.json`, and runs under `BREAK_TIMEOUT`: a step that hangs is stopped with everything it started, and one that crashes or ends without a verdict (a breaker CLI that exits with an error, an aborted audit, nothing to audit) reads skipped with the reason, so the task still lands and findings mean findings. The checks now run before the breaker, so the breaker attacks a change that already meets your rules.

- `work --drift`, `work --assist` and `work --verbose` are gone, along with the `MODEL_DRIFT` config key. The gate and the worker already check a task against the code before it is built; type `--fast` or `--steady` instead of picking from the menu; the full event detail is in `docs/tmp/log-work-<task>-*.json`.

- A `work` worker on a plan member no longer runs the project's full test suite when the task's Done when names it: `promote plan:N` runs that suite once at plan close, and the worker runs the task's **Tests** and targeted tests. A task in no plan still runs the full suite itself.

- Idea and feature files now use plain headings an owner reads without translating. An idea runs What it is, Who it's for, The problem today, What already exists, Ways we could do it, What we'll try first, and why, What could go wrong, First version / Later, Pieces to build, plus a **Sources:** line; it was eight phases (Spark, Landscape, The Bet, Stress Test…). A feature runs What it is, Who uses it, What they can do ("A customer can…"), How we'll know it works, Not in this version, Tasks, Notes; it was User Stories, Requirements, Acceptance Criteria, Implementation Tasks. The `newidea` and `newfeature` sessions, help and demos use the same words and keep every check. Existing files keep their old headings.

- `plan think` thinks product first: as Product Owner it asks whether the plan is well laid out, really solves the big problem, and takes the best ways to change the code; then, for each task, it asks whether the approach is the most elegant, the task the most efficient to build, its tests able to prove both, and the outcome more antifragile than before, and changes the task until each answer is yes. Its analysis records the answers, each with its evidence. It also removes notes the files already hold (order and parallelism notes `plan check` computes, logs of past passes); `chat plan` records order on each task's **Depends on** line instead of in notes. Plan think sketches its own solution to the big problem before judging the plan, and the script checks the analysis: a task with no reality check, no four answers, or a bare "yes" sends one follow-up pass to fill just those.
- `plan check`'s Overlap line lists only files two tasks both edit (**Touching:** or `### Files changed`), the files `work` holds apart; a file a task only reads no longer shows as a conflict. Plan think now writes each unstarted task's **Touching:** line, so those conflicts show before work starts and `work` runs tasks that share a file one at a time; a worker updates that line instead of adding a second one. Plan think treats **Depends on** as build order: it adds the edges a task needs and never drops a real one to shorten the plan's chain, since `work` schedules the rest.
- `plan think` writes each call once, in the file it governs (a task's call in its `## Notes`, a whole-plan call in the plan's `## Decided`), so the sign-off list shows each change once. It edits only what changed: a second pass over a sound plan leaves the files as they are, and it no longer writes `## Plan Think` notes into the plan and every task. It ends with the same short "What changes for people" list as `plan check` and `work`, then one `Next:` line.
- Sign-off screens (`plan check`, `promote plan:N`, the end of `work`) list each product call as one short line, `#12  <what changes>`, and leave its was/because in the task's ### Decided. A built task lists only the calls in its ### Decided, so a planned call the worker restated no longer shows twice, and the count matches the list.

- The manual and the `work`, `promote`, `plan` and `polish` help now tell a plan's flow as one story in four stages: build, audit, finish the plan, break pass. The glossary's **breaker** now means the agent that tries to break landed work, one per area in a plan's break pass at `promote plan:N`, your one sign-off.
- The breaker no longer slows every chain. `BREAK` now takes `plan` (the new default), `on` or `off`. Under `plan`, a task in a plan lands in review/ the moment it is proven, and its dependents start at once. A read-only code audit (`polish --code`, `MODEL_CODE_AUDIT`) then checks it in the background against its Done when and the policy rules. The audit changes only the task file, and each fail it finds becomes a fix task in the same plan (**Plan**: N, **Fixes**: <id>) that holds the task's own sign-off, never a dependent. The breaker runs once over the whole plan at `promote plan:N`, so `promote <id>` skips it for plan tasks. A task in no plan keeps the breaker after `work` and before `promote`. `BREAK=on` keeps the old per-task breaker, and `BREAK=off` or `--no-break` runs neither.

- Under `BREAK=plan`, `promote plan:N` now breaks the plan as a whole. It runs the full suite first; a red suite files fix tasks and no breaker runs. On a green suite it runs one breaker per area of the code the plan changed, over every proven member in review/ or done/ (a member already signed off alone with `promote <id>` included), up to the `--jobs` limit at once. Each breaker fixes what it can and reports the rest; each reported defect becomes a fix task in the plan, or a flaky-test bug when its test passes on rerun. The plan file gains a `## Break pass` section with one `**Breaker**: <area> · N cases · N fixed · N filed` line per area, rewritten on each run; a breaker that crashes or times out reads `not run` and sign-off goes on.

- The plan break pass at `promote plan:N` runs safely. It waits while a live `work` run still holds a member (a build or a background audit), naming the member, and runs nothing. When the breakers change code, the full suite runs once more before sign-off; a red run files fix tasks and stops, and you re-run `promote plan:N` once they land. On an unchanged tree a second `promote plan:N` reuses both the suite and the break pass, with no AI run (`--fresh` re-runs both), and `--dry-run` lists each area with its tasks and says whether the suite and the pass would run or be reused.
- A `work` worker that runs past half its context window no longer stalls the plan. It finishes the item in hand, proves what is built, files the open Done when items word for word as a follow-on task (**Parent** and **Depends on**: the original, the same **Plan**), and ends. The run prints `↳ #12 continued as #15`. In `work plan N` the follow-on joins the same run and starts once #12 lands, both one at a time and with `--jobs`; any other run leaves it in next/ for the next `work`.
- `work` now proves each finished task itself: when a worker writes `## Completed` but no **Proof**: line, the runner runs `./sprint.sh proof <id>` on the task's **Tests** inside the same job slot, so a pass lands the task proven. A task with `**Tests**: none`, or whose tests fail, still lands in review/ unproven, and the end-of-run recap prints one `#<id> in review, unproven → ./sprint.sh proof <id> "<cmd>"` line for it. A task sent back for rework drops its earlier pass's **Proof**: line when `work` starts it again, so it lands proven only when its new code passes. Worker, breaker and crew prompts and the task template now say to run `./sprint.sh proof <id> "<targeted test command>"` instead of spelling out the line's format.
- Landing a task in review/ tidies its file: a second `## Completed` merges into the first, and a `##` section caught inside `## Completed` (such as a `## Test log` above `### Files changed`) moves after it, with one `Repaired:` line per fix. `./sprint.sh validate` reports the same issue on a review/ task, and `validate --fix` repairs it.
- A test that fails and then passes on a rerun no longer costs the work its pass. `./sprint.sh proof` and the full suite at `promote plan:N` rerun a failure up to `PROOF_RERUNS` more times (config, default 2, 0 = off); a pass on a rerun keeps the proof as `pass (flaky: N of M runs failed)`, or goes on with sign-off, and files one `Flaky test: <cmd>` bug, which later flakes of the same command note instead of duplicating.
- `plan think` splits oversized tasks and moves suite sweeps into their own task. It reads the plan's Shape block from `plan check`, splits each unstarted member flagged `split` into tasks that each fit one worker session, wired with **Depends on**, moves each `sweep` into its own task after the change, and lists each split as a `- Decided:` line. Members that share files keep their order to `work`, with no added waves.
- A **Proof**: line still counts when a note follows `pass` (`pass (90)`, `pass, 90 tests`, `**pass**`, `pass. Re-ran after the fix.`) or when a heading such as `## Test log` sits between `## Completed` and the line. A task like that used to read "in review, unproven" while its tests passed, and its dependents waited. A line that ends in `pass` counts as before, whatever separates its fields. `status <id>`, `plan check`, `work` and `promote` now all read the line the same way, and the breaker is told to keep the line in its format and put its notes on its **Breaker**: line.
- Every Claude Code session SprintBias starts now hears when to hand off, not only crew. Once a `work`, `chat`, `plan think` or `polish` session passes its handoff mark, it gets one note saying where to write its handoff (the task's `## Notes`, a `Context from chat` note, or the plan file) and the command that starts the fresh session. Grok Build and emit mode keep judging their own window; `CREW_HANDOFF_TOKENS=0` turns it off.

- `work` now starts the ready task with the most tasks waiting on it first (then the one touching more files, then the lowest number), so a long chain no longer waits behind small independent tasks. `work --dry-run` lists that order with each task's chain.
- A `work` or `loop` run now notices a `doing/` task that stalled while it runs (no live run holds it, no stamp, unchanged for a while) and resumes it once, with one `↻ #N stalled … — resuming` line. One that stalls again is stamped failed ("stalled twice") and named in the summary; one a crew member claims is named and left to the crew. The wait is the new `STALL_MIN` config key, 15 minutes (read through an inline comment, quotes or Windows line endings), and plan check now calls a claim stalled after those 15 minutes instead of an hour.
- The handoff mark now follows the session's real context window: half of it, so a 1M-window model such as `opus` (or any id ending in `[1m]`) hands off at 500000 tokens instead of 100000, and a 200k or unknown model stays at 100000. `CREW_HANDOFF_TOKENS` now ships empty; a number you set still pins the mark and 0 still turns it off. Updating turns the old shipped `CREW_HANDOFF_TOKENS=100000` (also with Windows line endings) into the empty default and keeps any other value. The handoff note names the mark it used and whether it came from the window or `CREW_HANDOFF_TOKENS`.

### Fixed

- `sh ./sprint.sh …` now works. On macOS `sh` is bash in POSIX mode, which slipped past the launcher's bash check and then failed with `syntax error near unexpected token '<'`. Started from `sh`, `dash`, `zsh` or POSIX-mode bash, the launcher now runs itself again under bash, and says how to run it only when no bash is on PATH.

- A `work --excellence` judge that crashes or reaches no verdict now reads `skipped` with its reason, and is no longer counted as an excellence blocker in the run summary.
- `./sprint.sh loop` with a flag `work` does not take (such as the retired `--drift`) now stops at once with work's message and exit 1, instead of reporting that no task was ready.
- A command that shows progress dots while capturing an AI call (gate reports, dependency audits, the stream a `work` or `plan think` step pipes to its log) no longer waits up to one dot interval after the call ends, and the dot ticker can no longer hold that output open.
- A timed-out verdict, gate report, triage glean, audit tool or policy check now stops everything it started, not only its first process, so a slow AI call no longer leaves helpers running after it times out.
- Nothing a `work` session starts in the background outlives it any more, however the session ends (it finishes, crashes or you press Ctrl-C), in each parallel slot and in the breaker too. Before, a test suite a worker ran with `nohup … &` could keep running long after the run, competing with the next one. On macOS a leftover of one of Apple's own programs (`/bin/bash`, `sleep`) is caught only while the program that started it is still running. Ctrl-C now also stops a sequential `work` at once instead of when the session finishes.
- A `work` session that crashes, hits its time limit or is stopped after the worker wrote `## Completed` now lands the task in review/ and counts it as completed, with one `## Outcome` note (**Result**: review) saying how the session ended. Before, it read "failed" and pointed you at `work N`, which redid finished work. `work` first runs the task's **Tests**. If they fail, the task stays in doing/ marked failed, the note names the failing command, and the queue stops at `./sprint.sh work N`.
- A `### Rules checked` fail line now takes its fix id only from `→ #N` or a `#N` right after the verdict. A `#N` mentioned inside the note (an example id) no longer holds the task, or its plan's sign-off, on a fix task that doesn't exist.

- A task claimed by moving its file into `doing/` now counts as just touched, though `mv` and `git mv` keep the file's old modified time. A running `work` no longer resumes your fresh claim as stalled, and `plan check` and `status <id>` no longer call it stalled or days old.
- A failure log under `## Test log` no longer lands inside a fenced example in a task that quotes the heading; it goes to the real section, as every reader sees it.
- A failed test logged on a task whose `## Test log` sits below `## Completed` now goes into that log; it used to open a second `## Test log` above `## Completed`.
- `CREW_HANDOFF_TOKENS` now reads through an inline comment, quotes or Windows line endings, so `CREW_HANDOFF_TOKENS=0  # off` turns the handoff count off instead of falling back to the default mark; and a per-run `SPRINTBIAS_CLI=grok` no longer hands Claude Code's hook flag to Grok.
- A **Tests** field such as `scripts/pytest.sh tests/test_api.py` keeps the test file as the script's argument even when `tests/` is a `TEST_ROOTS` folder; it used to run as a second check. A path ending a sentence (`Run docs/tests/a.sh.`), a nested `(note (#12))` and `none (manual check)` now read as you meant. When `promote` sends a task back, its Rework item quotes that check's own output and arguments, even when two roots hold scripts with the same name.
- Adding a task to an older plan that has no `## Member tasks` heading keeps the members it already lists; it used to add the heading and drop them all. A fix task filed against a member now lands under that member's line in `## Member tasks`, not under a note above the section that names the same task.

## 0.0.154 — 2026-11-16

### Added

- A plan that reads review now says how to close it. `plan check N` lists the steps that are yours (run the human test, do your person-only tasks, read the calls that change the product), and `status` marks the plan `(ready to close)`. `promote plan:N` asks **Is plan N ready to close?** with the same steps, and one `y` moves every member to `done/` and retires the plan into `docs/history/`, so a separate `plan done` is no longer needed.
- A person-only task can carry `**Safety hold**: <why>` when building past it first would risk security or safety (live secrets, production data, real money, real users). Only these hold the tasks that depend on them.

### Changed

- The sprint no longer stops to wait for a person. A person-only task (`**Owner**: human`) no longer holds the tasks that depend on them: they build against a placeholder and finish, and you do your step when the plan closes. The gate no longer moves a task to `blocked/` because it needs access only you have. The agent builds it against a placeholder (env var, config key, stub) and files your step as a person-only task. `chat plan`, `plan think` and the crew orcha are told to plan the same way.

## 0.0.153 — 2026-11-15

### Added

- Audits report rule by rule: the breaker and `polish --code` write a `### Rules checked` section with a verdict and a `file:line` per policy rule the change touches, a `fail → #N` line keeps the task out of `done/` until #N lands, and a decision that goes against a rule comes back as a `- Consequence:` that names the rule.
- Three short policy guides ship with the framework, how we build, test and audit (`docs/sprintbias/guides/build.md`, `test.md`, `audit.md`). The project map gains a `## Policy` section naming the project's own docs, and each prompt points at its phase's guides instead of carrying the rules; an old `**Invariants:**` line is read as Build until the next `profile`.
- A call that changes a word people read, a stored or public name, or what a person can do is now recorded as a `- Consequence: X, was Y, because Z` line, and `plan think`, `work` and the crew's plan close list those lines first in their end report.
- A rule in a policy doc can carry a `Check:` line naming a fast command. `work` runs the checks as each task lands, gives the worker up to two repair rounds, then files one `Fix check: <rule>` task and marks the task `**Checks:** failing — #N`; `promote` runs them once before any Tests and holds everything while one fails.
- `profile check` (run before `work` and `plan start`) now flags paths in crew files and the map's Policy docs that lead nowhere, naming each dead path and the file that cites it.
- The audit guide gains a Hard stops section: list the hooks and git hooks that block risky actions and test each change against them, and on Grok Build trust the project folder so its hooks run. A new test fails any harness flag or setting that would make an agent skip a project's hooks.
- `profile check` prints one rule coverage line, `▸ Rules: 12 · 7 checked · 3 attacked · 2 judged`, for the rules in the project's policy docs. When a map first gains `## Policy`, `profile` and `chat` offer one `newtask` to audit the existing code against the new rules, and a judged rule that fails in a second task gets one task to write its check.

- `promote plan:N --test-later` closes a plan now and keeps its human test for later, for checks that need the product live with real users. The test leaves the plan, gains the plan's new checks on later refreshes without a second test being made, and closes on its own with `promote --accept <id>`, which files each `- fail:` line as a fix task first.
- A `TEST_ROOTS` config setting names more folders a **Tests** script may live in besides `docs/tests/`, such as `scripts/` or `ios/scripts/`.

### Changed

- Work, gate, crew and breaker prompts are about 30% shorter: each says what to produce, and the judgment behind it (grounding, keeping docs in step, the test loop, edge cases) lives once in `guides/build.md` and `guides/test.md`, which the prompts point at. The breaker attacks the `Break:` lines of the rules a change touches first; a breaker that ends without its `**Breaker**:` line gets a "not run" line, and a gate that leaves `## Grounding` short is resumed once, then warns.
- **Tests** is read as whole entries split on commas or semicolons: a leading `bash`, backticks and `(notes)` are ignored, words after a script are its arguments, and a field that names no script waits for your `promote --accept` instead of failing. `validate` no longer asks for `chmod +x` on a `.sh` file, since `promote` runs it with bash.
- A check reworded in a member task now replaces its old line in the human test on the next refresh, instead of adding a second copy. A line you edited in the human test yourself is kept.
- `plan think` now shapes a plan by the five steps in `docs/sprintbias/guides/build.md` (question, delete, simplify, speed up, automate) instead of three lenses, and ends with a Deleted list of what it removed and why. In a chat, a correction you say holds for good becomes one rule line in the project's build, test or audit doc.

### Fixed

- `newtask "Write the check for rule: <rule>"` files once per rule: when an open task already covers the rule, it names that task instead of making another, so breakers running in parallel no longer file duplicates.
- A fenced example of `## Grounding` in a task's notes no longer counts as the task's grounding or its conflicts, and `./sprint.sh edges` counts a breaker that wrote no line among its "not run" tasks by that name.
- `profile check` reads a map path that points at a section, such as `CLAUDE.md#rules`, as the file itself: it no longer reports the file missing, and a change to that file now marks the map out of date.
- A case under a task's `### Edges found` that wraps onto indented lines now reaches the project map's `## Known edges` whole, not cut off after its first line.
- `plan think` starts each run with a fresh analysis file, so an earlier run's file can no longer mark a stopped run complete or print its old Deleted list.
- When the gate fills a missing `## Grounding` on its one follow-up run, it now asks only for those lines and keeps the review's verdict: the task keeps one `**Status:**` stamp that matches where it is filed, and a question that run adds without an answer still keeps the task out of `next/`.
- A task whose last `## Questions` quotes the `**Status:**` stamp in a sentence keeps its real stamp when the gate rewrites it: only a stamp alone on its line counts, and the quoting sentence stays as written.
- A plan's members are read only from its `## Member tasks` section, so a note, decision or crew line that starts with `- #N` no longer makes N a member.
- `validate` no longer reports a README.md or INDEX.md in a task folder as an invalid task, and every command now skips those files. A misnamed task such as `foo.md` still fails. A prose **Tests** field gets one warning instead of one per word.
- A line that opens with a backtick run and quotes a fence inside backticks now reads as text, as in CommonMark, so it no longer hides a task's proof line or a policy doc's rules from every command. A fence now closes only on a run of its own character at least as long, so a ``` block inside a sent-back report (even one cut off unclosed) stays inside the report.
- `crew up plan:N` starts each member on that plan, and a member with no task routed yet takes only an unclaimed task whose prerequisites have landed, so no member starts early work or work from another plan.

## 0.0.152 — 2026-11-12

### Added
- `./sprint.sh shell install --statusline` adds a status line to Claude Code and Grok Build windows: session name, machine, `ctx:N%` (yellow from 40%, red from 50%, the handoff mark), session cost, and `done <time>` when the AI last finished a reply, so a swarm of windows reads at a glance. It asks first, backs up each settings file, keeps your other settings and hooks, keeps a status line you already have unless you say to replace it, and `shell remove` puts everything back. Works on macOS and Linux with no network and without `jq`.
- A fresh `setup.sh` asks `Include useful status details with AI? [Y/n]` when it finds Claude Code or Grok Build on the machine and the status line is not set up yet; Enter adds it. It keeps a status line you already have, skips the question when no one is at the terminal, and `./sprint.sh shell install --statusline` adds or replaces it later.
- A fresh `setup.sh` ends by offering to start `./sprint.sh profile`: `Map this project now?` when there is code, or `Set up your project's environment now?` in a new project. In a new project, `profile` asks what you are building, proposes a common stack, tools, and commands, and records what you settle in `docs/project.md`.
- Updating with `setup.sh` lists new features this machine does not have yet (now: the AI status line) with `[Enter] add new features   [d] done`.
- `./sprint.sh status <id>` explains one task: its folder and what that means, its plan (`Plan: 12 (also in 15)` or none), what it depends on and what waits on it, with each one's folder, its proof or its Tests, the same blocked cause `plan check` prints or why it is not landed yet, and the one next command. `007` and `#7` both name task 7. An unknown id says `No task N.` and points at `plan check N` when a plan has that id. Before, `status 413` and `status foo` printed the whole project status.
- `plan check N` now says why each member is not landed, read from its files, with the command that clears it: the open question, a placeholder Done when, the prerequisite it waits on (and that one's folder), the Rework reason it was sent back with, the Outcome stamp its last run left, a run that has it now, or the fix a held member waits on. Above them, a Blocked section prints each cause that makes the plan read blocked, one line each with its command: a run that ended `failed`, a `doing/` claim no run or session holds with no stamp and no change for an hour, a member sent back twice or more, a member in `blocked/` (other than a budget stop), a member with no task file, a `review/` member with no proof. It changes no file and calls no AI.

### Changed
- `setup.sh` ends with two pointers instead of a command list: read `GETSTARTED.md`, and type `./sprint.sh` and press Enter to see every command.
- The project map moved to `docs/project.md`, beside the project's own work: `docs/sprintbias/` now holds only the framework. Re-running `setup.sh` moves an existing `docs/sprintbias/project.md` there (with `git mv` when it is tracked) and keeps its content; when both exist it keeps `docs/project.md` and says so.
- Person-only checks (`## Signoff (human)`) now name the exact command to type, screen to open or button to press, so the plan's human test reads as steps a person can follow without opening the code.
- The task-writing guide says where go-live steps go: the steps (set the secrets, roll out the release) in the person-only task, which never joins the human test, and the check that the live thing works under `## Signoff (human)` of the agent task that built it.
- `cleanup` stops with an error before touching any file when given a flag other than `--force` (such as the retired `--all` or `--delete`), instead of ignoring it.
- The breaker (after `work`, in `polish --break`, and at `promote` sign-off) now gets 50 turns and 40 minutes by default (`BREAK_MAX_TURNS=50`, `BREAK_TIMEOUT=2400`), up from 25 turns and 15 minutes, so it finishes on a normal task instead of stopping partway. Both stay settable in config, `config.local` or the environment (`BREAK_TIMEOUT=0` is no limit); a malformed value falls back to the default. At sign-off `BREAK_TIMEOUT=0` no longer stops each breaker the moment it starts.
- The manual (`DOCUMENTATION.md`) is a quarter shorter (about 3,900 words, from 5,233): each rule is stated once as the path to take, and detail moved to the help page that owns it (`help loop`, `help crew`, `help fast`, `help promote`, `help profile`). It now names `gh` as needed for `sync --all`, `python3` as needed for `agents`, the demos (`learn <demo>`, `<cmd> --demo`) and `status --edges`, and `tmux` as a suggestion.
- `plan check` no longer prints the `Plan file: **Status:**` line or the "stays DRAFT because" note; `Plan state` says where the plan stands. It now exits 3 when a plan reads blocked (a failed run, a stalled claim, a task sent back twice or more, a task in `blocked/` other than a budget stop, a missing task file, or a `review/` task with no proof), so a script running it under `set -e` should read 3 as a finding.
- `crew up plan:N` no longer stops without tmux. It warns, suggests tmux, and runs the orcha in this terminal, which runs every member as a subagent; inside an AI session the agent takes the orcha's rules. An orcha with no terminal (a background run) now hands off to a fresh orcha too.
- Every agent session now hands off at half its context window, not only crew sessions: `work`, `chat`, `plan think`, `polish` and the rest stop at a safe point, write what is done, the next step, the open calls and the files to read where the next session looks first, start that session or give its exact command, and help it take over before ending.
- `status` and bare `plan check` print the same one line per plan, `plan N  <word>  <title>  (note)`, in the folder words: `backlog` (`(draft)` while the plan is still being written), `next`, `doing` (`(2 of 5 open, running)` while a run or session holds a member, else `paused`), `blocked` (the note names the first cause), `review` and `done`. `status` no longer lists every member of every plan or a `next:` line per plan; its closing Next is the one step, and `plan check <id>` is the drill-down. Bare `plan check` ends with the next command for the plan most in need: blocked first, then a paused plan, one in review, one ready to work, one to start. `plan check <id>`'s `Plan state`, `promote plan:N` ("Plan 5 reads review"), the manual, help and demos use the same words, and a plan's `**Status:**` line is described only as plan start's record. A task stopped by its budget cap sits in `blocked/`, and its plan reads `doing (… paused)`, not blocked.
- A crew orcha started with no plan now takes the plan that reads blocked or doing, else next.
- Workers no longer stall a plan over a test that leans on the local machine. The test loop now calls a test that depends on the local `.env`, keys, network, clock or machine state a wrong test: the worker makes it set up what it needs, or skip when that is missing, and lands with a clean proof line. An explained failure is fixed in the same task, even when that task's change did not cause it. A proof line ends in `pass` with nothing after it, so `pass (except …)` no longer quietly holds back every dependent.

### Fixed
- `promote plan:N` no longer blames a full-suite failure that matches no member's files on the plan's last member. It files one fix task on the plan instead (`Fix plan N: full suite failed at sign-off`, `Fixes: none`, nothing held, `Tests` naming the failing scripts), says the failure matches no member's work, and a re-run lists that fix as open without filing a second one. If that fix lands and the suite is still red with nothing else matched, the next fix goes back to it rather than opening a second unattributed one, and a `./docs/tests/…` suite path names its script in `Tests`.
- `./sprint.sh crew` no longer prints `holds nothing` under an orcha's `orchestrates plan N` line; an orcha on a plan holds that plan. The `learn` crew demos show the same.
- `cleanup` exits 1 and says how many files were left when a stale file cannot be deleted, instead of reporting success. File names with spaces, newlines or glob characters are listed and deleted exactly.
- `cleanup --demo` now shows the real flow (list, y/N, `--force` for scripts) instead of the retired `--delete` and `--all` flags and a "dry run" that cleanup no longer has.
- `plan check` names an oversized plan id as you typed it, and an id too large for the shell can no longer open another plan's or task's work: plan listings, `status`, the chat plan picker, `history` and `crew` read such ids as written.
- `./sprint.sh` works from any folder of the project (`../../sprint.sh status` in `docs/plans/`); it used to read the folder you were in and find no tasks or plans.
- A crew orcha handing off inside tmux no longer leaves the plan with no orcha: a new orcha that does not come online within 5 minutes (`CREW_HANDOFF_ONLINE`) is closed and the orcha restarts in place; a window that fails to open no longer renames the old one; a bad `CREW_HANDOFF_POLL` or `CREW_HANDOFF_GRACE` value no longer fires a handoff at once; the new orcha keeps every `SPRINTBIAS_*` and `CREW_*` setting (fast mode included); and `CREW_HANDOFF_OVERLAP` in the config file now takes effect.
- `work plan N` leaves a `doing/` task that a live crew session is working, as it already did for a live work run, and `status` and `plan check <id>` no longer tell you to `work plan N` when all of a plan's open work is held that way; `plan check <id>` points at `./sprint.sh agents` instead. A session file a crashed session left behind no longer counts as live once its process id belongs to a newer process, so its stalled task reads `blocked`, as `./sprint.sh agents` already judged it.
- `plan check` no longer tells you to run a plan's human test once that test is already signed off in `done/`.
- `plan check` and `status` read odd files the same way. Plans list in id order (2 before 10). A `notes.md` in `docs/plans/` is no longer shown as a plan. Two plan files with one id both show, with one warning naming them. Plan and task files saved with Windows (CRLF) line endings read cleanly, and `**Depends on**: 5, 6` keeps both ids. `#007` names task 7. A plan that lists a missing task never reads as ready to start, and "(1 missing)" now shows in every state. A `README.md` or `3.md` in a task folder no longer counts as work, shows in status, or joins a plan through `newplan "<name>" backlog`. `plan start`, `plan done` and the other one-plan commands warn on a duplicated id and name the file they use. With no plans, `plan check` says "No plans yet." and exits 0.
- `plan check` and `status` no longer slow down as a project grows: they read the task folders once per run, so a 30-plan, 600-task project answers in about a second instead of minutes. A task moved to another folder while they run no longer reads as "no task file".
- A task file holding a character that is not UTF-8 (a Latin-1 `é` pasted into a title) no longer makes a proven task read unproven, hides later `review/` tasks from `status`, or drops a plan's open fix from its count.

## 0.0.151 — 2026-11-09

### Changed
- Crew sessions now hand off at half their context window (half still free) instead of a quarter, well before auto-compaction can drop nuance; `CREW_HANDOFF_TOKENS` keeps its 100000 default, now framed as half of the ~200k where Claude Code auto-compacts at the earliest. The predecessor ends only once its successor is working. On Claude Code inside tmux (the `crew up` path), the outgoing orcha sets `**Handoff:** ready` and keeps its subagents running, crew opens the fresh orcha in a new window, the fresh orcha sets `online` and messages its read-back, and the outgoing orcha answers, fixes its notes, and sets `**Handoff:** done` to end (`CREW_HANDOFF_OVERLAP`, 1800 seconds, caps the wait). In a plain terminal the in-place restart stays. Before the orcha restarts a subagent that returned `Handoff: #id`, it checks the task's `## Notes` and asks the returned subagent to fill any gap.

## 0.0.150 — 2026-10-29

### Added
- `polish --code` keeps later decisions: its fixer sees each later task that changed the same files, with that task's `- Decided:` lines, and never edits code back toward an older task's text. The `polish` sweep reads the same later-task record, so uncommitted work counts too.
- `polish` checks first that a task is still current: its plan still lists it, and no later work rewrote its code or reversed its decisions. Work that later work replaced ends `OVERWRITTEN`: the task gets an `**Overwritten**:` line and stays in `review/`, and `promote` closes it to `done/` without running its Tests.
- `chat backlog` (and `chat next`, `chat blocked`) has an `[p] Add to plan` key: it lists the open plans one per line and files the task into the one you pick, or into a new plan you name. The task stays in its folder, a task already in a plan is refused, and nothing is started. After `[d]` the sweep offers `[p]` again. The end summary lists each plan you touched with its task count and the next command to run (`plan think N`, then `crew up plan:N` when your crew has an orcha, else `plan start N`; `plan start N` for a plan already started).

### Changed
- `promote` sends a task whose Tests fail back to `next/` with a `## Rework` item naming each failing test and the lines that show the failure, so `work` fixes it; the result line reads "sent back to work" and the next command is `./sprint.sh work`. A breaker failure goes back the same way.
- Every `polish` verdict now leaves the task where someone acts on it. A defect becomes a Rework item and the task goes back to `next/`. A task that cannot be worked as written gets the question that redefines it under `## Questions`, stamped BLOCKED, and moves to `blocked/`. A judge that never reached a verdict leaves a `**Repolish**:` line naming why and the command to re-run, raising the turn cap when it ran out of turns. The end summary lists each one. Judges now run tests in the foreground.
- `./sprint.sh work N` now works N's unfinished prerequisites first: it follows the **Depends on** chain, gates backlog/ prerequisites into next/, and runs the chain in order with N last. It holds only when a prerequisite needs you (review/ without proof, blocked/, person-only, or a dependency cycle). `work N --dry-run` shows the chain.
- `chat backlog` (and `chat next`, `chat blocked`) now shows each task as a card: when it was created and how many days ago, a code alignment score out of 10, RELEVANT or OUTDATED, what it solves, what landing it would change, and WORKABLE or NEEDS UPDATE with the one thing to change. One key is marked `(suggested)`. The next card loads in the background while you read, so after the first card you no longer wait on each one.
- `work` and `loop` now decide where a finished task goes from how its run actually ended, not just the exit code. `blocked/` holds only tasks that cannot go on without you: a worker that wrote **Result**: blocked, or a run that spent its `BUDGET_WORK` cap (stamped `budget`, never re-run). A crash, a CLI that never started or a turn cap stays in `doing/` stamped `failed`; a run that ended without `## Completed` is resumed once with a nudge to finish, then stays in `doing/` stamped `incomplete`. Every `work` run first resumes the tasks left in `doing/` when the run that left them is over, and leaves alone a task another `work` run still has; `work <id>` resumes such a task without `--force`. `loop` no longer moves `doing/` tasks to `next/` or `blocked/`: a task that stops short twice in one loop run stays in `doing/` with its resume command and log, and a second crash stops the loop. A spent budget is no longer retried.
- When an excellence audit (`polish`, `plan polish`) files more than 2 tasks straight into `next/`, it now says so: `polish` prints a warning naming the count and the cap, and `plan polish` adds one line under its `▸ Done:` summary naming how many members went over and their task ids. The tasks still land and the exit code is unchanged.
- The manual's **Test loop** and `./sprint.sh help work` now state the loop every worker follows as six steps in order (build, test, adjust, resolve, fix, submit), the same wording the worker and crew prompts carry.
- `./sprint.sh crew` with no members now says `crew setup` builds the crew from the project, matching what the session does (it no longer says setup proposes a crew). Its usage line and the crew template's hint say the same, and `crew setup` writes its `- Decided:` calls into the orcha's file under `## Decided` after `crew add` creates it, so the orcha's filled-in sections are kept.

### Fixed
- `plan check` no longer says a plan waits on a held member's fix when the real hold is a member with no task file, or a plan with only its human test; it names that hold and the next command.
- A hand-written `**Fixes:** #N` (colon inside the bold), and other `**Field:**` spellings, now read the same as `**Fixes**: #N`, so the fix task holds its plan out of LANDED.
- `work` prompts, the retry nudge, `help work`, `help loop` and the manual no longer tell a worker to stop on a task that "needs a person's decision". A worker decides, records the call and finishes; it writes a blocked Outcome only when the task cannot start (no reasonable reading, or access only you hold).
- `work --drift`: a task the drift check sends to `blocked/` as outdated now shows in the closing "Needs your attention" recap, and the run's `Next:` line points at `chat <id>`.
- The manual (DOCUMENTATION.md) again says agents run with no spending cap by default, how to set one with `BUDGET_WORK=5.00` (and `BUDGET_AUDIT`, `BUDGET_BREAK`) in `config` or `config.local` (Claude Code only), and that `work --max` clears it for one run.
- `cleanup` with no one to answer its `[y/N]` prompt (closed stdin) now prints "Aborted." and exits 0 instead of failing with exit 1. It still deletes nothing.
- `cleanup` accepts a piped answer with no trailing newline (`printf y | ./sprint.sh cleanup`) instead of aborting.
- `plan polish` no longer stops partway through a plan when a member's audit says FILED but files nothing; it judges the rest of the members and prints its `▸ Done:` summary.
- When `polish --code` aborts, its `## Audit (aborted …)` note and the ABORTED report now name the aborted step's log and the salvage verifier's log on `Log:` lines, and list every patch banked during the run, so a verifier abort after a fixer no longer drops the fixer's patch.
- The docs tracker (*Bring project docs in step with landed work*) gets only a task's `### Doc follow-ups` list. The list now ends at the first unindented line that is not a bullet, so `**Breaker**:` bullets such as `- Fixed:` and `- Held up:` are no longer filed as doc gaps, and a task file with Windows (CRLF) line endings no longer puts a carriage return into the tracker line. Follow-ups written as `* ` or `+ ` bullets are filed too, and one that starts with "None" (such as "Nonexistent …") is no longer dropped.

## 0.0.149 — 2026-10-25

### Added
- Person-only tasks: a task with `**Owner**: human` that is not a plan's human test is work only you can do (a store listing, a production switch, an approval). `work` in every mode, `loop` and crew leave it in place and list it at the end as yours; `status` shows it on its own line; `./sprint.sh promote --accept <id>` closes it from backlog/, next/ or review/. The gate marks such a task `**Owner**: human` and keeps it out of next/. `work --dry-run` lists what a run would work and what it leaves for you.
- `./sprint.sh crew up plan:N` starts a plan's crew in one command: the orcha first, then each member its `Active:` line names, one tmux window each. Run it again to start members added later or restart ones whose session ended; a second project running the same plan number gets its own session; without tmux it prints the commands.
- The orcha can run a stretch of plan tasks that need no particular member through `./sprint.sh work --parallel plan:N` instead of starting subagents one by one, trading each member's specialist context for speed.
- The manual has a short list of the words it uses, and says what to do when `project.md` or `docs/history/` doesn't exist yet.
- `crew setup` on a project with no project map builds the map first, with the same scan, format and `**Checked:**` stamp `profile` uses, then points every member's Reads first at the document its **Invariants:** line names. An existing map is read as it is; an empty file counts as none.
- On Claude Code, crew watches each subagent's context too: a subagent past `CREW_HANDOFF_TOKENS` saves its state in the task file and returns `Handoff: #id`, and the orcha starts a fresh one on the same task.

### Changed
- A plan's human test reads as one walkthrough: a Before you start paragraph, then numbered steps, one per task in dependency order, with the plan's own checks last. Refreshing it never moves or rewords a line; a new check lands beside its task's checks, or under a final New since the last pass step. At plan close the orcha arranges it in the order a person meets each step.
- The manual, help pages and AI guides are shorter and hold for any project, with no references to SprintBias's own maintainer docs, history or task numbers.
- The GitHub pull-request and issue templates match the current workflow: Done when, current folder meanings, and no hand-editing of `DOC_STATE.md`.
- The maintainer-only `docs/sprintbias/tests/learn-sandbox.sh` no longer installs; re-running setup removes it.
- A bare number is always a task: `work 5` works task 5; plans are `work plan 5` or `promote plan:5`. With no task 5 but a plan 5, the command stops and suggests the plan form. Same for promote, polish and crew.
- `work --parallel` starts the next task the moment one finishes (about 4× faster on short tasks) and says once when a task waits on a shared file.
- `work`, `loop`, `promote`, `crew`, `status` and `plan check` end with one result line and then `Next: ./sprint.sh …`.
- `status` says what each folder means, gives the command for each blocked, in-progress and review item, and adds a `next:` line per plan.
- `plan check` shows the plan file's stored **Status:** and explains why it can read DRAFT while the plan has landed.
- The manual defines plan states, the sprint walk and lane, states the two routes into next/ in one sentence, and describes `loop` refill correctly.
- `loop --parallel`, `--fast` and `--jobs N` now run each pass as a parallel batch instead of one task at a time. With `--hours`, a batch is capped at twice the job count so the time limit is checked often.
- `loop` no longer pauses 10 seconds between tasks; `--cooldown N` adds a pause back.
- The pointer `setup.sh` writes into your `CLAUDE.md` / `AGENTS.md` now says SprintBias manages the project's work and that the manual covers tasks and `./sprint.sh`, instead of calling the manual the source of truth for the whole project. Re-running setup updates an existing pointer in place.
- The crew's coordinating member is now the orchestrator, "orcha" for short (`crew add <name> "<role>" --orcha`, `**Orcha**: yes`); `--lead` and `**Lead**: yes` still work.
- The orcha decides and records `- Decided:` lines like every agent, in every mode, and asks you only goal questions.
- Work that fits no lane goes to the member whose lane is closest; the orcha widens that member's May touch. A new member is added only for a new kind of work or a new power.
- Crew sessions on Claude Code now hand off when their context really passes `CREW_HANDOFF_TOKENS` (100000 by default): crew counts each session's own tokens and tells it once, with the session's quarter-of-the-window estimate as a backstop. `CREW_HANDOFF_TOKENS=0` turns the count off. The counters stop when `crew` exits, is killed or gets Ctrl-C.
- A crew member out of context mid-task writes what the next worker needs in the task's `## Notes` and keeps its claim.
- The orcha keeps its progress and handoff notes in the plan file's `## Crew` section, so they are saved with the plan and survive cleanup, and marks a handoff with `**Handoff:** ready` there. An orcha that finds an old `docs/tmp/plan-N-progress.md` folds it into the plan and deletes it.
- The orcha's startup prompt is about a quarter shorter, and no session is sent off to read the manual's Crew section. Subagents fetch their member rules with `SPRINTBIAS_MODE=emit ./sprint.sh crew <member> <id>`, so none starts a nested AI session.
- The orcha's member file may add or edit crew members, and builds product code only in fast mode.
- In fast mode, `chat plan` builds and starts the plan (no separate "lead" role).
- Calls an agent makes are recorded as `- Decided:` bullets: a question the AI answers with its own suggestion goes in the task's Notes, and calls made while working go under `### Decided` in `## Completed`. `### Assumptions` holds only what a person must confirm, so it no longer floods the human test. All of them show in the end-of-run list of calls.
- The task template shows the `**Touching:**` line, the `**Proof**` line and `### Decided`.
- The manual says plainly who does what: agents may run `promote <id>`; `promote --accept`, the `promote plan:N` approval, commit, push and release stay yours.
- Bug triage's DECIDE tasks carry a suggested answer, so they never stall work.

### Fixed
- `./sprint.sh model set break <model>` now works, and the unused `sprint` model role (`MODEL_SPRINT`) is gone.
- The `shell` prompt keeps working when your `.zshrc` sets options such as `nounset`,
  `ksh_arrays` or `warn_create_global`. A `SPRINTBIAS_SLOW` that is not a whole number
  falls back to 3 seconds instead of printing an error (bash) or a timer after every
  command (zsh). The bash window title shows `~` only inside your home folder, and the
  date reads `Oct 4`, not `Oct 04`.
- A parallel `work` run keeps launching and landing tasks while one task's breaker or audits run. That task's dependents wait until both its worker and its breaker finish, even when the worker moved its own task to review/ early.
- A breaker that runs past BREAK_TIMEOUT is stopped. The task lands as the worker left it, with a note to re-run the breaker, and no longer holds a slot or its dependents.
- A parallel `work` run no longer starts two tasks whose `**Touching:**` lines name the same file (a bare `work.sh` matches any path ending in it, `help/chat.md` matches `docs/sprintbias/help/chat.md`, and an absolute path matches its repo-relative form); the later one starts when the first lands. References are reads and hold nothing apart, and prose like "N/A" or "and/or" holds nothing apart either. Files every task appends to (`CHANGELOG.md` by default, `PARALLEL_SHARED_FILES` in config) stay shared.
- Parallel `work` reads Touching lists saved with Windows line endings, spaced or unclosed braces, bulleted or plain labels, and lists under the label; it reads names like Makefile, Dockerfile, .env and non-ASCII paths, and ignores examples in code blocks.
- `loop` no longer files a crashed task in blocked/: it retries it once, and on a second crash leaves it in doing/ with a resume command and stops. The status line counts crashes separately from failed tasks.
- `loop` no longer stops with "No progress" when a worker deletes its task or moves it to done/ or backlog/; it counts that task and goes on.
- The help pages no longer point at guides and tools (`ship.sh`, `running-tests.md`, `provider-reality.md`) that installed projects don't have.
- The Cursor, Windsurf and Copilot pointer files use the same wording as the `CLAUDE.md` pointer.
- `promote` states one hold rule: a task closes once every prerequisite has landed (review/ with proof, or done/); the help page and output say the same.
- A task whose **Held**: line names itself, or two tasks held on each other, no longer freezes `work`, `status` or `promote`; a date written on a **Held**: line is no longer read as a fix id; and a proof line written as `**Proof:**`, as a bullet, or ending in `PASS` or `pass.` now counts, while one inside a code block does not.
- `crew add` keeps backslashes in a role literally, keeps every word of an unquoted role, takes `--orcha` before or after the name, and fails on a mistyped flag instead of adding a plain member.
- `crew <orcha> plan:N` on a plan with no `**Status:**` line adds its `**Crew**` field and starts, instead of exiting silently after releasing the orcha's other plan. `crew <name> #42` and `042` mean task 42; a second target or an uppercase name now gets a clear error.

## 0.0.148 — 2026-10-24

## 0.0.147 — 2026-10-15

### Added
- `chat` takes several task ids and talks them through one after another, each in a fresh session: `./sprint.sh chat 11 12 13`. Between tasks it shows `[2/3]` and the next id; Enter goes on, `q` stops. The run ends with the ids done and the ids left, any that failed offered again with them as a copyable `./sprint.sh chat …` line. A missing id is reported and skipped, a repeated id runs once, and `--model` applies to every task. `chat bugs` now ends with one line that defines all its new tasks this way.

## 0.0.146 — 2026-10-13

## 0.0.145 — 2026-10-13

### Changed
- `chat bugs` sorts the whole inbox into the backlog in one fast pass and asks you nothing. Each report gets a quick verdict that checks the code, several at once, and the sweep acts on it with no menu: already fixed (or covered by a task) is deleted, with its evidence listed in the summary; a clear defect becomes a gleaned fix task in the backlog; an unclear report, or one that calls for a bigger decision, becomes a backlog task carrying the one question that settles it. That question keeps the task out of the sprint until you answer it with `chat <id>` or `chat backlog`. The summary ends with one copyable `./sprint.sh chat <id>` line per new task, showing the question on the ones waiting on you.

### Fixed
- `work` shows what a running task is doing instead of a line of dots. A single task prints each step live as it happens, even with `--jobs`. Parallel tasks print one status line per running task every 30 seconds with its elapsed time and latest step (`· #1883  4m12s  Edit app/src/…/CheckoutForm.tsx`); `SPRINTBIAS_PROGRESS_SECS` sets the pace, 0 turns it off. Each task's log in `docs/tmp/` now fills while the run goes rather than at the end, and `plan think` shows its steps live too.
- Progress dots no longer keep printing over a prompt after an AI run times out or retries. A retried run starts no second dot ticker, and a ticker stops when the run it belongs to is gone.

## 0.0.144 — 2026-10-13

### Changed
- `chat bugs` asks one plain question per report: **[c] Create task**, **[d] Discard as solved**, **[s] Skip for later** or **[q] Quit** (replacing work it, define it, close and kill it). The verdict checks the code first, so a report that is already resolved says so in one line with the evidence. It also names the **Standard** the report touches: the written rule the fix follows, or the doc where a missing rule is written first. Create task gleans the report into an actionable task, as complete as the report and the code allow: a clear problem with steps, done-when checks that name the standard, and recorded assumptions where the report is thin. Anything still unclear is defined later in the backlog, so a short report never stops the sweep.
- Design calls follow written standards, and every task keeps those standards current. A task's `## Grounding` names a **Standards** line: the rule for each call it makes (how a screen, form or flow opens, its layout, buttons, words, style; an API or data shape), found in the project's standards docs such as `docs/guides/` and `docs/designs/`. A rule exists: the work follows it. A rule is unclear: the work improves it. No rule exists: the work writes one from best practice and the closest existing example. So the next page or button repeats the decision instead of guessing, and lessons from feedback and real use upgrade one rule. Every crew member carries the same rule, so tasks filed mid-plan (fixes, review findings) follow it too, and a reviewer that finds a rule unclear or silent writes or improves it before filing the fix.

## 0.0.143 — 2026-10-12

## 0.0.142 — 2026-10-12

### Changed
- A crew lead hands off once about a quarter of its context is used, while three quarters is still free: it writes what it knows into `## Lead notes` in `docs/tmp/plan-<id>-progress.md`, tells the crew a new lead is coming, lets running work land, and marks `Handoff: ready`. `crew` then ends that session and starts a fresh lead in the same terminal, which takes over from the file, so no one retypes a command. Ending a lead yourself (`/quit`, Ctrl-C) stops the loop, and `./sprint.sh crew <lead> plan:N` resumes it.
- A crew member in its own terminal stays fresh the same way: once about a quarter of its context is used, it lands its task, writes what the next session needs into the task file, and asks you to run `./sprint.sh crew <name>`.
- Every worker and crew member follows one loop, in order: build what was defined, test what was built, adjust what fails, resolve known conflicts, fix all bugs, submit for review.
- A known bug is fixed now: workers and the breaker fix defects in any code the change reaches, as deep as a solid result needs, instead of filing them for later. Each fixed case is listed under `### Edges found`, and sign-off adds it to your project map's `## Known edges` so later agents test it. At plan close the crew lead re-runs the suite until it is green.
- Crew members prove each task with the targeted tests for what it changes, and the full suite runs once at plan close, so a chain of tasks no longer waits on a full test run per task.
- One place to catch up on a plan: the crew lead keeps `docs/tmp/plan-<id>-progress.md` current (what is done and which member and agent built it, what is building, what each landing releases next, open calls). A fresh `crew <lead> plan:N` reads it and resumes, so a lead whose context runs long lets work in flight land and hands off. Member subagents report only the task id, proof line and calls.
- `./sprint.sh crew <lead> plan:N` runs the whole plan from one terminal: the lead starts each member as a subagent (your project's own agent, such as `.claude/agents/api-engineer.md`, when the member file names one), a wave at once, and runs the review passes' agents itself. Open `crew <name>` in another terminal only for a member you want to watch or steer.
- Crew sessions keep everything that must last in project files (tasks, plans, docs/crew/), never only in their own memory notes, so every member sees the same record.

### Fixed
- Tasks a crew files while working a plan now carry `--from-plan`, so `plan done` lists them as follow-ups instead of losing them.
- A crew no longer runs two test runs at once on one iOS Simulator, dev database or port: parallel members and review passes were killing each other's test apps ("signal kill before establishing connection").
- `work` and crew run on Linux again: every `work` prompt stopped with "unbound variable" under bash 5 (macOS's bash 3.2 hid it), and setup's fallback config edit no longer uses the macOS-only `sed -i ''`.
- `./sprint.sh agents` with no flags runs again on macOS (it stopped with "args[@]: unbound variable").

## 0.0.141 — 2026-10-12

### Changed
- `crew setup` starts from how your project is already built: it reads your own agent definitions (`.claude/agents/`, roles in AGENTS.md) and standards docs (API, security, permissions, design system, screen specs), makes each builder agent a lane and each reviewer agent a pass, and adds a UI and UX pass when you have a design system or screen specs.
- `crew setup` builds the crew without asking you: it settles each call from what the project shows, records it as a `- Decided:` line, fills the member files, and closes with the crew table, its calls and the start commands.
- No budget cap by default: agents spend what finishing the work takes. To keep each task under a ceiling, set `BUDGET_WORK=5.00` (and `BUDGET_AUDIT`, `BUDGET_BREAK`) in `docs/sprintbias/config.local`; `work --max` clears it for one run.

## 0.0.140 — 2026-10-12

### Changed
- `chat` and `chat plan` report each change they already made as a past-tense `Fixed: …` line, apart from any question, so you can see it is done and needs no answer.
- `crew <name>` starts working as soon as it opens: the lead runs `plan start` on a ready plan and routes wave 1, and a member takes its task, instead of describing its first step and waiting for you.
- The crew lead routes a task to the member whose `May touch` covers what it changes, and sends a step only one member may run (a migration, a deploy) to that member.

## 0.0.139 — 2026-10-12

### Changed
- Bare `./sprint.sh plan check` lists your plans and asks which to check; press Enter to check them all. Without a terminal it checks them all.

## 0.0.138 — 2026-10-11

### Added
- `./sprint.sh status --edges [plan:N]` scores edge-case catching with no AI: defects the agents caught (Breaker lines) vs defects you found (`promote --reject` and human-test failures), split by work the breaker checked vs work it did not, with catch rate, breaker cost and the escapes to learn from.
- `promote --reject <id> "what is wrong"` also takes a `done/` task found broken after sign-off: it files the linked fix task and the Known edges line, and the original stays signed off.
- Parallel breakers (sign-off and `polish --break plan:N`) never share a code file: tasks whose `### Files changed` lists overlap run one after another in a lane, lanes run side by side, and a free slot starts the next lane at once. `polish --break plan:N` now checks the members that have no Breaker line yet, in parallel; re-run a checked task by its id.
- The breaker records its cost on its Breaker line (`· $1.23`), and `BREAK_MAX_TURNS` (25) and `BREAK_TIMEOUT` (900 seconds) can be set in `docs/sprintbias/config` or `config.local`.
- `./sprint.sh polish --break <id|plan:N>` runs the breaker alone on landed work (review/ or done/; for a plan, each landed member but the human test), with no rework or gate, and prints each task's Breaker line plus the next command.
- Rejected cases become project memory: `promote --reject <id> "…"` also adds one line to `## Known edges` in your project map (`docs/sprintbias/project.md`, when you have one), and every agent is told to test the ones its change touches. `profile check` skips that section's paths and asks for a prune past ~15 lines.
- `./sprint.sh history record` writes the finished tasks no plan record covers — planless work and tasks from plans retired before records existed — into one dated file in `docs/history/`, so `history` and `history --since` cover all your finished work. Run it by hand before a release; a second run with nothing new says "History is up to date with done/."
- `./sprint.sh history` lists your finished plans from `docs/history/`, newest first, and `./sprint.sh history --since <date or tag>` prints Markdown release notes for everything finished since then: each plan's goal and one line per change, ready to paste.
- `./sprint.sh help <plain words>` finds the command for what you want to do — `help new idea` or `help idea` opens the newidea page, several matches print a short list, no match says so and exits 1. At a terminal, bare `./sprint.sh help` ends with "What command would you like to understand better?" and, when your words match no single command, offers a read-only AI answer.

### Changed
- Sign-off runs the breaker: `promote <id>`, `promote --accept` and `promote plan N` first check each landed task that has not been through it (2 at a time, 4 in fast mode; `--steady`, `--jobs N`), skip the plan's human test, and keep a task in `review/` when the breaker had to remove its proof. A breaker crash or timeout never blocks sign-off. `--no-break` or `BREAK=off` skips it; `--dry-run` lists what would be checked, now for `promote plan N` too: it previews the whole sign-off (your human-test results, the breaker list, the batch, whether the suite would run) and moves nothing.
- Plan targets read the same in `work`, `promote`, `polish` and `crew`: `plan 31`, `plan:31`, or a bare `31` when no task 31 exists (`▸ No task 31 — using plan 31.`; when both exist the task wins, with a one-line hint).
- `work` tests the class a task's example stands for, not only the example: the gate names a check per listed case, and workers assert each case plus realistic edge cases (forms your docs and tools produce, re-runs and old state, empty / many / malformed input, neighboring code). A failing case is fixed, or filed with `newtask` when it lives elsewhere, instead of being parked as a Decided or Assumption line. A design choice inside that class (a rounding rule, a format, a limit) is decided and built; a scope-out names the task it filed (`- Decided: X is out of scope, because Y; filed as #N`), and `work`'s end-of-run checklist lists any scope-out without one as an "Unfiled gap" with the `newtask` command to file it.
- After each task lands, a fresh "breaker" agent now tries to break it by default: it writes tests designed to fail, fixes what it can, and leaves the task unproven with the failure in `## Test log` when it cannot. Turn it off with `BREAK=off` in `docs/sprintbias/config`, or for one run with `work --no-break`; `MODEL_BREAK` and `BUDGET_BREAK` tune it. The breaker starts from real use (commands and inputs as people type or paste them, every form the docs promise) before extremes, re-decides and fixes a call that caused a defect, and leaves a test failing only when it names the filed task.
- `plan done` now retires a finished plan into a history record instead of just deleting it: `docs/history/YYYY-MM-DD-plan-N-<slug>.md` keeps the plan's goal, its decisions and one line per task saying what changed, and the command prints a changelog line you can paste. Work agents open `## Completed` with a one-sentence `**Summary**:` for that line, and setup creates an empty `docs/history/`.
- The crew demo (`python3 docs/sprintbias/learning/crew.py`) now plays the lead routing what each landing releases ("built on #41 (landed)") and closing the plan with one `./sprint.sh promote plan:5`, and the project map's `**Test:**` line from `profile` points at `TEST_SUITE` in `docs/sprintbias/config`, the full-suite command `promote plan:N` runs.
- `crew setup` fits projects with many lanes: it writes a member file for every lane (a codebase, the database, production, or a pass over landed work such as stress or security), names the few members the first plan needs running, and points every member at the document holding your project's invariants, the rules every change keeps. The lead writes an `Active:` line on the plan's `## Crew` board, adds a member when a task fits no lane, and sends landings to pass members before plan close. `crew setup` with extra words now prints usage instead of starting a session.
- The project map can point at your invariants: `profile` looks for the document that holds them and adds an optional `**Invariants:**` line under `## Sources of truth`.
- `blocked/` means one thing everywhere: work that cannot start. The `chat <folder>` sweep now decides an open choice and records it as `- Decided: X, because Y` instead of blocking the task, and `status`, `gate`, `work` and `loop` label blocked items "cannot start" (or their real reason) with the `chat <id>` or `work <id>` command next to them.

- `plan think` ends by showing what it changed: each plan and task file it
  created, edited, moved, or deleted, with line counts and a one-line summary,
  plus the members it left alone. The list prints even when a run stops early
  or fails, and is saved to `docs/tmp/plan-think-<id>-changes.md`, so there
  is no `git diff` to run afterwards.

### Fixed
- `promote` runs each **Tests** file the way your project runs it: `.sh` with bash, other files with the new `TEST_RUN` config (e.g. `TEST_RUN=scripts/pytest.sh {file}`), else `.py` with pytest and an executable directly. Before, every Tests file ran with bash, so a Python test always failed and its task never closed; fix tasks now name the same command.

- Timed-out AI steps no longer leave a stray `sleep` process behind that could hold a command's output open.
- `work --audit` and `--excellence` (and the new breaker) now run on a task the
  worker moved to `review/` itself; before, a self-landed task skipped them.
- A doc follow-up you strike through (`- [x] ~~text~~ reason`) in the "Bring
  project docs in step" task is no longer filed again by `work` or `promote`.
- A doc follow-up you check off (or annotate) in the "Bring project docs in
  step" task stays resolved: `work` and `promote` no longer file it again,
  or open a second tracker task for it.
- `./sprint.sh` no longer ends a `work` or `loop` run with
  `unexpected EOF while looking for matching '"'` when a task edits
  `sprint.sh` itself: the launcher now reads its whole file before running.
- `chat <folder>`'s `[w]` writes the sweep's `- Decided: X, because Y` pick
  into the task's `## Notes` before gating it, so the call is on record.
- The crew lead closes a plan by listing the crew's calls, each changeable with
  `./sprint.sh newtask`, and naming `./sprint.sh promote plan:<N>`.
- Run endings name the exact next command: `work` prints `promote <id>` or
  `promote --accept <id>` for each landed task, `promote --accept --dry-run`
  suggests `--accept` for the real run, and `polish` re-run lines name the
  sweep or the actual files instead of a `<files>` placeholder.
- The gate's chat queue, `work`'s gate summary, `GETSTARTED.md` and the
  `loop`, `work` and `chat` help describe `blocked/` as work that cannot start.

## 0.0.137 — 2026-10-10

### Added

- `work plan N` works only plan N's tasks and leaves everything else in next/
  alone, so other tasks can wait for a closer look or hands-on work. Members
  still in backlog/ are started first through `plan start`, so one command
  takes a plan from backlog to review.

### Changed

- `chat`, `chat plan` and the sprint walk interview you again: one question at
  a time, each with a suggested answer, until the task or plan is clear. Chat
  is where questions and decisions get dug into; `work`, the gate,
  `plan think` and `crew` keep making best-practice calls on their own. A
  question left open when a chat ends keeps its suggestion, and `work` takes
  it as the answer.

## 0.0.136 — 2026-10-10

### Changed

- Agents finish the work in every mode, not only in fast mode: they decide each
  open call by best practice, record it as `- Decided: X, because Y`, and keep
  going. They ask you only in a live conversation and only when the answer
  changes the goal, as yes/no or 1/2/3. Fast mode now adds just reach:
  subagents that build missing pieces, and work across plans.
- The gate's review prompt is 90 lines shorter. It decides each open call and
  records it in the task's Notes as `- Decided: X, because Y`, and it stamps
  BLOCKED only when a task cannot start (no reasonable reading, or it needs
  access only you hold).
- `settle` is retired. The gate and `work` take every `(Suggestion: …)` answer
  themselves, so nothing waits on it. A task that still cannot start says what
  to run: `./sprint.sh chat <id>`, then `./sprint.sh work <id>`.
- One blocked member no longer stops `plan start`: blocked members are gated
  with the rest, so one that can start now joins `next/`, and one that still
  cannot stays in `blocked/` with its `./sprint.sh chat <id>` line.
- Every run of `plan start`, `promote`, `polish` and the gate now ends with the
  exact command to run next, and each settled conflict comes with
  `./sprint.sh newtask "<the change you want>"` to change it.
- The AI guidance for chats, polish and task writing now decides by default:
  a chat makes the clear calls itself, asks you only what changes the goal, and
  ends with the calls it made and the next command; polish decides a design
  choice inside a rework instead of blocking on it; task writing drafts first
  and confirms once.
- `chat`, `chat plan`, the sprint walk, `plan think` and `crew` sessions now
  carry the same finishing rule. They decide what best practice settles, move a
  task to `blocked/` only when it cannot start, and close with every call they
  made and the next command. `plan think` lists its calls under `## Decided` in
  the plan and holds only questions that change the plan's goal.
- The `work` and `promote` demos now end the way a real run does: the
  "Your turn" checklist with each call the agents made and one line to change
  it, and `promote --accept` closing a task that has no Tests.
- With fast on, a crew keeps moving: a member can take over a stalled task
  once the orcha confirms its holder stalled, or when `./sprint.sh agents`
  shows neither holder nor orcha live, so a busy subagent's task is never
  taken (it sets **Crew** and leaves one takeover line on the plan's
  `## Crew` board), May touch becomes a routing preference, and the lead
  builds too and asks you only goal questions. Steady crews work as before.
- `chat plan` now does the planning work in the session: it creates tasks
  with `newtask`, edits tasks in any plan, sets **Depends on** /
  **Dependents** across plans on both sides, and moves READY tasks between
  `backlog/` and `next/`. With fast on it also gets subagents, can run `plan
  start` and `work`, and builds a missing piece to `review/` with a proof line.
  Commit, push, `ship.sh` and `done/` stay yours.
- Fast mode now means fully autonomous: agents skip the AI CLI's permission
  prompts (Claude `--dangerously-skip-permissions`, Grok `--always-approve`),
  and `work` and `polish` run independent tasks in parallel at 4 jobs with no
  flag. `--jobs N` sets the count, `--steady` runs one at a time, and the old
  `work --fast` / `polish --fast` still work. Commit, push, `ship.sh` and
  sign-off stay yours. Fast is safest on a dev server or a clean git tree.

- The end of a `work` run now gives each finished task a numbered checklist:
  check the calls the AI made for you (`newtask` to change one), try the change
  (`promote --reject <id> "…"` if it's wrong), then the one command that closes
  it. Filed doc follow-ups name their task and the `work <id>` that handles them.
- Questions no longer stall work. The gate and `work` take each suggested
  answer, record it as `Decided: X, because Y`, and finish; only a task with no
  reasonable reading, or one that needs access you hold, goes to `blocked/`.
- A failing test is audited before you hear about it: a wrong test gets
  corrected, a clear cause gets fixed and re-run. A failure still unexplained
  lands in `review/` without proof, and the checklist points you at its log.
- The manual is shorter (2,930 words, down from 3,410): detail that lived in
  two places now sits in its help page or guide, with a pointer. It also covers
  the `held: fix #N` standing and the reused suite run at sign-off.
- `promote plan:N` reuses a green full-suite run when nothing in the working
  tree has changed since, so your sign-off after the lead's run costs no second
  run; `--fresh` forces one. A held original reads `held: fix #N` in its
  refusal listing.
- New tasks split "done" in two: `## Done when (automated)` (the outcome plus
  the test or command that proves it) and `## Signoff (human)` (what a person
  checks). The gate keeps a task out of `next/` until Done when names a test or
  command in backticks. Older tasks with `## Success criteria` keep working;
  that section reads as Done when (automated).
- A task in `review/` now releases its dependents only when it has landed:
  a `**Proof**: YYYY-MM-DD · <test commands> · pass` line under its
  `## Completed`. Without one it is "in review, unproven" and its dependents
  hold, in `work`, `loop` and `promote` alike; the hold message says to sign it
  off (`promote` or move to `done/`) or add the proof line. Tasks in `done/`
  release their dependents as before.
- Workers in `work` and `crew` now follow one test loop: build the smallest
  testable outcome first, run only the targeted tests (the ones Done when names
  plus the tests for the files they touch), log each failure under
  `## Test log`, and land with a `**Proof**:` line. `work` reports a task that
  lands without proof as in review, unproven, and a worker that stops on a
  decision keeps its own `## Outcome` reason in `blocked/`.
- `plan check` and `status` now show each plan's state as STARTED, LANDED or
  SIGNED OFF, with three counts: open, landed (in `review/` with proof) and
  signed off (in `done/`). A plan whose work has all landed reads LANDED,
  ready for the full suite and sign-off, not stalled. Both reports flag
  `review/` tasks without a proof line and open fix tasks (`**Fixes**: #N`).
  The state is computed from the folders and never written into the plan;
  `plan done` still needs every member in `done/`.
- A crew lead now keeps every member busy and routes on landing: it splits
  the plan so tasks running at once touch different files, routes a task's
  dependents the moment it lands (proof line in `review/`), keeps each
  member's next task queued on the plan's `## Crew` board, and marks work
  "built on #N (landed)". When `plan check` reads LANDED it runs the full
  suite, routes the fix tasks, and hands you one sign-off:
  `./sprint.sh promote plan:N`. Members report each landing to the lead, or on
  the board when the CLI cannot message.
- The manual now has separate **Solo** and **Crew** sections, so you can tell
  which fits in a minute, and states once that landed work (in `review/` with
  a proof line) releases its dependents while `done/` is your sign-off.
  `GETSTARTED.md` and the help pages say the same. A LANDED `plan check` now
  points at `./sprint.sh promote plan:N`, and fix tasks read "sent back from
  review", which fits a rejection and a failed full suite alike.
- The `work` and `teamwork` demos now finish a plan the new way: tasks land
  with targeted tests and a proof line, a dependent starts the moment its
  prerequisite lands, and `promote plan:N` runs the full suite once for one
  sign-off. `teamwork` also shows the lead routing on landing and
  `promote --reject` sending a fix back to the same crew member. The other
  demos now say "landed" where they used to wait on `done/`.
- The crew story is now three short demos you can watch one at a time:
  `./sprint.sh learn teamwork` (set up a crew; two agents claim work and share
  a contract), `learn team-landing` (work lands, the lead routes, you reject
  one) and `learn team-signoff` (the plan closes with one sign-off). Each says
  where it sits in the story and points at the next.

### Added

- `./sprint.sh promote --accept <id>` closes a task with no **Tests** in one
  line: your sign-off. Named Tests still run, and dependency holds still apply.
  The end-of-run checklist and promote's skip summary print it for each task.
- In fast mode, `chat`, `chat plan`, `crew` and `work` agents may start
  subagents to build missing pieces, and note `Touched by plan N` when they work
  another plan's task.

- `./sprint.sh fast on` / `fast off` is one switch for fast mode on this
  machine (saved in `config.local`; off is "steady"); bare `fast` shows the
  mode. `--fast` / `--steady` before any command set it for one run, and
  `work --fast` / `polish --fast` turn it on for theirs. Every AI session's
  banner and `status` show `fast: on` or `fast: off`.

- One human test per plan. `plan start` gathers every person-only check (the
  plan's and each member's `## Signoff (human)`) into a single task marked
  `**Owner**: human`, parked in `review/` and listed last in the plan. Agents
  never work it or wait on it: the plan lands without it. Workers build to the
  most reasonable assumption, record it under `### Assumptions`, and land;
  `promote plan:N` adds those assumptions to the human test. Write
  `- fail: <what you saw>` under its `## Results` and `promote plan:N` files
  each as a fix task for the agents; a clean run closes the test with the
  batch. The gate no longer stamps a task BLOCKED for a check only a person
  can make.

- `./sprint.sh promote --reject <id> "what is wrong"` sends a `review/` task
  back as a linked fix task. The fix task (`**Fixes**: #<id>`, same Crew and
  Plan) turns each reported problem into a test to add, with anything only a
  person can judge under Signoff (human). The original stays in `review/` with
  `**Held**: fix #<new>`: its dependents wait until the fix lands, and
  `promote` closes it once the fix is in `done/`. Landed and signed-off
  dependents get a re-check line in their `## Test log`. New tasks carry a
  `**Fixes**: none` field.
- `./sprint.sh promote plan:N` signs off a whole plan in one batch. Once the
  plan reads LANDED it runs your full suite once (the new `TEST_SUITE` setting
  in `docs/sprintbias/config`), files fix tasks for the members whose files
  failed, and on a pass shows the plan's combined Signoff (human) checklist;
  answering `y` moves every member to `done/`. `promote <id>` still signs off
  one task at a time.

### Fixed

- A plan's human test no longer lists the agents' `Decided:` calls as checks
  for you to run; those calls appear in the end-of-run checklist instead.
- The gate's review prompt now carries the `Decided: X, because Y` format. An
  unquoted backtick had been running it as a shell command, which dropped the
  text and printed "Decided:: command not found".
- `work`, `polish`, `promote`, `crew` and `loop` no longer crash with a syntax error at the end of a long run when their own script file was edited mid-run (by a task or a `setup.sh` update); bash now reads the whole script before running it.
- `newplan` with task ids writes the member list under `## Member tasks` again, instead of after the closing comment at the end of the file.
- `promote plan:N` lists an open fix task once, as `fix #N for #M`, instead of
  twice.
- `plan check` and `status` no longer call a rejected task "in review,
  unproven" when its proof line is in place. A `review/` task waiting on its
  fix now reads `held: fix #N`, naming the fix to work next, and is listed
  apart from tasks that are missing their proof line.

## 0.0.135 — 2026-10-08

### Added

- Agents working in parallel (`work 1443` in one terminal, `work 1452` in
  another, or a crew) now coordinate by default. Each one is told the other
  tasks in `doing/`, announces the files it expects to change as a
  `**Touching:**` line in its task, checks the others' lines before editing,
  messages them when its tools can, and leaves changes it did not make alone.
  The manual gains rule 8, "Work alongside other agents."
- New demo, `./sprint.sh learn teamwork`: a lead, an API agent and an iOS
  agent fix one bug across two codebases at once. Watch them claim tasks,
  announce their files, message each other, share one contract file without
  overwriting it, and hand finished work to you to review and commit.
- `./sprint.sh crew setup`: a guided build. An AI session reads your project,
  asks up to three questions, proposes the smallest crew that gives each kind
  of work one owner, then creates and fills the member files. Its advice is
  tuned separately for Claude Code and Grok Build. The crew guide gains a
  Recommended crews table for building one by hand.
- Assign a plan to a crew: `./sprint.sh crew <lead> plan:N` records the
  lead in the plan's new `**Crew**` field and hands it the plan's tasks laid
  out in parallel waves from their `Depends on` lines. The lead routes a whole
  wave at once and starts each later task as soon as its own prerequisites
  land. `crew <lead>` alone resumes its plan, and `./sprint.sh crew` shows
  which plan each lead holds.

### Changed

- `crew add <name> "<role>" --lead` now writes a filled-in lead file (its
  job, what it reads, what it may touch, how it reports) instead of empty
  hints. A member's file arrives with its Reports filled and clearer prompts
  for its Job and May touch.
- `./sprint.sh help` gains a short "Several agents at once" section: `work N`
  in each terminal or a crew on one machine, and a crew on a shared server
  (one clone, one branch, a tmux window per member, `AGENT_HOSTS` so `agents`
  lists them). `help crew`, `help work` and the manual give the same steps.
- `GETSTARTED.md` is rewritten for today's tool: what you need installed, one
  install step, `profile` on first run, the `newtask → chat → work N → promote`
  loop, plans, crews and `agents`, and picking Claude Code or Grok Build. It no
  longer tells you to move tasks into `next/` by hand.

### Fixed

- The getting-started loop and the manual's pipeline now use `work 12` to gate
  and build a single task. They used to say `chat 12` puts the task into
  `next/`, which it does not, so a plain `work` afterwards found nothing to do.

## 0.0.134 — 2026-10-06

### Changed

- `config` offers the current Claude models: Opus 5.5, Sonnet 5.5 and Haiku 4.5
  (Opus 4.8 and Opus 5 are gone from the menu; the custom entry still takes any
  id). Examples in the manual and help now use `claude-opus-5-5`.

### Fixed

- `config` now warns when `docs/sprintbias/config.local` pins the provider or
  default model to something else, since that local pin wins over the choice you
  just saved and would otherwise leave you on the old model without notice.

## 0.0.133 — 2026-10-05

## 0.0.132 — 2026-10-05

### Added

- `agents` shows every AI session running on this machine and on your servers:
  name, busy/idle/waiting, which terminal tab or tmux window it lives in,
  project and branch, uptime, last activity, model, context size, CPU and
  memory, and the topic and last prompt. Add servers by ssh alias in
  `AGENT_HOSTS`. `agents label` titles each terminal with its session name.
  Reads what Claude Code already records; no AI runs.
- `shell` sets up a friendly terminal prompt on macOS and Linux: machine name
  (bold red over SSH, so a server never looks like your laptop), folder, git
  branch with a `*` for uncommitted changes, clock with time zone, and how long
  slow commands took. `shell install` walks you through zsh (macOS default),
  bash (Linux default), and a tmux status bar that keeps the machine name in
  view during remote sessions. It adds one marked block per file; run it again
  to update, run it on each new server, and `shell remove` puts your files
  back exactly as they were.

## 0.0.131 — 2026-10-04

### Added

- `crew` runs several named AI sessions on one project, each with a role. A
  member is a file in `docs/crew/` (`crew add <name> "<role>" [--lead]`);
  `crew <name> [ID | plan:N]` starts a session by that name; plain `crew` lists
  who holds what. A lead coordinates the rest through the plan's `## Crew`
  section, and a new task field, `Crew`, routes a task to a member and marks
  the claim once it is in `doing/`.
- Crew guide (`docs/sprintbias/guides/crew.md`), including running a crew on a
  shared dev server, and a `crew --demo` you can watch. The manual gains a
  "Learn more" section pointing to help pages, demos and guides.

## 0.0.130 — 2026-09-30

## 0.0.129 — 2026-09-30

### Added

- `profile` builds the project map: `docs/sprintbias/project.md` now records
  where the project's knowledge lives — code layout, run/test/lint/build
  commands, sources of truth (glossary / lexicon / taxonomy, architecture,
  decisions, API, security, instruction files), and environments (local, CI,
  deploy, and who may deploy) — ending with a `**Checked:**` date @ commit stamp.
- `profile check` (no AI) flags a missing map, listed paths that no longer
  exist, and tracked files changed since the last check. `work` and
  `plan start` run it first and print one line when the map has drifted.
- Tasks are grounded before they are worked. The gate writes `## Grounding`
  into each task: the sources it relies on, the glossary terms it uses (copied
  word for word), and its conflicts — task vs a source, source vs source, task
  vs code, or task vs SprintBias itself — each settled before work. A conflict
  that changes scope becomes a question for you. `work` fills in missing
  grounding, and both the gate and `work` print every noted conflict.
- Docs stay in step with the work. A worker whose change alters what a source
  of truth describes updates it in the same task; governing sources (security
  policy, decision records, `CLAUDE.md` / `AGENTS.md`) and out-of-scope gaps are
  recorded under `### Doc follow-ups`. `work` and `promote` collect them into one
  backlog task, *Bring project docs in step with landed work*, each line tagged
  with its source task and filed once. `polish` flags a change that left a
  source wrong with neither.

- Rework decided while working a plan is grouped for after the plan. Tasks
  filed from plan N's work — "rework later" decisions in `chat plan`, deltas
  from `plan think`, put-off members, `polish` enhancements — carry
  `**From plan**: N` (`newtask "…" --from-plan N`) and stay out of plan N.
  `plan done N` lists them and prints the one command that groups them:
  `newplan "… — follow-ups" from:N` → `plan start <id>` → `work`.
- `newplan "Name" backlog` puts every backlog task not yet in a plan into a new
  plan. `from:N` and `backlog` also work at the interactive member prompt and
  mix with ids and `parent:N`.
- A plan created with its members named (ids, `parent:N`, `from:N`, `backlog`)
  starts `READY`, so `plan start` runs from an agent session too. A plan created
  empty still starts `DRAFT`.

### Removed

- `context` is retired: use `status` for project state and `profile` for what
  an agent needs to know.

### Changed

- Every AI command now orients the same way: one line naming the instruction
  file your provider loads (`CLAUDE.md` or `AGENTS.md`), the manual, and the
  project map, with one policy — sources of truth are the authority, conflicts
  are named rather than worked around, deploys and secrets are human-owned.
  Grok runs are no longer told to read `CLAUDE.md`.
- `chat` raises decisions one at a time in every session, not just reviews.
  When the AI has two or more calls for you, it writes them as a checklist in
  `docs/tmp/<subject>_discuss.md` (e.g. `task-231_discuss.md`) and works it
  one line at a time: ask, settle it with you, make the updates, note the
  decision, check it off, re-read, next. Checked lines are never reworked, and
  the next `chat` on that task or plan picks up at the first unchecked line.
- `plan think` lists the decisions it holds for you in the same checklist
  form, plan-level first and then task by task, and `chat plan` works through
  it the same way.
- `chat <id>` now checks the task against the current code in its opening read.
  Next to *well-defined?*, *worth more discussion?*, and *best-practice path*,
  it asks *aligned with the current code?* and names any drift: moved or renamed
  paths, outdated dependencies, stale assumptions, work already done, or a
  change in direction. It then updates the brief to match before refining.

### Fixed

- `plan check` and `chat plan` on a plan with no member tasks no longer exit
  silently: `plan check` reports the plan as empty, and `chat plan` opens
  authoring.

## 0.0.128 — 2026-09-28

### Added

- Reviews raise issues one at a time. When a `chat` walk (or any agent
  reviewing a plan) finds two or more things that need your call, it lists them
  in `docs/tmp/<subject>_discuss.md`, then raises one issue per message with
  numbered options (the best-practice pick marked suggested), carries out your
  pick right away, and moves to the next. An interrupted session resumes from
  the file.

### Changed

- `plan think` now acts on everything it can settle itself and holds only your
  calls (a product or policy choice, a number only you can set, a cut you might
  contest) in `docs/tmp/plan-<id>_discuss.md`. When it finishes it opens
  `chat plan <id>`, which raises those items one at a time and acts on each
  decision as you make it.
- `plan think` checks every unstarted task against the code before touching it:
  is the problem real, already solved, and needed for the plan's goal? Scope
  creep is trimmed on the spot; tasks that are already done, describe a problem
  the code doesn't have, or don't serve the goal come to you (with file:line
  evidence) as discussion items. The review opens with a per-task verdict list.
  In `chat plan`, each is raised with options fitted to its verdict: close,
  trim, or delete a done-already task; delete or keep a not-real one; delete or
  put off an off-goal one — and the pick is carried out immediately.

## 0.0.127 — 2026-09-21

## 0.0.126 — 2026-09-21

### Changed

- Rewrote the manual (`DOCUMENTATION.md`): shorter and reorganized around how the
  tool actually works — new sections for *How it works*, *Why folders and plain
  text*, *Folders = status*, *Distinctions that trip up agents*, and *The
  pipeline*. Same ground, ~150 fewer lines.
- Audit runs now read each result once. The internal machinery that reads an AI
  audit's output (used by polish and promote) was doing the same work two or
  three times per run; it now reads once and reuses the outcome, verdict, and
  summary. No user-visible change — just less duplicated work.

### Fixed

- `promote` now explains when a judge doesn't finish. When the AI judge runs out
  of turns or never starts, promote says so plainly ("judge did not finish — …")
  and leaves the task in `review/`, instead of blaming a missing verdict. A
  judge that finished but answered oddly is reported separately.
