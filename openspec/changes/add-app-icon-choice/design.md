## Context

The `application-icon` capability allowed one icon. The owner decided on 2026-12-05 that the coin with a dollar sign stays the primary icon and that the coin with no sign is an alternate icon that the person selects. The artwork of both icons is settled; this change installs the second document and adds the choice.

## Decisions

Name the document `App/VeyrandiCoinPlain.icon`. The name of the document is the name that the system uses for the alternate icon.

Use the Xcode build setting `ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES` with that one name, on the iOS target only. Apple's article "Configuring your app to use alternate app icons" (Xcode 26) states that each alternate icon is one Icon Composer file and that Xcode writes `CFBundleAlternateIcons` from this setting. Do not use `ASSETCATALOG_COMPILER_INCLUDE_ALL_APPICON_ASSETS`: a list of names lets a rule check the exact set.

The Mac application keeps the primary icon only. `UIApplication.setAlternateIconName` is available on iOS, iPadOS, Mac Catalyst, and tvOS; AppKit has no API that changes the icon of an installed application. `NSApplication.applicationIconImage` changes the Dock icon only while the application runs, which is a different behavior and not the same small change.

The system holds the selection. The session reads `UIApplication.alternateIconName` at its start and after each attempt, and the application stores nothing. This gives the real state after a new start and after a refused change with no second source of truth. When the system reports a name that the list does not have, no row has the mark and each row sends its request, so the person can return to an icon of the list. The failure text goes away when the next selection starts, and VoiceOver announces it once.

`VeyrandiUI` owns the list of icons, the session, and the rows. `App/` owns the calls to `UIApplication`, behind the protocol `NativeAppIconSystem`, as the other device services do. When `supportsAlternateIcons` is false the composition gives no session and Settings show no choice.

The preview of each row is an image set in `Sources/VeyrandiUI/Resources/AppIcons.xcassets`: the default iOS appearance of the icon document, exported with `ictool` at 60 pt in the 2x and the 3x scale. The application cannot read the compiled icon at run time. `UIImage(named:)` with the icon name stops the process with an assertion of UIKit (observed in the first run of the UI test, crash report `Veyrandi-2026-12-05-204314.ips`), and the built bundle has a loose fallback image only for the primary icon (`VeyrandiCoin60x60@2x.png`), with no `CFBundleIconFiles` entry for the alternate icon. Export the two image sets again when an icon document changes:

`ictool App/<document>.icon --export-image --output-file <set>/<name>@<2|3>x.png --platform iOS --rendition Default --width 60 --height 60 --scale <2|3>`

The rows are buttons with a checkmark and the selected trait, the pattern of the space list in Settings. The preview is decorative for an assistive technology, because the name of the row states what the image shows.

The system shows its own alert after each change of the icon. The application adds no confirmation of its own.

## Risks / Trade-offs

The preview is the default appearance of the icon. It does not follow the dark, the clear, or the tinted appearance of the Home Screen. The row identifies the icon; the Home Screen shows the final rendering.

The preview is a second copy of the artwork. No check compares it with the icon document, because `ictool` is not in the CI image. A changed icon document needs a new export.
