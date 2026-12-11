# Web Sessions

Cookie sessions for browsers: issue, refresh, revoke, rate limits, lockout and unlock.

Updated: 2026-12-10

## Rules

- Return the user profile in the sign-in body and the tokens only in httpOnly cookies. Why: No script ever holds a token.
- Scope the refresh cookie's Path to the refresh route. Why: The refresh token travels only on the one request that needs it.
- Turn the Secure flag on by default in every deployed environment, and refuse to start there with it off. Why: A config slip cannot send session cookies over plain HTTP.
- Prefix the access cookie __Host- (Secure, Path=/, no Domain) and the path-scoped refresh cookie __Secure-, and read each by its full prefixed name. Why: The browser refuses either from plain HTTP, and the access cookie cannot be set or shadowed by a sibling subdomain.
- Rotate the refresh token on every use by updating the same session row's hashes in one transaction. Why: The old token dies at once, and the session keeps one id for device lists.
- Cap each session with an absolute lifetime from sign-in and an idle timeout, both enforced on the server, within NIST SP 800-63B-4 for the assurance level the app claims: at most 30 days overall at AAL1; at most 24 hours overall and 1 hour idle at AAL2. Why: A refreshed session still ends and asks for credentials again, and an abandoned one ends sooner.
- Write a session's last-active time at most once a minute, in its own commit. Why: Most reads cost no write, and the time still lands on read-only requests.
- Record device, IP and user agent per session, and let users list sessions, revoke one, or sign out all others after a password re-check. Why: A person can see and end a session they do not recognize.
- Refresh on a 401 through one shared in-flight request, then retry the original call once; leave sign-in, sign-up, password and refresh routes out of this step. Why: Concurrent 401s never race the rotation, and a failed sign-in never turns into a refresh loop.
- Answer a wrong current password with 400, not 401. Why: The client reads it as a bad answer, never as an expired session.
- Guard protected pages in the edge proxy by cookie presence and expiry with a short margin, and leave signature checks to the API. Why: Pages redirect before they render, and the API stays the one authority.
- Keep one list of protected route prefixes, matched by path segment, and read it from the proxy, the fetch client and the layout. Why: Protecting a new area is a one-line change.
- Send a session-expired flag on the redirect to sign-in, and clear the stale cookies there. Why: A visitor with a dead cookie reaches the form instead of a redirect loop.
- Count rate limits in one row per key with an atomic INSERT ... ON CONFLICT upsert. Why: Concurrent requests cannot slip past the count.
- Rate-limit email-sending routes per client IP first, then per address, before any user lookup. Why: Every request counts, and the answer never depends on whether the address exists.
- Store a rate-limit key that names an email as a keyed hash of it. Why: The counter table holds no plain addresses.
- Read the client IP from X-Forwarded-For only when the peer is a listed proxy, and refuse to start deployed without that list. Why: Users never share the proxy's address, and no client can choose its own.
- Turn limits and lockout off only by an explicit test setting that deployed environments refuse at startup. Why: Test suites run fast, and production limits cannot be switched off by mistake.
- Throttle password failures per account, unknown emails included: after 5 failures in 15 minutes, hold sign-in for a delay that starts short and grows with each further hold, email the account holder, and keep the emailed reset link working throughout. Why: Guessing stalls, an attacker cannot lock the owner out for long, and unknown emails look like real ones.
- Disable password sign-in after at most 100 consecutive failures until the holder proves control through an emailed link. Why: NIST SP 800-63B-4 caps consecutive failures on one authenticator at 100.
- Count wrong 2FA codes and wrong password re-checks toward the same lockout, and clear the count only on a full sign-in or an emailed-link proof. Why: Every guessing path shares one budget.
- Reserve a re-check guess atomically before hashing, and give it back on a right answer. Why: Parallel guesses cannot all pass the read.
- Limit 2FA codes per user (5 per 5 minutes) and per IP (20 per 5 minutes), keyed on the user and not the challenge token. Why: A fresh password sign-in does not reset the code budget.
- Let a tenant admin clear a lockout only for a member of that tenant alone, never their own, at most 3 times per member per day, with an audit row each time. Why: Unlimited clears would turn the lockout into unlimited guessing.
- Run a nightly job that deletes expired sessions, counters, lockouts and spent tokens in bounded batches as the runtime role, and reports counts per table. Why: Auth tables stay small and the job proves what it removed.

## Sources

- https://cheatsheetseries.owasp.org/cheatsheets/Session_Management_Cheat_Sheet.html — checked 2026-12-10
- https://cheatsheetseries.owasp.org/cheatsheets/Authentication_Cheat_Sheet.html — checked 2026-12-10
- https://pages.nist.gov/800-63-4/sp800-63b.html — checked 2026-12-10
- https://www.rfc-editor.org/rfc/rfc9700 — checked 2026-12-10
- https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/Cookies#cookie_prefixes — checked 2026-12-10
- Field decisions from a production FastAPI, Next.js, iOS and Android build — 2026-12-10
