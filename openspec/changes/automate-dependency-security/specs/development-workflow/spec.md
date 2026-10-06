## ADDED Requirements

### Requirement: Reviewed dependency updates

The repository SHALL propose scheduled dependency updates with a single bot
owner per dependency source. Updates MUST require review, preserve exact pins,
and pass existing quality gates. Security updates SHALL use separate groups.

#### Scenario: A version update is available

- **WHEN** the configured bot detects a new stable dependency version
- **THEN** it proposes a bounded update for review without automatic merge
- **AND** maintainers update related locks, generated files, and provenance
  before accepting the change

#### Scenario: A vulnerable npm dependency is detected

- **WHEN** GitHub detects a supported vulnerability and a fix is available
- **THEN** enabled Dependabot security updates can propose a fix separately from
  scheduled version updates
- **AND** existing validation still applies

### Requirement: Automated security checks

The repository SHALL check PR dependency changes, npm vulnerabilities, workflow
security, and Swift and script code. Scheduled scans MUST detect new advisories
without a source change. Actions MUST use full commit pins, bounded runtimes,
and job permissions limited to their function.

#### Scenario: A dependency adds a high severity advisory

- **WHEN** dependency review detects a new high or critical severity vulnerability
- **THEN** the PR security check fails

#### Scenario: An advisory appears after merge

- **WHEN** the daily npm audit detects a high or critical severity vulnerability
- **THEN** the scheduled security check fails and reports the audit result

#### Scenario: An unsafe workflow is introduced

- **WHEN** a workflow contains a syntax error or a security finding
- **THEN** the workflow validation check fails

#### Scenario: A fork submits a pull request

- **WHEN** security checks execute for a fork PR
- **THEN** they use the pull request event without repository write credentials
- **AND** only CodeQL has security result upload permissions

### Requirement: Security activation evidence

Contributors MUST distinguish validated local configuration from bot activation
and hosted scan results. A bot that needs an installation MUST have that step
documented. Scan failures MUST NOT be suppressed to claim acceptance.

#### Scenario: Configuration is prepared locally

- **WHEN** configuration passes local checks before publication
- **THEN** the handoff states that hosted scans and bot PRs are unverified
- **AND** identifies publication and any required App installation
