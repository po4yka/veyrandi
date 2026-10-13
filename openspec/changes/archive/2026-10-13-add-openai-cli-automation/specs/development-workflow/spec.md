## ADDED Requirements

### Requirement: Codex project automation shares the agent hooks

The repository SHALL give Codex the same session, edit, and stop feedback as
Claude Code through one hook script. The script SHALL accept a Claude Code file
edit and a Codex `apply_patch` edit, and SHALL find the checkout root without
`CLAUDE_PROJECT_DIR`. Codex command rules MUST NOT forbid a command.

#### Scenario: Codex applies a patch to several files

- **WHEN** an `apply_patch` edit adds one Swift file and updates another
- **THEN** the hook checks each file in the patch
- **AND** it reports lint feedback for the file that has a violation

#### Scenario: Codex patches from a subdirectory

- **WHEN** the session directory is a subdirectory and the patch names a path relative to it
- **THEN** the hook checks the file at that path

#### Scenario: A checkout has no shared hook script

- **WHEN** a registered hook command runs where `tools/agent-hooks.py` is absent
- **THEN** it exits 0 without output

#### Scenario: Codex moves or deletes a file

- **WHEN** a patch moves a file to a new path or deletes a file
- **THEN** the hook checks the new path and ignores the deleted file

#### Scenario: A patch adds a migration API

- **WHEN** a patch adds a schema migration API to a Swift file
- **THEN** the hook adds the pre-release data policy reminder for that file

#### Scenario: The project directory variable is absent

- **WHEN** a hook runs without `CLAUDE_PROJECT_DIR` from a directory inside the checkout
- **THEN** it uses the Git top-level directory as the checkout root

#### Scenario: Codex runs a repository command

- **WHEN** Codex checks a Git, GitHub CLI, or repository tool command against the project rules
- **THEN** the rules allow it
