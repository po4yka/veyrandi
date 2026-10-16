## Driver authority and ownership

Use the actual observed Settings root button identifier com.apple.settings.appearance when present. On its Appearance page, actual Light and Dark buttons contain their respective static text and selected state; Automatic is a labelled Switch with zero/one value. The observed iOS 26.5 Simulator instead exposes com.apple.settings.developer and its UIAppearanceSettings / Dark Appearance switch. That route has a readable zero/one mode and no Automatic control; capture its schedule as unavailable, never as an invented false value. Do not invent selectors or infer OS delivery from XCUIDevice.appearance.

The shared API is an @MainActor final class ShellSystemAppearance. Its throwing initializer captures the actual OS selected mode and the Automatic state when the selected native route exposes it. Its throwing set(_:returningTo:) accepts a Light or Dark XCUIDevice.Appearance and optional existing application, drives actual Settings, and reactivates that application when provided. restore() reports restoration failures and restores the original mode before restoring Automatic when available. The helper does not write XCUIDevice.appearance or change the app's selected appearance preference.

Replace prelaunch SDK writes with this helper before launch. Replace existing live writes with set(..., returningTo: app), preserving the original app/state and asserting the same native pixels after reactivation. Replace all SDK restoration writes too. Retain test-store namespaces across relaunches, all exact amounts and currencies, OCR and glyph algorithms, 4.5 floors, ink thresholds, complete semantic audits, 44-point interaction checks and portrait cleanup. No retry, timeout expansion, forced product mode, unspecified setter, skipped method or issue filter is permitted.

## Fixture scope

The twelve client files are NativeAnalysisContrastTests, NativeCurrencyTests, NativeFinancialCaptionContrastTests, NativeInvestmentTests, NativeLockTests, NativePendingReviewTests, NativePlanningContrastTests, NativeSubscriptionTests, ShellAddInkTests, ShellEmptyStateTests, ShellPrivacyTests and ShellSheetTests. Root separately owns NativeAppearanceTests and the helper. Keep newly committed currency explanation tests and footer changes.

Current-content composition is separate: the two actual passing Add/Avatar methods and scoped Privacy helper may be extracted; the two largest-text Manual chooser, two rendered no-result/budget methods and cold accepted Add setup remain open until their complete native oracles pass. Preserve Main's two unresolved Menu methods and Menu helper. List every route hunk separately in evidence. Ten-case iPad selectors and their dependent tools remain a separately composed boundary.

## Permanent authority guard

Tests/VeyrandiShellTests/ShellAppearanceAuthorityTests.swift resolves the repository from #filePath and scans all UITests Swift files for executable appearance property assignments. Comments and read-only expressions remain permitted. Failures name offender paths and point to this contract. The test belongs to the existing normal Shell Swift Testing target; it adds no new target or production dependency. Prove the scanner with an actual deliberate forbidden write, an observed compiler-backed red and a restored green before closing its task. Controlled scanner data or a source regex count is not native behavior evidence.

## Evidence limits

Retain the actual OS-only A/B result: original modal System return failed while original default System passed; stable-window candidate passed both exact methods when SDK writes were absent. Retain the rejected unspecified setter counterfactual separately. Shared helper positive native qualification and composed order-independent fixture checks must be observed before credit. Public real Settings changes involve reactivation; earlier host-driven physical foreground proof remains separate. Full current semantic/native/CI, Menu, largest-text and iPad gaps stay open until their own actual results.

## Existing Data header identity

The Settings Form and the existing first Data header may expose stable accessibility identifiers. While the later local-books row is virtualized, resolve that actual first header directly and use its signed displacement within the existing eight movements. Do not require the later export link to exist or compare adjacent header/link edges. Keep both exact Russian headers, no English fallback, complete window bounds and local-books hittability as the unchanged native oracles. Identifiers add no navigation, layout, persistence or user-data authority.

## Existing Manual chooser image

The actual iPad title crop includes the leading keyboard glyph and the complete phrase. Resolve the native keyboard image inside the exact Manual button and require one finite, nonempty frame contained by both button and title. Use its measured trailing edge as the start of the existing display-grid visible recognition region. Keep the complete title height and remaining width; do not infer an image rectangle from pixels or remove an OCR character. The original full window, space-name, appearance, orientation and exact phrase assertions remain. No production layout or label changes are needed. Missing native identity or geometry fails the measurement.


## Rotation restoration on the actual Settings route

The native rotation test exercises all state exposed by the observed route. The Appearance
page keeps the complete Automatic 1 to manual Dark/Automatic 0 to restored Automatic 1
cycle and reads back the restored schedule. The Simulator Developer page instead requires
its real Dark Appearance switch, reads Light 0 and Dark 1, captures Dark, requests landscape,
selects Light 0, and reads restored Dark 1. It explicitly requires the absent schedule to
remain absent. The outer helper restores the original actual OS state on both paths. No
skip, retry, larger timeout, product-mode override, SDK appearance write or claim about
the Settings window's landscape layout is added.
