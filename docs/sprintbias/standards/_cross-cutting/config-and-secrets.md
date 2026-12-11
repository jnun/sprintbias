# Config and Secrets

How an application reads settings and keeps credentials.

Updated: 2026-12-10

## Rules

- Read config from the environment once at startup into one typed config object, each variable set per deploy. Why: One place to read, test and document every setting, and no code change between deploys.
- Stop at startup with a clear message when a required variable is missing or malformed. Why: A bad deploy fails loudly before it serves traffic.
- Commit a .env.example that lists every variable name with a placeholder value. Why: A new developer sees the full config surface at once.
- Keep real .env files in .gitignore. Why: Local secrets stay off the repository.
- Store secrets in the platform's secret store or a secret manager, and deliver them as mounted files or runtime injection, with environment variables only where the platform offers nothing else. Why: Access is audited, scoped and revocable, and environment variables leak through child processes, crash dumps and diagnostics.
- Give each environment its own credentials, and keep production secrets in their own store. Why: A leaked dev key cannot reach production.
- Rotate a credential by adding the new one, moving consumers over in a bounded overlap, then revoking the old one; rotate at once on suspected compromise. Why: Keys rotate without downtime, and a leak has a short life.
- Refer to a secret by its variable name in logs, errors, prompts and docs. Why: Values stay where they are stored.
- Run secret scanning in CI and as a pre-commit hook. Why: A committed secret is caught before it spreads.
- Name variables by purpose, with an app prefix: APP_DATABASE_URL. Why: Clear ownership, and no clash with platform variables.
- Parse each numeric setting against a named range, and stop at startup when it falls outside. Why: A typo fails the deploy instead of being clamped into a surprise.
- Refuse unsafe values at startup in deployed environments: a development signing key, insecure cookies, disabled rate limits. Why: A test setting never reaches production.
- Give each service only its own secrets. Why: A breach of one service reveals nothing of another.
- Put only public values in browser-visible build variables. Why: Everything in a client bundle is public.
- Run migrations as an owner database role and the app as a separate runtime role without BYPASSRLS. Why: The running app cannot alter its own schema, and table owners bypass row security unless it is forced.

## Sources

- https://12factor.net/config — checked 2026-12-10
- https://cheatsheetseries.owasp.org/cheatsheets/Secrets_Management_Cheat_Sheet.html — checked 2026-12-10
- https://www.postgresql.org/docs/current/ddl-rowsecurity.html — checked 2026-12-10
- Field decisions from a production FastAPI, Next.js, iOS and Android build — 2026-12-10
