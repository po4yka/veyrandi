# Evidence

Observed on 2026-10-13 with Codex CLI 0.160.1, Claude Code 2.1.296, Xcode 27.0
(27A266a), and Python 3.9.6 (`/usr/bin/python3`, used by the hook tests).
Codex facts come from the `rust-v0.160.1` tag of `openai/codex` (commit
`d27764b8`), including the generated hook schemas.

## Shared hook script (TDD)

Command: `python3 -m unittest tools.tests.test_agent_hooks`.

1. Move: `scripts/hooks.py` to `tools/agent-hooks.py`, tests renamed. 30 tests
   passed before any behavior change.
2. Red: 5 new tests failed for the missing behavior
   (`test_patch_checks_each_file`,
   `test_patch_checks_moved_path_and_skips_deleted_file`,
   `test_patch_with_migration_api_adds_policy_reminder`,
   `test_patched_paths_reach_the_stop_review`,
   `test_root_comes_from_git_without_project_variable`). Green: 35 passed.
3. A separate reviewer pass found that patch paths resolved from the checkout
   root instead of the session directory, that the registered commands failed
   in a checkout without the script, that a reformat was not reported, that a
   repeated or indented patch header was mishandled, and that an inherited
   `CLAUDE_PROJECT_DIR` won over the session directory. Red: 7 new tests failed
   (`test_patch_paths_resolve_from_session_directory`,
   `test_repeated_path_is_checked_once`,
   `test_indented_patch_header_is_recognized`,
   `test_reformatted_file_adds_a_read_again_note`,
   `test_claude_commands_exit_quietly_without_the_script`,
   `test_codex_commands_exit_quietly_outside_a_checkout`,
   `test_project_variable_for_another_checkout_is_ignored`). Green: 42 passed.

## Live sessions

- `codex exec --dangerously-bypass-hook-trust -s workspace-write` in a scratch
  repository with `.codex/hooks.json` and a trusted-project override:
  `SessionStart` gave `Active OpenSpec changes: probe-change (1/2 tasks).`;
  `PostToolUse` after an `apply_patch` of `App/Probe.swift` returned the
  swift-format and SwiftLint `force_cast` feedback and reformatted the file (the
  model's own `cat` showed the indented file; the model then restored the
  requested exact lines); `Stop` completed.
- `claude -p --plugin-dir .claude/plugins/veyrandi-automation` in the same
  repository: the plugin `SessionStart` hook ran `tools/agent-hooks.py`,
  finished with status 0, and provided 222 characters of context; `Stop`
  finished with status 0.

## Configuration checks

- `codex execpolicy check --rules .codex/rules/veyrandi.rules`: `allow` for
  `git push origin main`, `gh pr merge 1`, `./tools/check.sh`,
  `./tools/test-ios.sh unit`, `./tools/openspec.sh validate x --strict`,
  `python3 tools/verify-project.py --write`, `python3 -m unittest ...`,
  `node tools/test-swift-lsp.mjs`, `swift test`, `swiftlint lint`,
  `xcrun simctl list devices`, `xcrun simctl boot X`, `xcrun swift-format lint x`,
  `npm ci`, `plutil -lint ...`, `mise install`. No rule for `rm -rf build`,
  `xcrun altool`, or `xcrun simctl erase all`.
- `codex mcp get xcode` from the repository: stdio, `xcrun mcpbridge`, start
  timeout 30, tool timeout 120.
- `.codex/**/*.toml` parse; `.codex/hooks.json` and the plugin `hooks.json` parse.
- `actionlint` and `zizmor --offline` (repository collection): no findings.
- `claude plugin validate .claude/plugins`: passed.
- `tools/verify-skills.py`: passed. `git diff --check`: passed.
- `./tools/openspec.sh validate add-openai-cli-automation --strict --no-interactive`
  and the same for `add-claude-code-automation`: valid.

## Repository gate

An isolated worktree of `HEAD` plus this change ran `./tools/check.sh` before
the review fixes, and it passed end to end (production line coverage 93.13%,
floor 93.08%). After the review fixes, the owner asked not to run the full gate
for each change; the focused checks above ran instead. The review fixes changed
only the hook script, its tests, the two hook registrations, the rules, the
workflow, and documentation.

## Not run or limited

- The Codex review workflow did not run; it needs the `CODEX_REVIEW` variable
  and the `OPENAI_API_KEY` secret.
- The Xcode MCP bridge was not connected in a Codex session.
- Unverified: whether a Codex `allow` rule runs the command outside the
  sandbox, whether `openai/codex-action` loads the project `.codex/` files, and
  whether a patch that the model sends through the shell tool reaches the
  `^apply_patch$` matcher.
- Production TDD for the app is not applicable; no app code changed.
