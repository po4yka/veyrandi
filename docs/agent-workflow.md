# Agent workflow

## Repository layers

`AGENTS.md` is the shared project guide. Codex reads it directly. `CLAUDE.md`
imports it with `@AGENTS.md`, which also works on Claude Code releases that do
not read `AGENTS.md` directly. Imports keep the rules in one file. Project
instructions guide the model; runtime permissions control access. See the
[Codex instruction guide](https://learn.chatgpt.com/docs/agent-configuration/agents-md)
and [Claude Code memory guide](https://code.claude.com/docs/en/memory).

| Layer | Location | Purpose |
| --- | --- | --- |
| Shared guide | `AGENTS.md` | Identity, boundaries, validation, and authority |
| Claude entry point | `CLAUDE.md` | Import the shared guide |
| Task references | `docs/` | Design choices and research, read when needed |
| Shared skills | `.agents/skills/` | Task-specific procedures and references |
| Claude skill link | `.claude/skills` | Relative directory link to shared skills |
| Repository checks | `tools/` | Repeatable validation |
| Swift language intelligence | `.claude/plugins/`, `.codex/config.toml` | Native Claude LSP and a Codex MCP bridge |
| Claude automation | `.claude/plugins/veyrandi-automation/` | Hooks that report context and check results, and project subagents |
| Claude permissions | `.claude/settings.json` | Allow Git, GitHub CLI, and repository tools without prompts |
| Xcode tools | `.mcp.json`, `.codex/config.toml` | Xcode MCP bridge (`xcrun mcpbridge`) for both clients |
| PR review | `.github/workflows/claude-review.yml`, `.github/workflows/codex-review.yml` | Opt-in Claude and Codex reviews of pull requests |
| Shared hooks | `tools/agent-hooks.py` | One hook script for Claude Code and Codex |
| Codex automation | `.codex/hooks.json`, `.codex/agents/`, `.codex/rules/` | Codex hooks, subagents, and command rules |

Codex discovers repository skills in `.agents/skills`. Claude Code discovers
them in `.claude/skills`; both tools support symlinked skill folders. Keep link
targets inside the checkout so a fresh clone does not depend on another local
repository. See the [Codex skills guide](https://learn.chatgpt.com/docs/build-skills)
and [Claude Code skills guide](https://code.claude.com/docs/en/skills).

## Task procedure

For Swift definitions, references, types, or LSP setup, read `docs/swift-lsp.md`.
The two clients share SourceKit-LSP and the prepared Xcode index. Their runtime
registration differs. Install the tracked tools and restart the client after
configuration changes; verify the tool catalog before claiming availability.

For implementation, follow the mandatory OpenSpec SDD and TDD procedure in
`docs/development-workflow.md`. Canonical behavior contracts live in
`openspec/specs/`; active changes and their evidence live in `openspec/changes/`.

Describe the outcome, affected platform, and observable acceptance criteria.
For a complex change, identify interfaces and risks before implementation.
For a small correction, inspect only the files needed for that correction.

Use the commands in `README.md` to verify the result. The shared guide routes
checks to `./tools/check.sh`, `swift test`, `./tools/build.sh`, and
`./tools/test-ios.sh`. The check script includes package tests; the test script
needs `VEYRANDI_SIMULATOR_ID` for a dedicated Simulator. UI acceptance also
needs an observed Simulator flow or render. Give the final report the
commands, outcomes, and material checks that did not run.

For independent investigations or implementation tasks, use subagents when the
user or applicable workflow authorizes them. Give each agent a question or file
boundary and a completion condition. Collect concise findings with evidence;
the parent owns combined validation. Anthropic recommends isolated subagents
for investigation and independent verification. See
[Claude Code best practices](https://code.claude.com/docs/en/best-practices).

## Claude Code automation

The local plugin `veyrandi-automation` gives Claude Code project feedback. Its
hooks never deny a tool call. Claude Code loads the plugin in place from the
checkout, so an edit takes effect in the next session or after `/reload-plugins`.
The plugin runs the shared hook script `tools/agent-hooks.py`, which Codex also
uses; its regression tests are in `tools/tests/test_agent_hooks.py`.

| Event | What the hook does |
| --- | --- |
| Session start | Reports active OpenSpec changes with task progress, the `VEYRANDI_SIMULATOR_ID` state, pinned tools that are not on `PATH`, and a missing Swift LSP index |
| Swift edit in a linted directory | Formats the file with swift-format, then reports SwiftLint and swift-format violations; reminds the agent of the pre-release data policy when new code adds a migration API |
| `project.yml` edit | Regenerates the Xcode project with `python3 tools/verify-project.py --write` |
| Active OpenSpec change edit | Reports a failed strict validation |
| Workflow edit | Reports actionlint and zizmor findings |
| Property list edit | Reports `plutil -lint` errors |
| Skill or skill lock edit | Reports a `tools/verify-skills.py` failure |
| Stop | One time per finding set, asks the agent to fix or explain findings in the files that the session edited: snapshot recording and skipped tests in Swift test sources, `TODO` or `FIXME` without an owner in linted Swift sources, and whitespace errors in any edited file |

The stop hook reads only paths that the session edited, which it records in
`.local-output/claude-hooks/`. It compares those files with `HEAD`, so changes
that another session made to the same file before the stop also count. The
Swift format step rewrites the file after an edit; read the file again before
the next exact edit. A missing tool skips its check, and a hook error writes one
line to stderr and does not stop the session.

Plugin subagents have the `veyrandi-automation:` prefix:

| Agent | Use |
| --- | --- |
| `simulator-runner` | Run one `./tools/test-ios.sh` lane and return a short summary |
| `ci-triager` | Find why a GitHub Actions run failed and the local reproduction command |
| `money-reviewer` | Review amounts and calculations against the numerical contracts |
| `spec-verifier` | Map OpenSpec scenarios to tests and done tasks to evidence |
| `privacy-reviewer` | Review data access, entitlements, logs, and the privacy manifest |

Project permissions allow Git, the GitHub CLI, the `tools/` scripts, and the
Swift, Xcode, and lint commands without a prompt. Runtime permission does not
change authority: `AGENTS.md` still decides when an agent may push, rewrite
history, or delete work.

`.mcp.json` adds the Xcode MCP bridge. It connects to the Xcode that
`xcode-select` selects; Xcode must run, and its setting for external agent access
must be on. Project settings approve the server with `enabledMcpjsonServers`
after the user trusts the folder.

## Codex automation

Codex reads these files from `.codex/` only when the user trusts the project.

- `hooks.json` runs `tools/agent-hooks.py` at session start, after each
  `apply_patch` edit, and at stop. The checks are the same as in the Claude Code
  table above; for a patch, each added, updated, or moved file is checked.
  Codex runs a project hook only after the user reviews and trusts it with
  `/hooks`. A changed hook needs a new review, and each worktree is a separate
  trusted path with its own review. When swift-format changes a file, the hook
  says so; read the file again before the next patch.
- `agents/*.toml` defines `simulator-runner`, `ci-triager`, `money-reviewer`,
  `spec-verifier`, and `privacy-reviewer`. Each agent follows the Claude agent
  file with the same name in `.claude/plugins/veyrandi-automation/agents/`, so
  edit the instructions there. The three reviewers run read-only. Codex starts a
  subagent when the user, this guide, or a skill asks for it.
- `rules/veyrandi.rules` allows Git, the GitHub CLI, each `tools/` script, and
  the Swift, Xcode, lint, and npm commands without a prompt. It forbids
  nothing. `xcrun simctl erase` and `delete` keep the normal prompt. Rules have no globs, so add each new `tools/` script. Check a command
  with `codex execpolicy check --rules .codex/rules/veyrandi.rules -- <command>`.
- `config.toml` adds the Xcode MCP bridge next to the Swift LSP bridge.

The repository has no Codex plugin: project files give the same hooks and MCP
servers without an install step, and a Codex plugin cannot hold agents.

Use the other client for an independent review. For work that Claude Code
wrote, run `codex review --uncommitted` or `codex review --base main`. For work
that Codex wrote, ask Claude Code for a review or one of the
`veyrandi-automation` reviewers. Use Codex goals for a long OpenSpec `apply`
run, and a separate worktree for each concurrent session, because sessions
share this checkout.

## Model snapshot

Official documentation checked on **2026-10-03**. This is a documentation
snapshot, not a check of the user's account, subscription, installed client,
or enabled models. Keep the project guides model-independent. Select a model
in the client; no repository model pin or shared permission bypass is needed.

| Tool | Documented families and use |
| --- | --- |
| Codex | GPT-6.1 Sol for complex coding; GPT-6 Astra for the hardest workflows; GPT-6 Luna for clear, repeatable tasks. Availability depends on the account and client. |
| Claude Code | Sonnet for daily coding; Opus for complex reasoning; Haiku for simple tasks; Fable for the hardest and longest tasks. The fetched English guide maps Anthropic API aliases to Sonnet 5.5, Opus 5.5, and Fable 5.1. Other providers can map aliases to older versions. |

The model selectors are authoritative for the current session. Start with the
client's default reasoning effort and adjust for the task. A stronger model
does not change access or authorize a new action. See the
[Codex models guide](https://learn.chatgpt.com/docs/models) and
[Claude Code model configuration](https://code.claude.com/docs/en/model-config).

The root instructions use outcome and completion criteria rather than a long
script for each model. OpenAI's GPT-6 Astra guidance recommends short skill
descriptions, task-specific document pointers, and detailed references loaded
only when needed. See
[Rethinking skills and prompts for GPT-6 Astra](https://developers.openai.com/blog/rethinking-skills-and-prompts-for-gpt-6-astra).

## Skill maintenance

Use `docs/skills.md` and `skills-lock.json` for each skill's purpose, origin,
revision, license, and local changes. Review an upstream update before
copying it. Keep scripts and resources that the skill calls. Remove references
to sibling checkouts, missing commands, unsupported SDKs, and unrelated release
workflows.

Descriptions must state the task that triggers the skill. Prefer a small skill
set that covers the project over many overlapping skills. Validate frontmatter,
links, resources, and discovery after a change. For a procedure change, run a
representative task and check that the skill produces the stated evidence.

Model names, releases, and tool discovery rules can change. Refresh this
snapshot from official pages when changing model setup or upgrading the agent
harness. Use current English pages when translated pages lag. Keep model
versions in this dated reference rather than the always-loaded guide.
