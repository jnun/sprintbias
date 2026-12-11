# Next.js

Core rules for a Next.js App Router web client that talks to a separate JSON API.

Updated: 2026-12-10

## Rules

- Use the App Router and put every page under one route group, with a shared layout per area. Why: Each area (public, auth, signed-in) gets its own shell in one place, and pages render only their content.
- Render Server Components by default, add "use client" only to the interactive leaf components, and pass them only the fields they use. Why: Less JavaScript ships, secrets and data access stay on the server, and props never leak a whole record into the page.
- Keep one list of signed-in route prefixes and read it everywhere a route's auth status matters. Why: The route guard, the session-expiry redirect and the shell switch stay in step.
- Talk to the API through one fetch wrapper that every request uses. Why: Auth, tenant scope, retries, timeouts and error shape are handled once.
- Give each API resource its own module of named async methods that owns its URL paths. Why: Call sites read as operations, and a path change touches one file.
- Read and write server data in client components through TanStack Query hooks, never a useEffect fetch. Why: Caching, loading, error and refetch states come for free and stay consistent.
- Generate TypeScript types from the API's OpenAPI document, commit them, and fail CI when a fresh generation differs. Why: The compiler catches a client that drifted from the API.
- Pass an explicit payload type to every fetch call and every query hook. Why: An untyped response turns every field read into a guess.
- Keep the session in cookies the server sets with HttpOnly, Secure, SameSite=Lax and an expiry, and send them with credentials: include. Why: Page script can never read the token, and the browser holds it back from most cross-site requests.
- Enforce every permission on the server: in the API, and inside each Server Action and Route Handler the web app owns; treat UI checks as display only. Why: Anyone can call the API, and a Server Action is a public POST endpoint whatever the UI shows.
- Hide an action the user is not allowed to take, rather than showing it disabled. Why: The screen shows only what the person can do.
- Address a record in URLs and API calls by its stable id, never a human-entered label. Why: Labels change and collide; ids do not.
- Open every create and edit form as its own page, reached by a link. Why: It can be bookmarked, reloaded, opened in a new tab and left with Back.
- Use a modal dialog for confirmations and notices, built on an accessible dialog that moves focus inside, keeps Tab inside, closes on Escape and returns focus to the control that opened it. Why: Keyboard and screen reader users stay oriented, and short decisions need no page of their own.
- Style with CSS Modules colocated beside each component, using design tokens from one global stylesheet, and inline styles only for values computed at runtime. Why: Styles stay scoped per component, with one source of values and no extra build tooling.
- Build every page from shared UI primitives, one component per concept. Why: One button, one stat card and one empty state keep the app consistent and fixable in one place.
- Give every page loading, error and empty states. Why: A blank screen reads as a broken app.
- Add an error.tsx per route area and a root global-error.tsx, both client components, and report caught errors to the error tracker. Why: One failing component shows a recovery screen instead of a white page.
- Send a Content-Security-Policy with a fresh nonce per request from the proxy, using 'strict-dynamic', object-src 'none', base-uri 'self', form-action 'self' and frame-ancestors 'none', built in one module that lists each vendor origin per directive. Why: Next.js stamps its own scripts with the nonce, so no unsafe-inline is needed; nonced pages render dynamically, which a signed-in app does anyway.
- Set Strict-Transport-Security, X-Content-Type-Options: nosniff, Referrer-Policy: strict-origin-when-cross-origin and a Permissions-Policy that turns off unused features on every response, keep X-Frame-Options: DENY as the fallback to frame-ancestors, and turn off poweredByHeader. Why: Baseline browser hardening costs one config block.
- Load a third-party script through next/script in the page or layout that needs it, with the afterInteractive or lazyOnload strategy and the request's nonce. Why: Every other page stays fast and outside the provider's reach, and the script passes the CSP.
- Load fonts through next/font. Why: Font files are served from the app's own origin, so they pass a self-only CSP and cause no layout shift.
- Read per-deploy values on the server per request and pass them down as props. Why: A NEXT_PUBLIC value is frozen into the build and cannot change without a rebuild.
- Stop the production build when a required public setting such as the API URL is missing. Why: A misconfigured deploy fails before it serves broken pages.
- Run type check, lint with zero warnings allowed, and a full production build in CI before merging. Why: The linter runs apart from next build, and the build catches errors the type checker and linter miss.

## Boundary

- Accepts: JSON resources from the API, errors as RFC 9457 Problem Details with a stable code, and session cookies the API sets.
- Sends: every request through the fetch wrapper, with cookies, a JSON or multipart body, and the active tenant id in a header when the app is multi-tenant.
- Guarantees to the API: ids in paths and payloads, never display labels; ISO dates (YYYY-MM-DD) in every date field.
- Guarantees to the person: signed-in pages are unreachable without a session, and each page shows loading, error, empty or content.
- Leaves to the API: authorization, validation of every record, CSRF checks on the Origin or Sec-Fetch-Site of every cookie-borne write, and the final say on every write.

## Dependencies

Need				Choose						Notes
Framework			Next.js App Router			Route groups and nested layouts give each area its own shell
Server data			@tanstack/react-query v5	Use gcTime, not cacheTime; placeholderData: keepPreviousData for paging
API types			openapi-typescript			Generate from the API's in-process OpenAPI document, commit the output
Form state			react-hook-form				Short single-section forms
Schema validation	zod							Version 4; derive form types with z.infer
Resolver			@hookform/resolvers			zodResolver joins zod to react-hook-form
Styling				CSS Modules					Built in; tokens as CSS custom properties in one global file
Icons				lucide-react				One icon set, stroke 2, color from currentColor
Date input mask		react-imask					Wrapped once in a shared date input
Error tracking		@sentry/nextjs				Client, server and edge configs; its ingest origin goes in the CSP
Fonts				next/font					Self-hosted at build time
Package manager		pnpm						Pin the version in package.json packageManager

## Sources

- https://nextjs.org/docs/app/getting-started/server-and-client-components — checked 2026-12-10
- https://nextjs.org/docs/app/guides/authentication — checked 2026-12-10
- https://nextjs.org/docs/app/guides/data-security — checked 2026-12-10
- https://nextjs.org/docs/app/guides/content-security-policy — checked 2026-12-10
- https://nextjs.org/docs/app/api-reference/components/script — checked 2026-12-10
- https://nextjs.org/docs/app/getting-started/fonts — checked 2026-12-10
- https://nextjs.org/docs/app/guides/environment-variables — checked 2026-12-10
- https://nextjs.org/docs/app/getting-started/error-handling — checked 2026-12-10
- https://nextjs.org/docs/app/api-reference/config/next-config-js/poweredByHeader — checked 2026-12-10
- https://nextjs.org/docs/app/api-reference/config/eslint — checked 2026-12-10
- https://cheatsheetseries.owasp.org/cheatsheets/HTTP_Headers_Cheat_Sheet.html — checked 2026-12-10
- https://cheatsheetseries.owasp.org/cheatsheets/Cross-Site_Request_Forgery_Prevention_Cheat_Sheet.html — checked 2026-12-10
- https://www.w3.org/WAI/ARIA/apg/patterns/dialog-modal/ — checked 2026-12-10
- https://tanstack.com/query/v5/docs/framework/react/guides/migrating-to-v5 — checked 2026-12-10
- https://openapi-ts.dev/ — checked 2026-12-10
- https://www.rfc-editor.org/rfc/rfc9457 — checked 2026-12-10
- Field decisions from a production FastAPI, Next.js, iOS and Android build — 2026-12-10
