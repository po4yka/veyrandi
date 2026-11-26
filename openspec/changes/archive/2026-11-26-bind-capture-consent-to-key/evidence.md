# Verification

The following host command passed 314 tests on macOS.

```sh
build-gate -- mise exec -- swift test --jobs 4 --experimental-maximum-parallelization-width 4 --filter 'NativeAI|AnthropicMessagesAdapterBehaviorTests|NativeCapture|NativeAnalysisCloudRouteTests'
```

NativeCaptureSessionFlowTests checks rotation with the same visible key suffix, stale send actions, removal, and consent for the replacement before sending or counting. NativeAIClientKeyTests and NativeAIKeychainTests check that a reviewed request can read only the matching key. NativeAnalysisCloudRouteTests and NativeAIRouterConversationTests check that Ask AI carries the reviewed handle through preparation and generation. Tests use synthetic data and an isolated Keychain.
