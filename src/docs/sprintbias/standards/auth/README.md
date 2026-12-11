# Auth

Who the caller is: sign-in, sessions and tokens, second factors, recovery, and the identity handed to authorization.

Updated: 2026-12-10

## Rules

- Give browsers and native apps separate channels over one user and session store: httpOnly cookies for the web, a Bearer token pair for apps. Why: Each client gets the storage it protects best, and neither channel bends for the other.
- Issue a signed access token of about 15 minutes and an opaque refresh token of at least 128 random bits from a CSPRNG. Why: A copied access token dies fast, and refresh is where revocation is checked.
- Back every access token with a server-side session row and check that row on every request. Why: Sign-out, password change and account disable take effect at once, not at token expiry.
- Store session, refresh, reset and verification tokens as SHA-256 hashes under a unique index, and look them up by hash. Why: A database leak exposes no usable token, and each lookup is one indexed read.
- Put a random jti and a purpose claim in every JWT, keep other token purposes in their own tables, and check the purpose on every verify. Why: Tokens minted in the same second never collide, and a reset or email-change token can never act as an access token.
- Authenticate every protected route through one dependency that reads the Authorization header first, then the cookie. Why: One code path decides identity for every channel.
- Answer 503 when the session store is unreachable during authentication. Why: Clients sign the user out only on a real auth failure, never on a cold start.
- Refuse a disabled account with 403 on every request, using the user row the session check already loaded. Why: Disabling works at once and costs no extra query.
- Sign users in by email and identify them everywhere by an immutable UUID. Why: Renames and email changes never move identity.
- Accept passwords of at least 15 characters (8 when a second factor is always required) and up to at least 64, counted in Unicode code points after NFC normalization, with no composition rules or scheduled expiry, and refuse any on a common or compromised-password blocklist. Why: NIST SP 800-63B-4: length and blocklists stop guessing; composition rules and forced rotation weaken real passwords.
- Generate any username on the server from the UUID and treat it as a label. Why: Sign-up has no name collisions to probe and no name to choose.
- Answer sign-up, sign-in, forgot-password and resend-verification the same for known and unknown addresses: same status, body and timing. Why: No public route reveals whether an account exists.
- Run a dummy password hash when the email is unknown. Why: Response time stays equal for real and unknown accounts.
- Hold password sign-in for a self-registered account until its email is verified, and answer the right password exactly like a wrong one until then. Why: The verification gate cannot become an account probe.
- Ask for an authenticator already bound to the account, the current password or a passkey, before a sensitive change (new email, 2FA off, new passkey, session revoke) through one shared re-check. Why: A hijacked session alone cannot take over the account.
- Apply an email change only from a link sent to the new address, then notify the old address. Why: A session cannot move the account to an inbox it controls.
- Revoke every web session, native refresh family and passkey in the same transaction as a password change, password reset or confirmed email change, and notify the account holder of each recovery and factor change. Why: Recovery removes whoever held the account, and the owner hears about any change they did not make.
- Bind each reset link to a fingerprint of the password hash at issue, and consume it under a row lock. Why: Any password write voids older links, and two concurrent resets cannot both win.
- Return a short-lived challenge token after the password step when 2FA is on, and create the session only after the code passes. Why: No session exists until both factors pass.
- Accept each TOTP code once by storing the last accepted time step and claiming it with a conditional update. Why: A seen code cannot be replayed, and of two concurrent uses only one wins.
- Store backup codes hashed and accept each once; turn 2FA off only with the password plus an unused backup code, and refuse 2FA setup while 2FA is on. Why: A leaked table yields no codes, and a session that can read codes cannot swap the authenticator.
- Require user verification on passkeys, and keep email-and-password recovery beside them. Why: A passkey skips the password, and losing every device must not lose the account.
- Resolve one active tenant per request: the tenant header, then the token claim, then the user's earliest membership; refuse a non-member tenant with 403. Why: Every request runs scoped to a tenant the user really belongs to, never a fallback.
- Keep a client-supplied return path only when it is a same-origin relative path of bounded length, and drop anything else silently. Why: A sign-in redirect never becomes an open redirect.
- Run sessions, rate limits and lockouts on PostgreSQL until metrics show it is the bottleneck. Why: One store to run, back up, migrate and monitor.

## Boundary

- Accepts credentials only on public auth routes: email and password, a 2FA challenge token with a code, a passkey assertion, a refresh token, or an emailed single-use token.
- Hands authorization one resolved principal per request: user UUID, active tenant UUID and channel (cookie or Bearer), with disabled accounts already refused.
- Sets the database session principal for row-level security before any data query runs.
- Answers 401 only when the caller must authenticate again, 403 for a known caller who is refused, 429 with limit headers for a rate limit, and 503 when the store is down.
- Emits an audit event for every sign-in, failure, lockout, factor change and revocation, naming users by id.

## Dependencies

Need									Choose										Notes
Session, rate-limit and lockout store	PostgreSQL									One table each; add Redis only when metrics demand it
JWT										PyJWT										Pin the algorithm on verify; the FastAPI security tutorial's choice
TOTP									pyotp										30-second step, one step of drift (RFC 6238); verify is stateless, so store the last accepted step
Password hashing						argon2-cffi (Argon2id)						At least m=19 MiB, t=2, p=1; bcrypt only for legacy hashes, cost 10 or more, rehashed at sign-in
Password screening						A common and compromised-password blocklist	NIST SP 800-63B-4: compare the whole password; no composition rules
TOTP secret encryption					Fernet from cryptography					Rotate with MultiFernet: new key first, rotate stored secrets, then retire the old key
Passkeys								webauthn (py_webauthn)						User verification required; challenges single-use with a short TTL
Native token binding					DPoP, RFC 9449								ES256 on a hardware-held P-256 key; asymmetric algorithms only

## Sources

- https://pages.nist.gov/800-63-4/sp800-63b.html — checked 2026-12-10
- https://cheatsheetseries.owasp.org/cheatsheets/Authentication_Cheat_Sheet.html — checked 2026-12-10
- https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html — checked 2026-12-10
- https://cheatsheetseries.owasp.org/cheatsheets/Session_Management_Cheat_Sheet.html — checked 2026-12-10
- https://www.rfc-editor.org/rfc/rfc9700 — checked 2026-12-10
- https://www.rfc-editor.org/rfc/rfc6238 — checked 2026-12-10
- https://www.w3.org/TR/webauthn-3/ — checked 2026-12-10
- https://fastapi.tiangolo.com/tutorial/security/oauth2-jwt/ — checked 2026-12-10
- https://pypi.org/project/pyotp/ — checked 2026-12-10
- https://pypi.org/project/argon2-cffi/ — checked 2026-12-10
- https://pypi.org/project/webauthn/ — checked 2026-12-10
- https://cryptography.io/en/latest/fernet/ — checked 2026-12-10
- Field decisions from a production FastAPI, Next.js, iOS and Android build — 2026-12-10
