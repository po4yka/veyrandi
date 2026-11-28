# Overview caption correction / Capital diagnostic

Base: 2ba4411d05b6e4dd033bda33b6d07cb673a6cce6. Ownership is only the three manifest paths. No live files, catalog, App, graph, schema, dependencies, Git or device action.

## Observed visual RED
Inspected the original1206x2622 native light Overview screenshot `.local-output/native-inventory/subscription-v2-native-commit/.local-output/audit-ai-live-observation.png`. Its misleading filename does not imply an AI screen. Independent original-pixel histogram: dominant surface plus actual flat glyph core; sRGB relative luminance.

| Exact leaf | Original pixel crop | Surface RGB | Glyph RGB / count | Ratio |
| --- | --- | --- | --- | --- |
| Balance as of footer |75,1980,1100,2060|242,242,247|133,133,139 /2355|3.2871|
| Difference caption |80,1060,950,1130|255,255,255|127,127,127 /2377|4.0041|
| Account EUR caption |90,1870,260,1930|255,255,255|127,127,127 /373|4.0041|

All three are below mandatory regular-text4.5:1. This is observed native visual red, not a generated pixel fixture. The source roles are directly attributable to NativeAccountList ISO/NativeBalanceDate footer and DifferenceCardContent.captionText.

## Correction
Use the generated canonical ShellSecondaryLabel role for only Difference, account ISO and balance-date caption leaves; keep Estimate explicitly primary. Preserve caption fonts, balances, owner masking, names, controls/tint, source rules and monetary calculations. The earlier pending primary-only caption candidate is superseded because DESIGN505 requires the secondary caption role. This bridge uses unchanged system.labelBase/label2Alpha values and needs no design exception, source token change or HTML change. The footer identifier remains on the actual combined footer, not a Section.

## Checks
Strict OpenSpec validation succeeded before behavior. Exact3-path swift-format lint and SwiftLint strict/no-cache exited0. No native comparison/SDK/analyzer/fullcheck result is claimed yet. Root runs `NativeFinancialCaptionContrastTests/testOverviewRegularCaptionsMeetLightContrastFloor`: genuine setup500EUR, actual screenshot glyph-band crops for Difference/ISO and complete footer crop; flat glyph cores required, floor remains4.5. Attachments must be inspected to verify selected text bands.

## Capital
Inspected existing `debt-native-1-renders/7693F929-ECE9-40F2-9563-AEB082350C83.png`; it is dark and cannot prove the suspected light failure. No Capital debt/investment presentation is changed. Root diagnostic `NativeFinancialCaptionContrastTests/testCapitalDebtRegularValuesMeetLightContrastFloor` creates/accepts a real100EUR debt, checks exact amounts, measures only trailing value pixels on remaining/interest/fees/credit rows and keeps leaf+whole-screen images. A failure before accepted detail is not visual red.

Remaining source-audited/unobserved families: debt opened date and repayments; repayment review amounts/dates/source labels; investment quantity/ownership/cost/value/date and quote metadata; investment opening/trade/correction reviews. Root's pending direct/retained quote review leaves `native.investment.price.review.original.amount/currency/date/origin/selection` require actual light screenshots before any correction. Keep quote/repayment overlays and all name masking intact. No RU/largest/iPad/VoiceOver or additional Capital live rendering proof in this freeze.

## Canonical secondary-label bridge

Candidate base Main `de5d265b7d19a728f94a70824645f161c8d38779`, with the exact four current integrated caption consumer files and generator/tests copied as bounded baseline. This candidate is archive-only; Root integration clone is not edited. Both existing contrast specs passed strict validation before behavior.

Actual tool-boundary RED: `PYTHONPATH=tools/tests python3 -m unittest test_color_tokens.WriteAndCheckTests.test_secondary_label_keeps_four_original_base_colors_and_alphas test_color_tokens.WriteAndCheckTests.test_check_rejects_missing_secondary_label_and_each_appearance_alpha_drift` failed both tests in 0.174 seconds (`.local-secondary-red.log`): asset was not generated and a missing asset incorrectly passed the colorset check.

GREEN: `PYTHONPATH=tools/tests python3 -m unittest test_color_tokens test_color_asset_parity` passed26 tests in2.304 seconds (`.local-secondary-green.log`). Tests keep obsolete ShellLagoonTint cleanup, unrelated AccentOther ownership, every palette tint/ink value, all four original RGB/alpha appearances and missing/drift rejection. `python3 tools/color_tokens.py --check --target colorsets` and `--gate` passed. Exact four consumer swift-format lint and strict SwiftLint passed.

Generated role: light #3C3C43 alpha0.770; dark #EBEBF5 alpha0.650; increased-contrast light #3C3C43 alpha0.950; increased-contrast dark #EBEBF5 alpha0.910. These are source values, not invented colors or composited screenshot pixels. Token JSON, palettes, existing tint assets and all HTML remain unchanged.

No compiler/SDK/native rendering was run by B. Root must run existing actual Overview/Planning contrast fixtures and inspect the canonical secondary captions. This generator proof is not native pixel acceptance.

## Current composed native acceptance
Root ran a fresh build-for-testing successfully, then the unchanged iOS 26.5 native Overview and Capital diagnostics passed in `current-main-native-eight.xcresult`. Overview: exact Difference, EUR ISO and complete balance-date footer glyph checks passed; Root inspected the full screen and all caption geometry remained intact. Capital: accepted EUR100 debt and the original remaining, interest, fees and credit value checks passed. Their source values and controls were unchanged.

The same run passed the Goal value/caption diagnostic. Budget exact original limit, caption and date glyphs also passed in the separate `current-main-budget-2.xcresult`, but its full system contrast audit remains red at Edit. No audit issue was suppressed. This does not establish the full appearance matrix: dark/increased contrast, Russian, largest text and iPad remain unverified, so task7 stays open. Full repository and semantic checks are recorded separately by Root.

## Final check (2026-11-28)

Source: branch `claude/close-stalled-changes-bc2d49` at `1cb37ccc7`. Destination: dedicated
iPhone 17 `54BE9129-5CD3-4539-9E81-A63BF92CA2E2`, iOS 27.0 (24A434), Xcode 27.2 (27B52).
Logs are in `.local-output/close-stalled/`.

- `./tools/lint.sh`: exit 0.
- `PYTHONPATH=tools/tests python3 -m unittest test_color_tokens test_color_asset_parity`: exit 0; 29 tests passed.
- `build-gate -- ./tools/test-ios.sh ui` with the classes of eleven stalled changes (result `.local-output/tests-ui-20261128T090842Z-46334.xcresult`): exit 1; 26 of 33 tests passed. Both methods of `NativeFinancialCaptionContrastTests` passed: `testOverviewRegularCaptionsMeetLightContrastFloor` (37 s) and `testCapitalDebtRegularValuesMeetLightContrastFloor` (41 s).

Gap: three Settings caption contrast methods failed in the same run (`ShellPrivacyTests/testAuthenticationExplanationMeetsNativeLightContrastFloor`, `NativeCurrencyTests/testDailyLoggingExplanationMeetsLightContrastFloor`, `NativeCurrencyTests/testReportingExplanationMeetsLightContrastFloor`, measured near 1.1:1). They cover Settings explanations, not the financial caption leaves of this change.
