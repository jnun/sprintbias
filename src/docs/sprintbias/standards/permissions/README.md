# Permissions

Who may do what with which tenant's data: roles, capabilities, the authorization gate and multi-tenant isolation.

Updated: 2026-12-10

## Rules

- Decide authorization in one app-level gate that runs before every handler. Why: One place to read, test and audit every access decision.
- Keep two layers apart: the database decides whose data a row is, the app gate decides what the caller may do with it. Why: Each layer stays small, and neither carves exceptions into the other.
- Give every route exactly one declared rule kind: protected, public, self-service, platform or staff. Why: Every access choice is deliberate and visible at the route.
- Deny any route that declares no rule, and fail the build when one exists. Why: A forgotten declaration fails closed and never ships.
- Store roles and grants as data: a role by permission grid, with sparse per-user overrides. Why: Access changes at runtime without a deploy.
- Give a user exactly one role per tenant. Why: Authorization is one lookup, never a union of roles.
- Check permissions by stable slugs in the form resource.action. Why: Role names and display labels change; slugs do not.
- Limit actions to read, write and delete, and model a sensitive operation as its own resource. Why: A small vocabulary keeps the grid auditable.
- Check access to the specific object on every request: its tenant first, then its owner or relationship wherever the grant depends on one. Why: A role alone misses object-level access, the root of insecure direct object references.
- Derive the active tenant on the server from a confirmed membership, treating any client-supplied tenant id as a selector only. Why: A forged tenant id can select only the caller's own tenants.
- Answer 404 for a tenant id or object id outside the active tenant. Why: The answer never reveals that the item exists in another tenant.
- Back the app filter with forced row-level security in the database, on a runtime role that is not a superuser and has no BYPASSRLS. Why: A forgotten filter returns nothing instead of another tenant's rows.
- Read an unset tenant context as no tenant, which matches no rows and permits no writes. Why: A request that never set its context gets nothing.
- Classify every table explicitly as tenant-owned, per-user, global, tenant root or view, and fail the build on an unclassified one. Why: No table gets isolation, or loses it, by accident.
- Key every cache entry that varies by tenant with the tenant id, and authorize the request before reading it. Why: Key separation keeps tenants apart, and authorization still decides access.
- Keep platform staff as a separate identity, signed in to a separate service on a private network. Why: No product account or route can reach across tenants.
- Run cross-tenant work off the request path, as explicitly authorized and audited operator tools. Why: Nothing reachable from the app role can see all tenants.
- Send service accounts through the same gate as people, each holding one tenant and one role or confined to global data. Why: Machines get no side door.
- Treat client-side gating as user experience, with the API as the enforcement point. Why: Clients are under the caller's control.
- Give clients one endpoint that returns the caller's effective permissions in the active tenant. Why: Every client gates on the same set the API enforces.
- Generate the endpoint security inventory from the live route table, and fail CI when the committed copy drifts. Why: The inventory can never go stale.
- Ship a test with every gated endpoint: a role without the grant is denied, a role with it passes. Why: The grid is proven per route, not assumed.
- Run a cross-tenant test over every tenant-scoped route, with another tenant's ids in the path. Why: It proves the handler code, not only the database policy.
- Answer a refusal with a generic code that names no permission slug and no other tenant. Why: Refusals leak nothing about the grid or other tenants.

## Boundary

- Accepts an authenticated principal from the authentication layer: a user session, a service-account key or a staff session.
- Accepts the requested active tenant, from a header, a token claim or the earliest membership, in that order, and confirms the membership.
- Accepts each route's declared rule: kind, resource, action and scope.
- Returns 401 with no principal, 403 for a known principal without the grant, 404 for a tenant or object outside the active tenant, or allows the request.
- On allow, hands the handler the resolved tenant, principal and effective permission set.
- Guarantees every database transaction in the request carries the tenant and principal settings the row policies read.

## Dependencies

Need								Choose																Notes
Tenant isolation in the database	PostgreSQL row-level security										ENABLE and FORCE on every isolated table
Per-transaction tenant context		set_config with is_local true, re-issued by an ORM begin listener	SQLAlchemy event listener in a Python stack; plain SET persists on a pooled connection
Schema, policy and grant changes	Alembic																Apply policies as a frozen snapshot of generated SQL
Gate and route declarations			FastAPI app-level dependency plus a route decorator					Any framework with a global pre-handler hook works
Authorization tests					pytest																A marker links each cross-user test to its route
Client permission checks			One effective-permissions endpoint plus a check per client			Web hook and phone stores read the same set

## Sources

- https://cheatsheetseries.owasp.org/cheatsheets/Authorization_Cheat_Sheet.html — checked 2026-12-10
- https://cheatsheetseries.owasp.org/cheatsheets/Multi_Tenant_Security_Cheat_Sheet.html — checked 2026-12-10
- https://www.postgresql.org/docs/current/ddl-rowsecurity.html — checked 2026-12-10
- https://www.postgresql.org/docs/current/functions-admin.html — checked 2026-12-10
- Field decisions from a production FastAPI, Next.js, iOS and Android build — 2026-12-10
