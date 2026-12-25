# 0048. Decisions in Shell

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiUI: App shell

- The shell never swaps the container when the size class changes. One scene-local privacy window covers the container and native presentations. (`Sources/VeyrandiUI/Shell/AppShell.swift`)
- One budget notice store serves every tab. A removal from any stack then reaches the Planning notice. (`Sources/VeyrandiUI/Shell/AppShell.swift`)
- The system hosts the sidebar header and bottom bar outside the shell environment. Each one needs the environment applied again. (`Sources/VeyrandiUI/Shell/AppShell.swift`)
- Ask for the sidebar at each width. A placement that follows the size class makes the system present each open sheet of a tab again when a regular-width iPhone rotates to portrait. The sheet then loses its input. (`Sources/VeyrandiUI/Shell/AppShell.swift`)
- `accessibilityHidden` on the `TabView` does not reach the tab bar and the toolbar, because UIKit draws them. `ShellAccessibilityGate` hides the view of the tab controller while no book is open, so VoiceOver does not offer controls that do nothing yet. (`Sources/VeyrandiUI/Shell/ShellAccessibilityGate.swift`)

### VeyrandiUI: Display unit

- A change of the display unit tells its readers two times: before the write and after it. Observation tells them only before the write. When SwiftUI has other updates that wait, an animated write makes it run the views at once, before the new value is there. A view then reads the old unit and does not get the change. After the first save of an hourly rate, the unit switch stayed on money for this reason. (`Sources/VeyrandiUI/Navigation/ShellState.swift`)

### VeyrandiUI: Focus return

- The shell requests the presenting control only after the native sheet finishes dismissing. It requests it only while the page that presented the sheet is still on top of the selected destination. (`Sources/VeyrandiUI/Navigation/ShellState.swift`)

### VeyrandiUI: Hidden mode

- willHideAmounts runs before the flag changes, so the system surfaces are hidden before the screen changes. Show runs no hook, because the surfaces follow the screen. (`Sources/VeyrandiUI/Navigation/ShellState.swift`)

### VeyrandiUI: Navigation routes

- An Overview route names its subject by a day, a kind, or an identifier, never by a calculated result. The pushed page reads the current result, so a recalculation refreshes the page and does not pop it. (`Sources/VeyrandiUI/Navigation/OverviewRoute.swift`)
- A route holds stable identifiers only, never a copied record. A page that several roots can reach carries the root whose stack holds it. (`Sources/VeyrandiUI/Navigation/ShellRoute.swift`)

### VeyrandiUI: Readable column

- The side margin is part of the safe area. A list or a scroll view then keeps its background and scroll gestures across the whole page. (`Sources/VeyrandiUI/Navigation/NativeReadableColumn.swift`)
- Analytics sets the page width with the margins of its list sections, not with the side margin of the page. Its period row starts at the window edge, and a control outside the content of the list gets no tap. A section margin replaces the safe area and does not add to it, so the margin includes the safe area of the sidebar. Planning and Capital keep the side margin, because their headers have no control at the leading edge. (`Sources/VeyrandiUI/Destinations/AnalyticsRoot.swift`)

### VeyrandiUI: Search privacy

- A relaunch starts with an empty query, no selection, and no recent searches. Search words stay out of storage. (`Sources/VeyrandiUI/Navigation/TransactionsPresentation.swift`)
- Hidden mode keeps no amount query in the recent searches. (`Sources/VeyrandiUI/Navigation/TransactionsPresentation.swift`)

### VeyrandiUI: Shell commands

- The record panes decide whether the first Transactions route is a page or the detail pane. A pane has nothing to go back from. (`Sources/VeyrandiUI/Navigation/ShellCommand.swift`)
- The menu state reads only observed state, so it never stays dimmed after a sheet closes. Back stays available over a shell sheet, because it goes back one level there. (`Sources/VeyrandiUI/Shell/ShellCommands.swift`)
- A sheet of a screen is not in the shell state, so the press reads the window. Over any sheet, Back goes back one level inside the sheet and every other command waits. (`Sources/VeyrandiUI/Shell/ShellCommands.swift`)
- Add takes the place of New in the File menu, where the system keeps Command-N. (`Sources/VeyrandiUI/Shell/ShellCommands.swift`)
- Settings takes the place of the app settings item, where the system keeps Command-comma. (`Sources/VeyrandiUI/Shell/ShellCommands.swift`)

### VeyrandiUI: Transactions panes

- The Transactions stack stays the one truth for the open record. A width change then needs no conversion. The default record of the pane is not stored, so it leaves with the panes. (`Sources/VeyrandiUI/Navigation/TransactionsPanes.swift`)
- A month without records has nothing to select, so the root shows its list alone in a navigation stack above the split view. In each other case the list is in the split view. The split view stays below the empty month, hidden from touch and from VoiceOver, with an empty list column. That column has a blank large title: its bar keeps the height for the title of the list, and the screen has one Transactions title. A split view that SwiftUI made again with each month with records was rejected: its list column lost the large title or got a sidebar button. `TransactionsRoot` holds the loaded results, the sheets and the mark of the first record above the two layouts. One stack view contains the two layouts, so a change of layout does not end the root: a sheet stays open, and the first record can land on the day line after the panes come back. The loaded list selects the layout, so the page and the panes change in one update. Before the list is loaded, the records of the book select it. A record or a page that the person opened keeps the split view, as in each other month. The list keeps the whole width, and only the empty month stops at the page width: the month row starts at the window edge, and a part of it outside the content of the list gets no tap. A split view that collapses to its list column was rejected. SwiftUI selects the column that comes in front, and its documentation does not give the rule. After a month with records, the empty detail column came in front, also with the list as the preferred column and with no selected row. A pane with a second copy of the actions was rejected, because the list column already has them. (`Sources/VeyrandiUI/Destinations/TransactionsPanesView.swift`, `Sources/VeyrandiUI/Destinations/TransactionsRoot.swift`)
- The list column of a split view has a compact width class. The list keeps the regular chrome of the Transactions root, such as the Close of search. (`Sources/VeyrandiUI/Destinations/TransactionsPanesView.swift`)

### VeyrandiUI: Window width

- Some layouts depend on the window width, not the page width. A visible sidebar makes a page narrower than its window, so a page cannot measure itself. (`Sources/VeyrandiUI/Shell/NativeWindowWidth.swift`)
