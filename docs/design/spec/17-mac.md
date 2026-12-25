# 17. Mac

This file holds section 17 of the [Veyrandi design](../../../DESIGN.md) router.

**Owner decision (2026-12-14):** the Mac app has its own interface. It does not show the screens of the iPhone and iPad app in a window. Its windows, navigation, forms, and commands follow the conventions of macOS, because a person expects different behavior from a Mac app and from an iPhone app. The two apps have one look and feel: a person who knows one app recognizes the other.

This section owns only the rules that are different on the Mac. Each rule of sections 1 to 16 and of the Lumen foundation that this section does not replace stays in force on the Mac, and this section does not repeat it. A value marked **Design default** is a starting value for the SwiftUI prototype of the [stage boundary](#stage-boundary); the owner has not selected it.

## One look and feel

The Mac app takes these parts from the iPhone and iPad app and does not change them. Each part keeps its one home.

| Part | Home |
| --- | --- |
| Destinations: names, order, symbols | [Section 3](03-information-architecture.md) |
| Palette, tint, category colors, contrast floors | [Section 9](09-visual-system.md#palette-and-appearance), `color-tokens.json` |
| Typefaces, text roles, fixed names, sentence case, copy tone | [Section 2](02-native-foundation-and-identity.md), [Lumen foundation](../overview-visual-foundation.md#typography) |
| Number display | [Section 2](02-native-foundation-and-identity.md#number-display) |
| Icon roles | [Section 2](02-native-foundation-and-identity.md#icon-roles) |
| Summary sentence and block content | [Section 4](04-modular-dashboard.md) |
| Chart language | [Section 5](05-cash-flow-and-chart-language.md) |
| Entry fields, record types, and review | [Section 6](06-entry-editing-and-review.md) |
| The page, the card, Liquid Glass, the accessibility settings of the layers | [Section 9](09-visual-system.md#surfaces-glass-and-light), [Lumen foundation](../overview-visual-foundation.md) |
| Motion tokens and the frequency gate | [Section 10](10-motion-and-feedback.md) |
| Accessibility and localization | [Section 11](11-iphone-ipad-accessibility-and-localization.md) |
| Settings scopes, hidden amounts | [Section 12](12-setup-spaces-and-privacy.md) |
| States and recovery | [Section 13](13-state-and-recovery-design.md) |

- A shared element has one implementation that both apps use: the amount text, a chart mark, a category mark, a color, a font, the page color, and the card with its edge line. The Mac app does not draw its own copy of one of them.
- The same thing has the same English name and the same Russian name in both apps. A command that iPad names Add, Search, or Settings has that name on the Mac. A menu item that macOS supplies, such as New Window or Undo, keeps the name and the case of the system.
- **Owner decision (2026-12-21):** a page of the Mac app is the neutral page with no light, and it shows no mood. The state of a page is in its figure and its chart.

## What is different

| Topic | iPhone and iPad | Mac |
| --- | --- | --- |
| Container | Tabs, or a sidebar at regular width | A window with a sidebar, a content area, and an inspector |
| Depth | A push in the stack of a destination | A selection in the sidebar or in the content area. The detail of the selection shows in the inspector |
| Records | A list with a detail page or a detail pane | A table with columns, sorting, and a selection of more than one record |
| Entry and editing | A sheet with the entry form | A form in the inspector of the book window |
| Commands | The toolbar, the More menu, and context menus | The menu bar holds each command. The toolbar and the context menus repeat the frequent ones |
| Undo | A glass banner with Undo | Edit › Undo and Edit › Redo |
| Settings | A full-screen cover | The Settings window of the app |
| Search | An action of Transactions | A search field in the toolbar |
| Period | The period row below the large title | A period control in the toolbar |
| Space | The avatar | The header of the sidebar |
| Windows | One scene on iPhone; scenes on iPad | Several windows. Each window has its own selection and its own draft |
| Light optics | A tilt and a touch change the light on the Overview root | None. The Mac app has no light |
| Haptics | [Section 10](10-motion-and-feedback.md#haptics) | None |
| Text size | Dynamic Type | The text size setting of macOS |
| Control size | 44 pt touch targets | The standard control sizes of macOS |

## Window

**Design default:** a book window has three columns.

- **Sidebar.** Its header shows the current space; with more than one space it is the space menu. The destinations follow in the order of section 3. The sidebar shows a destination only when the Mac app has its page. **Owner decision (2026-12-15):** the sidebar shows the destinations only, and no parts of a destination. A separate group below the destinations holds Review, with the count of the proposals that wait for the person. Review keeps the proposal queue and the entry to history import that [F-087](../../features/experience/f-087-mac-companion.md) has. The sidebar is system glass and its rows have no veil, as on iPad.
- **Content area.** It shows the page of the selected sidebar item: a page of blocks, or a table.
- **Inspector.** It shows the detail of the one selected record or item. The person opens and closes it. **Owner decision (2026-12-16):** the inspector closes when nothing is selected, and the window keeps its width. This replaces the open, empty inspector. **Design defaults:** the content area takes the free width. The next selection opens the inspector again, unless the person closed it. The inspector stays open while it holds the entry form of Add or an edit.

**Owner decision (2026-12-16):** Planning is one page with sections. The three planning menus of the Mac app (Spending plans, Purchase decisions, and Life tools) become sections of that page and open no window or sheet of their own. Life tools are in the first version (owner decision 2026-12-21). The order of the page follows [section 3](03-information-architecture.md).

Each window keeps its own sidebar selection, table selection, sort order, search, period, and draft. The windows of a book show the same accepted data. A window restores its sidebar selection, its period, and its column layout after the app starts again.

**Design default:** the toolbar holds Add, the period control, the search field, Hide amounts, the sync state, and the inspector switch. The person can change the toolbar with the system command.

A page of blocks follows the column rules and the readable width that section 11 gives an iPad window. A wider content area adds columns; it does not make a block or a line of text wider than its readable width.

## Tables

**Owner decision (2026-12-15):** the Transactions table has these columns: the record (the payee or the note, with the category in its second line), the account, the date, and the amount. The amount column aligns its digits at the trailing edge. The person can sort by a column, hide a column, and change the column order.

- With the sort by date, records are in groups by day, and a group header shows the day and its total. The table then has no date column. A button in the table header, after the title of the record column, shows the order of the days (Newest first or Oldest first) and changes it; it stays in place while the rows scroll. With a sort by another column, the table is one list with no groups, the date column shows, and the button does not. A click on the date column header brings back the groups, with the newest day first.
- A selection can hold more than one record. The commands for a selection are the batch commands of iPhone Transactions (change the selected records, move them to Trash, export them), and each shows the review that it shows on iPhone.
- The day line of the Transactions root shows above the table and selects a day, as on iPhone.
- In hidden mode the amount column offers no sort, because the order shows the size of the amounts.

## Entry and editing

Add opens the entry form in the active window, with the cursor in the amount field. **Owner decision (2026-12-15):** the form is in the inspector. The form has the fields, the record types, and the default account rule of section 6. It shows all fields of the record type.

- Keyboard: Tab moves between the fields in their order. Return saves. Command-Return saves and starts the next record of the same type. Escape cancels, with the Keep editing or Discard question of section 6 when the form has typed input.
- A change of the sidebar selection or of the table selection does not discard a draft.
- A selected record shows its detail in the inspector. Edit changes that detail into the form in the same place.

## Commands

Each command of the app is in the menu bar. A command that cannot run now is dimmed and stays in its place. A context menu holds only commands that the menu bar also holds. In a space that the person cannot change, each command that changes the book is dimmed.

These shortcuts are equal to the iPad commands of section 11:

| Command | Shortcut |
| --- | --- |
| Add | ⌘N |
| Search | ⌘F |
| Settings | ⌘, |
| Go to a destination | ⌘1 to ⌘5, in the order of section 3 |

The iPad command Back (⌘[) has no Mac equivalent, because a Mac window has no stack. The Mac app gives ⌘[ to no other command.

**Design default:** these shortcuts are prototype values.

| Command | Shortcut |
| --- | --- |
| New Window (system item) | ⌥⌘N |
| Undo, Redo (system items) | ⌘Z, ⇧⌘Z |
| Move to Trash | ⌘⌫ |
| Go to Review | ⌘6 |
| Show or hide the inspector | ⌥⌘I |
| Hide amounts, Show amounts | ⇧⌘A |
| Hide book | ⇧⌘L |
| Import a bank file | ⇧⌘I |
| Export records | ⇧⌘E |
| Add from any app (global) | ⌃⌥⌘N. The person records another shortcut or removes it in Settings |

Add on ⌘N replaces the current New Window on ⌘N and New expense on ⇧⌘N of the development app, so that one shortcut adds a record on iPad and on the Mac.

**Design default:** Undo reverses the last change that the person made to records in this window. For an add, an edit, and a move to Trash it is the reversal of the undo banner of iPhone. Undo of an add moves the new record to Trash. A command for a selection is one step. When a record of the step changed after the step, in another window, through sync, or through an agent, Undo changes nothing and says so.

## Pointer and keyboard

- A pointer over a chart mark shows the value of that mark, in the place where a touch selection shows it on iPhone. A click keeps the selection.
- A row, a tile, and a toolbar item show the system hover state. A custom element has no hover effect of its own.
- Each action has a keyboard route: the full keyboard access of macOS reaches each control, and the focus ring is the system ring.

## Surfaces

The layers of section 9 apply, with its iPad rules for a window: one neutral page that does not break between the columns, system glass for the sidebar, and the opaque card for the content. The Mac app shows no light: it has no hero zone with the light of the Overview root (owner decision 2026-12-21, which replaces the light and the veil of the Mac app).

- The inspector is content: it has card sections and no glass of its own.
- **Owner decision (2026-12-15):** a table is one card section that fills the content area inside the page margin, and its rows have no surface of their own.
- The Mac app draws the page and the card with the color tokens and the edge line that the iPhone app uses. A Mac view sets no opacity, material, blur, or gradient of its own for a surface.

## Typography

The typefaces, the text roles, and the Lumen values of section 2 and of the Lumen foundation apply. Allo figures keep their sizes.

**Owner decision (2026-12-15):** system text uses the semantic text styles at the sizes that macOS gives them. A row title and the row figure use Body. The account and the date of a row and a day header use Subheadline. The second line of a row uses Footnote.

## Settings

**Owner decision (2026-12-25):** the Settings window has native tabs: General, Space, Currencies, Notifications, iCloud sync, Backup, and Connections. Each tab is a page of its own, with no Done, Close, or back button. The rows keep the names of section 12, and the Settings window uses "space" for the space, as iPhone does. General holds Hide amounts, the menu bar summary, Add from any app, the widget switch, the life-time estimate, and appearance and language. Space holds the space choice, New space, Rename space, the default account, and Templates and categories. Backup holds backup and export, and restore. Connections holds Spotlight, Shortcuts, and Agent access. The toolbar of a book window shows the sync state and opens the iCloud sync tab, whose first row is the sync status.

A row of iPhone Settings that the Mac cannot apply does not show: the app icon choice, haptics, and the tilt and touch effects switch.

Hide amounts and the cover of the book are two controls. Hide amounts masks the amounts in each window and starts as shown at each launch. iPhone and iPad keep the flag after a relaunch (owner decision 2026-12-17, section 12); the Mac app does not follow that rule yet. The cover of the book covers each window that shows data of the book, and it opens with the owner check of F-087.

**Owner decision (2026-12-16):** the book stays open when another app is active, so the person can compare it with a bank page or a receipt. The cover closes the book in three cases only: the person selects Hide book, the screen locks, or the Mac is idle for 15 minutes. This replaces the cover at each change to another app. **Design default:** the inactive-scene cover of section 12 does not apply to the Mac.

## Stage boundary

- **Built (F-087)**. The five destinations and Review share one book. Each window has a record inspector, a transaction table, a search field, and selection commands. Overview and Analytics show financial reports. Overview can also show a work comparison and the personal life-time range. The range has a median marker and a text equivalent. The optional menu bar summary uses the Overview figures and privacy controls, and holds Add. A global shortcut opens Add from any app. A receipt dropped on a book window goes to the review at once. Desktop widgets use the system sizes of section 16 and the current book. The person turns them on in Settings. Shortcuts and Spotlight have separate switches. A shortcut opens a draft in the key book window. Spotlight lists only the five main sections. Bank import opens a review in the book window. Receipt images, documents and text open a review sheet with the source next to editable candidates. Ask AI in Analytics uses a split sheet for scope and conversation. The Spending plans and Life tools sheets each have a search field, a table and a detail pane. Life tools uses a segmented control for lists, weekends, jobs, habits and items. The [backlog](../../backlog.md#build-the-owner-decisions-of-2026-12-16) holds the change of these sheets to sections of the Planning page (owner decision 2026-12-16). Planning and Capital support the workflows in [F-087](../../features/experience/f-087-mac-companion.md). Settings includes currencies, the default account, spaces, sync, backup, export, restore and agent access.
- **Prototype (Debug builds only):** the book window of step 1 with synthetic data, in `Mac/Prototype`. The launch argument `-show-book-window-prototype` opens it in place of the app. It is the reference for steps 3 and 4, and it reads and changes no book.
- **Open work**. The [backlog](../../backlog.md) lists the remaining workflows and acceptance checks. A destination can have a page while some of its iPhone tools are still in development.
- **Order of the work:**
  1. Done: a SwiftUI prototype of the book window with synthetic data. The owner selected the variant "table on the veil" (2026-12-15).
  2. The shared visual elements and the shared book session, in a module that both apps use.
  3. The window, the menu bar, the Settings window, and Undo.
  4. Transactions, with entry and editing. It replaces Journal.
  5. Overview.
  6. Planning, Capital, and Analytics, one destination at a time.
  7. Capture from files and devices, then the system surfaces (a menu bar summary, widgets, Spotlight).

The [screen comparison](../../features/experience/f-087-mac-companion.md#screen-comparison) maps each destination to its desktop controls. The [Mac interface spec](../../specs/mac-interface.md) holds the implemented requirements. The [backlog](../../backlog.md) tracks open requirements and checks for each step.

### Open points

The prototype of step 1 answered the place of the entry form, the surface of a table, the parts of the sidebar, and the text styles of a row; the sections above hold the answers. The prototype has only the Add shortcut, so the shortcuts stay open. Until an answer, the design defaults above apply.

- The shortcuts of the second Commands table, and a shortcut for the previous and the next period.
- A window of its own for one record or one account.
- Which catalog features the Mac app does not need. The Mac includes purchase checks, waiting lists and reviews.

## Checks

[Rules and their checks](../../rules.md) maps the rules of this document to these checks: [`mac-ui-import`](../../rules.md#source-rules).
