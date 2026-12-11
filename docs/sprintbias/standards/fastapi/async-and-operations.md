# Async and Operations

Concurrency, background work, idempotency, logging and deploy safety for a FastAPI service.

Updated: 2026-12-10

## Rules

- Write a handler as plain def when it calls sync database code, waits on a lock or uses a blocking client, and as async def only when every wait in it is awaited. Why: FastAPI runs def handlers and dependencies in the threadpool, while a blocking call in async def stalls every request on that worker.
- Run CPU-heavy work such as password hashing through run_in_threadpool from an async def handler. Why: A 250 ms hash on the event loop freezes the whole worker.
- Commit or roll back inside the threadpool call that took a row or advisory lock. Why: The lock is freed where it was taken, not at a teardown the blocked loop cannot reach.
- Roll back the session the moment a lock-holding handler raises. Why: A 4xx releases the row before the error leaves the route, not at dependency teardown.
- Hold one database connection per request for the whole request. Why: A mid-handler commit that checks out again on the event loop can block the worker for the full pool timeout.
- Give background tasks and audit writes their own connection pool. Why: FastAPI closes the request session after background tasks finish, so a second checkout from the same pool deadlocks under load.
- Enforce the handler rules with a test that walks every route and fails on an async def handler that can reach a lock or a sync call. Why: The rule holds as routes are added, not only when someone remembers.
- Use a bounded pool in every environment, chosen by an explicit setting, and size it so (pool size + overflow) × workers × environments stays under the database's max_connections. Why: Saturation queues requests on the pool timeout instead of exhausting the database.
- Set pool_pre_ping, a connect timeout, a statement timeout and an idle-in-transaction timeout on every connection, and raise the statement timeout only through a dependency for named heavy routes. Why: One slow query or stuck transaction cannot hold a connection forever.
- Open and close engines, clients and pools in lifespan code, not the deprecated startup and shutdown events, and check required services there. Why: A missing dependency stops startup in production instead of failing the first request.
- Send email and other side effects after the commit, and log a failed send without failing the request. Why: A delivery hiccup never undoes or errors a write the user already made.
- Accept an Idempotency-Key header on creates a client may retry, scoped to tenant, user and operation, and publish how long a key is remembered. Why: The IETF Idempotency-Key draft (an Internet-Draft, not yet an RFC) asks servers to document key expiry, and a retry after a dropped response returns the original record.
- Store the key with a fingerprint of the request in the create's own transaction under a unique index, replay a completed match, answer a reused key with a different body with 422, and answer a retry that arrives while the original still runs with 409. Why: These are the draft's status codes, and a failed create leaves no key behind.
- Record each webhook event id once in its own table, lock that row, and re-fetch the object from the provider before acting. Why: Redelivered or forged events change nothing twice.
- Stamp every request with a correlation id, accept an incoming one only when it matches a strict length and character pattern, and return it on the response and in the 500 body. Why: A user report joins the client, the logs and the trace, and a crafted header cannot inject log lines.
- Write logs as structured JSON through an encoder that escapes values, validate every client-supplied header you log against a strict pattern, and log a placeholder for a value that fails. Why: OWASP notes that parameterized logging alone does not stop CR/LF log injection.
- Strip query strings and token path segments from access log lines. Why: OWASP lists access tokens, session ids and sensitive query values among data to keep out of logs.
- Name the client build on every error log line. Why: A failure can be tied to the build that sent it, without a per-request log line.
- Initialize the error tracker (sentry-sdk) only when its DSN is set, with default PII collection off and one shared scrubber for events, transactions and breadcrumbs. Why: Tracking turns off cleanly, and cookies, headers, bodies and tokens never leave the server.
- Install development diagnostics such as a per-request SQL counter only outside staging and production, and keep them out of response headers. Why: Diagnostics never cost production time or expose internals.
- Build the real production images in CI on every pull request. Why: Dockerfile drift fails the pull request, not the live deploy.
- Ship each migration in the same commit as the model change, and run it in the deploy after a backup and before the containers restart. Why: Code never runs against a schema it does not expect, and a failed migration has a restore point.
- Check every required variable in each service's own config before the deploy touches the database. Why: A missing secret stops the deploy while nothing has changed.
- Deploy to staging first, exercise the changed feature there, then promote the same commit to production. Why: Production only receives what has already run.
- Set Uvicorn's forwarded-allow-ips to the reverse proxy's address range, and refuse to start in production when that range is unset or a wildcard. Why: Uvicorn warns that trusting the wrong clients lets them spoof their address, so rate limits and audit logs see the real client IP.

## Sources

- https://fastapi.tiangolo.com/async/ — checked 2026-12-10
- https://fastapi.tiangolo.com/advanced/lifespan/ — checked 2026-12-10
- https://fastapi.tiangolo.com/tutorial/background-tasks/ — checked 2026-12-10
- https://fastapi.tiangolo.com/tutorial/dependencies/dependencies-with-yield/ — checked 2026-12-10
- https://fastapi.tiangolo.com/advanced/behind-a-proxy/ — checked 2026-12-10
- https://docs.sqlalchemy.org/en/20/core/pooling.html — checked 2026-12-10
- https://datatracker.ietf.org/doc/draft-ietf-httpapi-idempotency-key-header/ — checked 2026-12-10
- https://docs.sentry.io/platforms/python/integrations/fastapi/ — checked 2026-12-10
- https://uvicorn.dev/settings/ — checked 2026-12-10
- https://cheatsheetseries.owasp.org/cheatsheets/Logging_Cheat_Sheet.html — checked 2026-12-10
- Field decisions from a production FastAPI, Next.js, iOS and Android build — 2026-12-10
