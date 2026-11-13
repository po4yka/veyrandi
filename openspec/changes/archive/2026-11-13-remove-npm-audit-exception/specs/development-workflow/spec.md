## MODIFIED Requirements

### Requirement: Automated security checks

The repository SHALL check npm vulnerabilities and workflow security on PRs,
pushes, and a schedule. Scheduled scans MUST detect new advisories without a
source change. Actions MUST use full commit pins, bounded runtimes,
and job permissions limited to their function. The npm audit MUST check the whole
lock without installation scripts and MUST accept no advisory.

#### Scenario: A dependency adds a high severity advisory

- **WHEN** a PR changes the npm lock and npm audit detects a high or critical
  severity vulnerability
- **THEN** the PR security check fails

#### Scenario: An advisory appears after merge

- **WHEN** the daily npm audit detects a high or critical severity vulnerability
- **THEN** the scheduled security check fails and reports the audit result

#### Scenario: The audit cannot complete

- **WHEN** npm audit cannot retrieve or read the advisory report
- **THEN** the security check fails

#### Scenario: An unsafe workflow is introduced

- **WHEN** a workflow contains a syntax error or a security finding
- **THEN** the workflow validation check fails

#### Scenario: A fork submits a pull request

- **WHEN** security checks execute for a fork PR
- **THEN** they use the pull request event without repository write credentials
- **AND** no job has security result upload permissions

## REMOVED Requirements

### Requirement: Explicit accepted npm audit risk

**Reason**: OpenSpec 2.0.0 removed the braces dependency, and the raw npm audit
passes. The owner's acceptance was valid only until an upstream fix.

**Migration**: Use `npm audit --package-lock-only --ignore-scripts --audit-level=high`.
A new High or Critical advisory needs a new explicit owner decision.
