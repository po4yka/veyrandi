# 0015. Decisions in Chrome

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiUI: Authority boundary

- NativeAcceptedSpaceLabel is presentation context only. It grants no financial access or execution authority. (`Sources/VeyrandiUI/Navigation/NativeAcceptedSpaceLabel.swift`)

### VeyrandiUI: Dynamic Type

- At accessibility sizes the monogram took the narrow sidebar width, the name wrapped one letter per line, and the header pushed the tab rows out. SidebarSpaceButton then shows the name alone. (`Sources/VeyrandiUI/Chrome/SpaceMenu.swift`)

### VeyrandiUI: Increase Contrast

- With Increase Contrast the system fill is denser and the tint on it falls below 7:1. ActionCapsuleButtonStyle then drops the fill and draws a tint stroke. (`Sources/VeyrandiUI/DesignSystem/ActionCapsuleButtonStyle.swift`)

### VeyrandiUI: Month results

- The month captions come from the same report engine that Overview uses. A caption and the Overview figure of the same month then agree. (`Sources/VeyrandiUI/RootControls/RootMonthResults.swift`)
- A month has no caption when it has no income, expense, or refund record, or when an amount has no accepted value in the reporting currency. A zero result has no sign. The current month shows its result to date and states that it is in progress. (`Sources/VeyrandiUI/RootControls/RootMonthResults.swift`)
- A month caption uses the estimate rule of the Overview figure: an older rate, a converted amount, or a rounded total on a side that the month has. (`Sources/VeyrandiUI/RootControls/RootMonthResults.swift`)

### VeyrandiUI: Period row layout

- A period keeps the width of both its names in both states. A width that changes with the selection moves the row while it settles, and the selected period then stops off the title edge. The selected period reserves no room for the caption it does not show. (`Sources/VeyrandiUI/RootControls/RootPeriodRow.swift`)
- The two scroll margins of the row are equal, and the last period is as wide as the space between them. When the content is narrower than the row, SwiftUI on iOS 27 counts the leading margin twice from right to left after more periods load. When the margins are different, the accessibility frames from right to left are off by the difference. A last period that is too narrow stops before the title edge, and a larger trailing margin lets a drag stop after the last period. (`Sources/VeyrandiUI/RootControls/RootPeriodRow.swift`)

### VeyrandiUI: Shell layout

- The system large title starts 16 points after the leading edge of a column that is narrower than 414 points, and 20 in a wider column. The list column of Transactions on an iPad is narrow, although its environment has the regular width class. On an iPad the safe area includes the readable-content inset, and the title starts before that inset. (`Sources/VeyrandiUI/Chrome/RootChrome.swift`)
- During a rotation the measured edges and the bar width change by about 1e-13 points from one layout pass to the next. The edges set the inset of the header, so each change started a new pass and the app froze. `withoutLayoutNoise` rounds them to a thousandth of a point. (`Sources/VeyrandiUI/Chrome/RootChrome.swift`)
- Global header frames cross native List hosts. Only the root resolves an anchor in its own host. (`Sources/VeyrandiUI/Chrome/RootChrome.swift`)
- The leading edge of a global frame is its right side from right to left. The header compares the title edge and the row edge on that side, because the list column of Transactions on an iPad has different margins on its two sides. (`Sources/VeyrandiUI/Chrome/RootChrome.swift`)
- The example notice and the period row start on the title edge, and the content below them keeps its own column. The header moves out of the list inset on an iPad, and out of the centered column of Overview in a window that is wider than 1100 points. (`Sources/VeyrandiUI/Chrome/RootChrome.swift`)

### VeyrandiUI: Sidebar rows

- The system draws the destination rows of the iPad sidebar and gives the bottom bar no margin. `Lumen.SidebarRow` holds the geometry of the system rows for the rows that the app draws there: the leading inset, the width of the symbol column, and the gap to the text. These values follow the system, so they are not on the spacing scale. Measured on iOS 27.3 on 2026-12-25, in portrait and in landscape. (`Sources/VeyrandiUI/DesignSystem/Lumen.swift`)

### VeyrandiUI: Shell toolbar

- On the iPad top tab bar, the labeled Add button (74 points) does not fit beside the centered tab bar. The system then moves it into an overflow menu named More. AddButton uses the symbol only at regular width and in vertical bars. (`Sources/VeyrandiUI/Chrome/AddButton.swift`)
- A long context name, such as in Russian or at a large text size, pushed the labeled Add into the system overflow. At regular width the name also pushed Ask AI and Add out. ContextItem then shows the orb alone. (`Sources/VeyrandiUI/Chrome/ContextItem.swift`)
- rootMenuItem returns the Button itself, so a Menu keeps its accessibility identifier. A wrapping View would drop the identifier. (`Sources/VeyrandiUI/Chrome/NativeRootMenus.swift`)
- Native toolbar chrome can replace vector ink. NativeToolbarInkSymbol resolves and rasterizes the selected palette ink first. (`Sources/VeyrandiUI/RootControls/NativeToolbarInkSymbol.swift`)
- A lazy list removes the period row when it scrolls out, so RootChrome keeps the last period name for the subtitle. An empty name means the root shows no row, and the bar then shows no period. (`Sources/VeyrandiUI/Chrome/RootChrome.swift`)
- A toolbar proposes no width to an item and does not tell an item where the bar puts it. RootToolbar compares measured widths of the inline title, the trailing items with the word of Add, and the system space. (`Sources/VeyrandiUI/Chrome/RootToolbar.swift`)

### VeyrandiUI: VoiceOver

- The selected period is a new view after each change. Without an accessibility focus, a second VoiceOver adjustment does nothing. (`Sources/VeyrandiUI/RootControls/RootPeriodRow.swift`)

### VeyrandiUI: VoiceOver periods

- While another period is selected, the spoken label of a month includes its year. The caption shows the year only for December. (`Sources/VeyrandiUI/RootControls/RootPeriodRow.swift`)
- RootPeriodRow makes the selected period a new view after each change, so it moves VoiceOver focus to it after an adjustment. Without the focus, a second adjustment does nothing. When the root refuses the adjustment, a later change from another input moves no focus. (`Sources/VeyrandiUI/RootControls/RootPeriodRow.swift`)
