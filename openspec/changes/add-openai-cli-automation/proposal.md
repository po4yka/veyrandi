# Proposal

## Why

Claude Code now has project hooks, subagents, a permission allowlist, the Xcode
MCP bridge, and an opt-in PR review (`add-claude-code-automation`). Codex in
this repository has only the Swift LSP MCP bridge and the shared skills. The
user requested the same useful automation for Codex, with fewer restrictions.

Codex 0.160.1 reads hooks, agents, command rules, and MCP servers from the
trusted project folder `.codex/`. Its hook input and output contract matches
Claude Code, except that a file edit arrives as `apply_patch` text and no
project directory variable is set.

## What Changes

- Move the hook script to `tools/agent-hooks.py` so both clients use one
  script. Teach it to read `apply_patch` edits and to find the checkout root
  from Git when `CLAUDE_PROJECT_DIR` is absent. The Claude plugin calls the new
  path.
- Add `.codex/hooks.json` for session start, `apply_patch` edits, and stop.
- Add five Codex agents in `.codex/agents/`. Each one follows the instructions
  of the Claude agent with the same name, so the instructions have one source.
- Add `.codex/rules/veyrandi.rules`, which allows Git, the GitHub CLI, the
  repository tools, and the Swift, Xcode, and lint commands. It forbids nothing.
- Add the Xcode MCP bridge to `.codex/config.toml`.
- Add an opt-in Codex pull request review workflow. It runs only when the
  repository variable `CODEX_REVIEW` is `enabled` and the `OPENAI_API_KEY`
  secret exists.
- Document the setup, cross-client review, goals, and worktrees.

No Codex plugin is added. Project configuration gives the same hooks and MCP
server without an install step, and Codex plugins cannot hold agents.

## Capabilities

### Modified Capabilities

- `development-workflow`: add the Codex project automation contract.

## Impact

Agent tooling, Codex project configuration, one workflow, documentation, and
tool regression tests. No app code, app dependency, entitlement, or stored data
changes. The review workflow adds a third-party Action and an optional secret.
`AGENTS.md` authority rules do not change.
