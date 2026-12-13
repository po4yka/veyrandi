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

- With Increase Contrast the system fill is denser and the tint on it falls below 7:1. ActionCapsuleButtonStyle then drops the fill and draws a tint stroke. (`Sources/VeyrandiUI/Chrome/ActionCapsuleButtonStyle.swift`)

### VeyrandiUI: Month results

- The month captions come from the same report engine that Overview uses. A caption and the Overview figure of the same month then agree. (`Sources/VeyrandiUI/RootControls/RootMonthResults.swift`)
- A month has no caption when it has no income, expense, or refund record, or when an amount has no accepted value in the reporting currency. A zero result has no sign. The current month shows its result to date and states that it is in progress. (`Sources/VeyrandiUI/RootControls/RootMonthResults.swift`)
- A month caption uses the estimate rule of the Overview figure: an older rate, a converted amount, or a rounded total on a side that the month has. (`Sources/VeyrandiUI/RootControls/RootMonthResults.swift`)

### VeyrandiUI: Period row layout

- A period keeps the width of both its names in both states. A width that changes with the selection moves the row while it settles, and the selected period then stops off the title edge. The selected period reserves no room for the caption it does not show. (`Sources/VeyrandiUI/RootControls/RootPeriodRow.swift`)

### VeyrandiUI: Shell layout

- The system large title starts 16 points after the leading edge at compact width and 20 at regular width. On an iPad the safe area includes the readable-content inset, and the title starts before that inset. (`Sources/VeyrandiUI/Chrome/RootChrome.swift`)
- Global header frames cross native List hosts. Only the root resolves an anchor in its own host. (`Sources/VeyrandiUI/Chrome/RootChrome.swift`)

### VeyrandiUI: Shell toolbar

- On the iPad top tab bar, the labeled Add button (74 points) does not fit beside the centered tab bar. The system then moves it into an overflow menu named More. AddButton uses the symbol only at regular width and in vertical bars. (`Sources/VeyrandiUI/Chrome/AddButton.swift`)
- A long context name, such as in Russian or at a large text size, pushed the labeled Add into the system overflow. At regular width the name also pushed Ask AI and Add out. ContextItem then shows the orb alone. (`Sources/VeyrandiUI/Chrome/ContextItem.swift`)
- rootMenuItem returns the Button itself, so a Menu keeps its accessibility identifier. A wrapping View would drop the identifier. (`Sources/VeyrandiUI/Chrome/NativeRootMenus.swift`)
- Native toolbar chrome can replace vector ink. NativeToolbarInkSymbol resolves and rasterizes the selected palette ink first. (`Sources/VeyrandiUI/RootControls/NativeToolbarInkSymbol.swift`)
- A lazy list removes the period row when it scrolls out, so RootChrome keeps the last period name for the subtitle. An empty name means the root shows no row, and the bar then shows no period. (`Sources/VeyrandiUI/Chrome/RootChrome.swift`)
- A toolbar proposes no width to an item and does not tell an item where the bar puts it. RootToolbar compares measured widths of the inline title, the trailing items with the word of Add, and the system space. (`Sources/VeyrandiUI/Chrome/RootToolbar.swift`)

### VeyrandiUI: Swift concurrency

- The geometry closure is not on the main actor, so it cannot read the device idiom. RootTopGeometry reads `isPad` outside the closure. (`Sources/VeyrandiUI/Chrome/RootChrome.swift`)

### VeyrandiUI: VoiceOver

- The selected period is a new view after each change. Without an accessibility focus, a second VoiceOver adjustment does nothing. (`Sources/VeyrandiUI/RootControls/RootPeriodRow.swift`)

### VeyrandiUI: VoiceOver periods

- While another period is selected, the spoken label of a month includes its year. The caption shows the year only for December. (`Sources/VeyrandiUI/RootControls/RootPeriodRow.swift`)
- RootPeriodRow makes the selected period a new view after each change, so it moves VoiceOver focus to it after an adjustment. Without the focus, a second adjustment does nothing. When the root refuses the adjustment, a later change from another input moves no focus. (`Sources/VeyrandiUI/RootControls/RootPeriodRow.swift`)
