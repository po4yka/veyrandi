# Tasks

## 1. Contract

- [x] 1.1 Write the proposal, delta spec, design, and tasks; validate the change strictly.

## 2. Shared hook script (TDD)

- [x] 2.1 Move the script to `tools/agent-hooks.py` and point the Claude plugin and tests at it; keep the tests green.
- [x] 2.2 Write failing tests for `apply_patch` edits (several files, move, delete, migration reminder) and for root detection without `CLAUDE_PROJECT_DIR`; implement them.

## 3. Codex configuration

- [x] 3.1 Add `.codex/hooks.json`, `.codex/agents/*.toml`, and `.codex/rules/veyrandi.rules`.
- [x] 3.2 Add the Xcode MCP bridge to `.codex/config.toml`.
- [x] 3.3 Add the opt-in Codex review workflow.
- [x] 3.4 Document the setup.

## 4. Verify

- [x] 4.1 Check the rules with `codex execpolicy check` and the MCP entry with `codex mcp get`.
- [x] 4.2 Run a headless `codex exec` session to observe the hooks.
- [x] 4.3 Run the hook tests, the focused checks, and strict change validation (the full `./tools/check.sh` ran once, before the review fixes).
- [x] 4.4 Review the diff in a separate reviewer pass; record evidence.
