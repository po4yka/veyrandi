# Cost Of Life (CoL) Claude Code entry point

> [!WARNING]
> **In development: not published anywhere; no users.**
> Cost Of Life (CoL) is in development, has not been published anywhere, and has no users.
> Until its first confirmed publication in the App Store, database migrations and
> backward compatibility for earlier app versions, schemas, or stored data formats
> are prohibited. Keep this warning and rule in `README.md`, `AGENTS.md`, and
> `CLAUDE.md` until that publication is confirmed.

@AGENTS.md

Development follows OpenSpec SDD and TDD. Before implementation, read
`docs/development-workflow.md` and the SDD/TDD rules imported above. Use
`./tools/openspec.sh` for CLI examples in generated skills and commands.

For features, screen changes, and test setup, read `docs/testing.md`. The required
layers are Swift Testing unit tests, native XCTest UI and e2e tests, and reviewed
SnapshotTesting image comparisons. Use the full Simulator gate for completion;
baseline recording creates review candidates and never proves regression acceptance.

For Swift source and build graph changes, run `./tools/analyze.sh` after the
repository gate. Use `docs/code-quality.md` for lint budgets and narrow exceptions.

Shared project skills are available through `.claude/skills`. For agent setup,
model selection, and skill maintenance, use `docs/agent-workflow.md`.

The project `swift-lsp` plugin uses SourceKit-LSP from the selected Xcode.
Before setup, index refresh, or Swift semantic navigation, read `docs/swift-lsp.md`.
