# Evidence

All checks ran on 2026-11-13 on branch `chore/update-dependencies`, with the
OpenSpec 2.0.0 lock.

| Check | Command | Result |
| --- | --- | --- |
| Raw npm audit | `npm audit --package-lock-only --ignore-scripts --audit-level=high` | Exit 0; found 0 vulnerabilities |
| Lock contents | Search of `package-lock.json` for braces, fast-glob, micromatch | No entry |
| Source checks | `tools/check.sh` lines 1–75 (23 checks, including specs, actionlint, zizmor, Python tests) | Exit 0; 3317 tooling tests passed |
| Change | `./tools/openspec.sh validate remove-npm-audit-exception --strict --no-interactive` | Valid |
| References | `rg` for `audit-npm`, `accepted-risk`, braces outside archived changes and Swift sources | Only the change and the dated history paragraph in `docs/dependency-security.md` |

Not run: the Swift package tests of `tools/check.sh`, because no Swift source or
package changed. The hosted Security workflow has not run at this revision.
