# Evidence

TDD is not applicable: the change edits agent guidance, not product behavior or tooling.

## Typecheck

All changed snippets were typechecked with `xcrun swiftc -typecheck -swift-version 6
-warnings-as-errors` and the six Swift 6.4 upcoming features, for `arm64-apple-ios26.0-simulator`
and `arm64-apple-ios27.0-simulator` (macOS snippets for macOS 26 and 27). Region-isolation claims
used `-emit-sil`.

| Skills | Result |
|---|---|
| swiftui-expert-skill | 118 snippets in the required files: 118 clean at 27.0, 117 at 26.0 (the drag snippet is labelled iOS 27 / macOS 26 and is clean on macOS); 9 other changed snippets clean |
| swiftui-pro, widget-generator, sf-symbols | 10 widget compile groups and every changed snippet clean at both targets |
| swift-concurrency, swift-testing-expert | Every changed snippet clean at both targets; the sending example fails with `SendingRisksDataRace` as the text states |
| core-data-expert, swiftdata-pro, fitness-functions | 285 blocks rescanned; remaining errors are stub artifacts; changed snippets and 3 templates clean |
| foundation-models | Every changed snippet clean; the iOS 26 error path warns as deprecated at a 27.0 target, as its comment states |
| app-intents | 88 blocks in 112 parts: 109 clean, 3 deliberate wrong examples fail as stated |
| Project skills | 8 files, 16 of 16 runs clean |

Deliberate failures (for example `PreviewProvider` in a "before" example) fail with the stated error.

## Checks

| Check | Result |
|---|---|
| `./tools/verify-skills.py` | Verified 44 skills |
| `git diff --check` | Clean |
| `./tools/openspec.sh validate fix-skills-for-sdk-27 --strict --no-interactive` | Valid |
| `./tools/check.sh` | See `adopt-swift-6-4-language-features/evidence.md`; the skill integrity tests pass |

Two stray caches (`__pycache__` in swiftui-expert-skill, `.ruff_cache` in foundation-models) were
deleted before the lock hashes were computed.
