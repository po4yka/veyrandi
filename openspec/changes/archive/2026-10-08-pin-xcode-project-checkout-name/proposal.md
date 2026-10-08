# Proposal

## Why

Apple CI on `main` fails at `tools/verify-project.py` with "Stale Xcode project: project.pbxproj" for commits 5c249b5 and b1e3079. No file is missing from the project. XcodeGen names the folder reference of the local package (`packages: Veyrandi: path: .`) after the checkout directory. The check also generates under the current directory name. So the tracked project only matches in a checkout with the same directory name as the one that last ran XcodeGen. The tracked name has changed between `veyrandi`, `fix-foundation`, `fix-calculation` and `review-integration`. Each regeneration in a worktree broke the check in CI and in every other checkout.

## What Changes

- `tools/verify-project.py` always generates under the CI checkout name `veyrandi`, whatever the name of the local directory. A stale project message names the new write command.
- `python3 tools/verify-project.py --write` writes the generated project and shared scheme into the checkout. It replaces `xcodegen generate` as the documented regeneration command. Any other argument fails with a usage message.
- The tracked project is regenerated under `veyrandi`. Only the name and ID of the local package folder reference change.
- `README.md`, `docs/dependency-security.md` and the `ios-build-test` skill name the write command, and `skills-lock.json` has the new skill hashes.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: ADDED requirement for an Xcode project check that does not depend on the checkout directory name.

## Impact

`tools/verify-project.py`, new `tools/tests/test_verify_project.py`, `Veyrandi.xcodeproj/project.pbxproj`, `README.md`, `docs/dependency-security.md`, `.agents/skills/ios-build-test/SKILL.md` and `skills-lock.json`. Every script that runs the check (`check.sh`, `build.sh`, `analyze.sh`, `test-ios.sh`, `record-snapshots.sh`, `prepare-swift-lsp.sh`) keeps its call. Plain `xcodegen generate` still works in a checkout named `veyrandi`. In another directory its output fails the check, and the message names the write command. No dependency, schema or app behavior change.
