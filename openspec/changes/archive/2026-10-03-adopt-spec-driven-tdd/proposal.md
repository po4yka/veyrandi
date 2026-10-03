## Why

The owner requires specification-driven development through OpenSpec and TDD.
The repository needs one repeatable workflow for both agents and CI.

## What Changes

- Install a locked, project-local OpenSpec CLI and its runtime.
- Add shared OpenSpec skills and Claude commands under Git.
- Define the spec-to-test workflow, evidence requirements, and pre-release policy.
- Validate specifications through the existing repository gate and CI.

## Capabilities

### New Capabilities

- `development-workflow`: the contributor contract for specifications, tests,
  reproducible tooling, and validation evidence.

### Modified Capabilities

None. No application behavior changes.

## Impact

Agent guides, documentation, development dependencies, generated skills,
OpenSpec artifacts, local checks, and CI. No Swift production dependency, data
schema, cloud service, or published application is introduced.
