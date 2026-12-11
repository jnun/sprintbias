# Sync

Offline-first sync between mobile clients and an API: what may work offline, the outbox, the cached lists, and the contract each platform's storage implements.

Updated: 2026-12-10

## Rules

- Classify every client write before you build it: an additive event, a stateful mutation, a reference read, or server-owned history. Why: The class decides whether it may work offline.
- Queue only additive events offline, such as a reading, a log entry or a new request. Why: Appending a fact never contends with another writer.
- Keep stateful mutations online until each one is a version-checked command. Why: An outbox slot makes a write that can conflict look conflict-free.
- Keep a registry of every client write with its class, and a test that fails on any unlisted write. Why: A new write cannot slip into the outbox unreviewed.
- Cache only the reference lists a field worker needs to find and pick records offline, and read history live. Why: A small cache stays fast, and history keeps one source of truth.
- Treat every cached value as advisory: warn against it and let the server decide. Why: An offline copy can be stale, and a capture made against it must still land.
- Name every record, list row, command and file by a UUIDv7 the device mints at capture. Why: Display numbers collide offline; UUIDs never do, and time-ordered ones keep database indexes compact.
- Use the device UUID as the idempotency key for the life of the record, across every retry, and never reuse it for a different payload. Why: A record lands once however often it is sent.
- Stamp tenant and author on the server from the session, and ignore them in a request body. Why: A device cannot file work under someone else.
- Run two engines with their own triggers: the outbox drain that sends, and the list check that refreshes. Why: A slow send never holds back fresh lists, and the reverse.
- Run each engine single-flight, and let a trigger that arrives mid-run join one follow-up run. Why: A burst of triggers costs one extra run, never a pile-up.
- Store the outbox in a durable local database with full synchronous writes. Why: The outbox may hold the only copy of a field worker's work.
- Delete an outbox row only after the server's answer for it verifies. Why: A lost or garbled answer re-sends instead of losing work.
- Record the owner user and tenant on every queued row, and send only the signed-in owner's rows. Why: Shared devices and tenant switches never send work under the wrong person.
- Keep queued work through sign-out and clear the cached lists and tokens. Why: Work belongs to its author and waits for them.
- Send any pending work for the current tenant before a tenant switch, and stop the switch while it waits. Why: A switch never strands or misfiles unsent work.
- Store session tokens readable after the device's first unlock and bound to this device, never restored to another. Why: Background sync runs while the phone is locked, and a backup never carries a live session.
- Send a client identity header on every API request: platform, version, build and commit. Why: Every request names the build that sent it.
- Ship a minimum-build gate in every public build, and hold the queues untouched while the gate is up. Why: No public build is ever one you cannot move, and no work is lost moving it.
- Freeze the wire contract once a build is public: add fields and endpoints, and serve a changed format beside the old one. Why: An installed app keeps calling the API exactly as it was built.
- Push the record first and upload its files on a separate queue afterward. Why: A large photo never blocks the record it belongs to.
- Give every retry loop a budget, and park a record for a person once it is spent. Why: Nothing loops forever and drains the battery.
- Share test vector files for every hash and wire format across the server and each client. Why: Each side proves it agrees with the others byte for byte.
- Run a convergence test that applies every kind of write and checks each served list equals the database. Why: It proves a device holding the current version holds exactly what the server would serve.

## Boundary

- Accepts from screens: additive captures with a device UUID, the event time with its zone, a typed payload and local file refs; and manual refresh requests.
- Accepts from the API: a manifest of list versions, full list snapshots with a hash and row count, and one verdict per pushed record.
- Returns to screens: each cached list whole, old or new, never half-applied; per-list standing; per-row queue state; the online or offline mode; and the last-synced time.
- Guarantees to the API: each record sent under its stable key, tenant named per request, and never more than one batch in flight per engine.
- Asks of the platform store: an outbox with one-transaction batch writes, a list store with an atomic swap per tenant and user, and a file queue that survives a crash.

## Dependencies

Need				Choose													Notes
Change detection	An integer version per list, moved by database triggers	Compare for equality only
Snapshot check		SHA-256 over a canonical row form						One format tag per version of the form
Transport			HTTPS and JSON with weak ETags and gzip					A 304 makes an unchanged check one small request
Record identity		UUIDv7 minted on the device								Server ledger unique per tenant
File upload			Presigned object-storage POST plus a confirm call		A device-minted asset id makes retries land once
Sync engine			Plain endpoints you own over HTTPS						A single-authority server settles conflicts itself, so it needs no CRDT
Local store			SQLite through the platform's library					WAL and full synchronous writes for queues
Background work		BGTaskScheduler on iOS, WorkManager on Android			Opportunistic; promise no cadence
Network status		NWPathMonitor on iOS, ConnectivityManager on Android	The path drives the offline mode
Field telemetry		A typed event reporter with a pluggable sink			Breadcrumbs for the timeline, events for failures

## Sources

- https://developer.android.com/topic/architecture/data-layer/offline-first — checked 2026-12-10
- https://www.rfc-editor.org/rfc/rfc9562 — checked 2026-12-10
- https://datatracker.ietf.org/doc/draft-ietf-httpapi-idempotency-key-header/ — checked 2026-12-10
- https://www.rfc-editor.org/rfc/rfc9110#name-conditional-requests — checked 2026-12-10
- https://builder.aws.com/content/3EumjoZascWd1oZiEgL8ORlv3qE/timeouts-retries-and-backoff-with-jitter — checked 2026-12-10
- https://www.sqlite.org/pragma.html#pragma_synchronous — checked 2026-12-10
- https://developer.apple.com/documentation/security/ksecattraccessibleafterfirstunlockthisdeviceonly — checked 2026-12-10
- https://developer.apple.com/documentation/backgroundtasks/bgtaskscheduler — checked 2026-12-10
- https://developer.android.com/develop/background-work/background-tasks/persistent — checked 2026-12-10
- https://docs.sentry.io/product/issues/issue-details/breadcrumbs/ — checked 2026-12-10
- Field decisions from a production FastAPI, Next.js, iOS and Android build — 2026-12-10
