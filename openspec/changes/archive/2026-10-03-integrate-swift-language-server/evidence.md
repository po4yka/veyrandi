> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Validation evidence

Observed on 2026-10-03. This change affects development tooling, not app behavior.
Production TDD does not apply. Tool startup and client registration were checked
at their public boundaries.

## Red and green

- Before configuration, `codex mcp get swift-lsp --json` reported no server with
  that name. After configuration it returned the enabled stdio server and its
  inspection-tool allow list.
- `python3 -m unittest tools.tests.test_swift_lsp` first failed
  `test_missing_index_fails_before_protocol_start`: the bridge exited with zero
  instead of rejecting a missing index. After the startup guard, both initial
  tests passed. The final suite also checks invalid index state and unsupported
  preparation arguments; all four tests passed.

## Installation and runtime

- Exact npm development dependencies were installed with lifecycle scripts
  disabled: `lsp-mcp-server` 1.1.25 and MCP SDK 1.32.0. The package lock retains
  transitive versions and registry integrity. `mise install python@3.11.14`
  confirmed the pinned runtime was already installed.
- `./tools/prepare-swift-lsp.sh` downloaded and verified the pinned build-server
  archive, built every app and test target unsigned, and recorded compiler
  coverage for all nine first-party Swift files in the shared working tree.
  The generated compiler database uses the iOS Simulator 27 SDK.
- `node tools/test-swift-lsp.mjs` passed actual MCP initialization, tool
  discovery, app-to-UI definition, Swift hover, Core-to-UI references, and app
  diagnostics. No synthetic LSP server was used.
- Both `claude plugin validate` commands passed. The local marketplace was
  registered with `--scope project`; plugin installation succeeded and
  `claude plugin list --json` reported enabled project scope.
- A fresh Claude Code print session restricted to the native `LSP` tool called
  `goToDefinition` on `App/VeyrandiApp.swift`, line 9, character 13. Its actual
  tool result resolved `Sources/VeyrandiUI/HomeView.swift` at the type and
  initializer. An earlier line-8 probe resolved `WindowGroup` in SwiftUI; that
  was a probe-position error, not HomeView acceptance evidence.

## Repository checks

- `./tools/check.sh` passed in the shared working tree: 25 tooling tests, project
  generation, 12 skill integrity checks, privacy plist, Swift lint/format, and
  the existing identity and concurrent typography Swift package tests.
- Bash syntax, Node syntax, and `git diff --check` passed.
- An isolated export of the intended Git index, with checkout basename
  `veyrandi`, passed `./tools/check.sh`: 25 tooling tests, generated project,
  skill integrity, privacy, lint/format, and the identity Swift test.
  `./tools/prepare-swift-lsp.sh` built all seven first-party Swift files in that
  tree and generated a fresh iOS index. `node tools/test-swift-lsp.mjs` passed
  against that tree as well. This excludes the concurrent typography edits.

## Limits

Existing sessions require restart to discover the new catalog. Workspace trust
and permissions remain client policy. No Simulator interaction, UI, e2e, or
image comparison run was required for this tooling-only change. A native Claude
tool call and direct MCP transport were observed; no claim is made that the
current desktop conversation has hot-loaded the server.
Unrelated typography, design, snapshot, and concurrent agent work is outside
this change. Machine-specific index files and session outputs are not shipped.
