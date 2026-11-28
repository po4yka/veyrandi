# Swift language intelligence

Both agents use SourceKit-LSP from the selected Xcode. Claude Code loads the
tracked `swift-lsp` plugin; Codex connects through a local stdio MCP bridge.
The tools provide semantic navigation and diagnostics for the iOS workspace.

## Setup

Use the Xcode and Node versions in `README.md` and `.mise.toml`. Use Python 3.15.2
or newer; archive extraction needs the standard library's data filter.
From the repository root:

```sh
mise install
npm ci --ignore-scripts --no-audit --no-fund
./tools/prepare-swift-lsp.sh
claude plugin marketplace add ./.claude/plugins --scope project
claude plugin install swift-lsp@veyrandi-agent-tools --scope project
node tools/test-swift-lsp.mjs
```

The preparation command downloads a fixed, hash-checked `xcode-build-server`
source archive into `.local-output/swift-lsp/`. It builds all app and test targets
with the iOS Simulator SDK, indexing enabled, locked Swift packages, and signing
disabled. It records compiler coverage before generating the build server.
It does not boot, install on, or erase a Simulator.

`buildServer.json`, `.compile`, logs, and DerivedData contain local absolute
paths and remain ignored. A different checkout or selected Xcode requires a
new preparation run. An existing build-server configuration from another tool
is preserved: inspect the conflict before changing it.

The Claude marketplace command can write an absolute local path into project
settings. Keep the tracked `.claude/settings.json` directory path relative
(`./.claude/plugins`) and `autoUpdate` false. Local plugin registration is still
required on each machine. No user-wide plugin enablement is needed.

## Client discovery

Restart clients after installation or config changes. Keep the client's normal
workspace trust. The repository does not set a model or grant SourceKit
workspace trust automatically; [agent workflow](agent-workflow.md#shared-automation)
lists the command permissions that the owner allows.

Claude Code reads `.claude/settings.json` and the local marketplace. Check:

```sh
claude plugin validate .claude/plugins
claude plugin validate .claude/plugins/swift-lsp
claude plugin list --json
```

The project plugin is `swift-lsp@veyrandi-agent-tools`. In a new session,
use the native `LSP` tool for `goToDefinition`, `findReferences`, hover, and
symbols. Native tool positions are one-based.

Codex reads `.codex/config.toml` in a trusted checkout. The host configuration
can impose additional policies. From this checkout or one of its subdirectories:

```sh
codex mcp get swift-lsp --json
```

In a new client session, check `/mcp` or its MCP tool catalog. `swift-lsp` starts
the local npm package without downloads. Its wrapper selects the checkout root
and rejects missing or mismatched index state before serving tools.
Two files declare the server. Claude Code reads
`.claude/plugins/swift-lsp/.lsp.json`. The MCP bridge (`lsp-mcp-server`, started by
`tools/swift-lsp-mcp.sh`) reads `.lsp-mcp.json` from the checkout root. Its root
markers are `buildServer.json` first and `project.yml` second: the bridge uses the
nearest folder with the first marker that it finds. Both files launch
`xcrun sourcekit-lsp --default-workspace-type buildServer`. This selects iOS
compiler settings instead of the root SwiftPM host settings.
`tools/verify-swift-lsp.py` stops when the two launch commands differ, and
`tools.tests.test_swift_lsp` runs that check in the repository gate.

The configured MCP tools are inspection only:

| Task | MCP tool |
| --- | --- |
| Server state | `lsp_server_status` |
| Definition | `lsp_goto_definition` |
| References | `lsp_find_references` |
| Type and documentation | `lsp_hover` |
| File and workspace symbols | `lsp_document_symbols`, `lsp_workspace_symbols` |
| Diagnostics | `lsp_diagnostics`, `lsp_workspace_diagnostics` |

MCP positions are one-based UTF-16 line/column coordinates. Use absolute file
paths. Prefer semantic tools for symbols and type information; read the source
to confirm the result. Text search remains useful for literals and configuration.
The client allow list excludes rename, formatting, and code-action writes.

## Refresh and validation

Run `./tools/prepare-swift-lsp.sh` after source, graph, package, SDK, or toolchain
changes. The full compiler database is replaced after a successful clean build;
old flags are not appended. Restart LSP sessions after refresh.
Preparation retains each build directory for diagnosis.

`node tools/test-swift-lsp.mjs` uses the real MCP transport and SourceKit-LSP.
It checks initialization and tool discovery, an app-to-package definition,
Swift hover, Core-to-UI references, and app diagnostics. It closes its own
processes. The common repository gate runs startup guard regression tests;
the full smoke check is explicit because it needs the prepared Xcode index.

Diagnostics are advisory. Workspace diagnostics cover opened files, not a full
compiler pass. Empty results, successful registration, and a plugin inventory
do not prove that an app builds. Run the gates in `AGENTS.md` for completion.

Checked on 2026-10-03 with Claude Code 2.1.288, Codex CLI 0.156.1, and Xcode
27.0 (27A266a). This does not hot-load tools into an already running session.

## Provenance and upgrades

`tools/swift-lsp-dependencies.json` records source revisions and licenses.
The Claude plugin derives from Anthropic `swift-lsp` 1.0.0 under Apache-2.0;
its license stays with the tracked copy. Local changes add explicit manifests
and select the Xcode build-server workspace.
`xcode-build-server` 1.3.0 and `lsp-mcp-server` 1.1.27 use MIT licenses.
The latter is an exact development dependency; `package-lock.json` pins its
transitive packages. An npm override gives it zod 4.6.7 in place of the
vulnerable zod 3 (see [dependency security](dependency-security.md)). The MCP SDK is an exact development dependency for the
smoke client. None of these npm tools is linked into the app.

For an upgrade, review the upstream diff, change the source pin and checksum or
npm version and lock, validate the plugin, prepare a new index, and run the
smoke and repository checks. Update the local plugin version if its payload
changes so client caches load the new version.

Primary references:

- [SourceKit-LSP](https://github.com/swiftlang/sourcekit-lsp)
- [Xcode build server at the pinned revision](https://github.com/SolaWing/xcode-build-server/tree/9846df051d7d5a12787e76f96f2527714e79a016)
- [Anthropic plugin source](https://github.com/anthropics/claude-plugins-official/tree/d182ca456ca09d31d139f7d3818d1d333b103cce/plugins/swift-lsp)
- [Claude plugin manifests](https://code.claude.com/docs/en/plugins-reference)
- [Claude marketplaces](https://code.claude.com/docs/en/plugin-marketplaces)
- [Codex project MCP configuration](https://developers.openai.com/codex/mcp/)
- [MCP bridge at the pinned revision](https://github.com/ProfessioneIT/lsp-mcp-server/tree/0ead9c9d6e55d5eaa8e78d551eec798ec86130f7)
