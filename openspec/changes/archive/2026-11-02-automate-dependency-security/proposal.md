# Proposal

## Why

The repository has no update bots or automated security scans. New releases and
known vulnerabilities can remain undetected between development sessions.

## What Changes

- Configure Dependabot for npm and GitHub Actions, with weekly version updates
  and separate security update groups.
- Configure Renovate for XcodeGen packages and mise tools without duplicate
  npm or action PRs. Require review and retain exact package pins.
- Add npm audits on PRs, pushes, and a daily schedule, and workflow security
  checks. Dependency review and CodeQL were added, then removed by
  an earlier private-repository CI change (deleted) because the private repository cannot use them.
- Document repository security settings, bot activation, and update acceptance.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: dependency updates and security scans require review,
  limited permissions, maintained lock files, and observed acceptance.

## Impact

Changes affect `.github`, mise tool pins, the repository check, and CI guidance.
The app, financial behavior, database formats, and existing dependency versions
remain unchanged. Publishing the configuration and installing the Renovate App
need separate user authorization. Existing GitHub security settings are inspected;
Dependabot alerts and security updates are enabled as requested.
