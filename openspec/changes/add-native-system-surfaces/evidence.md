# Evidence

Date: 2026-11-02. Xcode 27.2, iOS 27.0 Simulator.

## Observed checks

| Check | Command | Result |
| --- | --- | --- |
| Package tests, whole package | `swift test --jobs 4 -Xswiftc -warnings-as-errors` | 1723 + 389 + 70 tests passed; two `FXTransportTests` timing tests failed under build load. `swift test --filter FXTransportTests` alone: 17 passed. The patch does not touch that file. |
| Affected package tests after review fixes | `swift test --filter "SystemSurface\|VeyrandiShellTests\|NativeUpcomingDue\|CatalogTests" -Xswiftc -warnings-as-errors` | exit 0 (445 + 21 + 6 + 1 tests) |
| Lint | `./tools/lint.sh` | exit 0 |
| Project graph | `python3 tools/verify-project.py` | exit 0 |
| Tool tests | `python3 -m pytest -q tools/tests/test_agent_hooks.py test_analysis_scope.py test_verify_project.py test_app_identity.py test_swift_settings.py` | 69 passed |
| Plists | `plutil -lint` on both privacy manifests, both entitlements, `App/Info.plist`, `Widgets/Info.plist` | OK |
| Ad hoc signed Simulator build | `xcodebuild ... CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= build` | exit 0; the App Group entitlement is embedded in the app and the extension |
| Unsigned build | `./tools/build.sh` | exit 0 |
| Simulator runtime | install on a dedicated iPhone 18 Pro Simulator, launch with `-native-test-store` | the app wrote `SystemSurfaces/snapshot.json` in the App Group container (fresh store: `unavailable(noReportingCurrency)`); `pluginkit` lists `dev.po4yka.veyrandi.widgets`; a malformed and a valid `veyrandi://open` link did not stop the app |

## Review

Independent privacy, money, and correctness reviews ran on the patch with adversarial verification. Fixed findings:

- The generic Lock Screen and StandBy choice now wins over hidden mode, so StandBy never shows names under hidden mode (test updated).
- A failed snapshot write removes the earlier snapshot, and the Live Activity and reminders still follow the new state.
- Publications run one at a time, so an older Live Activity update or reminder replacement cannot land after a newer, more private one.
- A link for another space is ignored (tests updated).
- A significant time change, which includes midnight, republishes the snapshot.
- Upcoming lists no future income, refund, interest, or returned deposit.
- A missing value shows "Not available", not the hidden mask, in the Live Activity and the Siri snippet.
- Whole-unit figures round once from the stored value, and a value that rounds to zero shows no sign.
- After midnight, the Upcoming widget shows no total that includes past items.
- Only foreign-currency rows without a value count as missing rates.
- The Live Activity mask uses the trip currency.
- Refunds larger than spending give their own sentence in the snippet and the intent.

## Gaps

- Widget, accessory, StandBy, Live Activity, control, and Siri rendering were not observed: the Xcode preview renderer needs the owner's approval, and Lock Screen, StandBy, and Dynamic Island surfaces need manual Simulator or device steps. `Widgets/SurfacePreviews.swift` holds synthetic previews for that check.
- Notification delivery and App Intents in Shortcuts or Siri were not run.
- Hidden mode starts a new publication at once, but the write is asynchronous, so a widget can show the previous snapshot for a short time.
- Small and accessory figures round the stored minor-unit value to whole units in the view. The accessible value stays exact.
- The App Shortcut phrases are English only, and intent dialogs use the device language.
- Widgets use static configuration for the current space (design decision 10).
- No even-pace tick or "Ahead of pace" status (design decision 4).
