## ADDED Requirements

### Requirement: Preserve mockup VM failures with bounded timing diagnostics

The mockup loader SHALL keep its public `loadMockup(path)` and
`page.run(expression)` interfaces and fixed 3000 ms VM deadline. When an
evaluation fails with `ERR_SCRIPT_EXECUTION_TIMEOUT`, it SHALL emit one stderr
metadata line containing only a closed initialization-or-run phase, monotonic
wall milliseconds, and nonnegative process user/system CPU microsecond deltas.

#### Scenario: Initial script times out

- **WHEN** the actual initial script exceeds the unchanged VM deadline
- **THEN** stderr identifies phase `init` with numeric timing metadata
- **AND** the original timeout code, message and nonzero process result remain

#### Scenario: Public page evaluation times out

- **WHEN** `page.run` exceeds the unchanged VM deadline
- **THEN** stderr identifies phase `run` with the same bounded metadata schema
- **AND** no expression, fixture contents, path or environment value is included in that metadata
- **AND** the original timeout remains a failure

### Requirement: Mockup VM timeout diagnostics keep the original error

It MUST rethrow the original error without retries or acceptance substitutes.
Success and other errors MUST NOT emit this diagnostic. Diagnostic output
failure MUST NOT replace the original VM error.

#### Scenario: Evaluation succeeds or throws another error

- **WHEN** an evaluation succeeds or throws an ordinary error
- **THEN** its return value or original error object is preserved without timeout metadata
