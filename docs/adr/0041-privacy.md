# 0041. Decisions in Privacy

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiApplication: Device authentication

- A device authentication result never grants financial write authority. (`Sources/VeyrandiApplication/Privacy/DeviceAuthenticator.swift`)
- Reading the method never shows a system prompt. (`Sources/VeyrandiApplication/Privacy/DeviceAuthenticator.swift`)

### VeyrandiApplication: Diagnostics

- Diagnostic reports stay on the device. A report has call stacks and device facts, not book data. (`Sources/VeyrandiPersistence/Preferences/NativeDiagnosticsStore.swift`)
- Turning diagnostics off removes every kept report. (`Sources/VeyrandiPersistence/Preferences/NativeDiagnosticsStore.swift`)

### VeyrandiIntegrations: Authentication

- LocalDeviceAuthenticator uses the system device-owner policy, including the device passcode fallback. (`Sources/VeyrandiIntegrations/Privacy/LocalDeviceAuthenticator.swift`)

### VeyrandiUI: Accessibility

- The system prompt has closed when a status arrives. The announcement tells VoiceOver why the app is still locked. (`Sources/VeyrandiUI/Privacy/NativeAuthenticationStatus.swift`)

### VeyrandiUI: App lock

- A restart always locks an enabled app. The grace period applies only to time away from the app. (`Sources/VeyrandiUI/Privacy/AppLockSession.swift`)
- Presentation protection does not own or discard navigation or financial drafts. (`Sources/VeyrandiUI/Privacy/AppLockSession.swift`)
- The gate names the current authentication method. Enrolment can change only while the person is outside the app. (`Sources/VeyrandiUI/Privacy/AppLockSession.swift`)
- The init takes a monotonic clock for now. A change of the device clock then cannot shorten the lock delay. (`Sources/VeyrandiUI/Privacy/AppLockSession.swift`)
- setPreference commits a preference change only after fresh device-owner authentication. (`Sources/VeyrandiUI/Privacy/AppLockSession.swift`)
- Turning off the app switcher cover discloses more, so it needs device-owner authentication. Only an app with no lock accepts a device that cannot authenticate. A success also ends the lock that its own prompt started. (`Sources/VeyrandiUI/Privacy/AppLockSession.swift`)
- System authentication can make the scene inactive. sceneWillDeactivate covers the app without abandoning that authentication request. (`Sources/VeyrandiUI/Privacy/AppLockSession.swift`)
- A changed principal or access generation cannot reuse a completion from the previous authentication request. invalidateAccess locks the app. (`Sources/VeyrandiUI/Privacy/AppLockSession.swift`)

### VeyrandiUI: Hidden mode

- A hidden name keeps its words. Each digit of any script, each separator inside a number, and a sign or currency mark next to a number show as "•" (owner decision 2026-12-17). One function applies this rule, so each screen masks a name the same way. Analysis, Places, export, and restore keep their stricter rules. (`Sources/VeyrandiPresentation/Ledger/NativeNameMask.swift`)
- The hidden flag stays after a relaunch; one flag serves every personal book on the device; the example book and each test store keep their own flag. The app reads it before the first frame, so the first frame and the app switcher image show no amount (owner decision 2026-12-17). (`App/NativeAmountsHiddenPreference.swift`)
- The app keeps a small copy of the values that the first frame needs: the mode, the palette, the language, the region, the first day of the week, whether the book has an account, and whether the cash flow block leads the Overview. The stores own the values; the copy only draws the frames before the stores open, and the app writes it again when a value changes. The copy holds no amount, name, or date. The example book and each test store keep their own copy. (`App/NativeOpeningPreference.swift`)
- Focus does not permit showing a saved name. Only a replacement typed in the active hidden field is visible. (`Sources/VeyrandiUI/Input/NativeRetainedNameInput.swift`)

### VeyrandiUI: Privacy

- Generic authentication feedback contains no private destination or draft information. (`Sources/VeyrandiUI/Privacy/NativeAuthenticationStatus.swift`)
- The active lock gate shows no destination, record, book, or draft content. (`Sources/VeyrandiUI/Privacy/NativeLockView.swift`)

### VeyrandiUI: Privacy cover

- The opaque cover shows only the app name. It shows no space, destination, amount, or chrome. (`Sources/VeyrandiUI/Privacy/PrivacyCover.swift`)
- PrivacyWindowCoordinator owns one opaque window of the anchored scene. UIKit scene notifications show it before an inactive snapshot, above native sheets and their dimming views. It never replaces the key window of the scene. (`Sources/VeyrandiUI/Privacy/PrivacyWindowCoordinator.swift`)
- The representable can attach during SwiftUI rendering. The code protects the native window at once and reconciles observable lock state outside that update. Scene notifications stay synchronous. (`Sources/VeyrandiUI/Privacy/PrivacyWindowCoordinator.swift`)
- The code reads the model at once because the SwiftUI update for a last-moment toggle may still be pending. (`Sources/VeyrandiUI/Privacy/PrivacyWindowCoordinator.swift`)
- The amountsHidden value invalidates the representable when the model changes. Native notifications read the model directly. (`Sources/VeyrandiUI/Privacy/PrivacyWindowCoordinator.swift`)
- isCovered is not a switch. ScenePhase is not frozen, so a later phase must also cover. (`Sources/VeyrandiUI/Privacy/PrivacyCoverPolicy.swift`)
