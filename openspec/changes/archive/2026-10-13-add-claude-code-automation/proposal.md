# Proposal

## Why

Claude Code in this repository has the Swift LSP plugin, the `/opsx` commands,
and the shared skills. It has no project hooks, no project subagents, no
permission allowlist, no project MCP server, and no pull request review.
Agents find format, lint, project, and specification errors only when they run
`./tools/check.sh`, and every routine tool or Git command needs a prompt.

The user requested useful automation with fewer restrictions. Git commands and
the repository tools must run without prompts. No hook may deny or block a
command.

## What Changes

- Add the local plugin `veyrandi-automation` to the `veyrandi-agent-tools`
  marketplace. It loads in place from the checkout.
- Add hooks that give feedback and do not deny tools:
  - Session start: active OpenSpec changes with task progress, the dedicated
    Simulator setting, missing pinned tools, and the Swift LSP index state.
  - After an edit: format and lint a Swift file; regenerate the Xcode project
    after a `project.yml` edit; validate an active OpenSpec change; lint a
    workflow file; lint a property list; check the skill lock; remind the agent
    of the pre-release data policy when new Swift code adds migration APIs.
  - At stop: report one time per finding set when the files that the session
    edited add snapshot recording or a skipped test in Swift test sources, a
    `TODO` without an owner in linted Swift sources, or whitespace errors.
- Make `tools/verify-project.py` print the xcodegen error instead of a Python
  traceback when generation fails, so the project hook can report it.
- Add five subagents: `simulator-runner`, `ci-triager`, `money-reviewer`,
  `spec-verifier`, and `privacy-reviewer`.
- Allow Git, GitHub CLI, and repository tool commands in project permissions.
- Add the Xcode MCP bridge (`xcrun mcpbridge`) as a project MCP server.
- Add an opt-in Claude pull request review workflow. It runs only when the
  repository variable `CLAUDE_REVIEW` is `enabled` and the
  `ANTHROPIC_API_KEY` secret exists.
- Document the setup in `docs/agent-workflow.md`, `docs/ci.md`, and
  `docs/dependency-security.md`.

## Capabilities

### Modified Capabilities

- `development-workflow`: add the Claude Code project automation contract.

## Impact

Agent tooling, project settings, one workflow, documentation, and tool
regression tests. No app code, app dependency, entitlement, or stored data
changes. The PR review workflow adds a third-party Action and an optional
secret; it stays off until the owner enables it. `AGENTS.md` authority rules do
not change: the permission allowlist removes prompts, and the guide still
decides when a push or destructive Git command is appropriate.
