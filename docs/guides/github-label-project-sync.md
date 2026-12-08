# Label-to-Project Status Sync

Automatically update your GitHub Project board when someone applies a status label to an issue by hand. Moving a task file updates the board through the task sync itself; this workflow covers labels people apply on GitHub.

## What This Does

Your task folders are the single source of truth:

```
docs/tasks/backlog/  →  "backlog" label  →  "backlog" project status
docs/tasks/next/     →  "next" label     →  "next" project status
docs/tasks/doing/    →  "doing" label    →  "doing" project status
docs/tasks/review/   →  "review" label   →  "review" project status
docs/tasks/done/     →  "done" label     →  "done" project status
```

No hardcoded mapping. Add `docs/tasks/qa/` and `qa` becomes a valid label and project status automatically.

## How It Works

1. Someone applies a label to a GitHub issue
2. GitHub Actions fires `sync-status-to-label.yml`, which calls the reusable `sync-status-to-label-reusable.yml` in the SprintBias repo
3. The workflow reads the folder names under `docs/tasks/` on the default branch to discover valid statuses
4. If the label matches a folder name, it adds the issue to the project board and sets its Status. Names match in any letter case, so a `Doing` label or a `Done` option serves its folder
5. If the board's Status field has no option for that folder yet, the workflow adds one in gray and keeps every existing option and its cards
6. Once the Status is set, the other status labels come off, along with `unknown` and `completed` (one status at a time)

A label that matches no folder is skipped, and so is every label in a repo with no `docs/tasks/` folder or no `PROJECT_NUMBER` variable: the run stays green with one notice. A status label added together with another label (`bug`, a priority) still updates the board. The run summary reads updated, skipped (with the reason) or failed.

**No webhook setup required.** GitHub Actions responds to label events natively — there is nothing to configure on the GitHub website beyond the items below.

## Prerequisites

You need a GitHub Project board owned by the repository owner, a user or an organization. Both workflows share one variable (`PROJECT_NUMBER`) and one secret (`GH_PROJECT_TOKEN`), so if you already set up the board for task sync, this workflow is ready. If not, see [GitHub Projects Kanban Board Setup](github-projects-setup.md) for the full walkthrough.

## Setup

### 1. Create a GitHub Project (if you don't have one)

```bash
gh project create --owner @me --title "MyProject Task Board"
```

For an organization repo, use `--owner your-org`. Note the project number from the output URL (e.g., `https://github.com/users/you/projects/3` → number is `3`).

### 2. Create a Personal Access Token (PAT)

1. Go to: https://github.com/settings/tokens?type=beta
2. Click **Generate new token** (fine-grained)
3. Configure:
   - **Token name**: `SprintBias-project-automation`
   - **Expiration**: Your preference
   - **Repository access**: Select your repo
   - **Permissions**:
     - Repository → Issues: **Read and write**
     - Account → Projects: **Read and write**
4. Click **Generate token** and copy it

### 3. Add the secret and variable to your repository

Go to your repo → **Settings** → **Secrets and variables** → **Actions**:

**Secret** (Secrets tab → New repository secret):
- Name: `GH_PROJECT_TOKEN`
- Value: the PAT you just created

**Variable** (Variables tab → New repository variable):
- Name: `PROJECT_NUMBER`
- Value: your project number (e.g., `3`)

### 4. Verify

Apply a `backlog` label to any issue in your repository. Go to **Actions** and confirm the "Sync Labels to Project Status" workflow runs. Check your project board — the issue should appear in the correct column.

## Adding Custom Statuses

Create the folder with a placeholder so git tracks it:

```bash
mkdir docs/tasks/qa && touch docs/tasks/qa/.gitkeep
```

Push to your default branch. The next time a `qa` label is applied to an issue, the workflow will:
1. See that `qa` matches the `docs/tasks/qa/` folder
2. Add a gray `qa` option to the board's Status field (if it doesn't exist)
3. Set the issue's status to `qa`

The task sync handles only the built-in folders (`backlog`, `next`, `doing`, `review`, `done`), so a custom status is one you apply by label.

## How This Relates to Task Sync

Two workflows, two responsibilities:

| Workflow | Trigger | What it does |
|----------|---------|-------------|
| `sync-tasks-to-issues.yml` | Push to the default branch changing `docs/tasks/**/*.md`, or Run workflow | Creates/updates issues, applies labels, sets board Status when `PROJECT_NUMBER` and `GH_PROJECT_TOKEN` are set |
| `sync-status-to-label.yml` | Label applied to issue | Updates project board status |

The task sync applies its labels with `GITHUB_TOKEN`, and GitHub starts no workflow from `GITHUB_TOKEN` events. So the task sync sets board Status itself in the same run, and this workflow handles labels people apply by hand.

## Troubleshooting

### Workflow doesn't run
- Confirm `sync-status-to-label.yml` exists in `.github/workflows/`
- The workflow only triggers on label events — it won't run on push
- Labels applied by the task sync don't trigger it; the task sync sets the board itself (see above)

### "PROJECT_NUMBER is not set"
- The run skipped with this notice: add the `PROJECT_NUMBER` repository variable (Setup step 3) to sync labels to a board

### "GH_PROJECT_TOKEN is not set"
- The run skipped green with this warning and left the board as it was: add the `GH_PROJECT_TOKEN` secret (Setup step 3) to sync labels to a board

### "PROJECT_NUMBER must be numeric"
- Set the `PROJECT_NUMBER` variable to the number in your project's URL

### "Project not found"
- Verify `PROJECT_NUMBER` is set correctly in repository variables
- Verify the `GH_PROJECT_TOKEN` secret holds a current PAT whose owner has access to the project
- The workflow looks under the repository owner; the project must belong to that user or organization

### "Status field not found on project"
- Your project needs a field called **Status** (type: single select)
- New GitHub Projects create this by default, but check Settings → Custom fields

### "Could not add the status option"
- The PAT needs Account → Projects: Read and write; regenerate it with that permission
- Organization projects may require admin-level access to change fields
- Or add the option by hand: Project Settings → Custom fields → Status

### "GH_PROJECT_TOKEN could not read issue"
- The PAT cannot see this repository; give it Repository → Issues: Read and write on this repo (Setup step 2)

### Labels not being cleaned up
- The workflow removes conflicting status labels using `GITHUB_TOKEN`, and only after the board Status is set; a failed or skipped run leaves the labels as they were
- When that edit fails, the run stays green and warns "Could not remove status labels from #N", naming the labels to remove by hand
- `GITHUB_TOKEN` label changes do NOT re-trigger this workflow (GitHub's built-in infinite-loop prevention)
