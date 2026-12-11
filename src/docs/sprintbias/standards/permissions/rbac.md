# Roles and Capabilities

The role grid, the authorization gate, route declarations and the endpoint inventory.

Updated: 2026-12-10

## Rules

- Declare each route's action explicitly; a search is a read and an import is a write, whatever the HTTP method. Why: The method guesses wrong for real operations.
- Raise at declaration time on an action outside read, write and delete. Why: A new verb cannot creep into the grid.
- Carve a sensitive step out as its own resource, such as records_approval.write beside records.write. Why: It is granted on its own without a new action.
- Split moving or assigning a record from editing it, as separate resources. Why: Field roles do their job while master data stays read-only to them.
- Default every protected route to tenant scope, and use own scope only where per-row ownership is the real rule, with the handler filtering to the caller's rows. Why: The gate fully enforces tenant scope, but admits any member under own scope.
- Model "edit any" against "edit your own" as two resources at tenant scope, with the handler checking the record's creator for the own grant. Why: Own scope would admit read-only roles too.
- Require an explicit self-scoped flag, with no default, on every self-service route. Why: Each one states whether the handler must scope to the caller's user id.
- Link every self-scoped route to a cross-user test by a marker naming the route, and fail CI on a missing or stray marker. Why: A promise the gate cannot check is proven by tests.
- Check the grant of any second resource a route creates inside the handler, and name it in the route summary. Why: One declared rule cannot cover a step that writes another resource.
- Declare a route that verifies its own signature or shared secret as public, with a comment naming the check, and refuse before touching data. Why: The gate has no principal to check there.
- Run the gate before request-body validation. Why: An unauthorized caller gets 401 or 403, never a 422 that probes the schema.
- Run the gate in enforce mode always, and keep a log-only mode only as an emergency rollback. Why: Log-only mode turns authorization off for everyone.
- Seed default tiers: admin holds all; manager holds operational writes, approvals and financial reads; a field role holds reads and its field writes; viewer holds reads; a new delete or sensitive resource goes to admin only. Why: Every tenant and every new grant starts least-privilege.
- Let a caller assign a role, send an invitation or grant an override only when they hold every permission it carries, and never to themselves. Why: No one hands out more than they hold.
- Let only an admin assign the admin role, invite an admin, or change or remove an admin. Why: Lower roles cannot promote themselves through a peer.
- Refuse, with 409, any change that leaves a tenant without an active admin, under a per-tenant lock. Why: A tenant always keeps someone who can manage it.
- Create a membership only by accepting an invitation, and change a role in place instead of adding a second one. Why: One path in, and one role per tenant.
- Read roles and overrides per request, with no cache. Why: A revoked grant takes effect on the next call.
- Add and grant permissions by slug, with upserts that update every owned column, in the migration and the seed together. Why: Every environment converges to the same grid.
- Delete permission slugs that no route enforces. Why: Dead slugs mislead anyone reasoning about access.
- Review each tenant's role assignments and overrides on a schedule, and remove grants nobody uses. Why: Privileges creep as people change jobs.
- Log every denial with principal, tenant, route and rule in one parseable format, and alert on bursts. Why: Denials reveal probing and broken grants.
- Keep staff permissions in a separate vocabulary on a separate app and process, and refuse at startup a staff route on the public app. Why: A routing mistake cannot expose a staff action.
- Show each action only when the caller holds the slug its endpoint enforces, and hide controls a role never holds. Why: Users meet no dead buttons.

## Sources

- https://cheatsheetseries.owasp.org/cheatsheets/Authorization_Cheat_Sheet.html — checked 2026-12-10
- Field decisions from a production FastAPI, Next.js, iOS and Android build — 2026-12-10
