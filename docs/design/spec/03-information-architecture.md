# 3. Information architecture

This file holds section 3 of the [Veyrandi design](../../../DESIGN.md) router.

| Destination | Primary job | Important content |
| --- | --- | --- |
| Overview / Обзор | Understand the current position and next action | Configurable dashboard, cash flow, accounts, upcoming payments, contexts, insights |
| Transactions / Операции | Inspect and correct recorded activity | History, search, filters, entry, details, source review |
| Planning / Планирование | Understand future payments and the money set aside | Budgets, subscriptions, recurring payments, goals, planned spending |
| Capital / Капитал | Understand assets and liabilities | Accounts, investments, asset values, debts, net worth |
| Analytics / Аналитика | Explain financial patterns | Reports, categories, cash flow, contexts, comparisons, optional AI dialogue |

The section names above are semantic labels; localize interface strings.
Actions such as Add, Search, and Ask AI are commands within those destinations.

**Owner decision (2026-12-16):** Planning first shows what needs attention: an
overspent budget, then the next payment. This replaces the rule that upcoming
payments come first.

**Design defaults for Planning:** with no overspent budget, the next payment is first.
The main budget, the other upcoming payments, the goals, and the active plans follow.
If no payment is planned, put goals, budgets and active plans before the week strip.
Keep its day selection and the link to the calendar. Group the links to planning tools.

On iPhone, use five native tabs at compact width. On iOS 27 and later, use the
native sidebar at regular width, including the inner display of iPhone Duo.
Preserve each section's navigation state when the available width changes.
On iPad, use a native sidebar with the same destinations. The current space stays
visible near the navigation title or sidebar header. Settings, appearance,
privacy, and membership controls remain accessible from a consistent account or
space menu.
Personal facts open only from Settings › Privacy, not from Analytics
(owner decision 2026-11-08).

The Mac app shows the same five destinations in the sidebar of its window
([section 17](17-mac.md#window)).

**Design default:** the iPad sidebar is an inset glass panel with 44 pt capsule rows.
Only the selected item takes the tint (the tab tint decision of section 9); the other
items stay monochrome. Its rows have no veil (section 9, iPad). When the sidebar is an overlay, as in portrait, a scrim dims
the content behind it, and a tap on the scrim closes the sidebar.

**Owner decision (2026-10-08):** the leading space avatar opens Settings on every
root. While spaces do not persist, the space menu lists the active space with a
checkmark and a Settings command. The app shows no space switching, New space,
Join, or disabled placeholder until a later change makes spaces persist.

**Owner decision (2026-11-23):** the avatar is the one place that shows the space.
No root shows the space name below the large title. With one space, the avatar
opens Settings. With more than one space, the avatar is the space menu: the list of
spaces with the selected one, and Settings. This replaces the decision of
2026-10-16, which put a space-name Menu in a scroll header below the large title.

**Owner decision (2026-11-23):** Overview, Transactions, and Analytics show a period
row directly below the large title, or below the example notice when the root shows
one. Capital and Planning have none. The row is text only:

- The selected period is the first word, in a heavier weight, on the leading edge
  of the title. The earlier periods follow it, from the newest to the oldest, and
  each is fainter the farther it is from the selected one.
- On Overview and Transactions a month reads as its full name. The selected month
  and each December show their year as a caption. An earlier month shows its net
  result in the reporting currency as a caption when that result is complete.
- A drag along the row selects the period that stops at the title edge. A tap on
  another period selects it. The selected period is a menu with the current period
  and, for months, each month by year. At accessibility text sizes show the
  selected period as one menu. Keep the adjustment actions and the full name.
- A full period name puts the month before the year. In Japanese, Korean, and
  Chinese it uses the system order, with the year first.
- The row draws no glow, gradient, or colored mark. The light behind the page is
  the one luminous element of a root.
- The collapsed navigation bar shows the selected period as its subtitle, only
  after the row leaves the content viewport completely. The avatar leaves the bar
  at the same time, so the inline title fits. When the word of Add leaves no room
  for the title and the period, Add shows its "+" symbol only. Active Transactions Search hides the
  row.

**Owner decision (2026-11-24):** these rules complete the row:

- Only the period names are fainter with distance. A result caption keeps the full
  secondary ink at every distance.
- The trailing edge of the row fades the text out. A mask that fades text at a
  scroll edge is allowed: it draws no color, so it is not a gradient.
- A period keeps one width in both states, so the row never moves when the
  selection changes. The gaps between the names can be slightly uneven.
- The current month, when it is not selected, shows its result to date with the
  words "in progress" after it. A month after today shows no result.

The owner accepted the row in SwiftUI prototype renders, with the period names in
the Title 2 style. That size is an exception to the system text styles of section 2
for this row only.

**Owner decision (2026-11-29):** a root header has no row that holds one control
only. The owner selected this header in a SwiftUI comparison on the Simulator:

- The display unit switch is at the trailing edge of the period row, on each root
  that shows the switch and a period row. The period row is directly below the
  title or the example notice; it fades before the switch. This replaces the place "above the period row"
  of 2026-11-27.
- A root with no visible period row, and each root at an accessibility text size,
  keeps the switch in a row of its own below the title.
- The switch is not in the large title row. That place was built and observed on
  iOS 27.0: assistive technology cannot reach a control there.
- **Owner decision (2026-12-24):** the example notice and its exit are the first
  row below the large title of each root, and a row of Settings below its head,
  which names the example book ([section 12](12-setup-spaces-and-privacy.md)).
  The notice is in the content and scrolls with it. Search hides it with the
  period row. The tab bar has no bottom accessory for it: there it covered the
  content of each root. The notice is one line. When the line is too long,
  the date moves below the name, in the same row; the date always shows. The text
  stops at the largest standard size. When the name and the exit do not fit, the
  notice is one control that opens the exit. This replaces the decision of 2026-12-21,
  which kept the notice on the Overview root only.
- **Owner decision (2026-12-24):** the example notice and the period row start on
  the edge of the large title, on each root and at each window width, also when
  the content below them is in a narrower column.

**Design default:** when spaces persist, a space screen uses the Personal
compositions over the records of that space. It shows only the blocks that its
records can fill, and it never shows Personal data. A record of a shared space names
who added it. Customize applies to Personal until a layout persists per space.

**Design default:** Settings uses one native full-screen cover with its own
navigation on iPhone and iPad (owner decision, 2026-10-29). In a regular-width
window the cover is a split view: the Settings list is the sidebar and the
chosen page shows beside it (UX audit of 2026-12-16, IP-08). In a compact-width
window it is one stack. Connection pages stay in that navigation; Back
returns to the previous Settings level. Close returns to the invoking root and
control.

**Design default:** expose a labeled Add action in the native toolbar. Contextual
Add actions prefill the current account, event, or space visibly. A shortcut
gesture can supplement the visible action. Reports keep their selected scope
when opening and returning from source records.

### Navigation contract

**Design default:** each screen, sheet, and cover answers three questions: what opens
it, can the person come back to it, and what Back, Close, or the edge swipe does.
The spec requirement of the screen gives the answers.

- **Presentation.** A deeper level of the same task is a push. A short task or a
  choice is a sheet with Cancel and a confirm action. A separate task with its own
  levels is a full-screen cover with its own stack, as Settings is. A destructive
  choice is a confirmation dialog. Item commands are a context menu. Share, files,
  and photos use the system controllers. A sheet that gets a second level becomes a
  pushed page in that sheet's stack or a cover.
- **Back undoes navigation, not data.** Back never deletes a saved record, and it
  never returns to a step that a completed action closed. After a one-way step,
  such as the first saved account, a completed import, an applied AI package, or a
  completed key recovery, the stack drops the earlier steps.
- **Back is blocked in two cases only:** a write that cannot be undone is running,
  with visible progress; or a sheet holds unsaved input, and the person confirms
  Discard. A temporary state, such as selection, active search, or an open menu,
  takes the first Back. The edge swipe works wherever Back works.
- **Keep the person's place.** An action that needs an unlock or a setup step
  returns to that action after the step and completes it there. Close of a sheet or
  cover returns to the control that opened it.

### System surfaces

**Owner decision (2026-10-05):** Veyrandi plans these system surfaces. Widgets
appear on the Home Screen and Lock Screen. The app icon offers quick actions and
alternate icons. App Intents serve Shortcuts and Siri. An app lock keeps the
requested destination.
Each surface uses the visual language, privacy rules, and hidden mode of the app.
Section 16 defines the widget set.
The [widgets](../../features/experience/f-084-home-lock-widgets.md),
[system entry and search](../../features/experience/f-085-system-entry-search.md),
[shortcut actions](../../features/records/f-021-shortcuts-entry-actions.md),
[appearance](../../features/experience/f-080-appearance-options.md), and
[private display](../../features/experience/f-077-private-display-lock.md) features
own the scope. Each surface needs its own specification before implementation.

**Owner decision (2026-12-16):** the system search of iPhone and iPad can find the names of
accounts and goals. The switch is off by default, and a result never shows an amount.
**Design defaults:** the app removes the names from the system index when the person
turns the switch off, deletes the account or the goal, or deletes the book. The other
names and texts of the book, such as payees, notes, and categories, do not go into the
system index.

**Owner decision (2026-10-05):** the app icon is designed monochrome-first for the
default, dark, clear, and tinted appearances. The icon artwork does not use the
color tokens of section 9, and a palette change does not change the icon. The
decision of 2026-12-05 below replaces the rule of this date that the first release
has one app icon.

**Owner decision (2026-12-04):** the subject of the app icon artwork is free. The
icon can be an abstract mark, an object, a character, or a combination of
elements. The monochrome-first design of the decision of 2026-10-05 stays in
force, with its own artwork palette.

**Owner decision (2026-12-23):** the primary app icon of the iPhone, iPad, and Mac
apps is a round coin with no sign behind three clear glass bars
(`App/VeyrandiCoinBars.icon`). It is the icon of a new installation. It replaces
the glass coin with the dollar sign, the selection of 2026-12-05. The bars refract
the coin, and each bar shows the same slice of it. The mark is blue on the light
system field and near white on the dark one.

**Owner decision (2026-12-26):** a build that is not a release has its own version
of the primary icon, so that the owner can tell the installed builds apart. A Debug
build has white outlines on blue graph paper. A beta build has orange paper and the
badge BETA, and a release candidate has violet paper and the badge RC. The contract
[application-icon](../../specs/application-icon.md) owns the behavior, and the
[icon pipeline](../app-icon/pipeline.md#build-variants-of-the-primary-icon) owns the
steps to draw them.

**Owner decision (2026-12-05):** the person can select another app icon on iPhone
and iPad. The glass coin with the dollar sign and the same coin with no sign are no
longer in the app (owner decision, 2026-12-23), so the spindle is the only other icon.
The App icon group of Appearance settings lists each icon with a preview and a
name, and marks the icon that the system shows. The system holds the selection and shows its own alert
after a change. The previews are exports of the icon documents in
`Sources/VeyrandiUI/Resources/AppIcons.xcassets`; export them again when an
artwork changes. The Mac app has the primary icon only, because macOS has no
alternate icon of an installed app. The check
[`app-icon-set`](../../rules.md#repository-rules) keeps the build setting and the
list of icons in the code equal.

**Owner decision (2026-12-06):** the iPhone and iPad app also offers
the spindle (`App/VeyrandiSpindle.icon`): a short bundle of about ten fine
threads that spreads in the middle and gathers again, on the system field, with
violet outer threads, azure inner threads, and three lit threads that end in a
small teal head. It has no glass body and no other element. The App icon group
lists it after the primary icon. The owner answered, about slate ink or
aurora colours: "Можно использовать разные варианты". About mint and green at the
lit end of a thread (the question was whether the removal of mint and green
applies to the lit end): "нет, для конца нити разрешено".
