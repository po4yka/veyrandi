# Proposal

## Why

An audit on 2026-10-12 checked the always-loaded instructions, the routing documents, the agent configuration, and all 44 skills. It found 3 high and 25 medium findings that `tools/verify-skills.py` does not detect. The OpenSpec skills pre-approve the global `openspec` binary instead of the wrapper, the archive skill skips the archive gate, skills give migration and fallback advice that the pre-release policy forbids, skill routing has collisions, and several skills name commands, lanes, parsers, or tools that do not exist.

## What Changes

- Remove the `allowed-tools` pre-approval from the generated OpenSpec skills and commands, and make the archive procedure use `./tools/openspec.sh archive` after the project validation gate.
- Disable commit and PR attribution in the shared Claude Code settings.
- State the iOS 26.0 deployment target and the iOS 27 SDK in `AGENTS.md`.
- Add project overrides to vendored skills that conflict with the pre-release policy, the platform floor, or the project routes, and record each local change in `docs/skills.md`.
- Fix routing collisions in the HTML and SwiftUI skill families and remove the nested `swiftui-pro` copy.
- Fix broken commands, lanes, and references in the project skills.
- Define the full Simulator gate once, remove the expired setup commit authorization, complete the finance routes, and remove duplication from `CLAUDE.md`.
- Lock and verify the generated `/opsx` commands.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. The skills and instructions are guidance; the verifier extension enforces the existing development-workflow requirement for shared agent integrations.

## Impact

Changes `.agents/skills/`, `.claude/commands/opsx/`, `.claude/settings.json`, `AGENTS.md`, `CLAUDE.md`, `docs/`, `skills-lock.json`, and `tools/verify-skills.py`. App code, product behavior, and stored data do not change.
