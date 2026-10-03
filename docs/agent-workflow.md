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
needs `COST_OF_LIFE_SIMULATOR_ID` for a dedicated Simulator. UI acceptance also
needs an observed Simulator flow or render. Give the final report the
commands, outcomes, and material checks that did not run.

For independent investigations or implementation tasks, use subagents when the
user or applicable workflow authorizes them. Give each agent a question or file
boundary and a completion condition. Collect concise findings with evidence;
the parent owns combined validation. Anthropic recommends isolated subagents
for investigation and independent verification. See
[Claude Code best practices](https://code.claude.com/docs/en/best-practices).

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
