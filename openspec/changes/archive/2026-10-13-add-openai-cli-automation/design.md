# Design

Sources: the `rust-v0.160.1` tag of `openai/codex` (commit `d27764b8`),
developers.openai.com/codex, and the local `codex` 0.160.1 help.

## Shared hook script

`tools/agent-hooks.py` replaces
`.claude/plugins/veyrandi-automation/scripts/hooks.py`. The Claude plugin runs
`python3 "${CLAUDE_PROJECT_DIR}/tools/agent-hooks.py" <event>`. Codex runs
`python3 "$(git rev-parse --show-toplevel)/tools/agent-hooks.py" <event>`,
because Codex starts hooks in the session directory and sets no project
directory variable.

Root selection: `CLAUDE_PROJECT_DIR` when the hook input `cwd` is inside it;
else the Git top level of `cwd` (or the process directory); else that
directory. A Codex process started from a Claude Code hook can inherit
`CLAUDE_PROJECT_DIR` for another checkout, so the variable alone is not trusted.

Both registrations start with a guard: when the checkout has no
`tools/agent-hooks.py` (an older branch or worktree, or a directory outside a
checkout), the command exits 0 without output. Claude Code loads the plugin
from the main checkout for every worktree, so without the guard an older
worktree would get an error after each edit and a blocked stop.

Patch paths are relative to the session directory. Sections that name the same
file are merged, and each file is checked once. Per-file checks stop after 240
seconds of the 360-second hook timeout and name the files they skipped. When
swift-format changes a file, the hook tells the agent to read it again, because
Codex does not detect the change before its next patch.

Edit input:

| Client | Tool | Input | Paths |
| --- | --- | --- | --- |
| Claude Code | `Edit`, `Write`, `NotebookEdit` | `file_path` or `notebook_path`, with `content` or `new_string` and `old_string` | one path |
| Codex | `apply_patch` | `command`, the full patch text | `*** Add File:`, `*** Update File:`, `*** Move to:`; `*** Delete File:` is skipped |

For a patch, added and removed lines of each file section feed the migration
reminder. Each path then gets the existing checks, and the session state
records it.

Output needs no client switch. Codex reads the same `decision: "block"` with
`reason` for PostToolUse and Stop, `hookSpecificOutput.additionalContext` for
SessionStart and PostToolUse, and accepts empty stdout. A Codex Stop hook must
not print plain text; the script prints JSON or nothing.

## Codex project files

- `.codex/hooks.json`: `SessionStart` (`startup|resume|clear|compact`),
  `PostToolUse` (`^apply_patch$`), and `Stop`. Codex runs a project hook only
  after the user trusts it with `/hooks`; a changed hook needs a new review.
- `.codex/agents/*.toml`: `simulator-runner`, `ci-triager`, `money-reviewer`,
  `spec-verifier`, and `privacy-reviewer`. `developer_instructions` tells the
  agent to follow the body of the Claude agent file with the same name and to
  read the skill that the file preloads. The three reviewers use
  `sandbox_mode = "read-only"`; the others inherit the session sandbox. No
  model is pinned.
- `.codex/rules/veyrandi.rules`: `prefix_rule` entries with
  `decision = "allow"` for `git`, `gh`, each `./tools/*.sh` script, each
  `python3 tools/*.py` script, `node tools/test-swift-lsp.mjs`, `swift build`,
  `swift test`, `xcodegen`, `swiftlint`, `xcrun swift-format`,
  `xcrun xcresulttool`, `plutil -lint`, `actionlint`, `zizmor`, `mise install`,
  `npm ci`, and `npm run`. `xcrun simctl` is allowed for `list`, `boot`,
  `bootstatus`, `shutdown`, `install`, `launch`, `terminate`, `io`, `spawn`,
  `getenv`, and `openurl`; `erase` and `delete` keep the normal prompt, because
  `AGENTS.md` asks first for device actions that can affect other work. Rules
  have no globs, so each script has an entry. No rule is `forbidden` or `prompt`.
  Accepted tradeoff: the user asked for Git and the GitHub CLI without prompts,
  so `git` and `gh` are allowed with every subcommand, including push, merge,
  and repository settings. `AGENTS.md` still decides when those actions are
  appropriate; the rules no longer ask for a confirmation.
- `.codex/config.toml`: add `[mcp_servers.xcode]` with `xcrun mcpbridge`,
  a 30 second start timeout, and a 120 second tool timeout.

Codex loads these files only for a trusted project.

## No Codex plugin

A Codex plugin can hold skills, MCP servers, and hooks, but not agents, and the
documentation states that plugin hooks run in manually installed desktop
plugins. Project files give the same result without an install step, so the
change adds no plugin.

## Review workflow

`.github/workflows/codex-review.yml` follows the `openai/codex-action` README
pattern in two jobs. The `review` job has `contents: read`, checks out the PR
merge commit without credentials, fetches the base and head, and runs
`openai/codex-action` v1.13 (commit `bdf19a4a`) with the `:read-only`
permission profile. The `comment` job has `pull-requests: write` and posts the
final message with `gh pr comment` from an environment variable. Both jobs run
only for same-repository pull requests that a person opened, when
`vars.CODEX_REVIEW == 'enabled'`.

## Test strategy

`tools/tests/test_agent_hooks.py` (renamed from `test_claude_hooks.py`) runs the
script at its command boundary. New tests send `apply_patch` payloads and run
without `CLAUDE_PROJECT_DIR`. The rules are checked with
`codex execpolicy check`, which is not part of `check.sh` because CI has no
Codex CLI. A headless `codex exec` run observes the hooks.
