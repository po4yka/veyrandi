# 0057. Decisions in UITests

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### AI cost

- OpenAI reports no charge. The app calculates the charge from the reported tokens at table prices. (`UITests/NativeAITests.swift`)

### Analytics scope

- The story month can differ from the Analytics scope. The Cash flow link of a story moves the scope first. (`UITests/NativeAnalyticsRootTests.swift`)

### Ask AI thread

- A saved change moves the source of the data. The next question cannot join the old thread and starts a new one. (`UITests/NativeAskAIConversationTests.swift`)

### Chart accessibility audit

- Swift Charts exposes each marked day of the pace plot as a narrow data element without action. The audit skips its hit region. The readout, the audio graph, and the days list are the accessible equivalents. (`UITests/NativeBudgetPaceReveal.swift`)
- MapKit owns the size of its attribution label. The audit skips issues about MKAttributionLabel. (`UITests/NativePlacesTests.swift`)

### Example book clock

- Reviewed commands on the example book save on its fixed day, not on the day of the device clock. (`UITests/NativeExampleAssignmentTests.swift`)
- Reviewed commands on the example book save on its fixed day, not on the day of the device clock. (`UITests/NativeExampleCapitalTests.swift`)
- Reviewed commands on the example book save on its fixed day, not on the day of the device clock. (`UITests/NativeExampleCashFundingTests.swift`)

### Ink contrast tolerance

- Native white ink measured 249/255/255 on the Slate light tint. A tolerance of eight levels covers vibrancy and rounding, and also rejects white ink in dark appearance. (`UITests/NativeLockTests.swift`)

### Live Activity

- ActivityKit starts an activity only from the foreground. The app publishes the trip before the test sends it to the background. (`UITests/NativeTripLiveActivityTests.swift`)
- The system asks once, and later again, whether the app may keep showing Live Activities. `allowLiveActivitiesIfAsked` taps Allow when the prompt shows. (`UITests/NativeTripLiveActivityTests.swift`)

### OCR text

- Dates stay exact. Only the single interval delimiter has two possible OCR spellings. (`UITests/NativeExactValuePixels.swift`)

### Overview routes

- Overview drill-downs are typed routes. A recalculation of the same month refreshes a pushed page. It does not pop the page or change its subject. (`UITests/NativeOverviewRouteTests.swift`)

### Planned calendar layout

- The Expand button was 348 points tall when its word broke between the letters. The test asserts one line of text. (`UITests/NativePlannedCalendarTests.swift`)

### Record rules

- Owner decision 2026-11-08: a split part can move money to another account. It is not spending. (`UITests/NativeRecordOwnerRuleTests.swift`)
- Owner decision 2026-11-08: the refund of a split purchase starts with the purchase shares. (`UITests/NativeRecordOwnerRuleTests.swift`)
- Owner decision 2026-11-08: a refund of a foreign purchase moves the amount that the bank credited. (`UITests/NativeRecordOwnerRuleTests.swift`)

### Shared access

- After the Viewer acknowledges a removal, the removed state stays visible. This copy of the book no longer updates. (`UITests/NativeSharedAccessTests.swift`)

### UI test fixtures

- A test can start in the prepared book that it checks. Typing the first-run setup and earlier records through the interface costs most of the time of the lane and checks nothing that the setup tests do not check. `launchAcceptedShell` opens a prepared book (owner decision of 2026-11-26); the e2e bundle keeps the real setup as `launchSetUpShell`. A test that checks a setup flow itself keeps it in the interface. (`UITests/ShellPreparedBook.swift`)
- A menu picker shows its choice in its accessibility value or after its title in its label. The `shows` helper checks both forms. (`UITests/NativeSettingsScopeTests.swift`)
- iCloud is synthetic in this test. The test observes only the local access states, not real CloudKit sharing. (`UITests/NativeSharedAccessTests.swift`)
- The contrast check measures only the pixels of the money glyphs. A dark row label would hide a low-contrast gray value if the check measured the whole row. (`UITests/NativeSubscriptionFactsContrast.swift`)
- The category picker is in the last section of a lazy form. The picker exists in the accessibility tree only after the form scrolls to it. (`UITests/NativeSubscriptionTests.swift`)
- The test uses a short held drag, because a full swipe can move the row past the area between the bar and the footer. At the largest text size a control can cover the start point and keep the drag, so the start point changes on each step. (`UITests/NativeSubscriptionTests.swift`)
- At the largest text size the docked bar and its reason line cover the setup rows. The test skips the check when the currency cannot be chosen. (`UITests/NativeSubscriptionTests.swift`)
- The first space uses the test store identity as its space identifier. Surface links for that space use this identity. (`UITests/NativeSurfaceLinkTests.swift`)
- The avatar of the root stays in the accessibility tree while a pushed page moves in. The test goes back only after the pushed page is complete and the avatar is gone. (`UITests/NativeSurfaceLinkTests.swift`)
- The test store identity is also the space identifier of that store. `testStoreIdentity(of:)` reads it from the launch arguments. (`UITests/NativeSurfaceLinkTests.swift`)
- The combined trade row is not a hit target. The test taps the Reverse trade button under it. (`UITests/NativeTradeReversalTests.swift`)
- A month entry in the period menu has no accessibility identifier. The measured menu dismissal uses the entry found by its label. (`UITests/NativeTransactionsTests.swift`)
- The query matches the record identifier. This keeps it off the buttons of the record pane on an iPad. (`UITests/NativeTransactionsTests.swift`)
- At the largest text size the row is below the actions. The lazy list creates a row only near the window, so the test scrolls toward the end. (`UITests/NativeTransactionsTests.swift`)
- The window clips the amount. The check reads the complete visible line that holds the fragment. (`UITests/NativeTransactionsTests.swift`)
- The amount line starts after the icon column. A drag that starts before it is a content swipe back. (`UITests/NativeTransactionsTests.swift`)
- Glyph boxes can differ on one line. The check accepts overlap of the box centers and fails for a displaced or two-line box. (`UITests/NativeTransactionsTests.swift`)
- The avatar is out of the toolbar while the list is scrolled to the record. Each caller positions the list again before it uses the avatar. (`UITests/NativeTransactionsTests.swift`)
- The widget extension can need more than ten seconds to render a new activity on a loaded Simulator. `surfaceTimeout` is 30 seconds for this reason. (`UITests/NativeTripLiveActivityTests.swift`)
- The confirmation is a second button with the same label as the page row. The predicate excludes the page row by its identifier. (`UITests/NativeTripLiveActivityTests.swift`)
- The Simulator has no passcode. One press of the lock button locks the device and a second press wakes the Lock Screen. (`UITests/NativeTripLiveActivityTests.swift`)
- A tap on the Lock Screen opens the app behind the unlock card. A swipe up shows the app. (`UITests/NativeTripLiveActivityTests.swift`)
- Only the Lock Screen shows the date view. A swipe up from the Home Screen would leave the app, so the test swipes only while the date view exists. (`UITests/NativeTripLiveActivityTests.swift`)
- Select is a More item. The presented search replaces the root toolbar, so the test starts selection before it starts search. (`UITests/NativeTypedRouteTests.swift`)
- An action capsule fills the left part of its row, and its element has the frame of the whole row. `tapCapsule` taps at 15 percent of the width. (`UITests/NativeWaitCommitmentTests.swift`)
- `changedPixels` counts a pixel only when it changes by more than 16 levels. Smaller changes are rasterization noise. (`UITests/ScreenshotDifference.swift`)
- The audit is the engine of Accessibility Inspector and does not speak. VoiceOver reading order still needs a person. The fixture keeps the four enforced audit types, because contrast and native text pixels have separate checks. (`UITests/ShellAccessibilityTests.swift`)
- The audit handler records each real issue and does not filter it out of the enforced audit. (`UITests/ShellAccessibilityTests.swift`)
- Rotation of a phone is not evidence for the Duo fold. The test covers compact and wide phone navigation only. (`UITests/ShellAdaptiveNavigationTests.swift`)
- The test names the wide-phone destination by `SIMULATOR_MODEL_IDENTIFIER`. The window traits of the XCTest runner scene are not those of the app window. (`UITests/ShellAdaptiveNavigationTests.swift`)
- `inkCounts` samples the central half of the button. This half excludes the rounded boundary, glare, and shadow. Colors come from the ShellTintInk asset, not from a reference image. (`UITests/ShellAddInkTests.swift`)
- Native white ink measured 249/255/255 on the Slate light tint. A tolerance of eight levels covers vibrancy and rounding and also rejects native white ink in dark appearance. (`UITests/ShellAddInkTests.swift`)
- The expected dark on-tint ink is #0A1723 from the default palette in docs/design/color-tokens.json. (`UITests/ShellAddInkTests.swift`)
- A frame cannot show a cut title. The screenshots of the change show the complete text, so the test checks the Add word width only. (`UITests/ShellCollapsedTitleFitTests.swift`)
- A Pro Max is 440 points wide. In portrait its collapsed bar has room for the word of Add in Russian, and in landscape it has regular width, where Add shows its symbol only. A narrower phone is the opposite in both poses, so the rotation test expects the form by the window width. (`UITests/ShellCollapsedTitleFitTests.swift`)
- A rotation returns the list to its top, and the lazy list builds a row only near the window. Slow drags stop where they end, so the row stays in the tree. (`UITests/ShellEmptyStateTests.swift`)
- A row that left the lazy list has no frame. The test treats a missing frame as "further down the list". (`UITests/ShellEmptyStateTests.swift`)
- The search field in the navigation bar returns after a drag that hides less than half of it. In a short landscape viewport a short drag then moves nothing, so the next drag has the full length. (`UITests/ShellEmptyStateTests.swift`)
- The keyboard commands have host tests only. A synthesized key event marks the Simulator as having a hardware keyboard, which hides the software keyboard from every later test on that Simulator. (`UITests/ShellIPadWorkspaceTests.swift`)
- A card under the lower edge has an entrance scale of 0.94. The test reveals the row before it measures, so the measure sees the final size. (`UITests/ShellIPadWorkspaceTests.swift`)
- The alert check sees only alerts of the app. A system permission prompt belongs to SpringBoard, so the review of the diff covers it (design decision 16). (`UITests/ShellNavigationTests.swift`)
- Rotating fixtures own dedicated devices. They leave each device in canonical portrait, including after a failure. (`UITests/ShellOrientationTests.swift`)
- The upside-down bitmap carries .up metadata. The concrete setter and the full PNG record the physical pose. UIImage metadata alone does not tell the two portraits apart. (`UITests/ShellOrientationTests.swift`)
- A toolbar button exposes no child image, so a changed symbol shows as changed pixels. `RootDestinationTests` proves the exact symbol names. (`UITests/ShellPrivacyTests.swift`)
- The SDK guarantees main-actor evaluation of the predicate with async fulfillment, not with a synchronous wait. `MainActor.assumeIsolated` relies on this. (`UITests/ShellRenderedText.swift`)
- `shellRenderedContent` finds elements by accessibility identity and ancestry. Geometry is diagnostic and never an identity key. (`UITests/ShellRenderedText.swift`)
- The semantic Label includes its decorative icon. The title region starts below the icon pixels, so the icon cannot count as title pixels. (`UITests/ShellRenderedText.swift`)
- `ShellCanvas.read` is a pure pixel measurement. A frame that is not ready yet is not an assertion failure during the bounded wait. (`UITests/ShellRenderedText.swift`)
- `menuEntry` excludes the period row by identifier. The row can show the same text, and on Transactions it is in a collection view like the menu popup. (`UITests/ShellRootHeaderTestSupport.swift`)
- When the period row is in the viewport, the list is at its start. A control that the lazy list did not build is then toward the end. Planning and Capital have no period row, so their callers pass `towardEndWhenAbsent`. (`UITests/ShellRootHeaderTestSupport.swift`)
- A Pro Max in landscape has regular width, so the record is open beside the list and has no Back command. The controls of the record page share the `native.transaction.` prefix, so a count of records uses `recordRows`, which matches the UUID of a row. (`UITests/ShellRootHeaderTestSupport.swift`)
- The lazy list builds the banner only near the viewport. The period row fills a short landscape viewport. The test requires the banner to be reachable, not only in the tree. (`UITests/ShellRootHeaderTestSupport.swift`)
- At a large text size the More menu is higher than its popup. The menu builds a row only near the popup, and a row below the popup edge takes no tap. A short drag that starts on the first row scrolls the menu and chooses no item. (`UITests/ShellRootHeaderTestSupport.swift`)
- `isHittable` records a failure for a row outside the popup. The helper compares frames instead. (`UITests/ShellRootHeaderTestSupport.swift`)
- The measured close needs the first row of the More menu. The open menu covers the page, so only a menu row takes a touch. (`UITests/ShellRootHeaderTestSupport.swift`)
- `ShellMoreMenu.isScrolled` records that a helper scrolled the open More menu away from its first row. A close must then scroll back first. (`UITests/ShellRootHeaderTestSupport.swift`)
- The system owns the compact cancellation control. Regular iPad chrome uses the app cancellation action. Both labels are localized and can differ in case. (`UITests/ShellSearchTests.swift`)
- At the largest text size the period row fills a short landscape viewport. The lazy list builds the Done row only near the viewport, and a built row can still be below the viewport. (`UITests/ShellSelectionTestSupport.swift`)
- The teardown block runs before the app termination of `launchShell`, as in ShellSheetTests. Teardown blocks run in reverse order. (`UITests/ShellSettingsVoiceOverDiagnostic.swift`)
- An empty native keyboard root cannot cover pixels. It must still stay inside the closed window bounds. (`UITests/ShellSetupReadiness.swift`)
- iOS 26 proves native Close and origin retention. Only iOS 27 also proves the actual VoiceOver speech. (`UITests/ShellSheetTests.swift`)
- XCTest runs the teardown block even when continueAfterFailure aborts the test method. It runs before the app termination of `launchShell`, because teardown blocks run in LIFO order. (`UITests/ShellSheetTests.swift`)
- The check proves that focus left the origin. It does not prescribe the reading order of the modal. (`UITests/ShellSheetTests.swift`)
- XCTest can evaluate the predicate again after it succeeds. The test keeps the first proved speech. (`UITests/ShellSheetTests.swift`)
- The speech service returns "Add Button" without the comma that its documentation example shows. The check requires every label word in order, then the button role. (`UITests/ShellSheetTests.swift`)
- Speech can be absent before focus settles. Absence never proves the expected focus. (`UITests/ShellSheetTests.swift`)
- The fixture contains synthetic labels only. The test also prints the failed speech to the local log, because the SDK cannot always finalize the result bundle. (`UITests/ShellSheetTests.swift`)
- The root behind the sheet repeats the same message. The texts come from the nearest ancestor of the Close control that holds all of them. (`UITests/ShellSheetTests.swift`)
- The test measures activation at the corners of a 44-point target. The observed accessibility frame is only 38 points. (`UITests/ShellUITestSupport.swift`)
- Keyboard reflow must update the activation frame of the native action before the one standard tap. (`UITests/ShellUITestSupport.swift`)
- The scroll owner exists independently of lazily mounted accepted content. `containerIdentifier` therefore names the scroll container, not the content. (`UITests/ShellUITestSupport.swift`)
- XCTest runs synchronous teardown blocks on the main thread. Cleanup stays synchronous, because failure interruption can hold the main actor while XCTest waits for an asynchronous teardown. (`UITests/ShellUITestSupport.swift`)
- An identifier sits on buttons, menus, `ContentUnavailableView`, and the privacy cover. A query for one element type would miss some. (`UITests/ShellUITestSupport.swift`)
- On iOS 26.5 the first element with the identifier of a `ContentUnavailableView` is its image. A test reads the text of an empty state through `shellText`. (`UITests/ShellUITestSupport.swift`)
- A full-screen host keeps the covered root bar in the accessibility tree. Only hittable bars bound a viewport. A nil result means that bars exist but none is visible. (`UITests/ShellUITestSupport.swift`)
- Active Search makes the sidebar cell not hittable, but the cell still reports its selection. `shellRootControl` accepts the cell by existence. (`UITests/ShellUITestSupport.swift`)
- Native iOS 27.1 sidebar buttons can expose their system title without an identifier. `shellSidebarToggle` matches by title. (`UITests/ShellUITestSupport.swift`)
- One snapshot resolves the tree once. A test that reads many elements then does not query the app for each of them. (`UITests/ShellUITestSupport.swift`)
- The wait reads the orientation from actual screen metadata. The device orientation getter is not proof of the screen state. (`UITests/ShellUITestSupport.swift`)
- Async fulfillment evaluates the predicate on the main actor, as the SDK documents. `MainActor.assumeIsolated` relies on this. (`UITests/ShellUITestSupport.swift`)
- Under load the launch zoom from the Home Screen icon is slow. Until it ends, the window and every control report scaled frames, so a geometry check would measure the animation. (`UITests/ShellUITestSupport.swift`)
- The launch zoom took longer than `shellTimeout` at a load average of 135. This wait has its own 60-second limit. (`UITests/ShellUITestSupport.swift`)
- A small overflow still needs enough drag distance to activate the native scroll gesture. The minimum distance is 44 points. (`UITests/ShellUITestSupport.swift`)
- The root has 20-point horizontal padding. The drag starts in this gutter to avoid chart selection gestures. (`UITests/ShellUITestSupport.swift`)
- The system exposes the `shell.tab.*` identifier to XCUITest late or not at all (design decision 20). Phone tests find a tab by position and label. The iPad sidebar exposes a cell. The top tab bar exposes a navigation-bar button. (`UITests/ShellUITestSupport.swift`)
- A native top-tab page can expose the frame of a clipped tab as hittable. The visible paging button covers that frame, so selection uses the sidebar instead of a tap on the clipped tab center. (`UITests/ShellUITestSupport.swift`)
- The label of a control follows a state change after the tap that caused it. A test reads the label through a bounded wait. (`UITests/ShellUITestSupport.swift`)
- The identified `Toggle` is the whole row. A fixed fraction of a wide iPad row lands on its label, so the tap goes to the unlabeled switch control inside the row. System Settings uses `ShellSystemAppearance` instead. (`UITests/ShellUITestSupport.swift`)
- The first keyboard of a new Simulator shows a "Speed up your typing" card. The wait is short, because the card shows once and a later keyboard has none. (`UITests/ShellUITestSupport.swift`)
- At the largest text size the rows above can fill the window, and the lazy list builds a row only near the window. Slow drags have no momentum. The floating tab bar covers the list end, and XCUITest still reports a covered row as hittable, so the row must end above the tab bar. (`UITests/ShellUITestWaits.swift`)
- A row that exists shows the direction to scroll. A row that does not exist is looked for further down, then back up, because a page can open scrolled past it. (`UITests/ShellUITestWaits.swift`)
- The avatar leaves the toolbar while the space menu of the root is out of view. A root that a test scrolled returns to its top before the test reads the avatar. (`UITests/ShellUITestWaits.swift`)
- On a keyboard without the typed letters, the field gets the rest of the text after `typeText` returns. The test waits for the full value. (`UITests/ShellUITestWaits.swift`)
- Under load the app can reach the suspended state before a slow poll sees `.runningBackground`. The wait accepts both states. (`UITests/ShellUITestWaits.swift`)
- At the largest text size the sidebar rows are taller than the sidebar, so a row can be outside the window. A tap on its center selects nothing, so the test scrolls the sidebar. The sidebar toggle is not a way to such a row: it hides an open sidebar. A row that the sidebar did not build is found from the order of the rows that it did build. (`UITests/ShellUITestWaits.swift`)
- The sidebar header and the Settings bar cover the top and the bottom edge. The visible area is inset by 80 points. (`UITests/ShellUITestWaits.swift`)
- The Simulator can enter text while its keyboard is off-screen. Setup tests check software keyboard geometry separately. (`UITests/ShellUITestWaits.swift`)
- Gesture endpoints need clear space, not a full control target at each end. The margin is 44 points or 10 percent of the viewport. (`UITests/ShellUITestWaits.swift`)
- The Settings app exposes the label and the switch as one wide element. The test taps 24 points inside its trailing edge. (`UITests/ThinkingOrbReduceMotionTests.swift`)
- The status orb is decorative and hidden from accessibility. The test compares the drawn pixels of the row. (`UITests/ThinkingOrbTests.swift`)
- A large native control reaches 44 points without extra padding inside the bezel. The height bound is 44 to 52 points. (`UITests/ThinkingOrbTests.swift`)

### UI test input

- A press on a text field focuses it and the form scrolls back. The pan starts in the list margin. (`UITests/NativeBudgetDateAccessibilityTests.swift`)
- A hardware shortcut such as Command-A follows the active layout and makes iOS minimize the software keyboard for later tests. Tests use a tap past the text end and software deletes. (`UITests/NativeBudgetInputTests.swift`)

### UI test menus

- With a menu open, the accessibility tree gives no control of the root. The outside dismissal avoids the controls that `recordShellMenuOrigin` read before the menu opened. The spectrum of the Analytics root takes a tap on its whole fan and is hidden from accessibility, so `tappableFrames` adds its frame by identifier. A tap on it would close the menu and open the records of a category. (`UITests/ShellMenuDismissal.swift`, `UITests/NativeAnalyticsRootTests.swift`)
- With text on the pasteboard the menu also has Paste, and the system draws Next Page 2 points past the edge of the owner. The owner frame need not contain the pager. (`UITests/NativeCapitalTests.swift`)

### UI test observation

- The client accepts only canonical sorted JSON. This prevents duplicate keys from becoming accepted response evidence. (`UITests/NativeObservationRequestSupport.swift`)
- Foundation atomic-write temporaries use the reserved request prefix. (`UITests/NativeObservationRequestSupport.swift`)

### UI test pan geometry

- A button, switch, menu, picker, or DatePicker under the press takes the drag. The pan starts in free space. (`UITests/NativeCatalogTestSupport.swift`)
- Rows that tile the viewport leave no free box. A fast drag then starts away from the control and breaks from a Menu row before the Menu reacts. (`UITests/NativeCatalogTestSupport.swift`)
- A full-screen Form reports isHittable false for itself, but its visible controls are hittable. The covered root behind it has none. (`UITests/NativeCatalogTestSupport.swift`)
- The native scroll indicator is an Other element whose accessibility value is a percentage. The scan counts it as a blocked frame. (`UITests/NativeCatalogTestSupport.swift`)

### UI test pickers

- The system document picker opens where it was last. Each step runs only when the file is not listed yet. (`UITests/NativeCaptureFileTests.swift`)

### UI test scrolling

- XCUITest reports a row under the docked action above the keyboard as hittable, but a tap there reaches the action. The drag runs slowly until the row is clear. (`UITests/NativeLifeUITestSupport.swift`)
- After one hardware key press, for example from AXe, the Simulator removes the software keyboard while `typeText` enters text and shows it again about 1.2 seconds later. An erased Simulator keeps the keyboard. The Done button of the purchase check shows that a field has focus, so `revealInSheet` waits for the keyboard before it measures the free area. If the keyboard stays minimized, the wait ends after 3 seconds. (`UITests/NativeLifeUITestSupport.swift`)

### UI test of the day line

- The test compares the frame of the line before and after the tap. An equal frame proves that the tap set a filter and did not scroll the list, which is the owner selection of 2026-11-29. (`UITests/NativeTransactionDayLineTests.swift`)
- The test records the two spoken values as named activities of the result. AXe shows "nan" for an adjustable element on the Simulator, so the result bundle keeps the text that an assistive technology gets. (`UITests/NativeTransactionDayLineTests.swift`)

### UI test taps

- The 44 pt plain button reports its 13 pt image. A second tap covers a tap lost to a scroll. (`UITests/NativeCapitalRecordsTests.swift`)
- The hem test taps one point of the plot to select a snapshot and to clear it, with no reveal between the two taps. A reveal of the detail button scrolls the mark, and the second tap then selects a different snapshot. (`UITests/NativeCapitalHemTests.swift`)
- The hem needs three complete month ends, and the example book has two. The hem test prepares a book with an account that opened 220 days before today, which gives six complete month ends. (`UITests/NativeCapitalHemTests.swift`)
- The hem test reads the value of the plot element. AXe prints `nan` for the value of an adjustable element, so only this test proves the spoken text of the mark. (`UITests/NativeCapitalHemTests.swift`)
- The scroll test of the hem first moves the mark to the middle of the screen with a drag in the 8 pt gutter, and it asserts that the app is in front and that the mark is on screen after the swipe. A swipe up that starts on a mark at the lower edge opens the app switcher. The mark then has a different frame, and a check of the frame alone passes with no scroll. (`UITests/NativeCapitalHemTests.swift`)

### UI test timing

- The Overview stays in the tree behind the setup sheet. A tab tap while the sheet closes is lost, so the test waits for the sheet to disappear. (`UITests/NativeAskAIProposalTests.swift`)

### Contrast on the veil

- Before OCR, the title canvas of a pushed page must be light, not white: the neutral light behind it measures about 227, and a dark canvas is below 50. (`UITests/NativeExactValuePixels.swift`)
- The system contrast audit gives wrong reports on a translucent surface. assertVeilTextContrast measures each visible text from its own pixels, one line at a time, with a floor of 4.5:1. A text with no readable line fails. A symbol-only button and a disabled control are not measured. (`UITests/NativeExactValuePixels.swift`)

## Checks

[Rules and their checks](../rules.md) maps the rules of this document to these checks:
[`ui-test-hardware-key`](../rules.md#source-rules).
