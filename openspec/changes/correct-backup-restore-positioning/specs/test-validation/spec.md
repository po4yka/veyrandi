## ADDED Requirements

### Requirement: Reachable native restore privacy checks

The backup restore privacy check SHALL reach the actual restore command through bounded native navigation before executing restore review. It SHALL preserve its backup delivery and hidden financial source and destination assertions. A command-readiness failure SHALL retain the command frame, actual hierarchy and screenshot.

#### Scenario: Restore command outside the visible viewport

- **WHEN** verified backup delivery leaves the real restore command outside the visible viewport
- **THEN** bounded native scrolling reaches that same command before its existing readiness wait
- **AND** restore review still enforces every hidden financial label assertion

#### Scenario: Restore command cannot be reached

- **WHEN** bounded navigation cannot make the actual restore command ready
- **THEN** the check fails and retains command geometry, hierarchy and screenshot evidence
