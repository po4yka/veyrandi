# Swift LSP for Cost Of Life

Derived from Anthropic's `swift-lsp` 1.0.0 at
`d182ca456ca09d31d139f7d3818d1d333b103cce`, under Apache-2.0.
The upstream plugin declares its LSP server in the marketplace manifest.
This copy uses an explicit plugin manifest and `.lsp.json` in a local marketplace.
Its command selects Xcode through `xcrun` and the iOS build-server workspace.

Read `docs/swift-lsp.md` in the repository before installation or index refresh.
Run `./tools/prepare-swift-lsp.sh` from the repository before using this plugin.
The plugin does not download tools, build the app, or grant workspace trust.
