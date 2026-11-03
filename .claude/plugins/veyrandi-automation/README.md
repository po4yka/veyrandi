# veyrandi-automation

Project hooks and subagents for Claude Code in Veyrandi. The hooks report
context and check results; no hook denies a tool call. See
`docs/agent-workflow.md` for the full description.

- `hooks/hooks.json` registers the shared script `tools/agent-hooks.py` for
  session start, file edits, and stop. Codex uses the same script from
  `.codex/hooks.json`.
- `agents/` has `simulator-runner`, `ci-triager`, `money-reviewer`,
  `spec-verifier`, `privacy-reviewer`, and `design-reviewer`. Call them as
  `veyrandi-automation:<name>`.

Install it for the project:

```sh
claude plugin marketplace add ./.claude/plugins --scope project
claude plugin install veyrandi-automation@veyrandi-agent-tools --scope project
```

Claude Code loads this plugin in place from the checkout. An edit takes effect
in the next session or after `/reload-plugins`. Regression tests:
`python3 -m unittest tools.tests.test_agent_hooks`. The Codex agents in
`.codex/agents/` follow the agent files in this plugin, so edit the
instructions here.
