# GitHub Projects Kanban Board Setup

This guide shows you how to set up the automated GitHub Projects kanban board for SprintBias task management.

## What This Does

Syncs your task files to GitHub Issues and a visual kanban board that non-technical partners can view:

- **Move a file between folders and push to your default branch** → Issue updates → Kanban board updates
- **No manual updating** required
- **Share with partners** via GitHub Projects URL

## What Gets Installed

GitHub sync is opt-in. During `./setup.sh`, answer yes to **More options?** and then to **Enable GitHub Issues sync**. Setup copies these files into your project; sync is on exactly while SprintBias's `.github/workflows/sync-tasks-to-issues.yml` is installed, because that workflow is what GitHub runs. A file of the same name that is your own stays as you wrote it, and setup names it ("Kept … (your own)"):

| File | Purpose |
|------|---------|
| `.github/workflows/sync-tasks-to-issues.yml` | Task files → GitHub Issues and labels |
| `.github/workflows/sync-status-to-label.yml` | Issue labels → Project board Status column |
| `.github/ISSUE_TEMPLATE/` (`task.md`, `bug_report.md`, `feature_request.md`) | Issue forms |
| `.github/pull_request_template.md` | Pull request form |

Both workflows are thin callers. The sync logic lives in reusable workflows in the SprintBias repo, called at the release you installed (`jnun/sprintbias/.github/workflows/*-reusable.yml@v<VERSION>`), so a bad change to SprintBias never reaches your project unasked. Re-run `./setup.sh` to take a newer release's workflows along with the framework. When GitHub has no tag for your release, setup writes `@main` and says so in one line. Next, commit and push `.github/`, so the workflows are on GitHub before your first `./sprint.sh sync --all`; setup's closing lines say the same.

A later `./setup.sh` run keeps sync on while that workflow is installed; under **More options?** it asks **Keep GitHub Issues sync?**, and Enter keeps it. To turn sync off, answer no there, or delete `.github/workflows/sync-tasks-to-issues.yml` and run `./setup.sh` again. Setup removes SprintBias's own two sync workflows and names any workflow of the same name that is yours, which stays. While your own workflow holds that name, `./sprint.sh sync` stops and asks you to rename it.

Turning the board on takes one repository variable (`PROJECT_NUMBER`) and one secret (`GH_PROJECT_TOKEN`), set up in Steps 4–7 below. Without them, the task sync still keeps issues and labels in step with your task files.

## Prerequisites & Setup

The workflows run on GitHub. You need the GitHub CLI only to create the project board from your terminal and to run `./sprint.sh sync --all`. Follow these steps in order:

### Step 1: Install GitHub CLI

**macOS (Homebrew):**
```bash
brew install gh
```

**Linux (apt/deb):**
```bash
curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg | sudo dd of=/usr/share/keyrings/githubcli-archive-keyring.gpg
echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | sudo tee /etc/apt/sources.list.d/github-cli.list > /dev/null
sudo apt update
sudo apt install gh
```

**Windows (winget):**
```bash
winget install --id GitHub.cli
```

**Other platforms:** See [https://cli.github.com/manual/installation](https://cli.github.com/manual/installation)

### Step 2: Authenticate with GitHub

Run this command:
```bash
gh auth login
```

Follow the prompts:
- Choose "GitHub.com"
- Choose "HTTPS" or "SSH" (either works)
- Choose "Login with a web browser"
- Copy the one-time code shown
- Press Enter to open your browser and paste the code

### Step 3: Add Project Permissions

**IMPORTANT:** The default authentication doesn't include permissions for GitHub Projects. Add them before running `gh project` commands:

```bash
gh auth refresh -s project,read:project
```

This will:
- Open your browser again
- Ask you to authorize additional permissions
- Grant access to create and manage GitHub Projects

**If you skip this step**, you'll get an error: `your authentication token is missing required scopes`

## Status Columns

The board columns come from your task folders under `docs/tasks/`. **The folder name is the label name and the column name, verbatim.** Out of the box that's 5 statuses:

1. **`backlog`** — Tasks defined but not yet scheduled
2. **`next`** — Tasks queued for the current sprint
3. **`doing`** — Tasks actively being worked on
4. **`review`** — Tasks in testing and review
5. **`done`** — Completed tasks (their issues are closed)

Each issue body carries the task's `## Problem` text and its `## Done when (automated)` checklist, so partners see what done means. A task written before that heading shows its `## Success criteria`, and a task with neither reads "No criteria".

A task file that moves out of `done/` reopens its issue. A task file deleted from every folder closes its issue as "not planned". An issue whose task ID matches no file gets the `unknown` label.

The task sync handles these five folders by name. An issue whose task file sits in any other folder (such as `blocked/`) is labelled `unknown`. The label sync accepts any folder name, so a custom folder such as `docs/tasks/qa/` becomes a board column when you apply a `qa` label by hand — see [Label-to-Project Status Sync](github-label-project-sync.md).

## Create and Configure the Project Board

**Before proceeding:** Make sure you've completed Steps 1-3 above (Install, Authenticate, Add Permissions).

### Step 4: Create the Project

Run this command in your terminal (replace `YourProject` with your actual project name):

```bash
gh project create --owner @me --title "YourProject Task Board"
```

For example, if your repo is called "myapp", use:
```bash
gh project create --owner @me --title "myapp Task Board"
```

This will output something like:
```
https://github.com/users/YourUsername/projects/1
```

The number at the end (`1` in this example) is your **PROJECT_NUMBER**.

The workflows look the project up under the repository owner, so create it under the same user or organization that owns the repo. For an organization repo, use `--owner your-org` in place of `--owner @me`; user and organization projects both work.

### Step 5: Find Your Project Number (if needed)

If you need to find it again:

```bash
gh project list --owner @me
```

Look for your project name (e.g., "myapp Task Board") and note the number.

### Step 6: Create a Personal Access Token (PAT)

The built-in `GITHUB_TOKEN` cannot reach Projects v2, so the workflows need a Personal Access Token for the board.

1. Go to: https://github.com/settings/tokens?type=beta
2. Click **"Generate new token"** → **"Generate new token (fine-grained)"**
3. Configure the token:
   - **Token name**: `SprintBias-project-automation`
   - **Expiration**: Choose your preference (90 days, 1 year, or custom)
   - **Repository access**: Select "Only select repositories" → Choose your repo
   - **Permissions**:
     - **Repository permissions**:
       - Issues: Read and write
       - Metadata: Read-only (auto-selected)
     - **Account permissions**:
       - Projects: Read and write ← **CRITICAL**
4. Click **"Generate token"**
5. **COPY THE TOKEN** - you won't see it again!

### Step 7: Add the Token and Project Number to GitHub

1. Go to your repository on GitHub
2. Click **Settings** (top menu)
3. Click **Secrets and variables** → **Actions** (left sidebar)

**Add the PAT as a Secret:**
1. Click the **Secrets** tab
2. Click **"New repository secret"**
3. Enter:
   - **Name**: `GH_PROJECT_TOKEN`
   - **Value**: Paste the token you just created
4. Click **"Add secret"**

**Add the Project Number as a Variable:**
1. Click the **Variables** tab
2. Click **"New repository variable"**
3. Enter:
   - **Name**: `PROJECT_NUMBER`
   - **Value**: Your project number (e.g., `3`)
4. Click **"Add variable"**

Both workflows read this one variable and one secret, with no edits to the workflow files. Every task sync run brings every task's board card to its folder's Status: it adds a card for an issue not yet on the board (one created that run included) and writes only the cards whose Status differs.

### Step 8: Add the Status Options

The board needs a single-select field named **Status** (new projects have it by default) with one option per task folder.

1. Go to your project: `https://github.com/users/YourUsername/projects/<PROJECT_NUMBER>`
2. Click the **⋯** (three dots) in the top right
3. Click **Settings**
4. In the left sidebar, click **Custom fields**
5. Open **Status** and add the options `backlog`, `next`, `doing`, `review`, `done`

Both workflows match option names in any letter case, so a default board's `Done` column serves `done/`. The label sync creates a missing option on first use; the task sync sets a column only when its option exists and warns once per missing folder, so add them here.

### Step 9: Test the Setup

1. Move a task file between folders (e.g., from `backlog` to `next`)
2. Commit and push to your default branch. `./sprint.sh sync` does both for every lifecycle folder and `docs/sprintbias.state`; by hand:
   ```bash
   git add docs/tasks/
   git commit -m "Test: Move task to next folder"
   git push origin HEAD
   ```
3. Go to **Actions** tab in GitHub and watch the "Sync Tasks to Issues" workflow run
4. Check your project board - the task should appear in the correct column

Every run brings every task's issue to its file's state, so a run GitHub skipped or cancelled is caught by the next one. To start a run without a push, run `./sprint.sh sync --all`. It pushes any task changes, then starts the workflow through `gh workflow run`. You can also start it from the Actions tab with **Run workflow**. A first sync of hundreds of tasks paces its writes to GitHub's limits; when it stops before the job timeout, the log names how many tasks are left and the next run syncs them.

## Verification

**Success looks like:**
- Workflow runs without errors
- Issues titled `Task <ID>: <title>` appear in your project
- Issues are in the correct status column
- Moving files between folders updates the board

## Troubleshooting

### "please run: gh auth login"
- You haven't authenticated with GitHub CLI yet
- Run `gh auth login` and follow the prompts
- See Step 2 above for detailed instructions

### "your authentication token is missing required scopes [project read:project]"
- Your authentication doesn't have permission to manage GitHub Projects
- Run: `gh auth refresh -s project,read:project`
- This will open your browser to authorize the additional permissions
- See Step 3 above for details

### "docs/sprintbias.state not found"
- The task sync's structure check needs the project state file; run `./setup.sh` to restore it, then commit and push it

### "Unexpected pattern: docs/tasks/..."
- The task sync handles `backlog`, `next`, `doing`, `review` and `done`; other folders are skipped
- Task files must be named `<ID>-<name>.md`

### The run log names `GH_PROJECT_TOKEN`
- `PROJECT_NUMBER` is set and the `GH_PROJECT_TOKEN` secret is missing, so the run updated issues and labels and left the board alone
- Add the secret (Step 7), then run `./sprint.sh sync --all` to place every card

### "Task N is held by more than one file"
- Two or more task files share that ID, so the sync leaves its issue and board card as they are; every other task syncs as usual
- Run `./sprint.sh validate --fix` to give each file its own ID, then push; the next run syncs them

### "Status field not found on project"
- Complete Step 8 above so a single-select **Status** field exists
- Option names match folder names: `backlog`, `next`, `doing`, `review`, `done`

### "Could not add the status option"
- The label workflow adds a missing Status option when the PAT has Projects: Read and write; or add the option by hand (Step 8)

### Project not found
- Verify the `PROJECT_NUMBER` variable is correct
- Verify the `GH_PROJECT_TOKEN` secret holds a current PAT with Projects: Read and write
- Ensure the project is owned by the repository owner

### Workflow doesn't run
- The task sync runs on pushes to the repository's default branch that change `docs/tasks/**/*.md`, and on **Run workflow**
- Verify Actions are enabled (Settings → Actions → General)
- Run `./sprint.sh sync` from the default branch (`origin/HEAD`, or `main` when unset; `git remote set-head origin -a` sets it) with an `origin` remote; it stops with the fixing command otherwise

## Sharing the Board

Once set up, share your board with partners:

1. Go to your project URL
2. Click **⋯** → **Settings**
3. Under **Visibility**, choose:
   - **Private** - Only collaborators can see
   - **Public** - Anyone with the link can view (read-only for non-collaborators)
4. Share the project URL with your partners

## Label-to-Status Sync

File moves reach the board through the task sync itself. A second workflow (`sync-status-to-label.yml`) keeps the board in sync when someone applies a status label to an issue by hand. It uses your folder names as the source of truth, so adding a new folder creates a new status option.

See [Label-to-Project Status Sync Guide](github-label-project-sync.md) for details.

## Automation Summary

The workflows automatically:
1. Create the status labels (one per lifecycle folder, plus `unknown`) on first run
2. Create/update GitHub Issues from task files, with each task's Problem and Done when checklist
3. Update labels to match the task's folder
4. Close issues when tasks move to `done`, and reopen them when they move back
5. Add issues to your project board and set the Status column
6. Sync the board Status when a status label is applied by hand

**You just move files and push. Everything else is automatic.**
