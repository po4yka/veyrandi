# Verification

The package tests use synthetic credentials and provider responses. The Keychain tests use an isolated store.

| Change | Regression coverage |
| --- | --- |
| Key replacement and removal | Settings tests reject a write, reopen the settings, and check which credential remains usable. Keychain tests check isolation between stores. |
| Key recipient | Client tests cover mismatched key prefixes and verify the outgoing host for an unknown format. |
| Model list responses | Both adapters reject malformed success replies and accept valid empty lists. The client keeps the previous credential on failure. |
| OpenAI request options | Adapter tests verify the model, reasoning effort and strict output format for generation and token counting. They cover unsupported variants and snapshots. |
| Catalog ownership | Persistence tests reject a late catalog write from an old credential. Settings tests check model selection after key replacement. |
| Assisted entry | Router and capture session tests cover an expired catalog, model removal, token counting and submission after review. |

The full host command passed 5,353 tests.

```sh
build-gate -- mise exec -- swift test --jobs 4 --experimental-maximum-parallelization-width 4
```

The iOS app and UI test bundle compiled with the generated project. The UI check for the destination and wrong-provider error could not run. On iOS 27.0 the XCTest runner did not start and the next boot failed in launchd. On iOS 26.5 the Simulator stopped responding to boot status and accessibility queries. Both attempts stopped before the test assertions.
