# Operations

Pooling, transactions, timeouts, backups and restore, search and bulk import.

Updated: 2026-12-10

## Rules

- Choose the pool strategy with an explicit setting (pooled or nullpool), never from the environment name. Why: A long-lived server needs a reused pool, and only a serverless host needs none.
- Use a bounded pool with pool_pre_ping and a pool_recycle shorter than any network idle drop. Why: A burst queues for a connection instead of exhausting the server.
- Keep (pool_size plus max_overflow) times workers, summed over every app on the cluster, below max_connections with about 20 spare. Why: Migrations, backups and admin sessions still get in under load.
- Add PgBouncer when the budget runs short, before raising max_connections or growing pools. Why: Each server connection costs memory.
- Give work that runs while a request holds its connection, such as audit writes, its own small pool. Why: A second checkout from the request pool deadlocks under a burst.
- Set statement_timeout and idle_in_transaction_session_timeout on the app role or each connection, leaving postgresql.conf at its defaults. Why: A stuck query or open transaction cannot pin a worker, hold locks or block vacuum, and other sessions keep their own limits.
- Raise the statement timeout with SET LOCAL only for named heavy endpoints such as imports and exports. Why: The raise ends with the transaction and never leaks across the pool.
- Re-apply transaction-scoped settings, tenant context included, with set_config(..., true) on every transaction begin. Why: Batch jobs that commit often stay covered, pooled connections stay clean, and PgBouncer transaction pooling supports no session SET.
- Archive WAL continuously with archive_timeout at about one minute, and take a base backup every few hours. Why: Point-in-time restore loses about a minute at most, and shorter timeouts only bloat the archive.
- Take a custom-format pg_dump of each database and a pg_dumpall --globals-only every few hours, with a SHA-256 manifest. Why: One database or one table restores without rewinding the cluster.
- Dump the database before each deploy's migrations, name the file with the schema revision, and stop the deploy when the dump fails. Why: Every deploy has a known rollback point.
- Count a backup only after it uploads and pg_restore --list reads its table of contents, and send the success heartbeat only then. Why: A truncated or failed dump trips the stale-backup alarm, and restore drills prove the data.
- Alarm on a stale backup, a dump under a size floor, a dump under half its previous size and WAL segments waiting to archive. Why: Each one catches a different quiet failure.
- Store backups in versioned object storage with Object Lock and a retention period, in GOVERNANCE mode with no bypass permission for the writer, or COMPLIANCE mode where no one may shorten it. Why: A leaked writer credential cannot erase history.
- Run scheduled and pre-deploy backups under nice and ionice behind one shared lock. Why: Backups never overlap or starve the app.
- Restore with pg_restore --exit-on-error as a superuser or the owner of every object, into a new database beside the live one, verify it, then swap names during a short stop. Why: Row-level security and ownership restore whole, and the live data stays intact until the copy is proven.
- Set archive_mode off in a point-in-time restore before it starts, and take a fresh base backup once it is promoted. Why: A restored copy must never write into the production archive, and the new timeline needs a start.
- Drill a point-in-time restore on a schedule in a throwaway container, and check row counts and the schema revision. Why: Only a tested restore counts as a backup.
- Match search words as case-insensitive substrings with ILIKE, backed by a pg_trgm GIN index, any word matching, ranked by words matched and then by word-start matches. Why: People type fragments, the index serves unanchored patterns, and the best rows still come first.
- Escape %, _ and backslash in search input, bind the pattern as a parameter, and treat a blank search as no filter. Why: Input matches literally, and an empty box shows the whole list.
- Reach related-table fields in a search through EXISTS or IN subqueries. Why: A join multiplies rows and breaks counts and paging.
- End every list order on a unique column, count with the same filter, and cap the page size. Why: Pages never repeat or skip a row, and totals stay true.
- Stage a bulk import in a staging table, validate and fix rows server-side, then commit the clean rows. Why: Users correct conflicts before anything real is written.
- Load each lookup table once per import into a memory map. Why: One query per table beats one per row.
- Write each imported row inside its own SAVEPOINT, re-check uniqueness there, and commit once at the end. Why: One bad row fails alone and a concurrent duplicate is reported as a duplicate.

## Sources

- https://www.postgresql.org/docs/current/continuous-archiving.html — checked 2026-12-10
- https://www.postgresql.org/docs/current/runtime-config-wal.html — checked 2026-12-10
- https://www.postgresql.org/docs/current/runtime-config-client.html — checked 2026-12-10
- https://www.postgresql.org/docs/current/app-pgdump.html — checked 2026-12-10
- https://www.postgresql.org/docs/current/app-pgrestore.html — checked 2026-12-10
- https://www.postgresql.org/docs/current/pgtrgm.html — checked 2026-12-10
- https://docs.sqlalchemy.org/en/20/core/pooling.html — checked 2026-12-10
- https://www.pgbouncer.org/features.html — checked 2026-12-10
- https://github.com/wal-g/wal-g/blob/master/docs/PostgreSQL.md — checked 2026-12-10
- https://docs.aws.amazon.com/AmazonS3/latest/userguide/object-lock.html — checked 2026-12-10
- Field decisions from a production FastAPI, Next.js, iOS and Android build — 2026-12-10
