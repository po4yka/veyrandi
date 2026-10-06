# Design

## Context

See proposal.md for scope. npm packages and action SHAs are tracked. External
Swift packages live in XcodeGen `project.yml`, not in `Package.swift`. The
`xcode-27` runner and exact Simulator profile already form the Apple CI contract.

## Goals / Non-Goals

Provide update PRs and security checks with no new app dependency, personal
access token, deployment, automatic merge, or change to financial behavior.

## Decisions

- Dependabot owns npm and GitHub Actions. Use weekly schedules, separate
  security groups, a five-PR version limit, and exact npm version updates.
  No ineffective Swift job is added for a package without remote dependencies.
- Renovate owns only `xcodegen` and `mise`. Native managers support the existing
  manifests. Require the hosted App installation; do not add a privileged
  bot or a token secret. XcodeGen updates need generated project and
  workspace lock refresh. Tool and OpenSpec upgrades need related documentation
  and provenance review. Existing gates reject incomplete updates.
- Linux checks run dependency review, npm audit, actionlint, and offline zizmor.
  Pin scanner tools in mise. Register the existing preview runner label with
  actionlint without suppressing other runner errors.
- CodeQL scans Actions, JavaScript/TypeScript, and Python on Linux, and the
  unsigned Swift app on the existing Xcode 27 runner with a manual build. Use a
  fresh build directory and the tracked package lock. Preserve Apple CI.
- All action refs use full SHAs. Read-only jobs do not write PR comments.
  CodeQL alone receives `security-events: write`; fork PR handling uses GitHub's
  code scanning permissions without `pull_request_target` or custom tokens.
- Keep the Swift job visible while upstream CodeQL tracing is blocked on
  macOS 27 and Xcode 27. Rosetta and pre-resolution did not fix the hosted
  manifest failure; remove these ineffective steps. Do not disable sandboxing,
  downgrade the app toolchain, skip the scan, or make it warning-only.

## Validation boundary

Validate configurations with the actual actionlint, zizmor, and Renovate
validator. Run the repository check. Production TDD is not applicable: this
change adds declarative CI and bot configuration, with no app behavior or custom
tool algorithm. Observe failure-path probes through the real workflow validators.
Hosted Swift extraction needs a supported scanner. Dependabot PRs and the three
Linux scans have been observed; the first Renovate update PR remains unverified.

## Risks / Trade-offs

- XcodeGen bot PRs do not refresh Xcode output or workspace locks automatically;
  reviewers must refresh them before CI acceptance.
- Explicit tool version assertions and OpenSpec skill provenance can block bot
  PRs. Follow documented update steps; retain these gates.
- Renovate needs an App installation with repository access. Configuration alone
  does not prove it runs; document and request that authority separately.
- macOS CodeQL uses the existing preview image. Confirm extractor support for
  Xcode 27 in the first hosted run; do not substitute local builds for that proof.
- Hosted CodeQL 2.27.1 cannot trace the current Xcode 27 toolchain. Upstream
  [issue 22742](https://github.com/github/codeql/issues/22742#issuecomment-5949040893)
  confirms this support gap. Swift scan acceptance remains blocked until an
  upstream scanner supports this toolchain.
