## ADDED Requirements

### Requirement: Checkout-independent Xcode project

The repository SHALL generate and verify the tracked Xcode project under one fixed checkout name, the name that CI uses, so that the result does not depend on the directory name of a clone or worktree. The project tool SHALL provide a write mode that regenerates the tracked project, and its stale-project failure SHALL name that mode.

#### Scenario: Worktree with another directory name

- **WHEN** the tracked project was generated from `project.yml` and the check runs in a checkout whose directory is not named `veyrandi`
- **THEN** the check passes

#### Scenario: Stale project

- **WHEN** the tracked project differs from the project generated from `project.yml`
- **THEN** the check fails
- **AND** the message names `python3 tools/verify-project.py --write`

#### Scenario: Regeneration from a worktree

- **WHEN** a contributor runs the write mode in a checkout with any directory name
- **THEN** the tracked project equals the project generated under the CI checkout name
- **AND** the check passes

#### Scenario: Unknown argument

- **WHEN** the project tool receives an argument other than `--write`
- **THEN** it fails with a usage message and writes nothing
