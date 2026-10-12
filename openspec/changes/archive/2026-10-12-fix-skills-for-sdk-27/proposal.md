# Proposal

## Why

An audit on 2026-10-12 checked the 32 Apple skills against the Xcode 27.0 SDK (Swift 6.4). It found
43 high, 26 medium, and 64 low findings. Skills named APIs that do not exist, gave code that does
not compile in Swift 6 mode, used iOS 27 APIs without a guard for the iOS 26.0 target, presented
iOS 27.1 APIs as usable with Xcode 27.0, and recommended APIs that SDK 27 deprecates. Agents that
follow these skills write code that fails the build. The code now uses the Swift 6.4 settings
(`adopt-swift-6-4-language-features`), so the skills must teach the same rules.

## What Changes

- Fix every finding in the 22 changed skills: 15 vendored skills from AvdLee, twostraws, and
  rshankras, and 7 project skills. Apply the opportunity findings as short additions.
- Make the code in the skills compile for iOS 26.0 and 27.0 with the project Swift 6.4 settings.
- Record the local changes to the vendored skills in `docs/skills.md`, and update their lock hashes.
- Update the hashes of the changed project skills in `skills-lock.json`.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. The skills are guidance; no product or workflow contract changes.

## Impact

Changes 22 skill folders under `.agents/skills/`, `skills-lock.json`, and `docs/skills.md`. App
code, product behavior, and stored data do not change.
