# Native Tokens

The token contract between the server and first-party iOS and Android apps: issue, rotate, refresh, revoke and store.

Updated: 2026-12-10

## Rules

- Give native apps their own token routes for issue, 2FA completion, refresh and revoke, and send the refresh token in the request body. Why: Apps skip cookie handling, and the web cookie routes never change for them.
- Return token success as flat RFC 6749 JSON (access_token, refresh_token, token_type, expires_in) plus the user's UUID, with Cache-Control: no-store. Why: Standard OAuth tooling reads it, and the app keys its local data on a stable id.
- Return token errors in the standard error shape with a machine-readable code. Why: The client tells a compromised token from an expired one by code, never by message text.
- Expire a native refresh family after a stretch of inactivity and at an absolute cap within the NIST SP 800-63B-4 overall bound for the app's assurance level, 30 days at AAL1. Why: Field workers stay signed in across week-long gaps, and an unused token still dies.
- Start a refresh family at each sign-in, and have each refresh consume the presented token and mint its successor in that family. Why: Every token traces back to one sign-in that can be revoked whole.
- Revoke the whole family, and every session it minted, when a consumed token comes back after a short grace window. Why: Reuse is the signal that a copy is in someone else's hands.
- Re-mint inside a grace window of about 10 seconds when the reply was lost, and retire the successor the lost reply carried. Why: A dropped response signs no one out, and only one branch of the family stays live.
- Take no family action on an unknown or expired refresh token. Why: A stale or garbage token cannot be used to revoke someone else's session.
- Mint the same refresh family from a password, 2FA or passkey sign-in. Why: One session mechanism carries one set of revoke rules.
- Revoke the family on sign-out and answer RFC 7009 style. Why: A copy of the token stops working the moment the person signs out.
- Wipe the local tokens first, then call revoke and ignore its errors. Why: Sign-out finishes offline, and no dead credential stays on the device.
- Bind tokens to a hardware-held P-256 key with DPoP (RFC 9449, ES256), recording the RFC 7638 key thumbprint as cnf.jkt on the access token and on the refresh family. Why: A copied token is useless without the device key.
- Roll DPoP out through off, accept and enforce modes, where accept tolerates only a missing proof. Why: Old clients keep working while new ones bind, and rollback is a config change.
- Check the DPoP proof before the password, code, assertion or refresh token is spent. Why: A refused proof costs the user nothing and cannot trip reuse detection.
- Accept a DPoP proof only within a short window around its iat, reject a jti already seen in that window, check ath against the access token at resource routes, and keep the verified result for later checks in the same request. Why: A captured proof cannot be replayed, and a second check of a single-use proof never reads as a replay.
- Match the proof's htu against the public request URI, scheme, host and path, ignoring query and fragment after RFC 3986 normalization, building it from the configured public origin behind a proxy. Why: The proof stays bound to its endpoint, and a TLS-terminating proxy does not break every proof.
- Recover clock skew with a server nonce sent as a use_dpop_nonce error and a DPoP-Nonce header, made stateless by signing the server time with an HMAC key, and have the client retry once with the nonce and a corrected iat. Why: A phone with a wrong clock stays signed in, and every server instance accepts the nonce.
- Answer proof errors at token routes with 400 and error invalid_dpop_proof, at resource routes with 401 and a DPoP WWW-Authenticate challenge naming invalid_dpop_proof, and give a dead token or key mismatch its own code. Why: Clients wipe the session only when it is truly gone.
- Log every DPoP rejection with its code, route, user id and client build, and never the token or proof. Why: A rollout step can be checked from the logs.
- Treat a refresh 401 without a proof-error code as terminal, and a transport error or 5xx as transient. Why: The app signs out only when the server says the session is over.
- Tag each request with the session generation it started under, and never retry or refresh it across a sign-out. Why: One user's request never goes out under the next user's token.
- Re-attach the Authorization header on a redirect only to the same scheme, host and port, and call canonical paths. Why: A redirect neither leaks the token nor looks like a dead session.
- Store the token pair readable after first unlock, bound to the device and excluded from backups, and gate the app UI with biometrics instead of the credential. Why: Background sync runs on a locked phone, and the pair never leaves the device.
- Treat a token read that fails before first unlock as locked, never as signed out. Why: A reboot does not wipe a live session.
- Open emailed reset and invite links in the web app, then sign in natively afterwards. Why: Single-use tokens stay out of the app's URL handling.

## Sources

- https://www.rfc-editor.org/rfc/rfc9700 — checked 2026-12-10
- https://www.rfc-editor.org/rfc/rfc9449 — checked 2026-12-10
- https://www.rfc-editor.org/rfc/rfc6749 — checked 2026-12-10
- https://www.rfc-editor.org/rfc/rfc7009 — checked 2026-12-10
- https://www.rfc-editor.org/rfc/rfc7638 — checked 2026-12-10
- https://pages.nist.gov/800-63-4/sp800-63b.html — checked 2026-12-10
- https://developer.apple.com/documentation/security/ksecattraccessibleafterfirstunlockthisdeviceonly — cited 2026-12-10
- Field decisions from a production FastAPI, Next.js, iOS and Android build — 2026-12-10
