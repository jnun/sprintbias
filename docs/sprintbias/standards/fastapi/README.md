# FastAPI

How a FastAPI service is laid out, what it accepts, and what it promises the web and mobile clients that call it.

Updated: 2026-12-10

## Rules

- Lay the service out as routers, schemas, models, services and middleware, with business logic in services. Why: A handler stays a thin adapter, and v1 and v2 handlers can share one service.
- Mount every route under a version prefix fixed in code, such as /api/v1, and keep the health checks unprefixed. Why: The prefix is part of the contract, not a setting that can drift per environment.
- Give every route a one-line summary and a Pydantic response model. Why: The OpenAPI document becomes the typed contract clients generate from.
- Take every write body as a Pydantic schema that lists the editable fields, with extra="forbid". Why: A body can never set the tenant, totals, audit fields or any field the server owns.
- Take the tenant and the acting user from the authenticated context, never from the request body. Why: A client cannot write into another tenant by naming it.
- Identify records by a stable UUID in every path, filter and body field, and treat editable labels as display only. Why: A rename never breaks a link, a sync or a shipped client.
- Compute each derived field and its matching filter in one server module, and return it as a stable code. Why: Clients show the server's answer and never re-derive it differently.
- Read "today" for business rules from one clock helper that returns the UTC day. Why: The host zone and the database session zone stop disagreeing about dates.
- Let clients send their time zone in an optional header, and record it on dated records when present. Why: A record keeps the zone it was made in, and a missing header still works.
- Generate client types from the in-process OpenAPI document, with no server or network, and fail CI when the committed types are stale. Why: Front end and back end cannot drift apart silently.
- Serve /docs, /redoc and /openapi.json outside production only. Why: Production publishes no map of its surface, and the in-process document still drives codegen.
- List allowed browser origins, methods and headers explicitly whenever credentials are allowed, and stop at startup on a wildcard. Why: FastAPI's CORS docs forbid "*" with credentials, and a wildcard would let any site call the API as the user.
- Cap request bodies in a pure ASGI middleware that counts bytes as they stream, answering 413. Why: An oversized body is refused before it is buffered, whatever Content-Length claims (OWASP API4).
- Compress responses at exactly one layer: the reverse proxy when one fronts the app, or GZipMiddleware when the app serves clients directly. Why: Compressing twice wastes CPU, and one owner keeps the no-compression list for secret-bearing routes in one place.
- Write new middleware as pure ASGI rather than BaseHTTPMiddleware. Why: Starlette documents that BaseHTTPMiddleware breaks contextvars propagation and recommends pure ASGI middleware for full control.
- Parse every numeric setting with a named range, and stop at startup when a set value is empty, malformed or out of range. Why: A bad value fails the deploy instead of being clamped into a silent surprise.
- Run one Uvicorn process per container when an orchestrator replicates containers, and --workers on a single host, started with the exec form from a digest-pinned official Python image. Why: FastAPI's deployment docs leave replication to the cluster, and exec form lets lifespan cleanup run on shutdown.
- Read a client identity header (platform, version, build, commit) for diagnostics only, and never authorize on it. Why: It is client-supplied; it counts and moves builds, it does not grant anything.
- Serve a liveness check that answers 200 while the process can serve, and a readiness check that answers 503 when the database does not; point the load balancer and deploy preflight at readiness. Why: A database outage takes instances out of rotation instead of restarting every replica, as Kubernetes probe guidance warns.
- Measure every performance change with one harness that reports p95 latency, SQL statements per request and bytes on the wire. Why: Before-and-after numbers stay comparable across changes.

## Boundary

- Accepts JSON bodies validated by Pydantic schemas, authenticated by cookie (web) or bearer token (native), with optional client identity and time zone headers.
- Returns typed JSON payloads documented in OpenAPI, and every error in one machine-readable shape with a stable code.
- Guarantees that a path a public mobile build calls keeps its fields, types, codes and status codes until that build is retired.
- Hands persistence to the database layer, authorization to the permissions layer, and file bytes to the storage layer.
- Emits a correlation id on every response and structured logs keyed by it.

## Dependencies

Need				Choose									Notes
Web framework		FastAPI									Async-capable, OpenAPI from type hints
ASGI server			Uvicorn									fastapi run or uvicorn; one process per container under an orchestrator; set forwarded-allow-ips to the proxy range
Validation			Pydantic v2								extra="forbid" on write schemas; Decimal serializes as a string
ORM					SQLAlchemy 2							Sync sessions are fine; plain def handlers run in the threadpool
Postgres driver		psycopg 3								Set connect, statement and idle-in-transaction timeouts per connection
Migrations			Alembic									Autogenerate revisions; ship the migration with the model change
Lock file			pip-tools (pip-compile)					requirements.in compiled to a pinned requirements.txt
Compression			Proxy gzip, or Starlette GZipMiddleware	One layer only; Starlette defaults are minimum 500 bytes and level 9
Client types		openapi-typescript						Generated from the in-process document; CI checks freshness
Error tracking		sentry-sdk								Off when the DSN is unset; default PII collection off; one shared scrubber
Vulnerability scan	pip-audit								Runs in CI against the lock file
Tests				pytest									Integration tests against a running API, plus a unit suite

## Sources

- https://fastapi.tiangolo.com/async/ — checked 2026-12-10
- https://fastapi.tiangolo.com/deployment/docker/ — checked 2026-12-10
- https://fastapi.tiangolo.com/deployment/server-workers/ — checked 2026-12-10
- https://fastapi.tiangolo.com/tutorial/cors/ — checked 2026-12-10
- https://starlette.dev/middleware/ — checked 2026-12-10
- https://uvicorn.dev/deployment/ — checked 2026-12-10
- https://kubernetes.io/docs/concepts/configuration/liveness-readiness-startup-probes/ — checked 2026-12-10
- https://api-security.owasp.org/editions/2023/en/0xa4-unrestricted-resource-consumption — checked 2026-12-10
- https://docs.f5.com/nginx/admin-guide/web-server/compression/ — cited 2026-12-10
- Field decisions from a production FastAPI, Next.js, iOS and Android build — 2026-12-10
