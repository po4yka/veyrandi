# Evidence

Base: 850b89a7b7ddf21ff97600f564d48c0d44a21644.
Confirmed source gap: NativeInvestmentDetail provider origin ignored hidden mode. This predates the five reviewed commits; no native provider rendering has been observed here.

## Actual public red

Root reported terminal exit 1 from `provider-origin-red.log`: three methods, one suite, two issues in hidden EN/RU expectations, runtime 0.019 seconds. Manual and exact reveal assertions passed. Root used the shared existing `export-outcome-audit-stage/.build` scratch path with jobs 4. No compiler failure was counted as behavior red. B ran no heavy command.

The candidate now adds only the hidden Provider price projection after that observed red. Manual price remains localized and reveal returns the exact unchanged identifier; stored PriceBasis values are untouched. Existing translations are Manual price / Цена указана вручную and Provider price / Цена поставщика. No catalog key is added.

## Lightweight checks and remaining acceptance

Strict OpenSpec validation passed before extraction and before the mask. The extraction's scoped SwiftLint and swift-format checks passed. Mask checks are recorded below after they run. Root still owns public green, composed SDK and native rendering/accessibility acceptance. This public display seam establishes no live provider or credential outcome.

After mask implementation, scoped `swiftlint lint --strict --quiet --no-cache` and `xcrun swift-format lint --strict` exited 0. Strict OpenSpec validation exited 0. Patch whitespace checks exited clean. Public green and native checks remain pending.

Root actualpublicred: gatedswift test withreusedscratch jobs4 filterNativeInvestmentPriceOriginLabelTests terminated1,3methods/1suite2issues .019s; hiddenEN/RU leakedfinancialprovidertext, manual/revealpassed. Minimalmaskgreen samefilter terminated0,3methods/1suite .007s all6localecases. SDKconsumercompile pending, noactiveprovider/nativehiddenproviderliveclaim.

ComposedSDK13 `build-gate -- xcodebuild build-for-testing -jobs4` dedicatediOS26.5 terminated0; exactDetailconsumer compiled. Public projectionprovessyntheticEN/RUhiddenidentifier masking; noconfiguredprovider canproduce nativeholding yet, so2.2 remainsopen. Semantic/currentMain finalchecks pending. Thiscommit fixesvisible-source projection anddoesnotclose provider integration.

## Final check (2026-11-28)

Source: branch `claude/close-stalled-changes-bc2d49` at `1cb37ccc7`. Destination: dedicated
iPhone 17 `54BE9129-5CD3-4539-9E81-A63BF92CA2E2`, iOS 27.0 (24A434), Xcode 27.2 (27B52).
Logs are in `.local-output/close-stalled/`.

- `./tools/lint.sh`: exit 0.
- `build-gate -- swift test --jobs 4 --filter 'NativeSpokenMoneyTests|ShellFrameContainmentTests|ShellCatalogTests|NativeNotification|ShellMenuGeometryTests|NativeInvestmentPriceOriginLabelTests'`: exit 0; 104 tests in 17 suites passed. `NativeInvestmentPriceOriginLabelTests` passed.

No UI test class covers the Investment detail provider label; no UI test was selected. Native rendering of a hidden provider label remains unobserved.
