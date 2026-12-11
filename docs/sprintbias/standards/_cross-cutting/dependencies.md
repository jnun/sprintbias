# Dependencies

How to choose, pin and update third-party packages.

Updated: 2026-12-10

## Rules

- Reach for the standard library or the platform first, and add a package when it saves more than it costs. Why: Every new dependency adds attack surface you ship, patch and trust.
- Choose packages with a release in the last 12 months, a published security policy, wide use, and ideally more than one maintainer. Why: Maintained packages get fixes when it counts.
- Confirm a new package is the authentic project, by its name, source repository and publisher, before adding it. Why: Typosquats and lookalike forks are a common way in.
- Commit the lockfile and install from it in CI: npm ci, pnpm install --frozen-lockfile, uv sync --locked, bundle install with a frozen Gemfile.lock. Why: Every build gets the same bytes.
- Pin exact versions in applications, and declare ranges in libraries. Why: Apps stay reproducible; libraries stay installable beside others.
- Run automated update pull requests (Renovate or Dependabot), grouped and gated by tests. Why: Small, tested steps beat a yearly big-bang upgrade.
- Set a minimum release age of at least a day in the package manager or update bot, and apply security fixes at once. Why: Most hijacked releases are caught and pulled within days.
- Run package install scripts only for packages on an allowlist. Why: Install scripts are the usual path for a malicious package.
- Scan dependencies for known vulnerabilities in CI with the ecosystem audit tool or osv-scanner. Why: Known holes surface before release.
- Keep licenses to an allowlist the project accepts. Why: No surprise obligations at ship time.
- Remove packages the code no longer imports. Why: Less to patch, scan and trust.

## Sources

- https://best.openssf.org/Concise-Guide-for-Evaluating-Open-Source-Software — checked 2026-12-10
- https://securityscorecards.dev/ — checked 2026-12-10
- https://osv.dev/ — checked 2026-12-10
- https://pnpm.io/supply-chain-security — checked 2026-12-10
- https://docs.npmjs.com/cli/v11/commands/npm-ci — checked 2026-12-10
- Field decisions from a production FastAPI, Next.js, iOS and Android build — 2026-12-10
