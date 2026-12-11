# Sync Protocol

The wire contract: lists down, records up, idempotency, retries and versioning.

Updated: 2026-12-10

## Rules

- Serve each reference list as a full snapshot, with no deltas or tombstones: a row missing from the snapshot is gone. Why: Full snapshots have no cursor gaps, and a deletion needs no extra machinery.
- Give each tenant one integer version per list, moved by database triggers in the same transaction as the write. Why: No code path can change a list without moving its version.
- Move a list version only when a served field changes, and compare versions for equality only. Why: Quiet writes cost no download, and no client assumes a step of one.
- Bump versions by upsert, in one fixed key order. Why: An upsert fails loudly under row-level security, and one lock order cannot deadlock.
- Use a transaction-id cursor, never a timestamp, when a delta feed is unavoidable. Why: A timestamp cursor skips rows from long transactions that commit late.
- Serve one cheap manifest that holds only the version of each list the caller may read, and drop any local list it omits. Why: An unchanged check is one small request, and a lost permission clears its copy.
- Answer the manifest and each list with a weak ETag and a 304 before reading any rows. Why: Most checks find nothing new and cost almost nothing.
- Read a list's version, row count, hash and rows from one database snapshot. Why: The version describes exactly the rows served.
- Hash a canonical form of the parsed rows (fixed keys, sorted by UUID, fixed value spellings) and prefix the hash with a format tag. Why: The device recomputes it from the rows it stores.
- Compute the list hash on every full response, and keep it out of storage. Why: A stored hash can drift from the version it was paired with.
- Refuse a list over its row cap with an error, and never serve part of it. Why: A partial list looks complete to the device.
- Download each changed list into a shadow copy, verify hash and count, then swap it in one local transaction; discard it on any mismatch. Why: The visible list is always the whole old one or the whole new one.
- Store the manifest ETag only after every list it named has settled. Why: A list that failed is asked for again on the next check.
- Put a fast-changing field in its own small list. Why: A frequent change never re-downloads the large list.
- Push records in capped batches, each with its device UUID, and keep a ledger unique on that UUID and tenant; a replay returns the stored verdict, and a different payload under a used key is refused as 422. Why: A record lands once however often it is sent, and a reused key never hides a different record.
- Ledger only records that landed. Why: A rejected record can be fixed and resent under the same key.
- Land each record in its own savepoint, so a failure rejects that record only. Why: One bad record never blocks the batch.
- Leave a record out of the answer when a transient database error hits it, and have the device resend it. Why: A deadlock or timeout is not a verdict on the record.
- Return one verdict per record with its key, a reason code, the server id of the landed row and a content hash, and match answers by key. Why: Order is never trusted, and the device proves the server holds what it sent.
- Send the event time in UTC with the device's zone and offset, and derive the local day from those. Why: The day of the work survives late entry and travel.
- Retry transport errors, 5xx and unusable answers with capped exponential backoff from 2 seconds to about a minute, with full jitter, charging no record. Why: An outage or a deploy parks nothing, and many devices do not retry in step.
- Honor Retry-After on 429 and 503, and treat 401, 403 and 429 as answers about the caller, not the records. Why: A session, build or rate problem never parks good work.
- On any other whole-batch 4xx, split the batch in halves down to single records instead of resending it unchanged. Why: A 4xx repeats for the same request, and splitting finds the one bad record without losing the rest.
- Refresh the session after a 401 and resend the same request with the same ids, only under the session that first sent it. Why: A retry never goes out under the next user's token.
- Answer a build below the minimum with 403 and a Problem Details body carrying a stable update-required code, and exempt the manifest, health and sign-out. Why: 426 is reserved for protocol upgrades named in an Upgrade header, the device branches on the code, and a gated build can still learn a lowered floor and sign out.

## Sources

- https://www.rfc-editor.org/rfc/rfc9110#name-conditional-requests — checked 2026-12-10
- https://www.rfc-editor.org/rfc/rfc9110#name-retry-after — checked 2026-12-10
- https://www.rfc-editor.org/rfc/rfc9110#name-426-upgrade-required — checked 2026-12-10
- https://www.rfc-editor.org/rfc/rfc6585#section-4 — checked 2026-12-10
- https://www.rfc-editor.org/rfc/rfc9457 — checked 2026-12-10
- https://datatracker.ietf.org/doc/draft-ietf-httpapi-idempotency-key-header/ — checked 2026-12-10
- https://builder.aws.com/content/3EumjoZascWd1oZiEgL8ORlv3qE/timeouts-retries-and-backoff-with-jitter — checked 2026-12-10
- https://www.postgresql.org/docs/current/sql-createtrigger.html — checked 2026-12-10
- Field decisions from a production FastAPI, Next.js, iOS and Android build — 2026-12-10
