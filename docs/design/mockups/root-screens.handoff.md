# Root-screen mockup handoff

## Artifact and question

[root-screens.html](root-screens.html) is an offline iPhone design prototype.
It supports review of the five root screens and bounded actions from those screens.
The P1 repair changes URL handling, actual-record fixtures, and review routes.
The P2 repair keeps view scroll state, corrects income styling, and makes
review status explicit.
The design P1 repair makes the budget inclusion rule and source records explicit
and shows income magnitude with exact week selection and a list equivalent.
The design P2 repair adds dated history, complete chart lists, two content widths,
Russian application copy, distinct record and report tasks, and review scenarios.
The card system integration of 2026-10-07 adds the subscription, account, category,
trip, and insight pages, the AI change preview sheet, the report filter bar, the entry
context chip, and the Balance and Request status cards of a shared trip.
Harbor and restrained sticker chips were accepted on 2026-10-08; the 48 pt lead
hero was accepted on 2026-10-07. Ink remains a proposal in DESIGN.md.

## Sources

- [DESIGN.md](../../../DESIGN.md), sections 3–5, 10–13.
- [Product decisions](../../product-decisions.md), [domain model](../../domain-model.md),
  and [data model](../../data-model.md).
- [Private display](../../features/experience/f-077-private-display-lock.md).
- [Development workflow specification](../../../openspec/specs/development-workflow/spec.md):
  exact financial presentation, hidden values, and native handoff.
- [P1 repair change](../../../openspec/changes/fix-root-mockup-p1/proposal.md)
  and its [evidence](../../../openspec/changes/fix-root-mockup-p1/evidence.md).
- [P2 repair change](../../../openspec/changes/fix-root-mockup-p2/proposal.md)
  and its [evidence](../../../openspec/changes/fix-root-mockup-p2/evidence.md).

- [Design P1 repair](../../../openspec/changes/fix-root-mockup-design-p1/proposal.md)
  and its [evidence](../../../openspec/changes/fix-root-mockup-design-p1/evidence.md).

- [Design P2 repair](../../../openspec/changes/fix-root-mockup-design-p2/proposal.md)
  and its [evidence](../../../openspec/changes/fix-root-mockup-design-p2/evidence.md).

## Components and scope

| HTML surface | Native candidate | Native question |
| --- | --- | --- |
| Five root destinations and detail routes | TabView and NavigationStack | Preserve selection and return focus |
| Review overlays and entry chooser | Native sheet, Form, Picker, and TextField | Keyboard, validation, dismissal, and draft ownership |
| Space and More commands | Menu | Reachability and permitted commands |
| Budget reallocation | Review sheet | Exact before/after assignments and failed-save recovery |
| Charts and source rows | Swift Charts and List | Accessible exact values and selected records |
| Overview customization | Native editable list | Reorder, hidden blocks, and menu alternatives |

The HTML offers 375 × 812 and 440 × 956 content containers. Source rules wrap
text and grow controls. They do not prove browser layout or native iPhone and
iPad adaptation. The app minimum remains iOS 26; the visual reference is iOS 27.
CSS material does not prove native Liquid Glass. No Swift or Xcode graph changed.

## States, data, and simulated outcomes

The actual fixture has 23 records with signed decimal-string money and integer
minor-unit aggregates. September income is EUR 3410.00 and expense is EUR 1378.22.
The expenses on 22–24 September are EUR 137.97; the same records supply the current
week. Drafts and planned occurrences do not enter actual totals.

The expense-limit budget includes all September actual expenses in Groceries,
Eating out, and Transport across all accounts through 24 September, once.
Category amounts are EUR 243.10, 168.40, and 96.22. Their EUR 507.72 sum uses the
same actual ledger as reports. Limits total EUR 400.00, so Remaining is EUR -107.72.
Other category expense of EUR 870.50 is outside this budget. The scope detail
names the rule, source records, and excluded categories and opens actual details.
Cover is an unsaved preview: a EUR 5.00 move from Groceries changes proposed
limits from 250.00 to 245.00 and from 120.00 to 125.00, with no ledger effect.

The daily step plot expands its domain to include overspend. Over envelopes have
no pace tick. The even-pace example assumes a limit evenly spread over 30 days:
400.00 × 24 / 30 = 320.00, so spending is 187.72 ahead. This is a synthetic
illustration; the native domain policy for even pace remains to be specified.

Cash flow Over time uses paired Income and Expense columns on one shared
zero-based scale. Income of EUR 3200.00 for 1–6 September and EUR 210.00 for
14–20 September has different magnitudes. A reserved readout above the plot gives
exact dates, Income, Expense, and Difference. The current interval is 21–24 Sep,
with EUR 137.97 expense. The future interval has only tracks and an unavailable
state. Week columns, chips, and the list make the same selection. Show operations
opens the selected actual records, and Clear selection restores the caption.
Hidden mode keeps neutral tracks and removes values, financial marks, and cues;
tracks respect the visible Cash flow block and the Over time mode.

The fixture cutoff is 24 September 2026. All data is synthetic. EUR is the reporting
currency. The original account and conversion example remains an illustration:
GEL 150.71 corresponds to EUR 52.75 at the stated rate of 0.35 EUR per GEL.
Opening balances and historical balance reconciliation are outside this fixture.

Review actions use temporary in-memory state. Entry and reallocation expose a
preview; they do not save an app record. Provider-dependent routes name their
unavailable behavior. AI content is a labeled local example, not a provider answer.
Search, filters, period controls, chart modes, and customization change the review
surface. Each root and the AI page keep separate temporary scroll positions
across navigation and review settings. Overlays preserve the underlying position.
Income rows keep an explicit sign and label plus a surface-specific income color.
These state and CSS source checks do not prove browser scrolling or contrast.
Hidden mode removes displayed amounts and derived financial cues without
changing source records. Its active entry field exception follows DESIGN.md.

## Card system integration (2026-10-07)

The cards, stickers, and surfaces of the
[Difference card](difference-card.html) and [card use cases](card-use-cases.html)
catalogs now sit in the prototype as working flows. The chip registry (category,
account, merchant, person, trip, date, count, status, rate, app, space), the hero
kinds (count, days, percent, pace), the caption parts with the status unit, the
cover title row, and the capsule action are shared helpers in the script. Pages
register in `PAGES` and actions in `ACTION_HANDLERS`, so a pushed page needs no
change to the dispatcher. A record opened from a pushed page returns to that page.

| HTML surface | Native candidate | First check |
| --- | --- | --- |
| Planning lead: Remaining hero, caption with the even-pace amount and the status unit (Ahead or Over with its symbol), the summary sentence with one category chip when an envelope is over, Cover overspend capsule | Text hero; caption HStack with a Label for the status unit (fixedSize); one summary Text with an inline chip; a Button capsule | Remaining equals limit minus spent; the even-pace amount and each status word appear once on the screen; the capsule is absent in a read-only space |
| Envelope rows | HStack 34 pt: category glyph, name, secondary Text with a leading Image in the tone color, trailing amount and word | The symbol, not the words, carries the color in both appearances |
| Subscriptions block and page | Section header with count and monthly total; rows with a 28 pt Circle in the brand color and the logo Image; NavigationLink to the subscription page with the merchant chip as the title mark, the amount hero, the caption, and the Payments List filtered by payee; a More menu | "5 · €62.87 / month" matches the fixture sum; hidden mode masks the hero and the rows and shows one "Amounts are hidden" line; read-only shows Open merchant only |
| Trip page: cover row, days hero, Planned caption, sentence with one merchant chip, Link existing records capsule | NavigationStack push from the Overview "Trips and events" row; a trip summary view with the days hero and one Button capsule | VoiceOver reads the cover, hero, and caption as one element and the sentence as a button with the chip as text; the linked total equals the sum of the records whose Trip field names the trip |
| Linked records and Plan by category sections | List sections; linked rows push the record detail and pop back to the trip | Back returns to the trip page, not the root |
| Balance card with the header chevron, Settle up, and the settle sheet | A card Section whose header is a NavigationLink; one capsule; a sheet with Cancel and Confirm | Confirm shows the settled state and writes no transaction |
| Request status row with the 4 pt track | A row with a ProgressView restyled to a neutral track with a label-color fill; accessibilityValue "41 percent received" | Hidden mode removes the fill and the amounts |
| Entry Context row | A form row with the trip chip as text and a 44 pt Button "Remove: Tbilisi trip"; the empty state shows "Add" with a chevron at the same height | The form does not change height between the two states |
| Read-only space on the trip page | The caption status word with "access: Anna"; every mutating control removed from the toolbar, lead, card, and entry | No verb inferred from the member name in Russian |
| Capital caption with the status word and the info button; the sentence with the account chip that grew the most | NavigationStack title with a caption HStack of Text views and an Info Button; one summary Text with an inline chip | The caption reads "Net worth · as of 24 Sep · Estimate" once; Incomplete when net worth is nil; the chip names the entity with the largest change since 31 Aug |
| Account page | NavigationLink destination from the account row; the entity chip as the title mark, the hero in the native currency, the caption with the converted total; a List of the account's records | The GEL account keeps the lari in the hero and the euro estimate in the caption; Add rate appears only when the rate is missing; hidden mode masks the hero and the rows with one "Amounts are hidden" statement |
| Category page | NavigationLink destination from the category rows of Overview and Analytics; the category chip as the title mark, Spent in the scope as the hero, the caption with the envelope remainder or the Over status unit, one sentence naming the largest record, the scope's records | The Analytics scope uses the selected week; the envelope remainder shows only for the month scope |
| Insight detail page | NavigationStack push with a lead (title, fact hero as count, days, percent, or amount, caption with the basis, one sentence, one capsule) and a List of source rows | At most one chip in the sentence; hidden mode shows the hidden sentence and masks the count or percent hero |
| AI change preview | A large sheet over the Ask AI page with a toolbar Cancel and "Apply N changes" pair and 44 pt include toggles per change; Apply writes the included changes and shows the applied banner with a route to the record | The Apply label counts the included changes; nothing is written before Apply; a conflict refreshes the preview and locks the toggle |
| Report filter bar | A wrapping flow layout of the Filters button, the scope chips, and 44 pt remove buttons on the report sheet | VoiceOver order Filters, chip, Remove; the bar wraps instead of scrolling; removing the period widens the report to the covered ledger |

## Checked: source and template evidence

Node regression checks load the real script and exercise URL input, generated
templates, and dispatched control events. Independent Python Decimal calculations
check the ledger. The runtime harness has no layout or accessibility engine.
See the change evidence for exact commands and outcomes.
The review notes use Shown for HTML content, Proposed for pending owner
decisions, and Checked for these source and template checks. Harbor, restrained stickers, and the 48 pt hero are accepted design decisions;
selecting Ink does not accept that proposal.
The first visible Overview block supplies the lead sheet in the temporary
Customize arrangement; hidden mode removes financial values and marks while
keeping neutral Over time tracks.

## Unrun: browser and native checks

Browser render, responsive layout, screen-reader output, touch behavior, focus in
a real browser, keyboard insets, chart readout height, touch-and-hold scrubbing,
and native material checks are unrun. The browser
tool rejected local-file navigation in this conversation; no alternate browser
automation was used to bypass that restriction.

## Native validation plan and first TDD slice

| Scenario | Proposed native check | Status |
| --- | --- | --- |
| Source records match weekly and monthly values | Swift Testing at the report query boundary with independent exact expectations | Proposed, unrun |
| Cash flow scale and exact selection agree with the ledger | Swift Testing for series amounts; UI checks for week/list/source routes and reserved readout; inspect normal and larger text in both appearances | Proposed, unrun |
| Budget source selection reconciles with reports and excluded categories | Swift Testing at the budget query boundary with exact source IDs and EUR 507.72 / -107.72 expectations | Proposed, unrun |
| Root command opens its task and dismissal returns | XCTest UI action and focus checks | Proposed, unrun |
| Hidden mode covers values, charts, details, and spoken text | UI checks plus VoiceOver inspection | Proposed, unrun |
| Entry validates and preserves an unsaved draft | UI failure-path checks; e2e only when persistence is implemented | Proposed, unrun |
| Approved appearance in light, dark, and larger text | Simulator inspection and reviewed SnapshotTesting comparison | Proposed, unrun |

Production TDD is not applicable to this artifact-only repair. The first proposed
native slice is the report query: source expenses of 38.20, 3.60, 18.03, 12.40,
12.99, and 52.75 must produce 137.97 for 22–24 September and the covered week.
A bounded production specification and an observed failing Swift test must precede
that implementation. This handoff does not authorize app integration.

## Design P2 corrections

The Capital history uses exact synthetic dates: 30 Jun, 31 Jul, 31 Aug, and
24 Sep 2026. The current snapshot is an estimate as of 24 Sep. Completed
month-end points and the current point have different markers and text. All
and Jul–Sep select covered ranges. Snapshots opens exact values and dated
read-only details. Hidden mode exposes no financial history.

See [design P2 evidence](../../../openspec/changes/fix-root-mockup-design-p2/evidence.md).
Browser rendering and native acceptance remain unrun.

Category strips have a complete visible semantic list in Overview and Analytics.
The list uses the same ordered totals as the strip, with exact amounts, rounded
shares, period, reporting currency, and all-account scope. Each category opens
source records within that period. The Categories header opens the full list.

Content width controls select real 375 × 812 or 440 × 956 CSS containers. The
compact profile is a synthetic iPhone content review, not measured hardware.
Titles and row explanations wrap; controls grow. A measured oversized sentence
chip loses its capsule and uses plain text. Profile and large-text checks cover
source rules only; browser layout and the adaptive native iPad workspace are unrun.

Transactions starts with visible search, filters, and a compact matching-record
Income / Expense / Difference summary. Analytics explains expense change for
two complete seven-day September periods, with category contributions and source
records. It does not claim an August comparison without fixture records. Report
rows and drilldowns keep their scope. Section headers provide full-list routes.

The review panel offers isolated empty, negative, missing-current-rate, incomplete
valuation, hidden, and long-name fixtures. They pass cloned inputs through the
normal calculation boundary and reset to the original data. Missing current
quotes do not erase accepted historical conversions. Aggregates show Incomplete,
individual missing quotes show Unavailable, and the current history point is
omitted. The negative account shows Deficit with a signed balance. Valid zero
category changes and income-only periods have explicit text. These fixtures do
not implement native recovery, persist data, or connect a provider.

Russian mode localizes application copy, accessible labels, dates, amounts,
original GEL amounts, errors, and tasks. Canonical ledger IDs, dates, money, and
user-entered names stay unchanged. Language changes update open tasks and retain
typed drafts. Numeric search uses strict locale grouping and currency identity.
Hidden mode clears numeric search and removes financial values and chart cues.
The review panel and evidence remain in English. Browser input, clipping, focus,
VoiceOver, and native localization acceptance remain unrun.

## Review setting draft retention

Appearance, palette, text size, lead style, chips, content width, language, and
address settings retain typed entry, budget move, search, and AI question fields.
Selecting a difficult-data scenario still resets the temporary task explicitly.
The audit regression dispatches actual control and hash events and checks generated
fields. It does not establish browser input, focus, keyboard, or native behavior.

Closing a changed Add form or its review asks Keep editing or Discard entry.
Cancel and Escape use the same decision; Escape from the question keeps the task.
Keep editing restores the entered fields and the prior form or review. Discard
clears only the unsaved entry. An unchanged form or chooser closes directly.
The event regression covers these paths, date-only edits, and localized copy.

A record opened from an Overview category, Cash flow source list, or Analytics
source list now has Back to source records. Back restores the source list, its
temporary scroll position, and focus on the opened record. Period and space stay
unchanged. Close still exits the whole task. Hidden mode clears the open route;
it cannot restore a prior financial list. The source harness checks route state
and requested focus, not browser scrolling or screen-reader announcements.

## Planning agenda selection

Planning uses one day-grouped agenda for the six planned items from 24 September
through 7 October. Selecting a calendar day requests a scroll to that day's group
and focuses its heading. A selected day without a fixture item shows an explicit
empty message; it does not change the agenda's source records or totals. Manual
scrolling does not change the selected day.

Expand changes the inline calendar from the selected week to its month. Collapse
keeps the selected date. The review preference supports Monday and Sunday with
the same `weekStart` setting as the detailed calendar artifact; Monday is the
demo default. Appearance, language, and content-width changes retain the selection.
This root view demonstrates agenda selection and calendar extent. The separate
Upcoming calendar remains the reference for detailed month-sheet composition and
Planned/Recorded tasks. Event tests inspect day groups, focus and scroll requests,
scope, and both week starts. Browser geometry and scrolling remain unrun.

## Summary detail routes and artifact ownership

Overview, Planning, and Capital summary sentences are single HTML buttons. They
keep the sentence typography and open, respectively, the full September actual
cash flow, the budget inclusion and source list, and the 31 August to 24 September
net worth change. The Overview sentence keeps its month scope when a chart week
is selected. Close returns focus to the sentence.

The Overview category chip is not a nested control. The sentence context menu,
also available with the context-menu key or Shift+F10, opens that category's source
records. Native VoiceOver custom actions remain proposed and unrun. Hidden, empty,
and incomplete states keep their existing safe or recovery surfaces instead of
an unsupported financial summary action.

The regression checks button semantics, exact detail values and source counts,
the context-menu event, return focus, and hidden/empty/incomplete states. Browser
keyboard activation and visual fit remain unrun. The [artifact map](README.md)
names current composition and detailed interaction sources.

## More menu (2026-10-07)

Every ellipsis control of the prototype opens one anchored pull-down menu under
its toolbar group, the native Menu of the handoff table above. The control is a
menu button (`aria-haspopup="menu"`, `aria-expanded`); the menu is a `role="menu"`
list of `menuitem` buttons in groups with a thick separator, the trailing SF
Symbol of each command, and the destructive command last in red. Focus enters the
first item; the arrow keys, Home, and End move inside the menu; Escape, Tab, and a
tap outside close it and return focus to the control. A chosen command closes the
menu and, when it opens a sheet, Close returns focus to the control. A tab change
and a hub navigation close an open menu. The review note "About this preview"
left the app and lives in the review panel.

| Control | Commands | First check |
| --- | --- | --- |
| Root More, every screen | Hide amounts or Show amounts first (DESIGN.md §12 keeps a visible privacy action where the eye button gives way to Search or Ask AI) | The privacy state changes before the screen re-renders |
| Overview | Customize Overview | The same editable list as the visible Customize button |
| Transactions | Select, Import statement, Export records; Trash | Trash lists the records moved there in the session with Restore; a restore re-derives the totals; names and dates only, so hidden mode keeps the sheet |
| Planning | Month calendar, Edit budget | Month calendar is the agenda month sheet |
| Capital | Snapshots, Valuation basis; Add account | The same routes as Show as list and the Info button |
| Analytics | Compare periods, Categories report, Export report | The comparison and the categories report of the Analytics lane |
| Record page | Change category, Duplicate; Move to Trash (destructive) | Move to Trash keeps its confirmation |
| Subscription page | Open merchant; Pause, Cancel subscription (destructive) | A read-only space keeps Open merchant only |
| Trip page | Hide amounts; Link existing records, Close trip | A read-only space keeps the privacy action only |

A read-only space removes Select, Import statement, Trash, Edit budget, and Add
account from the root menu. A product command outside this preview (Select,
Import statement, Export records, Export report, Edit budget, Add account) stays
reachable and opens a one-line "Not available in this preview" sheet, so the
menu shows the complete command set of the screen. Settings, appearance, and
membership stay with the space menu (DESIGN.md §3), not with More.
`tools/tests/test_root_mockup_more_menu.py` checks the items per screen and
locale, the keyboard, focus return, the Trash route, and the read-only set.
Native menu geometry, VoiceOver menu announcement, and the pointer hover state
on iPad remain unrun.
