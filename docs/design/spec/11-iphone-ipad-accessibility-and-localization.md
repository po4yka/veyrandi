# 11. iPhone, iPad, accessibility, and localization

This file holds section 11 of the [Veyrandi design](../../../DESIGN.md) router.

| Surface | iPhone | iPad |
| --- | --- | --- |
| Navigation | Five native tabs at compact width; native sidebar at regular width on iOS 27+ | Sidebar, collapsing with available width |
| Dashboard | Primary blocks full width; compact tiles two in a row | Adaptive columns based on content and window width |
| Records | List and native detail navigation | Related list/detail panes when space permits |
| Entry/review | Native sheet or task destination | Native sheet or contained task surface with keyboard support |
| Reports | Progressive detail with a summary of the main figure and its caption | More simultaneous chart and source context |
| Customization | Visible edit controls and optional drag | Same commands, with pointer and keyboard equivalents |

The Mac app has its own layout and input rules in [section 17](17-mac.md); the
accessibility and localization rules below apply to it.

The iPad is an adaptive workspace, not a fixed enlarged phone canvas. Preserve
selection and drafts on resizing, rotation, keyboard appearance, and sidebar
collapse. Large text can reduce the number of dashboard columns.

iPhone Duo uses the same task owners and destination identities across its
displays. Follow the current size class, safe area, and system bar axis; do not
choose a layout by device name or hinge angle. Native bars can become vertical.
Keep localized action names available when their visible representation becomes
a symbol. Preserve unfinished entry, search, review, and hidden amounts while
opening, closing, rotating, or using another app beside Veyrandi. Standard native
containers handle reserved camera and fold regions before custom displacement.
Active search on Transactions and in Plans uses a native inline title at every
width. A large title scrolls with the results and stops cut under the status bar. The inline
title is also clear of the sidebar control at accessibility text sizes.
Entry Cancel and Save supply localized titles and system
symbols so the native bar can keep those commands available on either axis.

**Design defaults for iPad:** the thresholds are prototype values until a Simulator
check confirms them.

- Width classes: a window of about 700 pt or more is regular width, and a narrower
  window uses the iPhone layout. The sidebar is visible from about 1100 pt, an overlay
  between 700 and 1100 pt, and absent in compact width.
- Dashboard columns: no fixed count. The number of columns follows the window width.
  A column is at least 380 pt wide (456 pt at xxL), so a 13-inch iPad in landscape
  shows two columns, like an 11-inch iPad. When a column is so narrow that an amount
  wraps, the layout uses fewer columns.
- Dashboard order and tiles: the chart tiles (Week and Top spending) share one strip
  across the page, and the four fact blocks (Net worth, Liabilities, Assets, and the
  goal) are the rows of one card with the width of the page. A tile is at least 180 pt wide. The other blocks flow row by row in the
  Customize order, not down each column. At xxL a tile is at least 440 pt wide.
  Tiles then show two across on a 13-inch iPad and one column on an 11-inch iPad.
  xxL is not an accessibility size. This does not change the rule that accessibility
  text sizes use one column.
- Records: Transactions shows a list and a detail pane in regular width,
  and the detail pane opens on the newest record, not empty. A month without
  records has no detail pane: its page is one column of the readable width, and
  the two panes come back with the first record. Record panes stay for
  Transactions only. There, the context item and Add are at the top of the
  record pane, next to the actions of the record. When a page from the record
  shows in the pane, they go back to the list column. The account page is one column in each width: the balance with its
  level line, then the records. **Design default (2026-12-23):** this replaces the
  trailing balance-history column of the owner decision of 2026-10-15, because the
  line is now part of the hero.
- Planning, Capital, and Analytics: when two columns of the dashboard width
  fit, the content is two lists side by side. The first list holds the lead
  card and the work of the period; the second holds the other sections. In a
  narrower window and at accessibility text sizes, the content is one column
  of the readable width.
- Settings: in a regular-width window, the list of Settings is a sidebar and
  the page shows beside it. In a compact-width window, each page pushes.
- Sidebar at accessibility text sizes: the system sets the width of the
  sidebar. The names and Settings show no symbol and start at one edge. A name
  breaks between words, or at a hyphenation point of the app language with a
  hyphen, as in "Over-view". A part that does not fit becomes smaller, to 0.7
  of its size at most. VoiceOver reads the name with no hyphen.
- Readable width: a pushed page is one centred column of 720 pt. The Ask AI page is
  640 pt and a record form is 600 pt. A lead sentence stops at 720 pt.
- Sheets: a small sheet is a popover; entry and review use the large or form sheet size.
- Surfaces: [section 9](09-visual-system.md#surfaces-glass-and-light) (iPad) owns
  the light, the veil, and the glass of an iPad window.
- Keyboard: the menu bar offers Actions (Add ⌘N, Search ⌘F, Settings ⌘,, Back ⌘[) and
  Go to (the five destinations, ⌘1 to ⌘5). Every command also has a visible route.
  Holding Command shows an overlay of these commands in the same two groups, and a
  command that cannot run now is dimmed.

Accessibility is part of every screen contract:

- Dynamic Type through accessibility sizes; readable titles, wrapped labels,
  growing controls, reachable primary actions.
  **Design default:** a large title or a sheet title wraps between words and never
  inside a word. One word that does not fit shrinks to 0.7. At accessibility sizes,
  a figure that cannot wrap shrinks to fit its line; it never scrolls sideways
  (`fittedFigure()`). An amount of seven digits stays near the standard body size.
  The limit is a scale of 0.1, so that the largest exact amount also fits. Cash
  flow facts and goal tile text then take one line each. Check the sizes AX3 and
  AX5 in previews and on the Simulator.
  **Design defaults at accessibility sizes:** a row puts its trailing figure and its
  action under the text. A name or a label of a row wraps between words only: when
  its longest word does not fit, the text takes the largest smaller text size that
  fits (`LumenWords`). A date control stops at AX3, so that a full date fits the card.
  A sheet navigation bar keeps Cancel and Done on its first row and puts the title
  on a second row (`lumenSheetTitle`), which stops at AX3 and does not scroll.
  **Owner decision (2026-12-23):** at the other sizes, a sheet title that does not fit
  between the bar buttons also takes the second row. Toolbar and navigation bar items keep
  their size and use the Large Content Viewer. A segmented control becomes a
  vertical list (`lumenSegmentedPicker` in a form). A menu picker of a form shows its
  full value under its label (`LumenPicker`). A docked primary action stays on one line. Chart value callouts
  are about half the body size; axis ticks and the average capsule are left out.
  **Owner decision (2026-10-19):** in a compact-height Transactions window, a
  record may keep its type, exact amount and complete date on one baseline when
  all intrinsic text fits at the selected Dynamic Type size. Otherwise it uses
  the vertical layout. Regular-height windows keep the vertical layout. Preserve
  all components, notes and reading order; do not truncate or scale the text.
- Logical VoiceOver order: title and scope, result, chart summary, detail, actions.
  Focus enters tasks predictably and returns to the initiating control.
- Accessible chart values and relationships, a list/table equivalent, and a map
  equivalent. Drag, custom gestures, and color have usable alternatives.
- Contrast that meets the floors of section 9 in the affected themes, colors, and materials.
  Respect Reduce Motion, Reduce Transparency,
  Increase Contrast, and differentiation without color.
- Keyboard and pointer operation on iPad, visible focus, and standard editing
  behavior. No essential action depends on a touch-only gesture.
- Touch targets are at least 44 by 44 pt, also when the visible mark is smaller. The
  rows of a native menu are the exception: iOS sets their height (section 4,
  Customize).
- A chart that shows a series offers an Audio Graph and a list or table equivalent.
- Voice Control: every control has a visible label or a name that matches it, so a
  person can say what they see.
- Bold Text and Button Shapes: no text or control loses meaning, size, or contrast
  when either is on. An interactive text keeps a shape or an underline then.
- Dynamic Type limit: the 48 pt hero scales with the Large Title style to the largest
  accessibility size. The shrink floor of Number display (section 2) keeps it on one
  line. A figure that still does not fit moves to its own line.
- Localized dates, number separators, currency, plurals, reading direction, and
  calendar conventions. Preserve ISO currency meaning behind localized display.
  **Design default:** the app language sets the text. The region of the Language and
  region setting sets number formats, dates, and the calendar. The currency comes
  from the amount and never from the locale. Layouts allow Russian text up to 30%
  longer than the English text.

**Owner decision (2026-11-28):** each screen works in a right-to-left layout and
with long text before a language needs it. F-083 lists the languages of
the first release; a new language enters with its translation.

- Direction: use leading and trailing, never left and right. A symbol that points
  along the reading direction uses its `forward` or `backward` name, such as
  `chevron.forward`. SwiftUI mirrors layout, `.offset(x:)`, `.position`, a `Path`,
  a `Shape`, and a Swift Charts plot by itself. It does not mirror a `Canvas`, a
  `ChartProxy` position, or the coordinates of a gesture: those read
  `layoutDirection`, as `NativeOverviewRunway` does, or the drawing uses
  `flipsForRightToLeftLayoutDirection`. A layer that places views at physical
  points, such as a chart overlay with proxy positions or a crop frame on an
  image, sets `layoutDirection` to left to right. The digits of an amount, the
  light and its shaders, and a diagonal trend arrow such as `arrow.up.right` stay
  left to right.
- Mixed direction: a name, an amount, or a code goes into its sentence by
  interpolation in one catalog entry, so the system isolates its direction. Never
  join the parts of a sentence.
- Length: layouts allow text twice as long as the English text, the length of the
  Double-Length pseudolanguage.
- A language with a different script, such as Arabic, Hebrew, Japanese,
  Chinese, Thai, or Hindi, obeys these rules from its first release:
  - `VeyrandiTypography.tracking` gives 0 for that script. Tracking breaks the
    joined letters of Arabic and adds space between CJK characters.
  - Decide the digits of the Allo figures. Allo has no glyphs for Arabic-Indic or
    other native digits, and the system can format numbers with them.
    **Design default (2026-12-23):** figures keep the digits that the locale of
    the person gives, such as Arabic-Indic digits in `ar_SA` and `ar_EG`. The
    system font draws the glyphs that Allo does not have. The app does not force
    the digits 0-9. A view gives a number to `Text` with a format, because
    `String(_:)` and an interpolation in `verbatim:` text always write the digits
    0-9. The lint rule does not see the interpolation, so a review checks it. A
    calendar year uses the number format with no grouping separator.
  - Allo has no Hebrew letters. The system font draws them. Hebrew uses the
    digits 0-9 and the Gregorian calendar. An arrow that shows "from, then to"
    inside a sentence points left in a right-to-left language.
  - Each part that reads the language gets that language or a stated fallback: the
    capture parser, Vision text recognition, Speech, the language of AI answers,
    and the App Shortcuts phrases.
  - The catalog has each plural form of the language. Arabic has six: zero, one,
    two, few, many, and other. Hebrew has three: one, two, and other.

**Owner decision (2026-10-13):** contrast has numeric floors and a failing gate. This
replaces the contrast decision of 2026-10-06. Section 9 (Contrast floors and the
gate) is the one place that lists the floors, the pairs, and the surfaces. An
Increase Contrast value never has less contrast than its normal value, and each
custom color has its own Increase Contrast values. `--label3` is only for disabled or
decorative content and is exempt, as is a chart track against its surface. Both gate
commands of section 9 fail the check on a finding. Check normal and one larger text
size for layout changes. Select VoiceOver, contrast settings, input, and motion
checks when those behaviors change. Use the [accessibility skill](../../../.agents/skills/ios-accessibility/SKILL.md)
for the available checks, without an exhaustive combination matrix.
Menu actions have a reachable visible route; custom actions have meaningful labels.

## Checks

[Rules and their checks](../../rules.md) maps the rules of this document to these checks:
[`device-idiom`](../../rules.md#source-rules), [`minimum-scale-factor`](../../rules.md#source-rules), [`tap-gesture`](../../rules.md#source-rules), [`ad-hoc-formatter`](../../rules.md#source-rules), [`locale-digits`](../../rules.md#source-rules), [`locale-current`](../../rules.md#source-rules), [`directional-symbol`](../../rules.md#source-rules), [`catalog-russian`](../../rules.md#repository-rules).
The snapshot `ShellSnapshotTests.testShellPhoneRightToLeft` and the UI test
`ShellAccessibilityTests.testEveryRootPassesTheAuditRightToLeftWithDoubleLengthText`
check that each root mirrors and keeps its controls usable with text twice as long.
The audit leaves out `textClipped`, because the system tab bar truncates long labels.
Look for clipped text in the screen recording of the test result.
