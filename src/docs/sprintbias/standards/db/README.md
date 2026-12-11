# Database

How an application stores, changes and protects its data in PostgreSQL.

Updated: 2026-12-10

## Rules

- Keep PostgreSQL as the single source of truth for persistent data. Why: One engine to back up, secure and reason about.
- Run the same supported PostgreSQL major version in development, CI and production, each on its current minor release. Why: Behavior differs between majors, and minor releases carry security and bug fixes.
- Keep sessions, rate limits and lockouts in PostgreSQL until a measured need adds a cache. Why: Each extra service adds hosting, backups and attack surface.
- Change the schema only through versioned migrations committed with the model change. Why: A hand edit never reaches the other environments.
- Run migrations automatically on deploy, after a backup and before the new code serves traffic. Why: Every environment reaches the same schema the same way.
- Connect request-serving code as a restricted runtime role, apart from the owner role that runs migrations. Why: Least privilege and tenant isolation both depend on the split.
- Read connection strings, role names and pool settings from the environment. Why: Each environment tunes them without a code change.
- Use bound parameters for every value in a query, and map identifiers such as sort columns and directions through a fixed allow-list. Why: Parameters are the primary defense against SQL injection, and identifiers cannot be bound.
- Connect over TLS with sslmode=verify-full for any connection that leaves the host. Why: Encryption alone does not prove the server is the right one.
- Give every row a UUID identity, UUIDv7 by default and v4 where creation time must stay hidden, and address records by it in APIs and URLs. Why: A UUID is stable and reveals no counts, v7 keeps indexes compact, and access is still checked on every request.
- Keep human-readable numbers and tags as display text and search terms, and resolve them to the UUID once at the edge. Why: Editable labels and numbers make poor keys.
- Store stable identifiers (a code, a slug, a flag) beside display labels, and match logic on the identifier. Why: A label can be renamed at any time.
- Use timestamptz for points in time and NUMERIC or integer minor units for money. Why: No time zone guesswork and no float rounding.
- Let a constraint decide uniqueness: insert inside a SAVEPOINT and handle the violation by constraint name. Why: A read-before-write check misses concurrent writes and rows hidden by row-level security.
- Record every table's ownership (tenant, user or global) in code, and fail the build on an unclassified table. Why: Isolation is decided on purpose, never inferred from a name.
- Reference same-tenant rows through a composite foreign key on (id, tenant_id). Why: The database refuses a cross-tenant link the app forgot to check.
- Allocate globally unique business numbers from a PostgreSQL sequence. Why: MAX plus one races, and row-level security hides rows it must count.
- Copy values that change over time, such as rates and codes, onto the record when it is written. Why: History keeps the values it was made with.
- Make ledger and history tables append-only, with grants that omit UPDATE and DELETE and triggers that refuse them. Why: Accounting records stay provable.
- Soft-delete records that history, accounting or other records depend on. Why: References stay valid and removal stays auditable.
- Log database errors in full on the server and answer clients with a plain message. Why: SQL text leaks schema and data.
- Back up continuously, encrypted, to off-host storage that the database host can write but never read or delete. Why: A compromised or lost host cannot take or read the backups.

## Boundary

- Accepts typed values from the service layer through the ORM or bound parameters, inside one transaction per request.
- Accepts the request's tenant and principal as transaction-scoped settings set before any tenant table is read.
- Returns rows filtered to the caller's tenant, ordered by a stable key, with a real total for paged lists.
- Guarantees constraints, foreign keys and row-level security hold whatever code path writes.
- Reports a constraint violation by constraint name, so the caller maps it to a clear error.
- Never returns SQL text, connection details or another tenant's existence to a caller.

## Dependencies

Need					Choose					Notes
Database				PostgreSQL 16 or newer	A supported major, same in every environment, on its current minor; postgres alpine image for local and CI
ORM						SQLAlchemy 2.x			Typed models are the source for migration scaffolds
Migrations				Alembic					Scaffold every revision with the CLI; turn on compare_server_default (compare_type is on by default)
Driver					psycopg 3				The current generation for new projects; psycopg2 is for legacy code; pass timeouts through connection options
Pool					SQLAlchemy QueuePool	NullPool only for a truly serverless host
Connection multiplexing	PgBouncer				Add when processes times pool size nears max_connections
Physical backup			WAL-G					Continuous WAL archive plus base backups for point-in-time restore
Logical backup			pg_dump and pg_restore	Custom format; pg_dumpall globals for roles
Backup storage			S3 with Object Lock		Versioned, GOVERNANCE mode with no bypass permission for the writer role; COMPLIANCE where no one may shorten retention

## Sources

- https://cheatsheetseries.owasp.org/cheatsheets/SQL_Injection_Prevention_Cheat_Sheet.html — checked 2026-12-10
- https://cheatsheetseries.owasp.org/cheatsheets/Database_Security_Cheat_Sheet.html — checked 2026-12-10
- https://www.postgresql.org/docs/current/ddl-rowsecurity.html — checked 2026-12-10
- https://www.postgresql.org/docs/current/libpq-ssl.html — checked 2026-12-10
- https://www.postgresql.org/docs/current/functions-uuid.html — checked 2026-12-10
- https://www.postgresql.org/support/versioning/ — checked 2026-12-10
- https://wiki.postgresql.org/wiki/Don't_Do_This — checked 2026-12-10
- https://www.rfc-editor.org/rfc/rfc9562.html — checked 2026-12-10
- https://www.psycopg.org/ — checked 2026-12-10
- https://alembic.sqlalchemy.org/en/latest/autogenerate.html — checked 2026-12-10
- https://docs.sqlalchemy.org/en/20/core/pooling.html — checked 2026-12-10
- https://docs.aws.amazon.com/AmazonS3/latest/userguide/object-lock.html — checked 2026-12-10
- Field decisions from a production FastAPI, Next.js, iOS and Android build — 2026-12-10
