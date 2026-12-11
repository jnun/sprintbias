# Schema and Migrations

Schema conventions, migration rules, database roles and the upgrade cutover.

Updated: 2026-12-10

## Rules

- Scaffold each revision with the migration tool's CLI, then write and review its body by hand. Why: Hand-made revision ids collide and break the chain.
- Write every migration to converge: re-running it from any starting state ends in the same canonical state. Why: A partial or repeated run never leaves drift.
- Write DDL with IF NOT EXISTS and IF EXISTS guards in explicit SQL, and check an existing object's type, default and nullability before skipping it. Why: IF NOT EXISTS matches by name only, so the existing object may differ.
- Guard every backfill UPDATE with IS DISTINCT FROM. Why: A re-run touches zero rows.
- Seed reference data with ON CONFLICT (key) DO UPDATE SET for every owned column, and re-run the seeds on each deploy. Why: Drifted lookup rows converge back to canonical.
- Add a column with a non-volatile DEFAULT in one ALTER TABLE, and backfill existing rows in the same migration when you SET DEFAULT on a column that already exists. Why: ADD COLUMN fills existing rows without a rewrite, while SET DEFAULT applies only to later writes.
- Change a column type with ALTER TYPE ... USING after checking the current type. Why: An assumed old type fails or keeps the wrong one.
- Retire tables and columns by leaving them in place, and drop one only with a reviewed marker that a CI gate checks in upgrade paths. Why: A drop destroys production data for good.
- Start a destructive or constraining migration with a preflight query that raises and names each offending row. Why: The migration stops cleanly before it half-applies.
- Run each migration in its own transaction, with transaction_per_migration turned on. Why: A failure rolls back that revision alone, and an autocommit block commits only its own revision.
- Set a short lock_timeout, below statement_timeout, in migrations that alter busy tables, and retry on timeout. Why: A blocked ALTER fails fast instead of queueing every query behind it.
- Build indexes on large live tables with CREATE INDEX CONCURRENTLY outside the migration transaction, and drop and rebuild any INVALID index a failed build leaves. Why: Writes continue while the index builds, and an invalid index still slows every write.
- Give every constraint and index a name through a MetaData naming convention. Why: Code and migrations match violations and drops by a predictable name.
- Write a downgrade that returns to the prior canonical state, and run upgrade and downgrade locally before merging. Why: The downgrade is proven before anyone needs it.
- Use the ORM's create_all only to bootstrap an empty development database. Why: The migration chain stays the one authority for schema.
- Back a normalized identity, such as a lowercased trimmed name, with a unique expression index, and test that the app computes the same key. Why: The app check and the index can never disagree.
- Add a foreign key or check constraint to a large table as NOT VALID, then run VALIDATE CONSTRAINT as its own step. Why: Validation takes a lock that lets reads and writes continue.
- Choose delete rules on purpose: CASCADE for owned children, RESTRICT for ledger and history references, NO ACTION for user attribution columns. Why: Deleting a parent never erases records others depend on.
- Have the owner role own the schema as NOSUPERUSER and NOBYPASSRLS in deployed environments. Why: Even migrations stay under the isolation rules.
- Create the runtime role as LOGIN NOSUPERUSER NOBYPASSRLS NOCREATEDB NOCREATEROLE with table-level DML grants only. Why: Row-level security binds to a role that cannot bypass it.
- Create roles in migrations without a password, and set the password and LOGIN in a provisioning step. Why: A password in SQL text can land in migration history, client history and the server log.
- Verify the runtime role's attributes on every deploy, and abort before the new code starts when they are unsafe. Why: A silent superuser connection would skip every policy.
- Revoke CONNECT and TEMPORARY on each database from PUBLIC, and grant them to that environment's roles only. Why: Roles of one environment cannot open another's database.
- Give a cross-tenant admin reader its own role: BYPASSRLS, SELECT-only grants on an allowlist of columns, default_transaction_read_only on as a second guard, and a connection limit. Why: The grants keep it read-only, since any session can turn the read-only default off.
- Cut over a risky schema change on a restored copy of production first, then staging, a soak, then production. Why: Real data proves the migration before users depend on it.

## Sources

- https://alembic.sqlalchemy.org/en/latest/naming.html — checked 2026-12-10
- https://alembic.sqlalchemy.org/en/latest/autogenerate.html — checked 2026-12-10
- https://alembic.sqlalchemy.org/en/latest/api/runtime.html — checked 2026-12-10
- https://www.postgresql.org/docs/current/sql-altertable.html — checked 2026-12-10
- https://www.postgresql.org/docs/current/sql-createtable.html — checked 2026-12-10
- https://www.postgresql.org/docs/current/sql-createindex.html — checked 2026-12-10
- https://www.postgresql.org/docs/current/runtime-config-client.html — checked 2026-12-10
- https://www.postgresql.org/docs/current/sql-createrole.html — checked 2026-12-10
- https://www.postgresql.org/docs/current/ddl-priv.html — checked 2026-12-10
- https://www.postgresql.org/docs/current/ddl-rowsecurity.html — checked 2026-12-10
- Field decisions from a production FastAPI, Next.js, iOS and Android build — 2026-12-10
