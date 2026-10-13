# Design

## Plugin and loading

Note: `add-openai-cli-automation` later moved `scripts/hooks.py` to the
shared `tools/agent-hooks.py` and renamed the tests to
`tools/tests/test_agent_hooks.py`. The plugin hooks call the new path.

The plugin `veyrandi-automation` lives at `.claude/plugins/veyrandi-automation`
and has a relative source in `.claude/plugins/.claude-plugin/marketplace.json`.
Claude Code loads relative-path plugins from a local marketplace in place, so an
edit takes effect at the next session or `/reload-plugins`, with no version bump.
Project `.claude/settings.json` enables it next to `swift-lsp`.

The plugin has `hooks/hooks.json`, one script `scripts/hooks.py`, and
`agents/*.md`. Plugin agents are namespaced, for example
`veyrandi-automation:simulator-runner`. Plugin agents ignore `hooks`,
`mcpServers`, and `permissionMode`, so the agents do not use them.

## Hook boundary

The public test boundary is the command `python3 scripts/hooks.py <event>`,
with hook JSON on stdin and the project root in `CLAUDE_PROJECT_DIR`. Events:
`session-start`, `post-edit` (matcher `Edit|Write|NotebookEdit`), and `stop`.
The script uses only the Python standard library and runs on Python 3.9, the
macOS system version, because a hook can start without the mise environment.

Output follows the Claude Code hook contract:

- `session-start`: `hookSpecificOutput.additionalContext`.
- `post-edit`: tool errors that the agent must fix use top-level
  `decision: "block"` with `reason`. For PostToolUse this only sends the reason
  to the agent; the edit is already applied. Advice uses
  `hookSpecificOutput.additionalContext`.
- `stop`: `decision: "block"` with `reason`, one time per finding digest. The
  hook also returns nothing when `stop_hook_active` is true.

No PreToolUse hook exists, so no hook can deny a tool call.

## Session state

`post-edit` records each edited path in
`.local-output/claude-hooks/<session>.json`. `stop` reads only those paths, so
work from other sessions in the shared checkout does not cause findings. The
state also keeps the digest of the last reported findings. `session-start`
removes state files older than seven days. `.local-output/` is ignored.

## Checks

| Path | Action | Result kind |
| --- | --- | --- |
| Swift in `App`, `Sources`, `Tests`, `UITests`, `E2ETests`, `SnapshotTests`, `Package.swift` | `swift-format format -i`, then `swiftlint lint --strict --force-exclude` and `swift-format lint --strict` | block reason |
| New Swift content with migration APIs | Pre-release policy reminder | context |
| `project.yml` | `python3 tools/verify-project.py --write` | block reason on failure, context on success |
| `openspec/changes/<name>/**` (not archive) | `./tools/openspec.sh validate <name> --strict --no-interactive` | context on failure |
| `.github/workflows/*.yml` | `actionlint`, `zizmor --offline` | block reason |
| `*.plist`, `*.xcprivacy`, `*.entitlements` | `plutil -lint` | block reason |
| `.agents/skills/**`, `skills-lock.json`, `.claude/commands/opsx/**` | `python3 tools/verify-skills.py` | context on failure |

OpenSpec and skill lock results are context because a change or lock is
normally incomplete while the agent writes it.

The stop findings use only added lines, or the full content of a new file.
Swift test sources (`Tests`, `UITests`, `E2ETests`, `SnapshotTests`) are checked
for `record: .all` or `.missing`, `isRecording = true`, a `.disabled(` trait in
`@Test` or `@Suite`, and `XCTSkip`. Linted Swift sources are checked for `TODO`
or `FIXME` without an owner in parentheses. Documentation, evidence, and
scripts are not pattern-checked, because they name these tokens on purpose.
Every edited file gets `git diff --check`; a new file uses
`git diff --no-index --check` against an empty file. Each finding line is cut
to 200 characters. A checkout without a commit returns no finding.

The state file is changed under an exclusive `flock` and replaced atomically,
because parallel subagents report the same session. A command that cannot start
skips its check; an unexpected error writes one stderr line and exits 0.
`tools/verify-project.py` prints the xcodegen error when generation fails.

## Permissions, MCP, and CI

Project permissions allow `git`, `gh`, the `tools/` scripts, `python3 tools/*`,
`swift build`, `swift test`, `xcodegen`, `swiftlint`, `xcrun swift-format`,
`xcrun simctl`, `xcrun xcresulttool`, `plutil -lint`, `actionlint`, `zizmor`,
`mise install`, `npm ci`, and `npm run`. No deny or ask rule is added.
`AGENTS.md` still sets when an agent may push or rewrite history.

`.mcp.json` adds `xcode` with `xcrun mcpbridge`. Project settings approve it
with `enabledMcpjsonServers` after the user trusts the folder. Xcode must run
with its agent access setting on.

`.github/workflows/claude-review.yml` runs on `ubuntu-24.04` for same-repository
pull requests that a person opened, when `vars.CLAUDE_REVIEW == 'enabled'`. It uses
`anthropics/claude-code-action` v1.0.242 pinned by commit, the job token with
`pull-requests: write`, and allows only inline comments and `gh pr` read and
comment commands. It never runs on the Xcode runner.

## Test strategy

`tools/tests/test_claude_hooks.py` runs the script as a subprocess against a
temporary checkout. Fake `tools/verify-project.py` and `tools/openspec.sh`
record calls; SwiftLint, swift-format, plutil, and Git are the real tools. TDD
starts from a script that returns no output, so each slice has a real red.
