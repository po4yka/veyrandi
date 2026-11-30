> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Validation evidence

Initial local validation on 2026-10-06. This change adds declarative dependency and security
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
gh api --method PUT repos/po4yka/veyrandi/vulnerability-alerts
gh api --method PUT repos/po4yka/veyrandi/automated-security-fixes
gh api --method PUT repos/po4yka/veyrandi/private-vulnerability-reporting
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

At initial validation, configuration was local and uncommitted. Dependabot version updates and scheduled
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

## First published checks

Commit `d3851f6` was published to `main` after authorized commit and push.
The commit review command was `autoreview --mode commit --commit HEAD` with
bounded task context. TruffleHog was clean; the structured review exited 0 with
no accepted actionable findings in its default P0 scope.

- [Security](https://github.com/po4yka/veyrandi/actions/runs/37434577400): workflow
  checks passed; npm audit failed on the same four high severity entries.
- [CodeQL](https://github.com/po4yka/veyrandi/actions/runs/37434577481): Actions,
  Python, and JavaScript/TypeScript scans passed and uploaded results. Swift
  failed with exit 74 during package manifest execution: `Bad CPU type in
  executable (86)`. The installed CodeQL bundle was 2.27.1 on ARM64.
- Dependabot's first npm and GitHub Actions update jobs completed successfully.
  It opened [PR 1](https://github.com/po4yka/veyrandi/pull/1) and
  [PR 2](https://github.com/po4yka/veyrandi/pull/2). Dependency review passed on
  PR 1. These PRs were not merged.
- The code scanning API reported 13 open high severity findings, all in the
  existing `docs/design/mockups/root-screens.html`. These are scanner findings;
  exploitability was not reviewed as part of automation setup.
- GitHub auto-dismissed the braces development dependency alert. The independent
  npm audit still fails on it. No alert state or dismissal rule was changed.

The Swift failure requires an environment check before claiming scan acceptance.
The workflow now verifies Intel execution and installs Rosetta when absent.
GitHub lists Rosetta as a
[CodeQL prerequisite on Apple Silicon](https://docs.github.com/en/code-security/how-tos/find-and-fix-code-vulnerabilities/scan-from-the-command-line/set-up-codeql-cli).
The corrective hosted run must establish whether this resolves the manifest
failure. No sandbox or security check was disabled.

The corrective `./tools/check.sh` first stopped on an unrelated, unfinished
`adapt-html-skills-for-ios` change created concurrently in the shared checkout.
Validation then used a temporary Git repository from `git archive d3851f6`, with
only this change's four corrective files copied in and the existing locked npm
installation linked. `./tools/check.sh` exited 0 there, including the 28 tooling
tests and 505 Swift tests. The unrelated change was not modified or committed.
actionlint, zizmor, strict change validation, and `git diff --check` also passed.

## Package resolution correction

Commit `1d002d7` passed its default P0 commit review and was published. Its
CodeQL and Apple CI runs were cancelled by a concurrent documentation push.
The next [CodeQL run](https://github.com/po4yka/veyrandi/actions/runs/37436352732)
at `eb31f64` passed Rosetta verification but repeated the same package manifest
failure. Rosetta alone did not resolve the failure. The Actions, Python, and
JavaScript/TypeScript jobs passed; the latter retained 13 scanner findings.

The workflow now resolves the locked package graph before CodeQL initialization
and then compiles the app and shared modules under tracing in the same fresh
build directory. Package resolution compiles no app targets. No sandbox or
security check is disabled. Hosted extraction still needs a successful run.
`./tools/check.sh` passed in the current checkout after this correction,
including workflow validators, 28 tooling tests, and 505 Swift tests.
`git diff --check` passed.

The authenticated GitHub installation page confirmed Renovate is already
installed for all current and future `po4yka` repositories, including this one.
No new App access is needed. Narrowing the existing installation would affect
other repositories, so its access settings were not changed during inspection.

## Confirmed upstream blocker

Commit `8008d0a` passed its default P0 commit review and was published. Its
[CodeQL run](https://github.com/po4yka/veyrandi/actions/runs/37437223011)
passed package pre-resolution, then repeated the same `Bad CPU type` failure
when Xcode evaluated the local manifest under tracing. All three Linux scans
passed. Neither tested workaround restored Swift extraction.

The CodeQL product team's
[upstream response](https://github.com/github/codeql/issues/22742#issuecomment-5949040893)
states that tracing cannot support macOS 27 and Xcode 27 because Apple removed
Intel-compatible binaries. CodeQL CLI 2.27.1 was still the latest published
release on 2026-10-06. The repository retains Xcode 27 and sandboxing. The two
ineffective workaround steps were removed; the Swift job still fails visibly.
Task 3.3 remains blocked. This change is not archived and no Swift scan
acceptance is claimed. Retry with `gh workflow run codeql.yml` after upstream
adds support, then verify a real Swift analysis upload before completing it.

The owner authorized retention of the existing Renovate installation access
after its scope was inspected. No access settings were changed. A hosted
Renovate update PR is still unverified; the next scheduled window is Monday.
The final configuration passed `./tools/check.sh` in the shared checkout,
including 28 tooling tests, 505 Swift tests, workflow validators, and strict
OpenSpec checks. `git diff --check` passed. The existing Apple CI at `8008d0a`
was still running its semantic analysis and test-target build at this point;
no completed hosted app validation is claimed for this setup.

## Private repository revision

On 2026-10-07 the owner decided to make the repository private. GitHub code
scanning and the dependency review action need GitHub Code Security on private
repositories, which a Pro account cannot buy. an earlier private-repository CI change (deleted)
removes the CodeQL workflow and the dependency review job. Former task 3.3, the
blocked Swift extraction check, is withdrawn with CodeQL; no Swift scan coverage
is claimed. The requirement now covers npm audit and workflow checks only.
Strict validation of this change passed after the revision; see
the deleted evidence of the earlier private-repository CI change.
