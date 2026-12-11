# Tenant Isolation

How tenant-owned data stays inside its tenant: ownership columns, references, row-level security and the tests that prove it.

Updated: 2026-12-10

## Rules

- Give every tenant-owned table a required, indexed tenant_id from one shared model mixin. Why: A tenant table cannot be declared without its owner column.
- Keep the table classification in one machine-readable registry that the build check, the policy generator and the tests all import. Why: What is classified, enforced and tested cannot drift apart.
- Reference one tenant-owned row from another with a composite foreign key (ref_id, tenant_id) to a parent UNIQUE (id, tenant_id). Why: Cross-tenant links become impossible to store, not merely filtered.
- Leave references to global tables as single-column foreign keys. Why: Shared data belongs to no tenant.
- Find tenant-to-tenant references from foreign-key metadata, never from column names. Why: Look-alike cached columns are not references.
- Check a polymorphic link (a type plus an id) in the endpoint: the target exists in the caller's tenant, and a half-set pair is refused. Why: No foreign key can guard it.
- Delete through RESTRICT on tenant foreign keys, and clear a transient pointer with a column-list ON DELETE SET NULL (ref_id) that leaves tenant_id in place. Why: Removing a tenant or a parent is an explicit, audited step.
- Scope uniqueness to the tenant, as UNIQUE (name, tenant_id). Why: One tenant's names never collide with or reveal another's.
- Add tenant_id to an existing table as nullable, backfill parents before children, prove zero orphans and mismatches, then set NOT NULL and add the keys. Why: Each step is verified before the next locks it in.
- Turn on ENABLE and FORCE row-level security on every isolated table. Why: FORCE binds the table owner too.
- Write each policy with USING and WITH CHECK on the tenant column. Why: Reads and writes are both confined.
- Read the context in policies as NULLIF(current_setting('app.tenant_id', true), '')::uuid. Why: An unset or cleared value becomes NULL and matches nothing.
- Set the tenant and principal with set_config(name, value, true) or SET LOCAL, re-issued at the start of every transaction from a request-scoped holder. Why: Settings end with the transaction, so pooled connections never leak them, where a plain SET would persist.
- Generate policy SQL from the registry, apply a frozen snapshot in each migration, and pin migrated against generated in a test. Why: The enforced policy is the tested policy.
- Let membership and override rows be read by their own user or the active tenant, and written only in the active tenant. Why: No one can insert themselves into another tenant.
- Give per-user rows that span tenants a self-only policy on user_id. Why: A global table with no policy would show every user's rows.
- Protect global tables by grants alone: grant the runtime role SELECT, and write privileges only where the app writes. Why: A table without a policy has its grants as its only guard.
- Make append-only records refuse UPDATE, DELETE and TRUNCATE by revoked grants and a trigger that applies to every role. Why: Corrections become new rows, even for the owner.
- Create every view WITH (security_invoker = true), and restate it on each CREATE OR REPLACE VIEW. Why: A view otherwise reads as its owner and can skip the policies.
- Grant no policy exception by principal type; background jobs run as a system principal with a real tenant id. Why: Nothing on the request path can see all tenants.
- Assert a tenant the caller does not belong to only in the bootstrap writes: accepting an invitation, creating a first tenant and applying a verified payment webhook, each covered by a test. Why: The exceptions stay few, named and proven.
- Claim a globally unique value by inserting in a savepoint and retrying or answering one generic error, never by reading to check. Why: A read cannot see other tenants, and an answer must not reveal them.
- Run cross-tenant backfills as the owner inside one transaction that turns FORCE off and back on, with SET LOCAL row_security = off as a tripwire. Why: The bypass is explicit and restored even on rollback.
- Fail the deploy unless the app connects as a role with rolsuper and rolbypassrls both false, matched by attributes, never by name. Why: Without that role the database backstop is silently off.
- Prove isolation with a generated test that reads and writes another tenant on every isolated table as a non-bypass role, checks pg_class and pg_policies against the registry, runs two tenants over reused pooled connections, and calls every route as tenant A with tenant B's ids. Why: New tables, missing policies, leaked context and new routes are all caught.

## Sources

- https://www.postgresql.org/docs/current/ddl-rowsecurity.html — checked 2026-12-10
- https://www.postgresql.org/docs/current/sql-createpolicy.html — checked 2026-12-10
- https://www.postgresql.org/docs/current/sql-createview.html — checked 2026-12-10
- https://www.postgresql.org/docs/current/functions-admin.html — checked 2026-12-10
- https://www.postgresql.org/docs/current/sql-createtable.html — checked 2026-12-10
- https://www.postgresql.org/docs/current/ddl-priv.html — checked 2026-12-10
- https://www.postgresql.org/docs/current/runtime-config-client.html — checked 2026-12-10
- https://cheatsheetseries.owasp.org/cheatsheets/Multi_Tenant_Security_Cheat_Sheet.html — checked 2026-12-10
- Field decisions from a production FastAPI, Next.js, iOS and Android build — 2026-12-10
