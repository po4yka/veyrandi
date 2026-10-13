# Evidence

Observed on 2026-10-13 with Claude Code 2.1.296, Xcode 27.0 (27A266a),
Python 3.9.6 (`/usr/bin/python3`, used by the hook tests), SwiftLint 0.65.1,
actionlint 1.7.12, and zizmor 1.29.0.

## Hook behavior (TDD)

Public boundary: `python3 .claude/plugins/veyrandi-automation/scripts/hooks.py <event>`
with hook JSON on stdin, in a temporary Git checkout.
Command: `python3 -m unittest tools.tests.test_claude_hooks`.

1. Red: a stub script that returned no output. 19 tests ran; 12 failed for the
   missing behavior (session context, Swift format and lint, migration reminder,
   project regeneration, OpenSpec validation, property list, stop findings,
   usage error). The 7 tests that expect no feedback passed.
2. Green: the first implementation. 19 tests passed.
   All hook slices were implemented in one step after the shared red run, not
   one slice at a time.
3. A separate reviewer pass found stop-pattern false positives (SwiftUI
   `.disabled(_:)`, `TODO` in Markdown), a cut `git diff`, a state-file race,
   traceback paths, missing whitespace checks for new files, a false finding in
   a checkout without commits, and an xcodegen error hidden by a traceback.
   Eleven regression tests were added. Red: 30 tests ran, 9 failed for those
   defects (`test_swiftui_disabled_modifier_is_not_reported`,
   `test_todo_in_documentation_is_not_reported`,
   `test_late_finding_in_long_diff_is_reported`,
   `test_whitespace_in_new_file_is_reported`,
   `test_parallel_edits_keep_every_path`,
   `test_repository_without_commits_returns_no_feedback`,
   `test_missing_tool_skips_check_without_traceback`,
   `test_invalid_hook_input_returns_nothing`,
   `test_xcodegen_failure_prints_its_error`).
4. Green after the fixes: 30 tests passed.

Scenario coverage: session start (`SessionStartTests`), Swift edit and clean
file and migration reminder (`SwiftEditTests`), project, OpenSpec, property
list, absent tool (`ProjectAndContractEditTests`), stop findings, one-time rule,
documentation tokens, parallel edits, no findings (`StopTests`,
`StopScopeTests`, `UncommittedRepositoryTests`), unknown event (`UsageTests`).

## Live Claude Code session

`claude -p --model haiku --plugin-dir .claude/plugins/veyrandi-automation` in a
scratch Git repository:

- SessionStart: the debug log shows the plugin hook finished with status 0 in
  441 ms and provided 222 characters of `additionalContext`
  (`Active OpenSpec changes: probe-change (1/2 tasks)`).
- PostToolUse: after a Write of `App/Probe.swift`, the file was reformatted and
  the agent received the `NeverForceUnwrap` and `force_cast` feedback.
- Stop: the plugin hook finished with status 0 in 328 ms.

## Checks

- `./tools/openspec.sh validate add-claude-code-automation --strict --no-interactive`: valid.
- `claude plugin validate .claude/plugins/veyrandi-automation` and
  `claude plugin validate .claude/plugins`: passed.
- `actionlint` and `zizmor --offline` for `.github/workflows/claude-review.yml`:
  no findings at the repository persona.
- `git diff --check`: passed.
- An isolated worktree of `HEAD` plus only this change ran `./tools/check.sh`:
  passed before the review fixes (production line coverage 93.13%, floor
  93.08%). The run after the fixes failed in 8 of 130 Python workers. Every
  error was a 30-second Node or headless Chrome subprocess timeout in
  `test_root_mockup_signature` and `test_root_mockup_settings`, which this
  change does not touch, while the host load average was about 870. The hook
  tests passed in that run; `check.sh` stopped there, so lint and the Swift
  gates did not run.
- The two timed-out modules then passed alone (`test_root_mockup_signature`,
  `test_root_mockup_settings`).
- A third full run, with a worktree-local `npm ci`, passed the specification,
  actionlint, zizmor, and gitleaks steps. In the Python step, 2067 of 2068
  tests passed; the one error was a 120-second headless Chrome timeout in
  `test_mockup_device_chrome.ReviewFollowUpTests.test_catalog_menu_labels_share_one_column`
  at a load average of about 550. That test passed alone in 8 seconds.
- The `check.sh` steps after the Python tests then ran in the same worktree and
  passed: project and skill verification, `plutil`, SwiftLint, swift-format,
  `swift test`, and coverage (93.13%, floor 93.08%).
- No single `check.sh` run passed end to end after the review fixes, because
  the shared host stayed overloaded. Each gate passed in the runs above.

## Configuration

The auto mode classifier refused agent writes to `.claude/settings.json` and
`.mcp.json`. The user copied the reviewed candidates into place. Both files
parse as JSON and match the reviewed candidates byte for byte.

## Not run or limited

- The Claude review workflow did not run; it needs the `CLAUDE_REVIEW` variable
  and the `ANTHROPIC_API_KEY` secret.
- The Xcode MCP bridge was not connected in a session; `xcrun mcpbridge --help`
  confirms the tool in Xcode 27.0.
- Production TDD for the app is not applicable; no app code changed.
