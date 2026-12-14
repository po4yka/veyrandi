# iPhone Duo adaptation research

Research date: 2026-10-20. Product: **Veyrandi**.
Scope: official Apple guidance and a bounded review of current app sources.
This report proposes work; it does not claim implemented Duo support or observed
device behavior. No application code, deployment target, or capabilities changed.

## Recommendation

Extend Veyrandi's existing adaptive SwiftUI shell. Do not create a second app or
a layout selected by a device name. First verify navigation, entry, and privacy
during live resizing. Then adopt fold-aware presentation where a concrete task
benefits. A separate tabletop dashboard, hinge animation, and multiple app windows
are optional product work, not prerequisites for a usable financial app.

## Confirmed device and SDK context

Apple announced iPhone Duo on September 9, 2026. It has a 5.4-inch outer display,
a 7.6-inch inner display, and side-button Touch ID. Preorders began October 16;
availability starts October 23, which is still in the future on this report's
date. Authentication copy must therefore avoid assuming every iPhone uses Face ID.
[Apple announcement](https://www.apple.com/newsroom/2026/09/apple-unveils-iphone-duo/).

The SDK used to build an app changes its presentation:

| Build SDK | Apple-documented Duo presentation |
| --- | --- |
| iOS 26 or earlier | Compatibility presentation with unused inner-display space |
| iOS 27 | Dynamic resizing fills most of the inner display; the right status area remains excluded |
| iOS 27.1 or later | Full-display presentation and native vertical bars; inspect toolbar adaptation before shipping |

Apple also recommends sizing from the current view/window, responding to size
changes, and removing device-idiom or orientation assumptions from layout.
[Apple preparation checklist](https://developer.apple.com/iphone-duo/prepare/).

This session observed Xcode 27.0 (27A266a), iPhoneOS SDK 27.0, and installed
Simulator runtimes 18.5, 26.5, and 27.0. No 27.1 runtime or Duo Simulator was
listed. These observations came from `xcodebuild -version`, the SDK inventory,
and `xcrun simctl` inventory. They block full Duo UI validation in this environment.
The project currently names Xcode 27.0 and keeps the iOS 26.0 floor
([project.yml](../project.yml), lines 4–7). Updating a build SDK need not raise that
floor. Gate any newer API at its documented availability when implementing it.

## What adaptation requires

### Navigation, bars, and safe areas

Native navigation containers manage the new vertical bar region. Bars are vertical
on the outer display and on the inner display in landscape; inner portrait retains
horizontal bars. Controls can overflow because they share space with system UI.
Use semantic icon-and-title labels, inspect action ordering, and retain meaningful
standalone information rather than hiding financial values just to fit a bar.
Keyboard accessories remain associated with the keyboard.
[Apple: Raise the bar](https://developer.apple.com/videos/play/tech-talks/111462/).

Foreground actions must respect the actual safe area. Insets and margins can be
asymmetric, and multitasking can put the vertical controls on either side. Test
both sides rather than assuming a permanently reserved right edge.
[Apple: Prepare your app](https://developer.apple.com/videos/play/tech-talks/111461/).

For Veyrandi, preserve the same five destinations and action hierarchy across
displays. Wide content can use columns or list/detail presentation; a narrow
presentation must still expose every essential task. Do not tie functionality to
a pose. Native sheets, alerts, and menus already provide fold avoidance behavior.
[Apple: Design for iPhone Duo](https://developer.apple.com/videos/play/tech-talks/111466/).

### Fold-aware content and multitasking

Reserved regions describe the hinge and camera constraints. Arrangement and region
APIs support layout around them. Displace controls or related content as a group;
do not split a continuous scrolling list merely because it crosses the fold.
A tabletop presentation can place readable content above and touch controls below.
[Apple: Adaptive layouts](https://developer.apple.com/videos/play/tech-talks/111463/).

All apps participate in side-by-side multitasking. This is separate from supporting
multiple instances of the same app. Hinge-angle data is intended for effects and
interactions; arrangement and region APIs own layout. The camera capture accessory
requires an active camera session and a full-screen inner-display app; it is not
a general way to mirror a financial dashboard onto the outer display.
[Apple: Displays and scenes](https://developer.apple.com/videos/play/tech-talks/111464/).

## Source review: Veyrandi implications

These are source findings and test targets, not confirmed rendering defects.

| Finding | Consequence and smallest next action |
| --- | --- |
| [AppShell.swift](../Sources/VeyrandiUI/Shell/AppShell.swift), lines 60–85, uses native `TabView`, adaptive sidebar placement, and native presentations. | Keep this foundation. Inspect its actual Duo behavior before introducing custom chrome. |
| [RootChrome.swift](../Sources/VeyrandiUI/Chrome/RootChrome.swift), line 53, requires regular width **and** `.pad` to show the Transactions search close action. | A regular-width iPhone does not receive this route. Specify the intended search-dismiss behavior by available presentation, then test on Duo before changing the condition. Other system dismissal paths may remain available. |
| [RootToolbar.swift](../Sources/VeyrandiUI/Chrome/RootToolbar.swift), lines 14–27, places avatar, context, More, Add, and a space subtitle in native toolbar slots. | Inspect vertical representation and overflow. Add, close, save, and privacy actions must remain discoverable at short heights and large text sizes. |
| [NativeEntryForm.swift](../Sources/VeyrandiUI/Entry/NativeEntryForm.swift), lines 29–43, switches bottom actions and toolbar actions; geometry changes scroll the focused field into view. | Useful existing adaptation. Test fold/unfold while entering an amount, with the keyboard visible, and verify reachable Save/Done and retained input. |
| [ShellState.swift](../Sources/VeyrandiUI/Navigation/ShellState.swift), lines 16–23, owns selection, per-destination paths, search state, and hidden amounts. | Preserve these identities through layout changes. Validate that folding does not recreate task owners, clear drafts, reset filters, or repeat a save. |
| [PrivacyCover.swift](../Sources/VeyrandiUI/Privacy/PrivacyCover.swift), lines 222–224, synchronizes the cover frame with its source window. | Test cover timing and geometry through resizing, app switching, and lock/unlock, including presented sheets. Source inspection does not prove that no private frame is captured. |
| [Info.plist](../App/Info.plist), lines 5–8, disables multiple app scenes. | This does not exempt the app from side-by-side resizing. Keep multiple instances outside the initial adaptation scope. |

The bounded scan of `Sources` and `App` found no `UIScreen.main` sizing or device
orientation layout checks. It did find the idiom condition above. This is not an
exhaustive audit of every fixed dimension or UIKit adapter.

[DESIGN.md](../DESIGN.md), section 11, already calls for width-sensitive layouts,
readable content widths, accessible input, and retained tasks. Some platform
wording still assumes iPhone means tabs and iPad means sidebar. Resolve that
wording against the actual available layout when specifying Duo work.

[application-structure.md](architecture/application-structure.md), lines 14–30,
describes an early shell with unavailable financial routes and no iPad test lane.
Current source and [testing.md](testing.md), lines 49 and 134–135, show a much
later app and an installed-app `ipad` lane. Use current code and testing guidance
as evidence; that architecture passage is not proof of present capability.

## Proposed implementation and acceptance order

1. **Navigation and entry continuity.** Update the spec in `docs/specs/` in the same
   commit as the behavior edits. Cover search dismissal, native toolbar adaptation, active
   record input, validation failure, and task preservation across resizing.
2. **Duo Simulator validation.** Make Xcode 27.1 and a dedicated Duo Simulator
   available. Run outer, inner portrait, inner landscape, partially folded book,
   and tabletop presentations. Include left and right multitasking, keyboard
   visibility, and repeated open/close while a draft or review is active.
3. **Financial privacy and accessibility.** Check hidden amounts, names, charts,
   accessibility values, app-switcher snapshots, lock/unlock, and biometric copy.
   Repeat key tasks in EN/RU, light/dark appearance, accessibility text sizes,
   VoiceOver, and Reduce Motion. This matrix follows Veyrandi's existing contracts;
   it is a proposed acceptance bar, not a claim that these checks ran.
4. **Selective wide-screen improvements.** Review Overview columns and related
   list/detail flows against current content widths. Introduce fold-aware regions
   only where controls or essential facts otherwise become hard to reach or read.

Use the existing iPhone and iPad lanes for regression coverage, but do not treat
them as Duo proof. The `ipad` lane explicitly rejects phones. Any Duo test-lane
change needs its own specified contract. Run heavy builds and tests through
`build-gate --`; select a dedicated Simulator before invoking `test-ios.sh`.

## Evidence and limits

Reviewed official Apple web pages and Tech Talk transcripts, current manifest,
shell, toolbar, input, state, and privacy sources. No build, Simulator interaction,
physical-device session, or snapshot comparison ran for this research. TDD and an
spec update are not applicable to this findings document. Full Duo
readiness remains unverified until the required toolchain and behavioral checks
are available.

Context7 was queried with `library SwiftUI` followed by `docs` for
`/websites/developer_apple_swiftui`. It returned Apple's
[size-class documentation](https://developer.apple.com/documentation/swiftui/userinterfacesizeclass),
[adaptive TabView documentation](https://developer.apple.com/documentation/swiftui/tabview),
and reserved-region and vertical-bar references. No API signatures from the
retrieval were implemented or compiler-validated.
