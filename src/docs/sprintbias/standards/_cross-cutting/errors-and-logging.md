# Errors and Logging

One error shape for clients, and logs that explain a failure without leaking.

Updated: 2026-12-10

## Rules

- Return API errors as RFC 9457 Problem Details with the application/problem+json media type: type, title, status, detail, instance. Why: Every client parses one standard shape.
- Give each problem a stable type URI, add a short code extension member when clients want a key, and have clients branch on type or code alone. Why: Message text can change; the type and code are the contract.
- Show the client a safe message and a correlation id, and keep stack traces and internals in server logs. Why: Users get something to report; attackers learn nothing.
- Handle expected errors where they occur, and send unexpected ones to one top-level handler. Why: One place logs, shapes and counts the surprises.
- Write structured JSON logs with timestamp, level, message, service and request or trace id. Why: Logs can be searched and joined across services, and structure resists log injection.
- Carry trace context between services with the W3C traceparent header, through OpenTelemetry's default propagator. Why: One request reads as one trace end to end.
- Log fields from an allowlist, and remove or mask tokens, session ids, secrets, connection strings and personal data before writing. Why: Logs are widely read and long kept.
- Log security events: sign-in, failed sign-in, lockout, permission denied, session or token validation failure, role change, admin action. Why: An incident can be reconstructed.
- Use levels by meaning: error needs action, warn is degraded but handled, info is a business event, debug is for development. Why: Alerts fire on errors only.
- Set a connect and a request timeout on every outbound call, sized from the dependency's tail latency. Why: A slow dependency cannot hold every worker.
- Retry only idempotent operations, at one layer of the stack, with exponential backoff, jitter, a cap and a retry budget. Why: Retries recover from blips without multiplying into a retry storm.
- Read 401 as sign in again and 403 as this caller is refused. Why: Clients keep queued work on a 403 and refresh only on a 401.
- Log users by id in place of email or name. Why: Logs stay useful without holding personal data.
- Accept an incoming correlation id or traceparent only when it matches the expected format, else mint a new one. Why: A caller cannot inject text into every log line.
- Build telemetry from typed fields only: flags, counts, durations, closed categories, error type names. Why: Personal data has no field to land in.
- Start the error tracker with personal data off and one scrubber for events, breadcrumbs and URLs. Why: Error reports are read by more people than the data they describe.

## Sources

- https://www.rfc-editor.org/rfc/rfc9457 — checked 2026-12-10
- https://www.rfc-editor.org/rfc/rfc9110 — checked 2026-12-10
- https://cheatsheetseries.owasp.org/cheatsheets/Logging_Cheat_Sheet.html — checked 2026-12-10
- https://www.w3.org/TR/trace-context/ — checked 2026-12-10
- https://opentelemetry.io/docs/concepts/context-propagation/ — checked 2026-12-10
- https://builder.aws.com/content/3EumjoZascWd1oZiEgL8ORlv3qE/timeouts-retries-and-backoff-with-jitter — checked 2026-12-10
- Field decisions from a production FastAPI, Next.js, iOS and Android build — 2026-12-10
