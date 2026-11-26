# Verification

The full macOS package run passed 5,373 tests with this command.

```sh
build-gate -- mise exec -- swift test --jobs 4 --experimental-maximum-parallelization-width 4
```

| Behavior | Regression coverage |
| --- | --- |
| Credential checks | Client tests replace or remove the key between attempts for generation, streaming, token counting, and catalog requests. They also remove the key between pages. Plan catalog retries check account identity and use the current token. |
| Complete catalogs | Paging tests cover cursor cycles, a continuing tenth page, and a complete tenth page. The settings test retains the last complete catalog after an incomplete refresh. |
| Concurrent refresh | SwiftData tests submit responses out of order from separate store instances. Router and settings tests verify which catalog the caller uses. |
| Cleanup after activation | The settings test keeps the new connection and model when deletion of the old secret fails. A later load removes the old secret. |
| Monthly limit | Tests cover a concurrent limit change during selection, an unpriced saved model, and long-context prices. The plan test selects a subscription model for Ask AI with an API spending limit. The native UI test opens an unpriced Anthropic model with a limit. |

The package tests used synthetic credentials and transport responses. The date of the bundled price table is 2026-11-26. See the [OpenAI API prices](https://developers.openai.com/api/docs/pricing) and [Claude API prices](https://platform.claude.com/docs/en/about-claude/pricing).

The focused UI test passed on the iPhone 17 Pro Simulator with iOS 26.5. The instrumented package run passed 5,384 tests. It covered 75,999 of 79,299 production lines (95.84%) against a 95.75% floor. The sign-in test used the local callback and simulated the provider endpoints.
