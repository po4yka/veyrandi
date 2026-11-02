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

## Absorbed: verify-native-system-appearance (2026-11-02)

### Proposal

#### Why

The installed System-mode app remains Light after a real foreground Dark request. The explicit Dark/Sage/relaunch/lock method passes. A minimal native SwiftUI control without a preferred scheme follows four transitions; an explicit nil preference stops following a transition. OS getters alone do not establish visible appearance.

#### What Changes

- Give each application window one stable native interface-style authority.
- Map System to unspecified and explicit Light/Dark to their native window styles.
- Remove competing SwiftUI preferred-scheme preferences from the application and separate privacy gate.
- Preserve the current page, open Settings, palette, privacy cover and accepted preferences while switching modes.
- Retain unchanged native pixel barriers and add explicit-mode-to-System state-preservation coverage.

#### Capabilities

##### New Capabilities

None.

##### Modified Capabilities

- `color-system`: native window appearance follows accepted mode and real System changes.

#### Impact

NativeAppearance.swift, the privacy-window style application and NativeAppearanceTests. The stable UIViewRepresentable uses only its own anchor.window inside the existing iOS boundary. No global window traversal, data model, palette, permission, entitlement, threshold or deadline change.

### Design

#### Observed boundary

The actual two-method installed run has one pass (selected Dark/Sage/relaunch/lock) and one failure (foreground System following), zero skips, xcodebuild65, owned shutdown0. Parent inspected the complete failed device image and unchanged pixel barrier: requested/provider Dark, opaque median243. The real System mode must follow the OS while preserving the accepted page.

The Apple-only control has no Veyrandi preferences, services or privacy window. Its no-preference method reports all four Dark/Light transitions Passed; the explicit-nil method reports a Dark-to-Light failure with actual environment still dark. Its enclosing command and primed comparison remain separately pending; those method events are not a full control-command pass or an Apple-defect claim.

#### Decision

Use one scene-local UIKit interface-style authority through a stable noninteractive UIViewRepresentable anchor. Update only anchor.window on attachment and accepted mode updates. System maps to UIUserInterfaceStyle.unspecified; selected modes map to light/dark. Do not branch the stateful SwiftUI content by mode and do not search UIApplication windows. The anchor does not own or retain another window and introduces no task, observer or permission.

The application window keeps its accepted preference for its scene lifetime. On anchor detachment, do not reset another anchor's current preference. The separate privacy window already has its own coordinator; use the same mode mapping there and remove the additional preferredColorScheme modifier. Its System style is unspecified rather than a saved resolved source-window style. Keep cover visibility, opacity, levels, accessibility and lock rules unchanged.

This keeps the root view identity, current navigation, open Settings and draft state stable. Keep palette/tint/environment projection and durable preference writes unchanged. UIKit remains in the existing os(iOS) boundary; no Mac target or new dependency is introduced.

Official SwiftUI documentation defines nil as no preference. Official UIKit documentation defines unspecified as following system and a window override as applying to its root/presentations. These API contracts guide the implementation; actual native captures and unchanged assertions decide acceptance. Independent review recommends the stable scene-local authority over conditional root branches.

#### Validation

Preserve the existing installed System red and original explicit Dark method. Add a Capital-page Settings mode-switch test, require actual Dark/Light System transitions after returning from explicit Dark, then close Settings and retain Capital. Run all appearance and eight privacy methods, inspect actual app/device captures and relevant non-happy cover states. Run source/compiler and regular-width checks appropriate to the composed change. No threshold, palette guess, issue filter, structural root replacement or OS-getter-only acceptance is allowed.
