# 17. Mac

This file holds section 17 of the [Veyrandi design](../../../DESIGN.md) router.

**Owner decision (2026-12-14):** the Mac app has its own interface. It does not show the screens of the iPhone and iPad app in a window. Its windows, navigation, forms, and commands follow the conventions of macOS, because a person expects different behavior from a Mac app and from an iPhone app. The two apps have one look and feel: a person who knows one app recognizes the other.

This section owns the rules that are different on the Mac. Each rule of sections 1 to 16 that this section does not replace stays in force on the Mac. A value marked **Design default** is a starting value for the SwiftUI prototype of the [stage boundary](#stage-boundary); the owner has not selected it.

## One look and feel

The Mac app takes these parts from the iPhone and iPad app and does not change them. Each part keeps its one home; this table only links to it.

| Part | Home | On the Mac |
| --- | --- | --- |
| Destinations | [Section 3](03-information-architecture.md) | The same five destinations, with the same names, order, and symbols |
| Palette, tint, and category colors | [Section 9](09-visual-system.md#palette-and-appearance), `color-tokens.json` | The same tokens and the same four palettes. Neutral first stays in force. The contrast floors and the gate apply |
| Display typeface | [Section 2](02-native-foundation-and-identity.md) | Geist for hero figures and summary sentences. The system font for all other content |
| Number display | [Section 2](02-native-foundation-and-identity.md#number-display) | The same figure: the sign, the minor units, "≈", the ISO code rule, no abbreviation, aligned digits |
| Icons | [Section 2](02-native-foundation-and-identity.md#icon-roles) | SF Symbols for navigation and actions. Lucide for categories and contexts |
| Chart language | [Section 5](05-cash-flow-and-chart-language.md) | The same marks, colors, and state words. Only the selection input is different (see [Pointer and keyboard](#pointer-and-keyboard)) |
| Summary sentence and block content | [Section 4](04-modular-dashboard.md) | At most one summary sentence card on a page. One question in each block |
| Three surface layers | [Section 9](09-visual-system.md#surfaces-glass-and-light) | The light, the veil, and Liquid Glass (see [Surfaces](#surfaces)) |
| Motion | [Section 10](10-motion-and-feedback.md) | Soft and spring-like, with the same tokens and the same frequency gate. The Mac app has no haptics |
| Copy | [Section 1](../../../DESIGN.md#simplicity-standard), [section 2](02-native-foundation-and-identity.md) | The same tone, the same screen text test, and the same names for the same things in English and Russian |
| Hidden amounts and the cover | [Section 12](12-setup-spaces-and-privacy.md) | Hide amounts applies to each window. The cover of the book stays as [F-087](../../features/experience/f-087-mac-companion.md) defines it |
| States | [Section 13](13-state-and-recovery-design.md) | The same state words and the same recovery paths |

A shared element has one implementation that both apps use: the amount text, a chart mark, a category mark, a color, a font. The Mac app does not draw its own copy of one of them.

## What is different

| Topic | iPhone and iPad | Mac |
| --- | --- | --- |
| Container | Tabs, or a sidebar at regular width | A window with a sidebar, a content area, and an inspector |
| Depth | A push in the stack of a destination | A selection in the sidebar or in the content area. The detail of the selection shows in the inspector. No page is more than one level below a sidebar item |
| Records | A list with a detail page or a detail pane | A table with columns, sorting, and a selection of more than one record |
| Entry and editing | A sheet with the input-method chooser | A form in the inspector. The other input methods are commands |
| Commands | The toolbar, the More menu, and context menus | The menu bar holds each command. The toolbar and the context menus repeat the frequent ones |
| Undo | A glass banner with Undo | Edit › Undo and Edit › Redo |
| Settings | A full-screen cover | The Settings window of the app |
| Search | An action of Transactions | A search field in the toolbar |
| Period | The period row below the large title | A period control in the toolbar |
| Space | The avatar | The header of the sidebar |
| Windows | One scene on iPhone; scenes on iPad | Several windows. Each window has its own selection and its own draft |
| Capture | Camera, photo, voice, text, file | File, drag and drop, paste, and a device of the person through Continuity Camera |
| Text size | Dynamic Type | The text size setting of macOS |
| Control size | 44 pt touch targets | The standard control sizes of macOS |

## Window

**Design default:** a book window has three columns.

- **Sidebar.** Its header shows the current space; with more than one space it is the space menu. The five destinations follow, in the order of section 3. A destination that has parts shows them below its name: Planning shows Budgets, Subscriptions, Recurring payments, Goals, and Plans; Capital shows Accounts, Investments, Debts, and Property. A separate group below the destinations holds Review, with the count of the proposals that wait for the person. The sidebar is system glass and its rows have no veil, as on iPad.
- **Content area.** It shows the page of the selected sidebar item. Overview and the first page of Planning, Capital, and Analytics are pages of blocks. Transactions and each list of items is a table.
- **Inspector.** It shows the detail of the selected record or item, and the entry form. The person opens and closes it. When nothing is selected it shows nothing, and no placeholder sentence.

Each window keeps its own sidebar selection, table selection, sort order, search, period, and draft. The windows of a book show the same accepted data. A window restores its selection, its period, and its column layout after the app starts again. An unsaved draft stays with its window as on iPhone.

**Design default:** a double-click on a record or an account opens it in a window of its own. That window shows the detail that the inspector shows.

**Design default:** the toolbar holds Add, the period control, the search field, Hide amounts, the sync state, and the inspector switch. The person can change the toolbar with the system command.

## Pages of blocks

Overview on the Mac is the same dashboard as on iPad: the lead with the hero figure and the summary sentence, the compact tiles, and the blocks in the Customize order. The column rules of [section 11](11-iphone-ipad-accessibility-and-localization.md) for an iPad window apply to the content area: the number of columns follows the width, and a block takes its size from its content.

A page of blocks keeps the readable width of section 11 for one column of text. A wider content area adds columns; it does not make a block or a line of text wider than its readable width.

## Tables

**Design default:** the Transactions table has these columns: date, payee or note, category, account, and amount. The amount column aligns its digits at the trailing edge. The person can sort by each column, hide a column, and change the column order. The category cell shows the Lucide icon, the category color, and the name; the color is never the only cue.

- Records are in groups by day, as on iPhone. A group header shows the day and its total.
- A selection can hold more than one record. The commands for a selection are Change category, Change account, Move to Trash, and Export. Each asks for a confirmation when section 6 asks for one.
- The day line of the Transactions root shows above the table and selects a day, as on iPhone.
- A row shows a split payment as one record with its complete amount in each original currency.
- Hidden mode masks each amount cell and each total. A sort by amount is not available in hidden mode, because the order shows the size of the amounts.

A list of items of Planning or Capital, such as budgets or accounts, is a table with the columns that its items have. It follows the same selection and inspector rules.

## Entry and editing

**Design default:** Add opens the entry form in the inspector of the active window, with the cursor in the amount field. It does not open a sheet over the window. The form is the full form of [section 6](06-entry-editing-and-review.md): the type (Expense, Income, Transfer, Refund), the amount with its currency, the account, the category, the date, the payee or payer, and the optional details. The entry mode setting of iPhone does not apply on the Mac.

- Keyboard: Tab moves between the fields in their order. Return saves. Command-Return saves and starts the next record of the same type. Escape cancels.
- Cancel with typed input asks Keep editing or Discard, as section 6 requires. A change of the sidebar selection or of the table selection does not discard a draft: the draft stays in the inspector until the person saves or cancels it.
- Validation shows in the helper line of the field, without a shake and without an alert.
- A selected record shows its detail in the inspector. Edit changes that detail into the form in the same place.
- The other input methods are commands in File › Import and in the Add menu of the toolbar: a bank file, a receipt or a photo from a file, and a device of the person through Continuity Camera. Voice entry shows only where the Mac can run it. A file that the person drops on the window opens the same review as its command. Nothing saves before the person confirms the review.

## Commands

Each command of the app is in the menu bar. A command that cannot run now is dimmed and stays in its place. A context menu holds only commands that the menu bar also holds.

**Design default:** these shortcuts are prototype values. The first group is equal to the iPad commands of section 11.

| Menu | Command | Shortcut |
| --- | --- | --- |
| File | New Record | ⌘N |
| File | New Window | ⌥⌘N |
| File | Import a bank file | ⇧⌘I |
| File | Export | ⇧⌘E |
| Edit | Undo, Redo | ⌘Z, ⇧⌘Z |
| Edit | Find | ⌘F |
| Edit | Move to Trash | ⌘⌫ |
| View | Go to a destination | ⌘1 to ⌘5; Review ⌘6 |
| View | Previous period, Next period | ⌘[, ⌘] |
| View | Show or hide the inspector | ⌥⌘I |
| View | Hide amounts, Show amounts | ⇧⌘A |
| View | Hide book | ⇧⌘L |
| Veyrandi | Settings | ⌘, |

New Record on ⌘N replaces the current New Window on ⌘N and New expense on ⇧⌘N of the development app, so that one shortcut adds a record on iPad and on the Mac.

Undo reverses the last change that the person made to a record in this window: an add, an edit, or a move to Trash. It uses the same recovery that the undo banner of iPhone uses, so a record that leaves the book goes to Trash and keeps its 30 days.

## Pointer and keyboard

- A pointer over a chart shows the value of the mark under it, in the place where a touch selection shows it on iPhone. A click keeps the selection.
- A row, a tile, and a toolbar item show the system hover state. A custom element shows no hover effect of its own invention.
- Each action has a keyboard route: the full keyboard access of macOS reaches each control, and the focus ring is the system ring.
- A drag of a record onto a category or an account in the sidebar is not part of this stage.

## Surfaces

The three layers of [section 9](09-visual-system.md#surfaces-glass-and-light) apply, with the iPad rules for a window.

- **Light.** A window has one light behind its content area and its inspector. It does not break between the columns. Overview uses the mood of the month; each other page uses the neutral mood. The light optics of the Lumen foundation, with their responses to a tilt and to a touch, are not on the Mac.
- **Veil.** A card, a grouped block, and a form section have the veil with the lit edge. **Design default:** a table is one veil section that fills the content area inside the page margin, and its rows have no surface of their own.
- **Glass.** The toolbar, the sidebar, and the inspector edge are system glass. The Mac app adds no glass of its own to a content surface, and no glass on glass.
- **Lumen metrics.** The card radius, the row radius, the card padding, and the card gap of the [Lumen foundation](../overview-visual-foundation.md) apply to a card. **Design default:** the page margin is 20 pt, as on iPhone.
- **Accessibility settings.** With Reduce Transparency or Increase Contrast the veil is the opaque card color. With Reduce Motion the light does not move.
- **One source.** The Mac app draws the light and the veil with the same design system code as the iPhone app. A Mac view sets no opacity, material, blur, or gradient of its own for a surface.

## Typography

The display styles of section 2 apply without a change. For system text the Mac app uses the same two weights and the same two text colors.

**Design default:** the Mac app uses the semantic text styles at the sizes that macOS gives them. Body is the style of table rows, form values, and controls. Subheadline is the style of secondary lines and metadata. A hero figure keeps the Geist display styles and their shrink floor.

## Settings

The Settings window has one pane for each scope of [section 12](12-setup-spaces-and-privacy.md), in the same order and with the same row names: the spaces of this Mac, This space, You in this space, You across all spaces, and Help. Sync and backup, and Agent access, are panes of this window; the toolbar of a book window shows only the sync state and opens the pane.

A row of iPhone Settings that the Mac cannot run does not show: the app icon choice, haptics, the tilt and touch effects switch, and the entry mode.

## Accessibility and localization

[Section 11](11-iphone-ipad-accessibility-and-localization.md) applies: VoiceOver order, chart values with a table equivalent, the contrast floors, differentiation without color, right-to-left layout, and text twice as long as the English text. A table is already the table equivalent of a list. The Mac app has English and Russian text for each string.

## System surfaces

**Design default:** the Mac app plans a menu bar summary, widgets, and Spotlight entries after its windows are complete. Each one needs its own specification, as section 3 requires. The Mac app has no Live Activity and one app icon.

## Stage boundary

- **Built (F-087):** a sidebar with Overview, Journal, and Review; the balance of one account; an expense form; the review of agent proposals and of a history import; the sync panel, the agent access panel, and the cover of the book. These screens use the standard controls of macOS and none of the shared visual elements.
- **Not built:** each other rule of this section.
- **Order of the work:**
  1. A SwiftUI prototype of the book window with synthetic data, in two or three variants, for the open points below. The owner selects a variant.
  2. The shared visual elements and the shared book session, in a module that both apps use.
  3. The window, the menu bar, the Settings window, and Undo.
  4. Transactions, with entry and editing.
  5. Overview.
  6. Planning, Capital, and Analytics, one destination at a time.
  7. Capture from files, then the system surfaces.

The OpenSpec change `add-native-mac-interface` holds the requirements and the tasks.

### Open points

The prototype of step 1 answers these points. Until then the design defaults above apply.

- The place of the entry form: the inspector, a sheet of the window, or a new row in the table.
- The surface of a table: one veil section, or the system table background with no veil.
- The parts of Planning and Capital in the sidebar, or only the five destinations.
- The text styles of rows and secondary lines at the macOS sizes.
- The shortcuts of the Commands table.
- Which catalog features the Mac app does not need. The candidates are the life tools, the shopping lists, and the purchase decisions.

## Checks

[Rules and their checks](../../rules.md) maps the rules of this document to these checks: [`mac-ui-import`](../../rules.md#source-rules).
