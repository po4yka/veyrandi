# Spec Delta

## MODIFIED Requirements

### Requirement: Specification before behavior changes

Contributors MUST define and validate an OpenSpec change before changing product
behavior or a workflow contract. The change SHALL identify scope, observable
scenarios, and checks. Simple text corrections and documentation maintenance
that leave these contracts unchanged SHALL need no separate OpenSpec change.

#### Scenario: Start a behavior change

- **WHEN** a contributor starts an authorized feature or bug fix
- **THEN** the contributor prepares proposal, delta specs, design, and tasks
- **AND** strict validation passes before production behavior is changed

#### Scenario: Correct documentation

- **WHEN** a contributor corrects wording or links without changing a contract
- **THEN** the contributor checks the edited text and links
- **AND** no separate proposal, tasks, or evidence file is required

### Requirement: Truthful completion evidence

A completed behavior or workflow change MUST include a concise evidence report
of the relevant checks, observed results, and material gaps. Behavior changes
SHALL map scenarios to tests or manual checks. Documentation-only contract changes
SHALL state why production TDD is not applicable. Contributors MUST verify their
tasks before archiving. Unrun checks MUST NOT be reported as passed.

#### Scenario: Complete a setup change

- **WHEN** a change modifies only documentation and development tooling
- **THEN** evidence records the relevant checks and material gaps
- **AND** records that no production red-to-green cycle was required
- **AND** does not claim unrun application or remote checks succeeded

## ADDED Requirements

### Requirement: Proportional local acceptance

Contributors MUST select local checks for the changed boundary and risk. Focused
tests SHALL be sufficient for bounded changes. Broad app changes and release
validation SHALL use the full Simulator gate. Normal CI SHALL retain its full
gate. Semantic analysis SHALL be selected for compiler, concurrency, API, module,
or build graph changes, rather than every visual edit.

#### Scenario: Change an isolated rule

- **WHEN** a change affects one shared rule without app or build graph changes
- **THEN** local acceptance runs the repository check and the relevant regression tests
- **AND** it does not require an unrelated Simulator or semantic analysis run

#### Scenario: Change shared navigation or save behavior

- **WHEN** a change affects shared app navigation, persistence, privacy, or the build graph
- **THEN** local acceptance includes the full Simulator gate and the relevant build checks
- **AND** any blocked check remains explicit in the handoff
