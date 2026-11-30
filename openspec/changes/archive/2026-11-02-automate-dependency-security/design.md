# Design

## Context

See proposal.md for scope. npm packages and action SHAs are tracked. External
Swift packages live in XcodeGen `project.yml`, not in `Package.swift`. The
exact Simulator profile already forms the Apple CI contract.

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
- Linux checks run npm audit, actionlint, and offline zizmor. Dependency review
  and CodeQL were removed by an earlier private-repository CI change (deleted): a private
  repository on the Pro plan cannot use them.
  Pin scanner tools in mise. Register the Apple CI runner label with
  actionlint without suppressing other runner errors.
- All action refs use full SHAs. Read-only jobs do not write PR comments or
  upload security results. Fork PRs use `pull_request` without
  `pull_request_target` or custom tokens.

## Validation boundary

Validate configurations with the actual actionlint, zizmor, and Renovate
validator. Run the repository check. Production TDD is not applicable: this
change adds declarative CI and bot configuration, with no app behavior or custom
tool algorithm. Observe failure-path probes through the real workflow validators.
Dependabot PRs and the Linux scans have been observed; the first Renovate update
PR remains unverified.

## Risks / Trade-offs

- XcodeGen bot PRs do not refresh Xcode output or workspace locks automatically;
  reviewers must refresh them before CI acceptance.
- Explicit tool version assertions and OpenSpec skill provenance can block bot
  PRs. Follow documented update steps; retain these gates.
- Renovate needs an App installation with repository access. Configuration alone
  does not prove it runs; document and request that authority separately.
