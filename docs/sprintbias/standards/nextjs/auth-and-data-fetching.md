# Auth and Data Fetching

Route protection, the session in the browser, the API client, caching and error handling in a Next.js web client.

Updated: 2026-12-10

## Rules

- Sort every page into one group first: signed-in only, open to both with one view, open to both with a view that changes, or signed-out only. Why: The group decides the guard, the shell and the links.
- Guard signed-in routes in the Next.js proxy (formerly middleware) as an optimistic check that redirects when the session cookie is missing or expired, reading only the cookie. Why: A signed-out visitor never sees a flash of a protected page, and the proxy runs on every route and prefetch, so it stays cheap.
- Verify the session close to the data: the API on every request, and a server-only data access layer called by every Server Component, Server Action and Route Handler, never a layout. Why: Proxy coverage shifts with its matcher, layouts do not re-run on navigation, and Server Actions are reachable by direct POST.
- Protect a new area by adding its prefix to the shared protected-route list, and match prefixes by whole path segment. Why: One edit protects it everywhere, and /account never matches /accounting.
- Redirect a signed-out visitor to sign-in with the full requested path and query as a redirect parameter. Why: After sign-in they land exactly where they meant to go.
- Pass every redirect and next parameter through one check that parses it with the URL API against the app's origin and accepts it only when the origin is unchanged, else go to the app home. Why: Parsing catches //host, backslash and userinfo tricks that a string prefix test misses, so a crafted link never leaves the site.
- Send a signed-in visitor away from the sign-in and register pages to their redirect target or the app home. Why: They already have what those pages offer.
- Let a session-expired flag on the sign-in URL clear the stale cookies and show the form. Why: A cookie that looks valid but failed to refresh cannot trap the person in a redirect loop.
- Render the signed-out view of public calls to action and no account link until the client session check settles. Why: Most public visitors are signed out, so the common case never flickers.
- Show a signed-in visitor a way back into the app in place of every sign-in or sign-up link. Why: Those links only bounce them to the app home.
- End every flow that revokes the session (password change, email change, account deletion) on sign-in. Why: The old session is gone whatever state the page started in.
- Hold the session in httpOnly cookies set by the API, with no token in localStorage and no Authorization header from browser code. Why: Page script cannot read, leak or mishandle the token.
- On a 401 from a non-auth endpoint, refresh once through a shared promise and retry the request once. Why: Parallel requests trigger one refresh, and a short-lived token stays invisible to the person.
- When refresh fails on a signed-in route, sign out and go to sign-in with the session-expired flag and the current path. Why: The person resumes where they were after signing back in.
- When refresh fails on a public route, mark the session signed-out and let the page show its signed-out view. Why: A public page stays usable without a session.
- Retry in the fetch wrapper only, and only idempotent requests (reads, or writes that carry an idempotency key): network errors, timeouts, 429, 502, 503 and 504, a few times with capped exponential backoff and jitter, honoring Retry-After, and telling the page the backend is warming up. Why: A cold start reads as a short wait, a write never lands twice, and one retry layer never multiplies load.
- Give every request a timeout, and leave a request alone when the caller's AbortSignal fires. Why: A hung request ends in a clear error, and a cancel stays a cancel.
- Drop the JSON Content-Type when the body is FormData. Why: The browser must set the multipart boundary itself.
- Throw a typed error for every non-2xx response, carrying status, the API's error code and any data payload. Why: Callers branch on a code, not on message text.
- Turn the API's error body into a readable message, falling back to plain words per status when there is no JSON. Why: The person always sees a sentence, never a raw payload.
- Set TanStack Query defaults once: a staleTime that fits the data (minutes for reference lists) and retry: false for queries and mutations. Why: The library defaults to stale-at-once data and three query retries, which would stack on the fetch wrapper's retries.
- Route every 403 from queries and mutations to one global permission-denied notice from the QueryCache and MutationCache onError callbacks. Why: A denial shows even on a page that renders no error of its own.
- Put the tenant id in every tenant-scoped query key, and gate those queries until the tenant React context has loaded. Why: Switching tenants never serves cached data from the other tenant, and the first render never races the context.
- On a tenant switch, invalidate active queries rather than clearing the whole cache. Why: Keys already separate tenants, so the screen refetches without going blank.
- Invalidate every related query key in a mutation's onSuccess. Why: Lists and details show the change without a manual refresh.

## Sources

- https://nextjs.org/docs/app/guides/authentication — checked 2026-12-10
- https://nextjs.org/docs/app/api-reference/file-conventions/proxy — checked 2026-12-10
- https://nextjs.org/docs/app/guides/data-security — checked 2026-12-10
- https://cheatsheetseries.owasp.org/cheatsheets/Unvalidated_Redirects_and_Forwards_Cheat_Sheet.html — checked 2026-12-10
- https://builder.aws.com/content/3EumjoZascWd1oZiEgL8ORlv3qE/timeouts-retries-and-backoff-with-jitter — checked 2026-12-10
- https://www.rfc-editor.org/rfc/rfc9110#name-retry-after — checked 2026-12-10
- https://tanstack.com/query/v5/docs/framework/react/guides/important-defaults — checked 2026-12-10
- https://tanstack.com/query/v5/docs/framework/react/guides/mutations — checked 2026-12-10
- https://tanstack.com/query/v5/docs/framework/react/guides/query-keys — checked 2026-12-10
- https://tanstack.com/query/v5/docs/framework/react/reference/interfaces/QueryCacheConfig — cited 2026-12-10
- Field decisions from a production FastAPI, Next.js, iOS and Android build — 2026-12-10
