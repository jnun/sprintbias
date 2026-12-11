# Standards

A reference library of researched best practice, one folder per technology
layer. Each SprintBias update refreshes it with new rules and news. A standard
is a starting point: a project adopts a rule by copying it into its own guide in
`docs/guides/`, and that guide is the rule the project follows.

## Use

Step	How
Find	Match the layer the work touches in the table below. Read its README first, and a deep dive only for the topic at hand.
Adopt	Follow ## Adopt below: the layer's rules become the project's guide in docs/guides/.
Adapt	Edit the copy to fit the project. The project guide wins over the standard.
Refresh	After an update, compare each copied rule with the standard's Updated date and pull in what changed.

Rules follow best practice published by reliable third parties: standards
bodies, OWASP, NIST and official framework and platform docs. Field decisions
from real builds fill what those leave open, and yield where the two conflict.

Keep project edits in `docs/guides/`: this folder is framework, and each update
replaces it.

## Stacks

A stack adopts the layers on its row. Profile offers them once the stack is
known; any agent adopts one when the person asks ("adopt the auth standard").

Stack								Layers
FastAPI API							_cross-cutting, fastapi, db, auth, permissions, storage
Next.js web							_cross-cutting, nextjs, auth, permissions
API with native iOS and Android clients	_cross-cutting, fastapi, db, auth, permissions, storage, sync, mobile, ios, android

## Adopt

1. Check `docs/guides/<layer>.md` (the layer name without a leading underscore).
   When it exists, the layer is already adopted: leave it as written and stop.
2. Create it with a `# <Layer>` title, then copy the layer README's ## Rules and
   ## Sources. A layer without a README (_cross-cutting) copies ## Rules and
   ## Sources from each of its files.
3. Under the title, write one line per copied file:
   `From: docs/sprintbias/standards/<layer>/<file>.md, Updated <date>`, the date
   from that file's Updated: line. Refresh compares against it.
4. Add one line under ## Sources of truth in `docs/project.md`:
   **<Layer>:** `docs/guides/<layer>.md` — adopted from the <layer> standard.

A team that keeps its own document for a layer records a pointer instead and
copies nothing: **<Layer>:** `<their path>` — the team's own standard.

A layer the person defers or skips gets a line too, so the gap stays visible
and the next refresh offers it again: **<Layer>:** later — not adopted yet.

Each layer on the stack's row has one line, in one of these three forms.

## Layers

Files are .md in the layer folder. Work that crosses layers reads each one it touches.

Layer			Read when																		Files
_cross-cutting	Every change																	security, config-and-secrets, errors-and-logging, dependencies, contracts
auth			Sign-in, sessions, tokens, 2FA, password reset									README, sessions, native-tokens
permissions		Roles, capabilities, tenant isolation, row-level security						README, rbac, tenant-isolation
fastapi			API routes, response contract, async work, deploys								README, api-contract, async-and-operations
db				PostgreSQL schema, migrations, pooling, backups, search, imports				README, schema-and-migrations, operations
storage			Files in object storage: uploads, downloads, integrity, backups					README, uploads, integrity-and-backups
nextjs			The web client: pages, route guards, data fetching, forms, UI					README, auth-and-data-fetching, forms-and-ui
sync			Offline-first clients: outbox, cached lists, conflicts, online status			README, protocol, conflicts-and-status
mobile			Rules both native apps share: device sessions, pinning, store release			README, release-and-diagnostics
ios				Swift and SwiftUI apps: Keychain, local database, file cache, background work	README, keychain-and-local-storage
android			Kotlin and Compose apps: lifecycle, encrypted storage, Room, WorkManager		README, lifecycle-and-storage

## Shape

Each layer is a folder. Its `README.md` holds the core rules, the boundary
contract (what the layer accepts and returns) and the approved dependencies. A
deep dive gets its own file when a topic needs more than a few rules.

Part			Form
Header			Title, one line of scope, then Updated: the date of the last change.
Rules			One bullet per atomic rule: the path to follow, then Why: the reason.
Dependencies	A table of Need, Choose and Notes. README only.
Sources			The last section. One source per line, published sources first, each with the date it was checked.
