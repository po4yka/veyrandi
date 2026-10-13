# Tasks

## 1. Contract

- [x] 1.1 Write the proposal, delta spec, design, and tasks; validate the change strictly.

## 2. Hooks (TDD)

- [x] 2.1 Write failing tests for session start context; implement `session-start`.
- [x] 2.2 Write failing tests for Swift format, lint, and the migration reminder; implement the Swift part of `post-edit`.
- [x] 2.3 Write failing tests for project, OpenSpec, property list, and path filters; implement the rest of `post-edit`.
- [x] 2.4 Write failing tests for the stop findings and the one-time rule; implement `stop`.
- [x] 2.5 Write a failing test for an unknown event; implement the usage error.

## 3. Plugin and configuration

- [x] 3.1 Add the plugin manifest, hook registration, marketplace entry, and five agents.
- [x] 3.2 Add project permissions and the Xcode MCP server.
- [x] 3.3 Add the opt-in PR review workflow.
- [x] 3.4 Document the setup.

## 4. Verify

- [x] 4.1 Run the hook tests, `./tools/check.sh`, and strict change validation.
- [x] 4.2 Run a headless Claude Code session to observe the plugin hooks.
- [x] 4.3 Review the diff in a separate reviewer pass; record evidence.
