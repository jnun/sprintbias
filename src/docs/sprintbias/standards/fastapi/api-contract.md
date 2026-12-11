# API Contract

Response shape, errors, pagination, caching and backward compatibility with mobile builds already in users' hands.

Updated: 2026-12-10

## Rules

- Use one body shape for every JSON response the API returns, and declare it on each route. Why: Every client decodes one shape, and generated types cover every route.
- Return errors as RFC 9457 Problem Details (application/problem+json) with a stable type URI and a matching code extension member, per the cross-cutting standard. Why: RFC 9457 makes type the primary identifier and tells clients to read extensions, never the detail text.
- Answer unmatched routes in the same error shape: 404 with a no-such-route code, and 405 with the Allow header. Why: A client never meets the framework's raw default body.
- Return 422 validation errors in the same shape, with Cache-Control: no-store. Why: The error echoes the request body, which can hold a password or token.
- Put the facts a client acts on in typed error data, and declare that schema on the route. Why: A client can show a limit or offer a fix without parsing prose.
- Return a fixed message for a failed write, and log the exception server side. Why: Database and driver text never reaches a client.
- Model a refusal the user may override as 409 with a stable code; the client resubmits with an explicit confirm flag. Why: The override is a deliberate second request, recorded as such.
- Serialize every stored Decimal as a JSON string at its stored scale, or null. Why: A field never flips between number and string, and no binary float rounding reaches the wire.
- Keep money as Decimal through every calculation, round each extended line to cents with ROUND_HALF_UP, then sum the rounded lines. Why: A total always equals the lines a person reads.
- Pass a payment provider's amount through as an integer in minor units beside its ISO 4217 currency. Why: The integer is exact, and the client formats it for display.
- Paginate lists with page and size, validate size on the server with a cap such as 100, and return the items with a total. Why: OWASP API4 calls for a server-side limit on records per page, and filters combine with paging and the total.
- Use a cursor, not page numbers, for a full pull that a device syncs from. Why: Rows that change mid-pull are neither skipped nor read twice.
- Send ETag with private, no-cache on cacheable reads, and answer a matching If-None-Match with a bodyless 304 that repeats the ETag and Cache-Control. Why: RFC 9110 requires those fields on a 304, and a device revalidates cheaply.
- Mark the ETag weak (W/) when it is hashed from the payload and served across gzip and identity encodings. Why: RFC 9110 makes a validator shared across content codings weak, and If-None-Match uses weak comparison, so revalidation still works.
- Default every authenticated response, errors included, to Cache-Control: no-store unless the route sets its own policy. Why: Personal data never sits in a shared cache.
- Turn compression off for every response that carries a secret, such as a token, session or reset response, whatever its size. Why: BREACH reads secrets from compressed length when a response mixes a secret with reflected input, and disabling compression is its strongest mitigation.
- Write CSV exports with the csv module, prefix a single quote to a text cell that starts with =, +, -, @, tab, carriage return or line feed (full-width forms included), and keep numbers unquoted. Why: OWASP CSV Injection lists those leading characters, so a spreadsheet opens the export as data, never as formulas.
- Import rows in bulk with a savepoint per row and a row cap, and return a summary of created and failed rows. Why: One bad row fails alone instead of sinking the batch.
- Freeze every path, field, type, nullability, enum value, status code and hash format a public mobile build uses once that build ships. Why: An installed build cannot be patched and calls the API as built.
- Change a frozen path additively: a new endpoint, an optional field whose absence keeps today's behavior, or a new response field. Why: Shipped decoders ignore unknown keys and keep working.
- Check that the shipped client decodes an enum leniently before adding a value to it. Why: An exhaustive enum decoder rejects the whole response on an unknown value.
- Serve a changed format beside the old one, by an opt-in parameter or under v2, with its own test vectors. Why: Old and new builds both keep verifying their data.
- Put a breaking change under /api/v2 for only the routes that change, with v1 and v2 handlers calling the same service. Why: Clients move route by route, and the logic lives once.
- Break a frozen path only to fix a security flaw, refuse only the unsafe input, and return a readable error the app can show. Why: Security outranks compatibility, and the rest of the endpoint keeps working.
- Retire a v1 path only after builds below the minimum version send it no traffic for 30 days, or the owner signs off a date. Why: Removal never strands a user who has not upgraded.

## Sources

- https://www.rfc-editor.org/rfc/rfc9457 — checked 2026-12-10
- https://www.rfc-editor.org/rfc/rfc9110 — checked 2026-12-10
- https://www.rfc-editor.org/rfc/rfc9111#name-cache-control — checked 2026-12-10
- https://community.owasp.org/attacks/CSV_Injection — checked 2026-12-10
- https://www.breachattack.com/ — checked 2026-12-10
- https://api-security.owasp.org/editions/2023/en/0xa4-unrestricted-resource-consumption — checked 2026-12-10
- Field decisions from a production FastAPI, Next.js, iOS and Android build — 2026-12-10
