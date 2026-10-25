# Agent workflow

## Shared instructions and skills

`AGENTS.md` owns project rules. `CLAUDE.md` imports it with `@AGENTS.md`.
`docs/development-workflow.md` owns OpenSpec and TDD; `docs/testing.md` owns check
selection. Follow those sources instead of maintaining a second task checklist.
Use separate worktrees for concurrent sessions.

Both clients load one tracked skill tree:

```text
.agents/skills/          Codex discovery
.claude/skills          -> ../.agents/skills (Claude Code discovery)
```

Read skills when their descriptions match the task. `docs/skills.md` lists
purpose and provenance; `skills-lock.json` pins content and licenses. After
changes, run `python3 tools/verify-skills.py`. Refresh client discovery in a new
session if needed. Client trust and runtime permissions remain separate from
project authority.

## Ponytail

The shared guide routes coding tasks to `ponytail`. The unchanged upstream
`ponytail-review` and `ponytail-audit` skills provide optional review and audit;
they do not add a mandatory review loop. Use `$ponytail-review` or
`$ponytail-audit` in Codex, and `/ponytail-review` or `/ponytail-audit` in Claude
Code. The core skill accepts lite, full, ultra, and off for the current session.

These three prompts and MIT notices are vendored at commit
`09c434ab73ca43761c5d8b0c5d341926c2fba710`. This follows upstream's
[skill-only installation](https://github.com/DietrichGebert/ponytail/blob/09c434ab73ca43761c5d8b0c5d341926c2fba710/INSTALL.md#skills-cli).
The existing shared guide supplies the load instruction. No plugin installation,
user-level settings, lifecycle injection, usage board, or mode-state file is
required. Project specifications, financial rules, security, accessibility, and
explicit user requests take priority over skill advice.

To verify a fresh checkout, run the skill verifier, confirm `.claude/skills`
resolves inside the checkout, then ask each client to discover the three names
and read their `SKILL.md` files. Reading a file proves loading; it does not prove
better task outcomes. Keep such checks read-only and do not change user settings.

## Shared automation

`tools/agent-hooks.py` serves both clients. Command tests live in
`tools/tests/test_agent_hooks.py`. Hooks report feedback and never deny a tool
call. Stop feedback appears once for each distinct finding set.

| Event | Feedback |
| --- | --- |
| Session start | Active change count and on-demand progress command; Simulator, tool, and Swift index warnings |
| Edit | Record session paths; add a pre-release reminder for new Swift migration APIs |
| Stop | Added snapshot recording, skipped tests, unowned TODO/FIXME in applicable Swift files, and whitespace errors in edited files |

Edit hooks do not format files, regenerate the project, or start validators.
After related edits, run the selected commands once under
[local acceptance](testing.md#select-local-checks). Regenerate after a graph-edit
batch with `python3 tools/verify-project.py --write`; validate completed spec and
skill batches with their existing tools. CI keeps all required checks.

The stop hook uses session paths in `.local-output/claude-hooks/` and compares
with `HEAD`; concurrent edits to the same path also count. Hook errors report
one stderr line. Repository gates still require their tools.

Claude loads the local `veyrandi-automation` plugin through
`.claude/settings.json` and `.claude/plugins/`. Reload plugins or start a new
session after a change. Codex registers the same events in `.codex/hooks.json`;
review and trust project hooks through `/hooks`. Each worktree is a separate
trusted path. This integration does not bypass trust.

The plugin's `agents/` directory owns `simulator-runner`, `ci-triager`,
`money-reviewer`, `spec-verifier`, and `privacy-reviewer` instructions. Codex's
`.codex/agents/*.toml` files refer to those same files. Assign a subagent only
when authorized; the parent owns combined verification.

`.claude/settings.json` and `.codex/rules/veyrandi.rules` permit repository
commands without changing Git or device authority. Rules have no globs; add
new tool scripts explicitly. Check a rule with
`codex execpolicy check --rules .codex/rules/veyrandi.rules -- <command>`.

## Language and Xcode tools

For SourceKit-LSP setup, Swift navigation, and index freshness, read
`swift-lsp.md`. The Claude plugin and Codex MCP bridge share the Xcode index.
Verify the runtime tool catalog; configuration alone does not prove availability.

`.mcp.json` and `.codex/config.toml` register `xcrun mcpbridge`. Xcode must run
with external agent access enabled. Select models and reasoning effort in the
client; this repository does not pin them or change permission settings.

## Skill maintenance

Review upstream diffs and licenses before updates. Keep skill resources inside
the checkout, preserve project adaptations, update the affected lock entry, and
run the verifier. Load detailed references only for their task. Remove stale
status claims and point to manifests and sources for current implementation.
