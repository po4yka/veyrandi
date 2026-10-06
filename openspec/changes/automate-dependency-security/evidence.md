# Validation evidence

Observed on 2026-10-06. This change adds declarative dependency and security
configuration. Production TDD is not applicable: app behavior, dependency
versions, and custom tool algorithms are unchanged. No production red/green
cycle or hosted success is claimed.

## Observed checks

| Check | Observed result |
| --- | --- |
| `./tools/openspec.sh validate automate-dependency-security --strict --no-interactive` | Passed before configuration changes and after implementation |
| `actionlint` | Passed; existing preview runner label registered explicitly |
| `zizmor --offline --no-progress --strict-collection --collect workflows dependabot -- .github` | Passed; no new suppression configuration |
| `npm exec --yes --package=renovate@44.138.0 -- renovate-config-validator --strict .github/renovate.json` | Exit 0; configuration valid; optional native RE2 absent, RegExp fallback warning |
| `npm exec --yes --package=renovate@44.138.0 -- renovate --platform=local --dry-run=extract --onboarding=false` | Passed in a temporary Git index with the intended configuration files; only mise, XcodeGen, and regex managers enabled |
| `./tools/check.sh` | Exit 0; 28 tooling tests and 505 Swift tests passed; strict specs, archived specs, generated project, skill provenance, privacy plist, lint, format, and workflow checks passed |
| `npm audit --package-lock-only --ignore-scripts --audit-level=high --json` | Exit 1; four high severity dependency entries; no critical entries |
| `git diff --check` | Passed |

Dry-run extraction found six mise tools, three remote Swift test packages, and
three mise workflow version inputs. The local Swift package was skipped. npm
and Action commit refs were excluded. Metadata lookup for GitHub dependencies
requires a token in local-platform mode; no token was supplied. The hosted App
must still demonstrate release lookup and update PRs. The native RE2 fallback
was retained as a validation limitation.

## Failure paths

Temporary isolated workflow probes ran the real installed validators without
executing the workflows. A valid workflow passed both validators. A step with
no valid run/uses definition failed actionlint with exit 1. An unpinned
`actions/checkout@main` step failed zizmor with exit 14 and `unpinned-uses`.
The complete result is in `.local-output/workflow-validator-probes.log`.

The initial Dependabot cooldown failed zizmor's minimum seven-day policy; the
configuration was corrected to seven days for both ecosystems and passed.
Security update groups remain separate from scheduled version update groups.

## Repository settings

The authenticated repository API reported admin access and public visibility.
The requested settings were enabled with these API operations:

```sh
gh api --method PUT repos/po4yka/costoflife/vulnerability-alerts
gh api --method PUT repos/po4yka/costoflife/automated-security-fixes
gh api --method PUT repos/po4yka/costoflife/private-vulnerability-reporting
```

Read-back confirmed alerts enabled, security updates enabled and not paused, and
private vulnerability reporting enabled. Existing secret scanning and push
protection remain enabled. No branch protection, repository permissions, App
installation, commit, push, PR, signing, or publication action was performed.

## Current advisory and remaining acceptance

The npm audit findings come from OpenSpec -> fast-glob -> micromatch -> braces.
The upstream [GHSA-vfj7-8cjw-p6xm](https://github.com/advisories/GHSA-vfj7-8cjw-p6xm)
lists no patched braces version. The suggested forced OpenSpec downgrade was
not applied. The audit job is expected to fail until a safe upstream update is
available and accepted. No advisory exemption or warning-only gate was added.

Configuration is local and uncommitted. Dependabot version updates and scheduled
workflows need publication on `main`. Renovate needs an authorized App
installation for this repository. Installation state could not be established
with the current OAuth token because the installations endpoint requires a
GitHub App token. No access workaround was used.

Hosted Security and CodeQL runs, Swift extractor support for Xcode 27, uploaded
scan results, dependency review on a real PR, and first bot PRs are unverified.
The next checks are the published revision's Security, CodeQL, and Apple CI runs
and the first update PRs. App build and Simulator tests were not repeated: no
app source, Xcode graph, or financial behavior changed. The pre-release data
policy remains active.
