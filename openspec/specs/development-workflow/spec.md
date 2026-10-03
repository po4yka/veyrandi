# development-workflow Specification

## Purpose
Define a shared development workflow that connects authorized requirements,
observable tests, implementation, and recorded validation for Cost Of Life (CoL).

## Requirements

### Requirement: Specification before behavior changes

Contributors MUST define and validate an OpenSpec change before implementing a
feature or bug fix. The change SHALL identify scope, observable scenarios,
public test boundaries, and implementation tasks. Existing capability specs
SHALL be reused where applicable.

#### Scenario: Start a behavior change

- **WHEN** a contributor starts an authorized feature or bug fix
- **THEN** the contributor prepares proposal, delta specs, design, and tasks
- **AND** strict validation passes before production behavior is changed

### Requirement: Observed test-first implementation

Contributors MUST implement behavior in vertical TDD slices. Each slice SHALL
start with a test of an authorized scenario through its public boundary. The
test MUST fail for the expected missing behavior before minimal implementation
makes it pass. Refactoring SHALL preserve the green tests.

#### Scenario: Implement one scenario

- **WHEN** a contributor implements an authorized scenario
- **THEN** the contributor observes the test fail for the expected behavior
- **AND** records the red command, test, and failure reason
- **AND** writes minimal implementation and observes the same test pass
- **AND** records the green command and result

### Requirement: Truthful completion evidence

A completed change MUST include evidence that maps scenarios to tests or manual
checks, their commands, observed results, and material gaps. Documentation or
dependency-only changes SHALL record why production TDD is not applicable.
Contributors MUST complete and verify all tasks before archiving.

#### Scenario: Complete a setup change

- **WHEN** a change modifies only documentation and development tooling
- **THEN** evidence records the actual installation and validation checks
- **AND** records that no production red-to-green cycle was required
- **AND** does not claim unrun application or remote checks succeeded

### Requirement: Reproducible local specification tooling

The repository SHALL provide a pinned OpenSpec development dependency and
runtime, a package lock, a project-local CLI wrapper, shared agent integrations,
and strict specification validation in the local and CI gates.

#### Scenario: Use a fresh checkout

- **WHEN** a contributor installs the pinned tools and runs npm ci
- **THEN** the local OpenSpec wrapper reports the pinned CLI version
- **AND** Claude Code and Codex reach the tracked shared skills
- **AND** the repository gate validates specs and archived task completion

### Requirement: Pre-release schema policy remains active

Contributors MUST keep the development warning and prohibition on database
migrations and backward compatibility until the first confirmed App Store
publication. General templates or skills SHALL NOT override this policy.

#### Scenario: A template recommends a migration

- **WHEN** a template suggests preserving an earlier unreleased schema or format
- **THEN** the contributor changes the current model directly without migration
- **AND** keeps the warning in README.md, AGENTS.md, and CLAUDE.md
- **AND** does not delete existing local data without authorization
