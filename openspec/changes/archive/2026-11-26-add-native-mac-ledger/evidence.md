# Mac local ledger acceptance

Tested on an Apple silicon Mac with macOS 27.2.1 and Xcode 27.2 (27B52).

- Built the Release VeyrandiMac scheme with `build-gate -- xcodebuild` for arm64 macOS. Opened the standalone app with Launch Services and inspected the Russian setup window. The bundle declares macOS 26.0. The local ad hoc signature passed `codesign --verify --deep --strict`. Its only entitlement is App Sandbox.
- Ran `build-gate -- xcodebuild -project Veyrandi.xcodeproj -scheme VeyrandiMac -destination 'platform=macOS,arch=arm64' -jobs 4 test`. The desktop UI test passed. It used a unique test book, created a EUR 100 account, and saved a EUR 12.34 expense through the active window. The other window showed EUR 87.66. After relaunch, the balance and the journal entry remained. Zero, negative and excess-precision amounts disabled Save.
- The same test covered the book in both windows and switched to Finder with a form open. The accessibility tree hid the note and balance. On return, the form retained the unsaved note. Inspected the native journal screenshot and the Russian setup capture at 860 × 540 points.
- The generated Xcode project matched its manifest. Five project verification tests passed. The Mac source files passed SwiftLint and swift-format. Analysis scope, compiler and platform tool tests passed. The signed app includes the privacy manifest and Russian strings.

The Mac app uses a separate local book. Native execution on macOS 26, cross-device sync, and distribution were outside this acceptance run.
