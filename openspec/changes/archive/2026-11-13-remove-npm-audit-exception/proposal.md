## Why
On 2026-10-07 the owner accepted the braces advisory GHSA-vfj7-8cjw-p6xm until an
upstream fix. OpenSpec 2.0.0 no longer depends on braces, fast-glob, or micromatch.
The raw `npm audit --package-lock-only --ignore-scripts --audit-level=high` now
passes, which is the removal condition in `docs/dependency-security.md`.

## What Changes
- Remove the accepted-risk exception. Each High or Critical npm finding fails the gate.
- Replace `tools/audit-npm.mjs`, its test, and its fixture with the raw npm audit
  command. With no exception, the script only repeats the npm exit status.
- Update the Security workflow, the Codex command rule, and the dependency
  security document.

## Capabilities
### Modified Capabilities
- `development-workflow`: the npm audit gate has no accepted advisory and fails closed.

## Impact
`.github/workflows/security.yml`, `.codex/rules/veyrandi.rules`,
`docs/dependency-security.md`, `tools/`. No package version, app code, or
workflow permission changes. Acceptance: the raw audit passes on the current
lock, the spec validates, and no reference to the exception remains outside
archived changes.
