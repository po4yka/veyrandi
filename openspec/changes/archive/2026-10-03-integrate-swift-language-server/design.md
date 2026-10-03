# Design

## Context

The checkout has XcodeGen, local Swift packages, and native iOS test targets.
SourceKit-LSP ships with Xcode. SwiftPM host settings do not cover the iOS app.
See `proposal.md` for scope.

## Decisions

- Use the selected Xcode's SourceKit-LSP through `xcrun`. Force the build-server
  workspace type so the root package does not select host SDK settings.
- Track a small local Claude marketplace and plugin with Apache-2.0 provenance.
  Project settings select that plugin. No moving marketplace revision is needed.
- Use MIT `lsp-mcp-server` 1.1.25 for Codex. Lock transitive npm packages. Declare
  Swift explicitly and expose inspection tools only through the client config.
  Reject auto-installing bridges and bridges that terminate unrelated processes.
- Prepare Xcode build settings using `xcode-build-server` 1.3.0 at a fixed Git
  revision. Store its checkout, build log, DerivedData, and generated database
  locally. Preparation is explicit; agent startup never downloads or builds.
- Keep paths portable in tracked configuration. Launch scripts resolve the
  repository root. Leave client trust, permissions, and model choice to the user.

## Public Checks

Client registration is checked with the real CLI. The MCP smoke command must
initialize, list tools, resolve an app-to-package definition, return hover type
information, and find a reference through SourceKit-LSP. Guard tests exercise
invalid arguments and missing index state before a process can serve tools.

## Risks / Trade-offs

- Index results can become stale: rebuild after source or graph changes.
- Existing sessions keep their tool catalog: restart after configuration changes.
- Diagnostics are advisory: retain compiler, tests, and strict analysis gates.
- Xcode build-server support is community maintained: pin its source and verify
  actual cross-module queries with the selected Xcode.
