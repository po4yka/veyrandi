# 0065. Decisions in VeyrandiShellTests

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### Amount input

- The canonical text of a stored amount is not locale input. The field must be filled in the locale of the person. (`Tests/VeyrandiShellTests/NativePurchaseAmountInputTests.swift`)

### Capture session

- SwiftUI reports the close of the review sheet after Send has cleared the review. The session must handle that order. (`Tests/VeyrandiShellTests/NativeCaptureSessionFlowTests.swift`)

### Chart accessibility

- Interpolated audio-graph coordinates must not borrow the financial label of another day. (`Tests/VeyrandiShellTests/NativeOverviewChartAccessibilityTests.swift`)

### Color tokens

- The test reads the color set as JSON because the compiled asset does not exist on the host. (`Tests/VeyrandiShellTests/ShellTintTests.swift`)

### Compact amount labels

- A compact label floors a value that is not yet complete. 99.6 percent shows as 99 percent, so a ring does not claim 100 percent early. (`Tests/VeyrandiShellTests/OverviewChartGeometryTests.swift`)

### Example book clock

- Reviewed quick saves use the instant of the book, not the device clock. The example book of a test runs on a fixed day, 24 September 2026. (`Tests/VeyrandiShellTests/NativeSubscriptionQuickSaveClockTests.swift`)

### Hidden mode

- The sent question text has no figure. Ask again and export in hidden mode then show no amount. (`Tests/VeyrandiShellTests/NativeAskAIPresentationTests.swift`)
- Hidden mode must not disclose an amount through the result set or its count. A query with an amount bound returns the unfiltered count. (`Tests/VeyrandiShellTests/NativeTransactionQueryTests.swift`)
- An amount text lookup returns nothing in hidden mode. This keeps a planned amount from leaking through search. (`Tests/VeyrandiShellTests/NativeTransactionQueryTests.swift`)

### Hide amounts

- Hide must reach the system surfaces before the screen changes (DESIGN.md section 12). (`Tests/VeyrandiShellTests/ShellHideOrderTests.swift`)

### Localization

- Each budget chart phrase takes its amount as one argument. Russian puts the word before or after the amount. (`Tests/VeyrandiShellTests/NativeBudgetChartStringsTests.swift`)
- The in-app language sets only the environment locale. Strings must go through Localizer with that locale, or a Russian interface on an English system shows English. (`Tests/VeyrandiShellTests/NativeInterfaceLanguageStringsTests.swift`)
- The percent in the net worth history strings is one argument. Russian puts the word after the percent. (`Tests/VeyrandiShellTests/NativeNetWorthHistoryStringsTests.swift`)

### Lumen contrast

- A mix of two aurora stops is darker than each stop, so the contrast test checks the full circle of mixes as the lumenAurora shader makes them. A pair below its floor gets a new color in the token source. The floor does not change. (`Tests/VeyrandiShellTests/LumenAuroraContrastTests.swift`)
- With Increase Contrast the aurora has LumenBackdrop.increasedContrast of its strength. When a pair is below the floor, lower that value, down to 0. (`Tests/VeyrandiShellTests/LumenAuroraContrastTests.swift`)
- The lumenAurora shader can get encoded or linear colors. The layers above the shader always mix encoded values. (`Tests/VeyrandiShellTests/LumenAuroraContrastTests.swift`)

### OCR crop

- Vision drops an edge glyph when the crop ends two pixels past the text. The margin is half of the smallest observed line height, at least two pixels. (`Tests/VeyrandiShellTests/ShellTextReading.swift`)

### Restore

- A restore keeps the source book selected. Opening the restored book is a separate reviewed selection. (`Tests/VeyrandiShellTests/NativeDataRestoreSessionBoundaryTests.swift`)

### Reviewed commands

- The test executor works like the real one. A review of another store or another person can only be removed, not run. (`Tests/VeyrandiShellTests/NativeTestReviewedExecutor.swift`)

### SF Symbols availability

- On the iOS 26.5 Simulator a symbol newer than 26.5 loads as nil. A symbol added in 26.1 to 26.5 still loads, so the test cannot catch it. (`Tests/VeyrandiShellTests/ShellSymbolTests.swift`)

### Statistics refresh

- The test reads the checked time of the source, not the wall clock. A run past midnight then gives the same result. (`Tests/VeyrandiShellTests/NativeStatisticsSessionBehaviorTests.swift`)

### String catalog

- The compiled catalog omits English values that equal their key. Tests read the source catalog instead. (`Tests/VeyrandiShellTests/ShellCatalogTests.swift`)

### Swift imports

- MemberImportVisibility needs Foundation for the String.LocalizationValue interpolation members. The unused_import analyzer does not see member-only uses, so the lint suppression stays. (`Tests/VeyrandiShellTests/NativeBudgetChartStringsTests.swift`)
- MemberImportVisibility needs Foundation for the String.LocalizationValue interpolation members. The unused_import analyzer does not see member-only uses, so the lint suppression stays. (`Tests/VeyrandiShellTests/NativeNetWorthHistoryStringsTests.swift`)

### UI test pan geometry

- A press that starts on a button, switch, menu, or picker moves that control instead of the list. The pan start scan avoids blocked frames. (`Tests/VeyrandiShellTests/ShellRootPanGeometry.swift`)

### Undo notice

- A save whose receipt cannot be read clears an older notice. Undo then never reverses an older write. (`Tests/VeyrandiShellTests/NativeBudgetEnvelopeStringsTests.swift`)

### Contrast on the veil

- ShellPixelContrast.inkRatio measures text on a surface that is not one flat color. The ground is the median luminance of the crop. The ink is the luminance of the one percent of pixels farthest from the ground. A crop with fewer than 200 pixels gives no reading. (`Tests/VeyrandiShellTests/ShellPixelContrast.swift`)

### Text reading

- ShellTextReading.commaSpacing removes the space after a comma, because Vision can drop that space on a translucent surface. All other characters and spaces stay in the comparison. (`Tests/VeyrandiShellTests/ShellTextReading.swift`)
