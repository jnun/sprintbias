# Security

Rules every layer keeps, whatever the stack.

Updated: 2026-12-10

## Rules

- Validate every input at the boundary against a schema: type, length, format and range. Reject what fails. Why: One check point keeps bad data out of every layer behind it.
- Pass every value to a query as a bound parameter, through the driver or the ORM. Why: Bound parameters close SQL and NoSQL injection.
- Run external commands with an argument list, without a shell. Why: Arguments stay data, so input cannot become a command.
- Escape output for its context (HTML, attribute, URL, JSON) through the framework's auto-escaping. Why: Context-correct escaping closes cross-site scripting.
- Authorize every request on the server, per resource, with deny as the default. Why: Broken access control tops the OWASP Top 10.
- Hash passwords with Argon2id at no less than 19 MiB memory, 2 iterations and parallelism 1; use scrypt where Argon2id is unavailable, and bcrypt at cost 10 or more only for legacy hashes. Why: Slow, salted, memory-hard hashes survive a database leak.
- Upgrade a stored hash to the current algorithm and parameters at the user's next successful sign-in. Why: Old, weaker hashes age out without a forced reset.
- Serve every endpoint over TLS, redirect HTTP to HTTPS, and send Strict-Transport-Security with a max-age of two years, starting with a short max-age during rollout. Why: Browsers then refuse plain HTTP for the origin, so tokens and cookies stay off the wire in clear text.
- Set session cookies Secure, HttpOnly and SameSite=Strict, or Lax where cross-site links must land signed in. Why: Scripts cannot read them, and other sites cannot send them.
- Protect cookie-authenticated requests that change state with the framework's CSRF token, a signed double-submit cookie, or a Fetch Metadata check with an Origin fallback. Why: SameSite is defense in depth; a token or origin check stops another site acting as the user.
- Rate-limit sign-in, sign-up, password reset and costly endpoints per account and per IP. Why: Slows credential stuffing and abuse.
- Send Content-Security-Policy with frame-ancestors, X-Content-Type-Options: nosniff and Referrer-Policy: strict-origin-when-cross-origin on web responses, and drop X-Powered-By. Why: Limits what injected content can load or frame, and what URLs leak to other sites.
- Accept uploads by an allowlist of extensions with the type verified from the content, a size cap, a server-generated name, and storage on a separate host or outside the web root. Why: The client's Content-Type is spoofable, and an upload stays a file, never a page or a script.
- Fetch a user-supplied URL only for allowlisted hosts over HTTP or HTTPS, connect to the address you validated, and keep redirects off. Why: Closes server-side request forgery, including DNS rebinding into internal networks.
- Give each service and database user only the permissions its job needs. Why: A breach reaches only what that one credential reaches.
- Answer CORS only for origins on an explicit list, matched exactly, with Vary: Origin, and stop at startup when the list is empty or holds a wildcard. Why: Reflecting any origin with credentials lets any site call the API as the user.
- Trust a forwarded client address only from the proxy's own address range. Why: Rate limits and lockouts key on an address a caller cannot forge.
- Redirect only to local paths or to an allowlist of exact scheme, host and port, compared after parsing. Why: Closes open redirects used for phishing.
- Treat a URL that carries a token as a secret for its lifetime, and strip query strings from logged or stored URLs. Why: Links leak through logs, history and referrers.
- Answer a record from another tenant exactly as one that does not exist. Why: Callers learn nothing about other tenants' data.
- Neutralize a CSV export cell that starts with =, +, -, @, tab, carriage return or line feed by prefixing a single quote, and quote every field with embedded quotes doubled. Why: Spreadsheets would otherwise run it as a formula.
- Hide a control the user cannot use, and enforce the same rule on the server. Why: The client gate is display; the server is the gate.

## Sources

- https://asvs.owasp.org/ — checked 2026-12-10
- https://owasp.org/Top10/2025/A01_2025-Broken_Access_Control/ — cited 2026-12-10
- https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html — checked 2026-12-10
- https://cheatsheetseries.owasp.org/cheatsheets/HTTP_Strict_Transport_Security_Cheat_Sheet.html — checked 2026-12-10
- https://cheatsheetseries.owasp.org/cheatsheets/HTTP_Headers_Cheat_Sheet.html — checked 2026-12-10
- https://cheatsheetseries.owasp.org/cheatsheets/Cross-Site_Request_Forgery_Prevention_Cheat_Sheet.html — checked 2026-12-10
- https://cheatsheetseries.owasp.org/cheatsheets/File_Upload_Cheat_Sheet.html — checked 2026-12-10
- https://cheatsheetseries.owasp.org/cheatsheets/Server_Side_Request_Forgery_Prevention_Cheat_Sheet.html — checked 2026-12-10
- https://cheatsheetseries.owasp.org/cheatsheets/Unvalidated_Redirects_and_Forwards_Cheat_Sheet.html — checked 2026-12-10
- https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Access-Control-Allow-Origin — checked 2026-12-10
- https://community.owasp.org/attacks/CSV_Injection — checked 2026-12-10
- Field decisions from a production FastAPI, Next.js, iOS and Android build — 2026-12-10
