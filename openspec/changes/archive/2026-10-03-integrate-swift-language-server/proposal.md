# Proposal

## Why

Agents need Swift type information and symbol navigation with the actual iOS
build settings. A Claude plugin alone does not expose LSP tools through MCP.

## What Changes

- Track a local Swift LSP plugin for Claude Code, derived from Anthropic's plugin.
- Connect Codex through a pinned MCP-to-LSP development dependency.
- Prepare a local Xcode build server and index without device or signing actions.
- Document setup, refresh, tool use, and observed validation.

## Capabilities

No product or canonical specification requirements change. This development
tooling change uses `skip_specs: true`.

## Impact

Agent configuration, npm development dependencies, local index preparation,
tooling tests, and contributor documentation. App dependencies are unchanged.
