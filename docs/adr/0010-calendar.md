# 0010. Decisions in Calendar

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiUI: Accessibility

- The day Section carries the date as its scroll id. Its header takes accessibility focus when a day tile selects it. (`Sources/VeyrandiUI/Calendar/NativePlannedRows.swift`)

### VeyrandiUI: Calendar

- The stored interface choice sets the week start in the environment locale. With no choice, the region of the locale sets it. (`Sources/VeyrandiUI/Calendar/NativeCalendarPage.swift`)
- The picker closes first. The form then opens with the chosen start, and a later selected day is its date. (`Sources/VeyrandiUI/Calendar/NativeCalendarPage.swift`)

### VeyrandiUI: Design system

- The rank strip parts are not categories, so they use ink strengths by rank (DESIGN.md section 5). The rows below name the parts. (`Sources/VeyrandiUI/Calendar/NativeCalendarCostCard.swift`)

### VeyrandiUI: Dynamic Type

- The seven columns keep their width at any text size. The label carries the day, count, and sum. (`Sources/VeyrandiUI/Calendar/NativePlannedRows.swift`)

### VeyrandiUI: Hidden mode

- Hidden mode orders subscriptions by date, so the order does not describe the amounts. (`Sources/VeyrandiUI/Calendar/NativeCalendarCostCard.swift`)
- Hidden mode shows no plot, because the shape of the plot describes the amounts. (`Sources/VeyrandiUI/Calendar/NativeCalendarCostCard.swift`)
- In hidden mode the tile fill and disc are neutral. The schedule stays and the category does not show. (`Sources/VeyrandiUI/Calendar/NativePlannedRows.swift`)
- Hidden mode keeps the schedule and removes names and amounts. (`Sources/VeyrandiUI/PlanningFields/NativePlannedText.swift`)

### VeyrandiUI: Planned calendar

- The hero is the month total of the view. Currencies stay apart, and a missing price keeps its word. (`Sources/VeyrandiUI/Calendar/NativeCalendarPage.swift`)
- The data is made once, off the main actor, so a view body never calculates. (`Sources/VeyrandiUI/Calendar/NativePlannedCalendarData.swift`)
- A past day with nothing planned cannot be selected. A past day that holds an item stays active. (`Sources/VeyrandiUI/Calendar/NativePlannedRows.swift`)
- A planned row shows its category only, because the caption above the list says it is not paid. (`Sources/VeyrandiUI/PlanningFields/NativePlannedText.swift`)

### VeyrandiUI: SwiftUI navigation

- leave closes the sheet that holds the page before a route opens. A pushed page runs the step at once. (`Sources/VeyrandiUI/Calendar/NativeCalendarGrid.swift`)
- leave closes the sheet that holds the page before a route or the shell sheet opens. A pushed page runs the step at once. (`Sources/VeyrandiUI/Calendar/NativeCalendarPage.swift`)
