# Contracts

How services and clients agree on identity, codes, versions and retries.

Updated: 2026-12-10

## Rules

- Identify every record, file and path by a UUID, preferring UUIDv7 for database keys, and show human-readable numbers as labels only. Why: UUIDs can be minted offline without coordination, and time-ordered ones keep indexes compact.
- Authorize access to a record by the caller's permissions alone. Why: UUIDs are identifiers, not secrets.
- Store a stable code beside each display label, and match logic on the code. Why: Labels get renamed and translated; codes do not.
- Accept an Idempotency-Key on every create: answer 400 when a required key is missing, 409 while the first request is in flight, and 422 when the key comes back with a different payload. Why: A retried create lands once, and a misused key fails loudly.
- Retry automatically only reads and keyed writes, with exponential backoff, jitter, a cap and an overall budget. Why: Retries recover from blips without storms or endless loops.
- Honor Retry-After on 429 and 503 responses. Why: The server sets the pace it can take.
- Refuse unknown request fields with a 422. Why: A misspelled field fails loudly instead of being ignored.
- Change a public API only by adding, once any client build is public; put a breaking change under a new version. Why: Installed apps keep calling the API exactly as they were built.
- Retire an old version only after its traffic drains. Why: The last users on old builds keep working.
- Send a client identity header on every request: platform, version, build and commit; use it for diagnostics only. Why: Every request names the build that sent it.
- Ship a minimum-build signal in the first public client build. Why: Every build you ship can later be moved forward.
- Generate client types from the API schema, commit them, and fail CI when a fresh generation differs. Why: Client and server drift shows up in review.
- Share test vector files for every hash and wire format across the server and each client. Why: Each side proves agreement byte for byte.
- Send timestamps as RFC 3339 with an explicit offset, preferably Z, and money as decimal strings or integer minor units. Why: No float rounding, no time zone guessing and no locale guessing.

## Sources

- https://datatracker.ietf.org/doc/draft-ietf-httpapi-idempotency-key-header/ — checked 2026-12-10
- https://www.rfc-editor.org/rfc/rfc9110 — checked 2026-12-10
- https://www.rfc-editor.org/rfc/rfc9562 — checked 2026-12-10
- https://www.rfc-editor.org/rfc/rfc3339 — checked 2026-12-10
- https://builder.aws.com/content/3EumjoZascWd1oZiEgL8ORlv3qE/timeouts-retries-and-backoff-with-jitter — checked 2026-12-10
- Field decisions from a production FastAPI, Next.js, iOS and Android build — 2026-12-10
