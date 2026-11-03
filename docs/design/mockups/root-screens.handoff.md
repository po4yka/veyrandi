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
Restrained sticker chips were accepted on 2026-10-08, and the Slate default palette
with Sage, Stone, and Graphite on 2026-10-13; the 48 pt lead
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
| Review overlays | Native sheet, Form, Picker, and TextField | Keyboard, validation, dismissal, and draft ownership; the Records and entry section lists the entry surfaces |
| Toolbar Add chooser and entry flow | Native medium/large sheet with one NavigationStack and the existing Form, Picker and TextField | Medium chooser, native expansion and large entry/accessibility presentation; preserve draft, save, privacy and focus return |
| Space and More commands | Menu | Reachability and permitted commands |
| Budget reallocation | Review sheet | Exact before/after assignments and failed-save recovery |
| Charts and source rows | Swift Charts and List | Accessible exact values and selected records |
| Overview customization | Native editable list | Reorder, hidden blocks, and menu alternatives |

The HTML offers 375 × 812 and 440 × 956 content containers, and five iPad
profiles (P1 slice B9). Source rules wrap text and grow controls. They do not prove browser layout or native iPhone and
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

Cash flow Over time draws one ink column for the recorded expense of each day on
one shared zero-based scale, a dashed average rule (EUR 57.43 per day), and income
dots under 1 and 19 September (2026-10-11 section below). Rent of EUR 702.00 on
1 September is above twice the next largest day (EUR 107.50 on 17 September), so
the scale fits EUR 150 and the rent column is clipped with a break and its amount.
The readout above the plot shows the month to date at rest and the selected day
with a selection. 25–30 September show stubs only and cannot be selected. The
slider and the list rows make the same selection. Show operations opens the actual
records of the selected day, and Clear selection restores the month to date.
Hidden mode keeps the gridlines, stubs, and dates and removes values, columns,
dots, and the slider; it respects the visible Cash flow block and the selected mode.

The fixture cutoff is 24 September 2026. All data is synthetic. EUR is the reporting
currency. The original account and conversion example remains an illustration:
GEL 150.71 corresponds to EUR 52.75 at the stated rate of 0.35 EUR per GEL.
Opening balances and historical balance reconciliation are outside this fixture.

Review actions use temporary in-memory state. Budget reallocation exposes a
preview and saves nothing. Entry, edit, trash, transfers, planned payments,
accounts, and imports write to a session ledger in memory; the Records and
entry section states its limits, and a reload restores the fixture.
Provider-dependent routes name their unavailable behavior. AI content is a labeled local example, not a provider answer.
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
| Planning lead: Remaining hero, caption row (Remaining, Expense limit with its scope button), a figures row with the even-pace amount and the status unit (Ahead or Over with its symbol), the summary sentence with one category chip when an envelope is over, Cover overspend capsule | Text hero; caption HStack, then an HStack of two labelled figures with a Label for the status unit (fixedSize); one summary Text with an inline chip; a Button capsule | Remaining equals limit minus spent; the even-pace amount and each status word appear once on the screen; the capsule is absent in a read-only space |
| Envelope rows | HStack 34 pt: category glyph, name, secondary Text with a leading Image in the tone color, trailing amount and word | The symbol, not the words, carries the color in both appearances |
| Subscriptions block and page | Section header with the monthly and yearly cost (the cost list below); rows with the entity mark of the Subscriptions category color and the item glyph (see Entity mark family below); NavigationLink to the subscription page with the merchant chip as the title mark, the amount hero, the caption, and the Payments List filtered by payee; a More menu | "€62.87 / month" matches the fixture sum; hidden mode masks the hero and the rows and shows one "Amounts are hidden" line; read-only shows Open merchant only |
| Trip page: context cover (name, dates, days hero), Planned caption, sentence with one merchant chip, Link existing records capsule | NavigationStack push from the Overview or Planning "Trips and events" card (zoom transition, see Context cover card below); a trip summary view with the cover and one Button capsule | VoiceOver reads the cover, hero, and caption as one element and the sentence as a button with the chip as text; the linked total equals the sum of the records whose Trip field names the trip |
| Linked records and Plan by category sections | List sections; linked rows push the record detail and pop back to the trip | Back returns to the trip page, not the root |
| Balance card with the header chevron, Settle up, and the settle sheet | A card Section whose header is a NavigationLink; one capsule; a sheet with Cancel and Confirm | Confirm shows the settled state and writes no transaction |
| Request status row with the 4 pt track | A row with a ProgressView restyled to a neutral track with a label-color fill; accessibilityValue "41 percent received" | Hidden mode removes the fill and the amounts |
| Entry Context row | A form row with the trip chip as text and a 44 pt Button "Remove: Tbilisi trip"; the empty state shows "Add" with a chevron at the same height | The form does not change height between the two states |
| Read-only space on the trip page | The caption status word with "access: Anna"; every mutating control removed from the toolbar, lead, card, and entry | No verb inferred from the member name in Russian |
| Capital caption with the status word and the info button; the sentence with the account chip that grew the most | NavigationStack title with a caption HStack of Text views and an Info Button; one summary Text with an inline chip | The caption reads "Net worth · as of 24 Sep · Estimate" once; Incomplete when net worth is nil; the chip names the entity with the largest change since 31 Aug |
| Account page | NavigationLink destination from the account row; the entity chip as the title mark, the hero in the native currency, the caption with the converted total; a List of the account's records | The GEL account keeps the lari in the hero and the euro estimate in the caption; Add rate appears only when the rate is missing; hidden mode masks the hero and the rows with one "Amounts are hidden" statement |
| Category page | NavigationLink destination from the category rows of Overview and Analytics; the category chip as the title mark, Spent in the scope as the hero, the caption with the envelope remainder or the Over status unit, one sentence naming the largest record, the scope's records | The Analytics scope uses the selected week; the envelope remainder shows only for the month scope |
| Insight detail page | NavigationStack push with a lead (title, fact hero as count, days, percent, or amount, caption with the basis, one sentence, one capsule) and a List of source rows | At most one chip in the sentence; hidden mode shows the hidden sentence and masks the count or percent hero |
| AI change preview | A large sheet over the Ask AI page with a pinned footer (Cancel and "Apply N changes") and 44 pt include toggles per change; Apply locks the toggles and shows each row's result (Saved, Not saved with the reason, or Not changed); Done closes the sheet to the applied banner with a route to the record (since 2026-10-12) | The Apply label counts the included changes; nothing is written before Apply; a conflict refreshes the preview and locks the toggle; an excluded change stays visible as excluded |
| Report filter bar | A wrapping flow layout of the Filters button, the scope chips, and 44 pt remove buttons on the report sheet | VoiceOver order Filters, chip, Remove; the bar wraps instead of scrolling; removing the period widens the report to the covered ledger |

## Checked: source and template evidence

Node regression checks load the real script and exercise URL input, generated
templates, and dispatched control events. Independent Python Decimal calculations
check the ledger. The runtime harness has no layout or accessibility engine.
See the change evidence for exact commands and outcomes.
The review notes use Shown for HTML content, Proposed for pending owner
decisions, and Checked for these source and template checks. Slate, restrained stickers, and the 48 pt hero are accepted design decisions;
selecting Ink does not accept that proposal.
On the Ink lead in light appearance, everything that renders inside the lead (the Analytics category rows, section headers, tiles, tracks, hairlines, and chevrons) takes the dark-appearance values that `tools/color_tokens.py` generates for `.app.ink:not(.dark) .lead` (2026-10-13), so the page label tokens never draw dark text on the near-black sheet. In native code the Ink lead is one surface with a dark `ColorScheme` environment for its subtree (`.environment(\.colorScheme, .dark)`), so rows keep semantic label colors and no row needs a custom ink. The Paper lead is unchanged. Ink remains a proposal.
The first visible Overview block supplies the lead sheet in the temporary
Customize arrangement; hidden mode removes financial values and marks while
keeping neutral Over time tracks.

## Unrun: browser and native checks

Browser render, responsive layout, screen-reader output, touch behavior, focus in
a real browser, keyboard insets, chart readout height, slider scrubbing,
and native material checks are unrun. The browser
tool rejected local-file navigation in this conversation; no alternate browser
automation was used to bypass that restriction.

## Native validation plan and first TDD slice

### Compact-height transaction layout (owner decision, 2026-10-19)

DESIGN.md section 11 permits a native transaction record to put its type, exact
amount and complete date on one baseline in a compact-height window, including
the largest accessibility size, only when all intrinsic text fits. Otherwise,
and in regular height, keep the vertical layout. Preserve every component, note,
full localized value and reading order without truncation or text scaling.
The portrait HTML review states retain their vertical accessibility layout; they
do not simulate the native compact-height fitting decision. Native157 and158
record the actual fitting record, hidden-value fallback and saved-note fallback;
these bounded results do not establish full app acceptance.

| Scenario | Proposed native check | Status |
| --- | --- | --- |
| Source records match weekly and monthly values | Swift Testing at the report query boundary with independent exact expectations | Proposed, unrun |
| Cash flow scale and exact selection agree with the ledger | Swift Testing for daily amounts, the average, and the clip rule; UI checks for day/list/source routes and the readout; inspect normal and larger text in both appearances | Proposed, unrun |
| Budget source selection reconciles with reports and excluded categories | Swift Testing at the budget query boundary with exact source IDs and EUR 507.72 / -107.72 expectations | Proposed, unrun |
| Root command opens its task and dismissal returns | XCTest UI action and focus checks | Proposed, unrun |
| Hidden mode covers values, charts, details, and spoken text | UI checks plus VoiceOver inspection | Proposed, unrun |
| Entry validates, saves once, and keeps a draft after a failed save | UI failure-path checks; e2e only when persistence is implemented | Proposed, unrun |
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

Closing a changed Add form asks Keep editing, Save as draft, or Discard entry
(the Records and entry section lists the other discard questions). Back, Close,
and Escape use the same decision; Escape from the question keeps the task.
Keep editing restores the entered fields and the prior form. Discard clears only
the unsaved entry. An unchanged form or chooser closes directly.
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

Expand opens the month grid sheet from the week strip (see Calendar tile language below). The review preference supports Monday and Sunday with the same `weekStart` setting as the detailed calendar artifact; Monday is the demo default. Appearance, language, and content-width changes retain the selection. This root view demonstrates agenda selection and calendar extent. The separate Upcoming calendar remains the reference for detailed month-sheet composition and Planned/Recorded tasks. Event tests inspect day groups, focus and scroll requests,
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
| Root More, every screen | Hide amounts or Show amounts first (DESIGN.md §12 keeps a visible privacy action where the eye button gives way to Search or Ask AI). Outside Personal the eye button stays and More holds Members and Space settings, which work without records | The privacy state changes before the screen re-renders |
| Overview | Customize Overview | The same editable list as the visible Customize button |
| Transactions | Select, Import statement, Export records, Calendar; Trash | Select starts Select mode, Import statement and Export records open their flows, Calendar opens the month sheet in the Recorded view; Trash lists the records moved there in the session (a transfer or a split as one row) with Restore; a restore re-derives the totals; names and dates only, so hidden mode keeps the sheet |
| Planning | Month calendar, Edit budget (Set a budget while there is none); Add subscription; Plans; New purchase | Month calendar is the agenda month sheet; the budget item opens the budget editor (P1 slice B1); Add subscription opens the subscription form (P1 slice B3); Plans opens the Plans page, New purchase (writers) the purchase form (P1 slice B4) and New expense or event (writers) the event form (P1 slice B5) |
| Capital | Snapshots, Valuation basis; Add account, Reorder accounts | The same routes as Show as list and the Info button; Add account opens the account level of the Records and entry section |
| Analytics | Compare periods, Categories report, Export report | The comparison and the categories report of the Analytics lane; Export report opens the export level with the scope This report |
| Record page | Change category, Duplicate, Record a refund, Save as template, Split (or Undo split), Create PDF; Move to Trash (destructive) | Move to Trash keeps its confirmation; Record a refund and Split need an expense, and a read-only space keeps none of the changing commands |
| Subscription page | By state (P1 slice B3). Active, trial, prepaid, fixed term: Open merchant; Edit subscription, Pause; Cancel subscription (destructive). Paused: Open merchant; Edit subscription, Resume; Cancel subscription. Cancelling: Open merchant; Edit subscription, Keep subscription, Access has ended. Ended: Open merchant; Reactivate, Archive. Archived: Restore, Reactivate; Delete permanently (destructive) | A read-only space keeps Open merchant only |
| Trip page | Hide amounts; Link existing records, Close trip | A read-only space keeps the privacy action only |

A read-only space removes Select, Import statement, Trash, Edit budget, and Add
account from the root menu. Select, Import statement,
Export records, Export report, Add account, and Edit budget work (see Records
and entry and P1 slice B1). Settings, appearance, and
membership stay with the space menu (DESIGN.md §3), not with More.
`tools/tests/test_root_mockup_more_menu.py` checks the items per screen and
locale, the keyboard, focus return, the Trash route, and the read-only set.
Native menu geometry, VoiceOver menu announcement, and the pointer hover state
on iPad remain unrun.

## Settings, spaces, setup, and app lock (2026-10-08)

Every root screen now has a glass avatar with the space monogram at the leading
toolbar edge. It opens one Settings flow, the "consistent account or space menu"
of DESIGN.md §3. The native scroll header below the large title opens the space menu
that aligns with its leading edge. Since 2026-10-12 the default menu lists the
active space with a checkmark and Settings only (DESIGN.md §3, owner decision
2026-10-08); the switcher with New space and Join is the Persisted spaces review
scenario (see the 2026-10-12 section at the end). The avatar placement is a proposal in the notes panel and in the
open decisions of the design index; DESIGN.md does not fix the control.

The monogram is the first grapheme of the space name, uppercased with the locale, so a flag or a ZWJ emoji stays whole (`Intl.Segmenter`, with `Array.from` as the fallback). Spaces that would share a monogram get two letters (the first letters of the first two words, or the first two graphemes), and then three. The disc uses the neutral fill with a label-color letter. The tint appears only as the ring of the current space in the switcher and as the focus ring (DESIGN.md §9: the tint marks the one prominent action). This avatar style is part of the same proposal. A long space name keeps two lines in the switcher menu and one line with an ellipsis in the inline toolbar title, and wraps left-aligned in the large-title subtitle. Settings shows the full name. The Long names fixture adds a 60-character space name.

Reference research used the Mobbin flows and screens for finance settings,
avatar-opened account sheets, first-run account setup, shared-member lists, and
app lock prompts. The common patterns kept are an identity card at the top of
the account sheet, inset grouped rows with trailing values, a docked primary
button in setup, and an exact preview before an invitation. The distinct
Veyrandi elements are the scope headers of §12, a neutral row style (monochrome
SF Symbols, no colored icon tiles), and a solid lock cover with the requested
destination. Research media and product names stay out of the repository.

| HTML surface | Native candidate | First check |
| --- | --- | --- |
| Space avatar on every root toolbar | Leading ToolbarItem Button with the space monogram; accessibility label "Settings · Personal" | The label names the current space; Close returns focus to the avatar |
| Space header menu | NativeRootHeader in native scroll content; current space with a checkmark and Settings; plain native subtitle only after complete Menu viewport exit | Preserve the owner-approved 2026-10-16 native header placement, original capsule target and Settings action. New space, Join and switching remain absent until spaces persist. Transactions Search hides only Menu, not the app-provided example banner. |
| Settings flow | Full-screen cover with the existing NavigationStack and Form on iPhone and iPad | Sections in order: spaces; Hide amounts and the lock; This space · name; You in name; You · all spaces (Sync and backup is its first row, because backup, sync, and connections belong to the person on all spaces, DESIGN.md §12; its second line shows the sync status); Help |
| Scope pages | NavigationLink destinations with Toggle, Picker (inline), and LabeledContent | A switch row is one control with role switch; a choice row is a radio in a radiogroup |
| Appearance, Language and region | Picker rows that write the person-wide settings | Theme and palette change the app at once; System follows the iPhone appearance (the preview reads `prefers-color-scheme`, and the review panel Appearance keys set the theme radio); Slate is the accepted default and the first palette row (2026-10-13); language and week start follow the review keys |
| Privacy and lock | Toggle for Hide amounts, app lock, app switcher; inline Picker for lock timing and Lock Screen output | Lock Screen output defaults to Generic; hidden mode and the lock take priority (§16); a read-only sample under Lock Screen and under Show amounts in notifications shows the text with the amount masked when hidden mode or the lock holds it |
| App lock cover | A full-screen cover above the app chrome with the Face ID button and the passcode fallback | The cover names the destination screen and no space; unlock returns to the same screen; the chrome behind is inert and no alert stays above it |
| Members and sharing, invitation | List of members with roles; a role Picker; an invitation preview sheet | The preview names the exact space, role, rights, and expiry before a link exists; Remove and Revoke ask first |
| New space, Join with an invitation | Sheet with Cancel and Create; a link field with a preview | Create turns off at the first tap; an empty name shows an error; a link that is empty, not a Veyrandi link, expired, revoked, or already joined shows an alert above the field and changes nothing; only `veyrandi://join/studio` opens the preview |
| A space without records | Root lead with the space name, an empty state, and Add, Import, and Members capsules | No value of the previous space stays on screen; Search, Ask AI, and the More commands read the Personal demo ledger, so another space keeps the privacy action only; Settings shows only that space's own data: counts are zero, Categories lists the default set with zero counts and no tags, Customize Overview is hidden, and the offline queue lists only its own changes plus a count of changes in other spaces; the Add form says "No account in this space yet", blocks Save with the reason "Add an account first", and offers Add account; no Personal account, tag, or record name appears |
| First-launch setup | Three full-screen steps with a docked Button and its reason | Common currencies EUR, GEL, RUB, USD with nothing selected; Create turns off at the first tap; a failed save keeps the entries |
| Sync and backup | Sync status, devices, recovery kit, encrypted backup, scoped restore | Offline lists queued changes; a conflict offers Keep mine or Keep the other change; the recovery kit flow is a warning with an acknowledgement, the fixture words once (masked in hidden mode), Save to Files and Print, a two-word confirmation with an error, and a result; iCloud sync turns off only after an ask that states there is no bypass; Remove device asks first and states the revocation; restore creates a new space from a copy after a preview (Replace is owner-only behind an ask), a damaged copy is refused, and Automatic backup is off by default |
| AI analysis | Inline Picker of routes with a review sheet for a cloud route | A cloud route changes only after the review names the recipient, the data, and the payer; there is no automatic fallback |

The review panel has a Flows group: First-launch setup, Lock the app, Leave the app (locks at once only when the lock is on and set to Immediately; a timed setting keeps the app open), the setup
save result (Succeeds or Fails), and the sync state (Synced, Offline queue,
Conflict). These are review inputs, not app settings.

Product commands outside this preview (connections, Apple Pay, bank notifications,
Shortcuts and Siri, the Personal data API, the guides, the privacy policy) stay
reachable and open a placeholder level with Back ("Not available yet" when a route has no text of its own). Import
(a statement or a bank file), the manual rate, and export work in the prototype
(Records and entry); the share sheet is simulated and the sheet says so.
Space deletion and leaving work in memory. Delete asks first and lists the
records, members, and devices; it is offered only to the owner and never for
Personal ("Personal cannot be deleted."). Leave asks first; an owner names a new
owner first, or deletes the space when no other member exists. Both end in the
Personal space with a status line. Turning off the AI data review on a cloud
route asks first and names the recipient; the route review also says that the
route can change at any time and, in a shared space, that records of other
members can be sent. The Entry setting drives Add: Input chooser keeps the method chooser, Amount first opens an Expense with the amount field focused and the other fields under More details, and Full form opens the Expense form; Income, Transfer, Planned payment, and Refund are reached from the type control of the form. The default account
of a person in one space is the Saves to account of the Add form, and a Transfer starts with it as the From account; it is still undefined in the product decisions
and the data model (§12); it is an open decision in the design index.

Copy terms are fixed across the Settings lane. The currency that totals use is the reporting currency in setup and in Settings (one term in the prototype). The Russian prototype term for the offline demo is "в этом примере". The recovery kit is only the kit; a restore keeps records added after the backup in a separate copy of those records. The row for sync and backup is "Sync and backup", and its first group is "Status". The row that arranges Overview is "Customize Overview", as in the sheet. The role page title names the member ("Role of Anna") and has no repeated group header. A value in a row has a unit ("3 members", "5 on", "Lock off"). A cloud route review ends in one whole phrase per route: "Use your OpenAI key", "Use your Anthropic key", "Use your OpenRouter key", "Use your ChatGPT plan". "Use on this device" is the phrase for the device route; that route changes without a review.

What's new lists the changes in this version. The sheet shows by itself after an update with visible changes. It never shows at first launch, over an unsaved entry, or over the app lock. The prototype shows the list from Help and from the review panel button What's new after update. The sheet has a version title and a Done button. The panel button is skipped, with a one-line reason in the panel, while setup, the app lock, or an entry draft is active; the suppression itself is a native rule and not UI copy.

Setup is entered only through the review panel in this prototype; a native app starts it at first launch. After a successful save the prototype keeps the created account and its opening balance (`ST.personalSetup`). The empty Overview, Records, Plans, and Analytics lead shows the account line, and Capital lists the account with the balance; hidden mode masks the amount and a typed name stays as typed. The panel toggle Show demo records switches Personal between the created account and the fixed demo ledger.

Status banners (DESIGN.md §2) have a bold title of two or three words, the detail below, and one action where one exists: Link expired, Invitation created, and Not saved. The invitation preview (the space, the role, the rights, and the expiry) is a card, not a banner, because it is content that the person reads before a decision. In Appearance, Haptics sits in the Feedback group with the footer "Native control feedback follows the iPhone setting." In the native build, turning Haptics on plays one sample so the person feels the result; the preview has no haptic output. The Hide amounts tile in the Settings root keeps the glyph of the current state (eye.slash when amounts are hidden), tints the glyph and the tile fill when on, and says On or Off in text.

`tools/tests/test_root_mockup_settings.py` checks the avatar on every root, the
scope order, focus return, the space switch and scroll reset, hidden-mode Back,
the Entry and default account effects, the System theme, the notification and Lock Screen samples, Leave the app, the setup reasons and the second-tap guard, the failed save, the lock cover and
destination, the AI route review, the typed space name, and Russian copy.
Headless Chrome screenshots of the main states in light, dark, RU, and xxL at the
compact width were inspected; no runtime error and no new horizontal overflow
appeared. The RU xxL compact Overview already overflows on one amount on `main`.
A separate review pass found typed space names inserted as HTML, Personal values in
another space, a one-tap invitation revoke, and tests that did not fail on a
broken guard; these are fixed, and a deliberate break of the save guard, the
subtitle escaping, or the hidden-mode Back rule now fails a test. Radio rows have
no arrow-key movement, and currency names keep the lowercase that the locale
gives (DESIGN.md §2 forbids a case change in code).
Native Form layout, VoiceOver output, Face ID, iCloud, sharing, and Liquid
Glass remain unrun.

## Settings audit (2026-10-08)

A second audit used seven independent lanes (logic, privacy, accessibility,
DESIGN.md conformance, rendered UI/UX, EN/RU copy, and flow completeness) with
one skeptic per lane. 135 findings survived (7 high, 44 medium, 84 low). They
were fixed in 33 serial batches; a final independent review re-ran every test,
rendered the new states in both appearances, both languages, and both text
sizes, and fuzzed 3161 clicks through Settings three levels deep with no error.

Main corrections: a space switch resets the period, search, filters, and
selections; the Viewer role and the read-only option hide every changing control
(`stCanWrite`, `stCanExport`, `stCanDelete`); another space never shows Personal
values; every destructive action asks first and states its result; alerts trap
focus and return it; Back restores the scroll and the opening row; the inline
toolbar title keeps its words next to the avatar; menus stay inside the app at
375 pt; the sync state shows on the roots; Settings drive the app (theme,
palette, language, week start, entry mode, AI route); and the prototype has
real flows for Add account, Add category, Export records, recovery kit, scoped
restore, reporting currency, notification permission states, lock failure with
the passcode, setup completion, What's new, country comparisons, and the AI key
route. Administrators can invite and revoke; only the Owner changes roles.

Deferred, outside this request: connections, widgets, Shortcuts, Apple Pay, and
share-sheet guides (F-084, F-090, F-094, F-224 to F-226), and per-tab entry forms
for valuations (budget and subscription forms were added in P1 slices B1 and B3). Statement import, account entry, and
Select were deferred then and are now in the Records and entry section. Still open: the RU xxL compact tab bar
labels collide, and one RU xxL compact Overview amount overflows; both are the
same on the base commit and lie outside the settings lane.

## Thinking Orbs processing example (2026-10-08)

In Analytics, open **Ask AI → Try processing example**. The review panel's
**Processing example → Start example** opens the same flow. Select any of nine
states, Inline 20 or Regular 64, Pause motion, or Reduce Motion. Complete example
replaces the row with the existing fixture answer; Fail example replaces it with
an error and retry; Cancel shows “Canceled. Nothing changed.” No timer advances
workflow stages in this nine-state example. No microphone, provider, account, or financial write is used. A real Ask AI question is a separate run (P1 slice B6): it advances through its phases with one 400 ms timer per phase, or by Next step in the review panel.
The other mockups have no active processing workflow; their placeholders stay static.

The HTML uses the actual MIT Libraries.dev `thinking-orbs` 0.3.2 engine. Its
[provenance and license](../vendor/thinking-orbs/README.md) are pinned and embedded
for offline use. A small browser adapter handles visibility, pause, saved elapsed
time, system or review Reduce Motion, and a maximum of 30 scheduled updates per
second. Marks are monochrome; Canvas is hidden from accessibility. Status text
appears once and wraps, with a separate Cancel control. Review controls remain
outside the app surface. Unknown state and size values are ignored.

Native implementation must use the existing `ThinkingOrb(state:size:isActive:)`
and `ThinkingOrbStatusRow(state:label:isActive:onCancel:)` in VeyrandiUI. Do not
port or add the JavaScript library to the iOS app. The owner supplies truthful
status, cancellation, completion, failure, and removal. `.inline` is the default
status row; `.regular` is for a dedicated processing area. Pattern names do not
measure progress or authorize a microphone, network request, or provider choice.

Sources: DESIGN.md sections 7 and 10, the native processing-indicators change,
and [mockup specification and evidence](../../../openspec/changes/add-mockup-thinking-orbs/evidence.md).
The synthetic ledger and its exact expected totals remain unchanged. Hidden mode
continues to use the existing masked fixture answer after completion.

The first proposed native TDD slice is the workflow owner's cancellation boundary:
start an authorized request, show the localized status, cancel, and assert that
work is canceled once, the row is removed, and no financial change occurs. Then
check immediate success/failure replacement, offscreen and scene deactivation,
EN/RU accessibility text, VoiceOver, keyboard focus, and native snapshots where
needed. These integration tests are proposed and unrun; HTML does not prove them.

For this addition, browser review observed all nine patterns at both sizes,
440 px EN/light/L and 375 px RU/dark/xxL, pause, review Reduce Motion, keyboard
activation, and all three outcomes. Live frames changed only in the orb bounds;
paused and reduced-motion image pairs were identical. The browser error log was
empty. See the linked evidence for captures, actual commands, and limits. Earlier
unrun statements above describe the older audits, not this bounded inspection.

## Track and strip language (signature move 1, 2026-10-08)

A quantity is drawn as a neutral ink fill on a neutral rounded track. Category and content colors stay on the category strip, the category rows, and the envelope bar. Hidden mode keeps every track and hides its fill, its label, and its percent text. No bar uses a gradient; the one striped part is a hard-edged pattern. `tools/tests/test_root_mockup_signature.py` checks the structure and that no gradient was added. Proposals that change a DESIGN.md rule are marked in the mockup notes under "Proposed · owner decision needed" and in the design index decisions with the state "proposal". Browser geometry, contrast, VoiceOver speech, and 60 fps behavior are unrun.

| HTML surface | Native candidate | Sizes and color roles | Accessibility and hidden mode |
| --- | --- | --- | --- |
| Overview Categories strip (proposal) | A `Chart` with one `BarMark` row, or a custom `HStack` of `RoundedRectangle` segments clipped by one `Capsule`, inside a 16 pt frame; the leading segment holds a `Text` overlay | 16 pt high, 8 pt radius on the whole strip only, 2 pt gaps, category colors, label 12 pt semibold in the on-identity color (white in light, 1C1C1E in dark, at least 4.5:1 on each category color). The label shows only when the segment is at least 90 pt wide and the text fits; otherwise the rows name the segment | The strip is `accessibilityHidden`; the ranked rows are the equivalent and the caption "Share of recorded expense" states the basis once. The four largest categories and one Other row (route: the Other categories sheet) group the strip and the rows the same way; the Categories header opens the complete list. The strip does not show in hidden mode or with an incomplete total |
| Row secondary line of a category | `Text` with `monospacedDigit()` | 13 pt secondary, "54.60%" | Read with the name and the amount |
| Transactions day header with the day-total bar (proposal) | A `Section` header `HStack` (date 15 pt semibold, total 15 pt medium with `monospacedDigit()`) over a 3 pt `Capsule` track with a `Capsule` fill | Header row 32 pt; track fill 3 on the neutral track, ink fill; fill width is the day expense over the largest day expense of the month, at least 6 pt; income stays a separate positive-color amount before the expense | The bar is `accessibilityHidden`; the header label keeps the full date and the total. Hidden mode lists names without day headers, so no day bar shows |
| Planning envelope bar | The existing envelope row; a custom bar `View` (a `ProgressView` cannot show a gap) | 8 pt high, 4 pt radius, category color on the neutral track; an over envelope shows the category fill up to the limit, a 2 pt gap of track, then the negative fill, and no tick; an overflow smaller than the cap stays hidden; the even-pace tick stays on non-over rows. Rows rank over (largest overshoot first), ahead, then on pace | The status line keeps the symbol and the word; the bar is `accessibilityHidden`. Hidden mode keeps the fixture order, because a status order would disclose it, and shows empty tracks |
| Planning Subscriptions cost list (proposal) | A `Section` with a header value `VStack` (monthly cost 16 pt semibold, yearly cost 13 pt secondary) and rows with a 4 pt share track | Rows by monthly cost, largest first; the yearly cost and the renewal in the secondary line; the account only when it is not the default account; footer "3 of 5 · largest first" in 13 pt secondary; the header chevron opens the full list | The track is `accessibilityHidden`; the share text "40%" carries a spoken suffix "of the monthly total". Hidden mode keeps the renewal order, empty tracks, and "3 of 5" |
| Capital balance bar (proposal) | A custom `HStack` of three shapes in one 12 pt frame; the estimate uses a tiled 135 degree stripe `Canvas` fill | 12 pt high, 6 pt radius, 2 pt gap. The whole bar is the Assets: the net worth in the ink, the converted GEL part inside it as hard-edged stripes (an estimate), the Liabilities as an outlined end (1.5 pt inset stroke in the secondary label) on the neutral track. The key under it names Net worth, Estimate, and Liabilities | The bar and its key are `accessibilityHidden`; the Assets and Liabilities captions and the hero carry the values. An incomplete value or hidden mode shows the track only |
| Capital balance sheet groups (proposal) | Two `Section` groups, Assets (Accounts, Investments) and Liabilities (Debts), each with a header row (13 pt semibold secondary, uppercase, and the total 15 pt semibold) | Each block carries a 4 pt share-of-assets track under its header: Accounts 91%, Investments 9%, Debts 15% of the assets. A repaid-share track on debt rows is not drawn, because the fixture has no original principal | The share text "91% of assets" is readable; the group is one `accessibilityElement(children: .contain)` with the group name. A missing total or hidden mode keeps the tracks and drops the fills and the text |

Open items for the native slice. The pressed-row rule (the pressed row keeps its segment at full strength and fades the others) needs a selection model that the mockup does not have, so it is not drawn. The strip label contrast was checked by calculation, not in a browser. The estimated stripe sits at the end of the net worth segment; assigning the GEL part to the net worth side is a presentation choice, not a ledger fact.

## Context cover card (signature move 2, 2026-10-08)

The Tbilisi trip is one solid card with a flat cover. The same cover leads the trip page, and the card shows on Overview (Trips and events) and on Planning (below Upcoming). Proposals that change a DESIGN.md rule are marked in the mockup notes under "Proposed · owner decision needed" and in the design index decisions with the state "proposal". `tools/tests/test_root_mockup_signature.py` checks the structure, the contrast of the cover text per palette, the reduced-motion path, and that no gradient was added. Browser geometry, VoiceOver speech, the zoom at 60 fps, and native rendering are unrun.

| HTML surface | Native candidate | Sizes and color roles | Accessibility and hidden mode |
| --- | --- | --- | --- |
| Context card on Overview and Planning (proposal) | A `Button` (route: `NavigationLink`) around a `VStack`: a cover `ZStack` and an info `HStack`, on a `RoundedRectangle` card with `.continuous` corners | Card 26 pt radius, 8 pt inset, surface `fill2` (the lead fill when the card sits in the lead sheet). Cover 132 pt minimum height, 18 pt radius (26 minus 8), 14 pt top and 16 pt side padding, grows with Dynamic Type. Plan line 15 pt: amounts 15 pt medium in the label color, words in the secondary label. Sub line 13 pt secondary | The card is one accessibility element that reads the name, the dates, "9 days to start", the plan line, the trip length, and the linked count, with the trait `isButton`. The artwork and the track are `accessibilityHidden`. Hidden mode keeps the cover, the name, the dates, the days, and the empty track, and the plan line reads "Amounts are hidden" |
| Cover (also the trip page lead) | A `ZStack(alignment: .topLeading)` with a solid `Color`, a decorative `Image` for the artwork, and text | Solid deep cover color of the palette (`--cv-deep`: Slate `#173044`, Sage `#163430`, Stone `#362B21`, Graphite `#2E2E2E`; values in `docs/design/color-tokens.json`). Artwork: Lucide luggage drawn about 112 pt (128 pt at the larger text size) in the pale cover color (`--cv-pale`), cropped 20 pt at the trailing edge and 24 pt at the bottom, never under text because the text column stops 104 pt before the trailing edge of the cover. Cover text is white on the deep color, 7:1 or more in every palette (DESIGN.md section 9, 2026-10-13). Name 20 pt semibold (24 pt at the larger text size), dates 15 pt, days hero Geist Bold 34 pt (40 pt) with the unit at 20 pt (24 pt). No gradient, no photo, no opacity ramp. The cover keeps its colors in both appearances | The cover is the trip page title: the name is the heading. The days hero is "9 days to start" for VoiceOver. A cover photo or map can replace the artwork later without changing the text layer |
| Sticker tile on the cover (proposal, existing) | An `Image` in a rotated rounded square with a white 2.5 pt keyline | 36 pt, 34% radius, the mid cover color (`--cv-mid`), -6 degree tilt, shadow 0 3 6 at 28% black, trailing top corner of the cover, only in the sticker chip style. The flat style (the default) draws the cover alone | `accessibilityHidden`; the name carries the meaning |
| Plan track | A custom bar `View` | 4 pt high, 2 pt radius, ink fill on the neutral track, fill width is the recorded spend over the planned total, capped at the full width | `accessibilityHidden`; the plan line "EUR 48.03 spent of EUR 900.00 planned" is the equivalent. Hidden mode and a zero plan draw the track only |
| Card to detail zoom | `.navigationTransition(.zoom(sourceID:in:))` with `matchedTransitionSource(id:in:)` on the cover, or `matchedGeometryEffect` on the cover | Medium duration (0.35 s) on the settle curve, no overshoot; the cover scales as one, so the artwork and the days hero keep their place; the rest of the destination fades in over the short duration (0.2 s) with no stagger. Back reverses the zoom | Reduce Motion uses the native reduced transition (an immediate replacement in the HTML mockup). Focus moves to Back after the push |
| Customize menu move | `List` with `.onMove` and the Move up and Move down menu actions | Neighboring rows shift into the gap and settle over the medium duration (0.35 s) on the settle curve; no lift, no shadow, no jiggle | Reduce Motion updates the positions at once; the menu and VoiceOver actions give the same result |

Open items for the native slice. The cover contrast was checked by calculation, not in a browser. The 132 pt cover is a new catalog form, and the days hero on a block card extends the hero rule of section 2; both need the owner decision. The sum shown as spent is the total of the linked records, which include two September records dated before the trip; the Overview row before this change showed a planned total of EUR 312.40 that no fixture record supports, so the card shows the fixture values.

## Entity mark family (signature move 3, 2026-10-08)

Every list leads with one 40 pt mark column. A recorded category row shows the tile, a planned occurrence shows the ring, and a non-category entity shows the same flat tile or, in the sticker chip style, the die-cut sticker. The tile and the ring apply DESIGN.md section 5 (planned ring, decision 2026-10-05) and section 9 (tile step). The sticker beyond the sentence chip and the trip cover is a proposal, marked in the mockup notes under "Proposed · owner decision needed" and in the design index decisions. `tools/tests/test_root_mockup_signature.py` checks the structure.

| HTML surface | Native candidate | Sizes and color roles | Accessibility and hidden mode |
| --- | --- | --- | --- |
| Category tile on every row that shows a recorded category: Overview Categories and Other, Transactions, Planning envelopes, Capital and trip linked records, Analytics source rows, report filter and category pickers, sheets | A `RoundedRectangle(cornerRadius: 13, style: .continuous)` filled with `categoryColor.mix(with: surface, by: 0.14)` (0.22 in dark) behind an `Image` of the Lucide symbol, in the leading `HStack` slot | 40 x 40 pt, 13 pt corner, glyph 22 pt, stroke 2, category identity color. The fill mixes with the actual surface (page, grouped sheet, or cell), never with a fixed white or black. No text on the tile. Contrast of glyph on tile by calculation: at least 3.4:1 in light and 3.7:1 in dark | The mark is `accessibilityHidden`; the row title and the secondary line carry the category name. Hidden mode keeps the mark where the row already shows it |
| Income and neutral tiles | The same tile with the positive color, or with `Color.secondary.opacity(0.12)` and the label-color glyph | Income: positive color glyph on a 14 % (22 % dark) positive tile. Transfer, Uncategorized, and the Other group: fill 3 tile, label-color glyph | Direction stays in the sign and the Income word, never in the color alone |
| Planned ring (Upcoming rows, trip plan rows) | A `Circle().strokeBorder(categoryColor, lineWidth: 1.5)` with the glyph | 40 x 40 pt, 1.5 pt solid ring, no fill, glyph 22 pt, stroke 2. An uncategorized planned occurrence uses a solid neutral ring. The ring was 30 pt before; it now has the footprint of the tile, so planned and recorded rows align | The secondary line names the state ("planned", "renews"). The ring is `accessibilityHidden` |
| Record detail lead identity row | An `HStack(spacing: 14)`: the 56 pt mark, then a `VStack(alignment: .leading)` with the payee and the category name; the hero `Text` follows | Tile 56 x 56 pt, 18 pt corner (the same 0.32 ratio), glyph 28 pt, stroke 2. Payee 22 pt semibold in the system font (Geist stays on the hero and the summary sentence). Category name 13 pt secondary. Tile surface is the lead sheet in the page and the sheet fill in a sheet | `accessibilityElement(children: .combine)` reads the payee, then the category; the mark is hidden. The approximate sign and the original amount stay with the hero and caption |
| Subscription mark (Planning block, Overview block, section sheet, Analytics source rows, subscription page title) | The tile of the Subscriptions category color with the item Lucide symbol (music, zap, smartphone) | Flat style: the 40 pt tile of the category color with the item glyph. No brand color is invented: the fixtures name no known merchant, so the rule "a known merchant shows its logo on a disc in the brand color" (section 5) is not exercised; a real merchant logo needs a logo source and a brand color that keeps its distance from the category and status colors | The row title names the item. Upcoming shows the ring in the same color, so the hue links both lists |
| Die-cut sticker | Not used: DESIGN.md §9 keeps the sticker for the sentence chip and the trip cover, so every entity mark is the flat tile (taste audit MA-1, 2026-10-12) | — | — |

Open items for the native slice. The glyph contrast was checked by calculation, not in a browser. The mark is fixed at 40 pt in the mockup; the native slice should scale it with Dynamic Type (`@ScaledMetric`) and keep the hairline inset equal to the mark width plus the 14 pt gap. The planned ring and the tile share a footprint but not a shape (circle against rounded square), so the shape is the second cue that tells planned from recorded beside the words. The earlier handoff and the design index described a recorded row as a bare glyph; both now describe the tile. Account, investment, and debt rows keep their bare label-color glyphs because they are not categories; the audit finding CH-29 would extend the sticker to accounts, and that is not built. Hidden Transactions rows still show no mark, as before.

## Fact cards, story page, and Ask AI conversation (signature move 4, 2026-10-08)

Every insight, story paragraph, and AI answer leads with its evidence. The hours bar applies the DESIGN.md section 7 owner decision of 2026-10-04. The month review story applies section 7 Story pages. The Ask AI page applies section 7 AI dialogue and the AI change preview. The count-hero fact card and the story proof visuals are proposals, marked in the mockup notes under "Proposed · owner decision needed" and in the design index decisions. `tools/tests/test_root_mockup_signature.py` checks the structure.

| HTML surface | Native candidate | Sizes and color roles | Accessibility and hidden mode |
| --- | --- | --- | --- |
| Fact card: Overview Insight block and the lead of the Analytics Insights list (proposal) | A `VStack(alignment: .leading, spacing: 0)` in a `RoundedRectangle(cornerRadius: 26, style: .continuous)` filled with fill 2; header `HStack` with the Lucide laptop custom symbol on a 28 pt tile (10 pt corner, page color) and the title; a count hero `Text`; the hours bar; a share `Text`; a qualifier `Text`; one capsule `Button` | 16 pt inset. Title 17 pt semibold. Hero Geist Bold 34 pt, unit Geist Medium 20 pt (0.6) in the secondary label color. Share line 15 pt and qualifier 13 pt, both secondary. Capsule 44 pt high, page-color fill, tint text, 15 pt semibold. No tint on the card, no gradient, no clock imagery | `accessibilityElement(children: .contain)` with the title as label. The hero reads "80 work hours". The capsule label is "Open the insight: Laptop plan". A 6 pt label-color dot (not tint) marks an unopened insight and VoiceOver reads "New". Hidden mode shows the title, the empty track, and "Amounts are hidden" |
| Hours bar (owner decision 2026-10-04): fact card and Laptop plan page | A custom `Capsule` track with an inner `Capsule` fill; the end labels are `Text` | 10 pt high, 5 pt radius. Track: the neutral track color. Fill: the label (ink) color at hours over paid hours (80 of 160, so 50 %), round caps, at most the track width minus 2 pt. Ends: "0" and "160 h paid" (card) or "160 paid hours · September" (page), 12 pt secondary, tabular figures | The track is an `accessibilityElement` with the label "80 of 160 paid hours"; the end labels are hidden from VoiceOver. A missing net pay draws the empty track and "Incomplete" in the hero. Hidden mode keeps the track and drops the fill, the label, and the ends |
| Analytics insight rows | The existing row with the leading mark and a trailing value `Text` | 40 pt neutral tile with the Lucide glyph (calendar-sync, calendar-check) or the category tile; the title 17 pt; the exact fact trailing in the system font 17 pt (€754.44, 24 days, 54.60%), never Geist and never rounded to a whole percent | The dot and the word New follow the title; the header counts the unopened insights as secondary text. Opening an insight page marks it opened |
| September story row and story page | A `NavigationLink` from the Reports row to a story `ScrollView` with a native back button and an inline title | Cover: 188 pt minimum, 26 pt corner, fill 2, the Lucide calendar-range at 64 pt in the label color, the month as a Large Title (34 pt bold, system font), a 15 pt secondary caption. Paragraphs: the summary sentence style (Geist semibold 22 pt, data spans in the label color, connectives secondary, at most three amounts, one chip). Source rows follow. No gradient, no timed slides, no share | VoiceOver reads the title, the paragraphs in order, then the source rows; the cover artwork is hidden. Every amount in a paragraph has a source row. Hidden mode keeps the cover and one sentence: "This story shows amounts. Amounts are hidden." The fixture has no completed month, so the story covers September through 24 Sep and states that the month is incomplete and that no August records exist. A scope with no actual records shows only the sentence that says so, with no proof visual and no source rows |
| Story proof visuals (proposal) | One chart `View` under each paragraph: two capsule tracks, the category share strip, week columns on tracks, a coverage track | 64 to 96 pt high. Neutral ink on the neutral track; category colors only on the share strip. Tracks 10 pt; week columns 16 x 56 pt with a 6 pt radius | Each visual is an `accessibilityElement` with a text label (income and expense, the share, the covered weeks with their amounts, the covered days). Exact values stay in the source rows |
| Ask AI page | A pushed `NavigationStack` page with a native back button; a scope capsule `Button`; a message list; a bottom composer | Scope capsule 44 pt high with the period, spaces, and currency scope and a chevron (for example September 2026 · Personal · EUR); it opens the data scope sheet, where the period, spaces, currencies, and domains are chosen (P1 slice B7). Question bubble: 20 pt corner, fill 3, at most 80 % of the width, 17 pt system font, trailing. Answer: a 26 pt card on fill 2, 16 pt inset, evidence strip first (16 pt, the real category strip), then the sentence 17 pt, then a 13 pt secondary source line that names the response as a fixture and a 44 pt "Show records" button. Progress row: 26 pt corner, the status text of the phase, the record count of the scope, and a 44 pt Stop (P1 slice B6). Composer: 52 pt field on fill 2, one 36 pt tint circle with `arrow.up` in a 44 pt hit area, the one prominent control. Suggestions in the empty state: a grouped inset list with a 56 pt row and an answer-type glyph | The progress row is a `status` element. Hidden mode keeps the neutral strip track and the sentence "Amounts are hidden. Financial details and derived facts are hidden too." and drops the source route. The change request shows its category move and one capsule that opens the preview sheet; nothing applies before Apply. The review panel holds eleven shortcuts: empty, review, preparing, writing, checking, fixture answer, refused, failed, stopped, route unavailable, and recategorize (P1 slice B6) |

Open items for the native slice. The layout was checked in a browser render at 440 and 375 pt, light and dark, L and xxL, English and Russian, and hidden mode; native Dynamic Type, VoiceOver, and the sticky composer is checked in a browser render only (pinned directly above the tab bar, also for a short answer) and is unrun natively. The fixture answer is calculated from the local ledger and the stores in integer minor units. A run shows the provisional state of section 7 (a Draft, not checked card with no digit) while it generates and validates, then the checked answer with its assumptions, warnings, coverage, and model identity (P1 slices B6 and B7). The provider contract is still needed for a real stream. The "new" state is local to the preview. The suggestion list offers two questions because the fixture supports two responses. Hidden Analytics keeps the Insights section and the September story row, so their hidden variants are reachable: the fact card keeps its track and drops the figures, and the share row is left out because it names a category chosen by rank. The story source rows carry the exact share of the largest category and the days left. The Ask AI scope capsule uses the lead ink on the lead fill, and an empty question is not sent.

## Flow diagram with flat bands (signature move 5, 2026-10-08)

Flow mode of the Cash flow block draws the diagram that DESIGN.md section 5 defines: one pooled Income node, the category nodes, Other, and a neutral Difference node. It applies the section 5 design default (Income node and source nodes in the positive color, category nodes in category colors, Other, a neutral Difference node, one neutral node in hidden mode, a custom flow chart with its own accessible node order and a list equivalent). The shortfall source node and the hidden-mode track layout are proposals, marked in the mockup notes under "Proposed · owner decision needed" and in the design index.

| HTML surface | Native candidate | Sizes and color roles | Accessibility and hidden mode |
| --- | --- | --- | --- |
| Flow diagram in the Overview lead plot frame | A `Canvas` (or `Shape` paths) for the nodes and bands with an `overlay` of label `Button`s placed from the same layout function; the layout (heights, gaps, label tops) is a pure function of the amounts, tested without a view | Plot 284 pt high at the normal text size (360 pt at xxL, and taller if the labels need it); nodes 14 pt wide capsules, 8 pt high at least, 4 pt gaps, heights proportional to the amounts; bands are flat cubic curves in the neutral track color with no gradient, no fade, and no mask. Income node: positive color. Category nodes: the category colors. Other: the neutral gray. Difference and shortfall nodes: the ink. Header above the plot: Income and Expense totals in 13 pt (17 pt at xxL) system font | The canvas is hidden from VoiceOver; the plot is one `accessibilityElement(children: .contain)` with the label "Flow diagram, pooled income to expenses, September, EUR" and a summary value that names Income, every category with its amount, Other, and the difference; the label buttons follow in order (each category, Other, Difference). Hidden mode: `accessibilityLabel("Amounts are hidden; neutral chart tracks only")`, no bands, no amounts, no category names or colors |
| Node label | A `Button` with the name and the amount (system font 13 pt, name in the label color and the amount in the secondary color, tabular digits) | 44 pt minimum height, 46 % of the content width (52 % at xxL); a 1 pt leader in the tertiary label color joins the label to its node when the labels had to spread. Category label opens that category's records; Other opens its list; Difference opens its detail | Name first, then the amount; the text wraps instead of truncating |
| Shortfall (proposal) | A second source node under the Income node in the same left column | The expense above the income is a neutral ink node labelled Shortfall; the Difference node is then absent. The bands leave the pooled left column in the order of the right nodes, so no band says which source paid which category | The summary states that the expense is above the income and names the shortfall |
| Show as list | A `Button` under the plot that presents the existing list as a sheet | Same 44 pt capsule as the Over time list action | The list is the exact equivalent: Income, Expense, the four largest categories, Other, Difference, and the note that records do not link an income source to a category |
| Hidden Flow (proposal) | The same canvas with neutral capsule tracks only | One Income track the full plot height, and equal neutral tracks on the right with one Difference track, whatever the sign of the difference | No category names, no colors, no bands, no amounts, and no Show as list |

Open items for the native slice. The layout was checked in a browser render at 440 and 375 pt, light and dark, paper and ink lead, L and xxL, English and Russian, the long-names, negative-difference, and hidden fixtures, and a partial-shortfall fixture; native Dynamic Type, VoiceOver, and the mode change motion are unrun. Label width at xxL is estimated from the character count in the mockup; native code should measure the label text. The fade between Over time and Flow that section 10 names is not drawn in the mockup. The bands are neutral because section 5 names the node colors only; category-tinted bands would need an owner decision.

## Calendar tile language (signature move 6, 2026-10-08)

The Planning Upcoming week strip, the month grid sheet, and the Overview Upcoming runway draw a day with one tile. The strip and Expand apply the DESIGN.md section 5 month grid tile to the week strip, which section 5 leaves open. The runway is a proposal: DESIGN.md section 4 gives the Upcoming block a compact event list.

| HTML surface | Native candidate | Sizes and color roles | Accessibility and hidden mode |
| --- | --- | --- | --- |
| Calendar tile (strip, month grid) | One `CalendarDayTile` `View` in a `Button` with `.buttonStyle(.plain)`; a `LazyVGrid` of seven flexible columns with 6 pt spacing for the grid, and the same view in an `HStack` for the strip | Square, 56 pt high, `RoundedRectangle(cornerRadius: 16, style: .continuous)`. Fill: the tile neutral (fill 2 over the sheet), the category color mixed in at 26 % when the day has an item. One 30 pt disc (the category color, the white Lucide glyph at 16 pt), `+N` bottom-left in 10 pt semibold secondary, the day number bottom-right in 12 pt medium secondary. Today: the number on a tint pill. Selected: a 2 pt keyline in the label color at 55 %, plus a 1 pt inner light ring. Concentric: tile 16 pt, disc inset 7 pt | The accessibility label is the long weekday and date, "Today" when it applies, and the count and total or "nothing planned". `.isSelected` trait for the selected day. The tint is a second cue; the disc and the label carry the meaning. Hidden amounts: the total leaves the label. The grid keeps the tiles |
| Past day | The same tile with `.disabled(true)` | Transparent fill, the day number in the tertiary label color. A planned day before today with no item only; a day before today that holds an item stays active | VoiceOver reads the date and "past day" and announces the tile as dimmed. It cannot be selected, and the agenda ignores a selection request for it |
| Week strip above the day list | An `HStack` of seven `CalendarDayTile`s under a weekday header row (11 pt uppercase secondary) | The same 52 pt wide tiles at a 400 pt content width (about 43 pt at 375 pt). Days outside September and October are empty placeholders, hidden from VoiceOver. The week-start setting orders the days | The group is labelled Upcoming calendar. Selecting a day scrolls the day list to its group and moves focus to that heading, as before |
| Week range and Expand | A `Text` and a `Button` in an `HStack` | The range ("21 Sep to 27 Sep") in 15 pt semibold label color. Expand is a plain text button: the title in 15 pt semibold tint plus `Image(systemName: "chevron.down")` at 12 pt, no outline, 44 pt minimum height and width, right aligned. The outline pill is kept for Cover only | The accessible name stays "Expand" and the button presents a dialog |
| Month grid sheet opening | A matched geometry transition from the strip row to the grid row (`matchedGeometryEffect` on the seven tiles of the selected week) in a sheet | The selected week lands on its row over the medium duration (0.35 s) on the settle curve (`.timingCurve(0.22, 0.61, 0.36, 1)`), no overshoot. The other weeks and the list fade in over the short duration (0.2 s). Closing returns the selected day to the strip, which already shows that week | Reduce Motion (`accessibilityReduceMotion`): the sheet appears with the default system transition and no tile travel |
| Overview Upcoming runway (proposal) | A `HStack` of fourteen non-interactive tile views under a row of weekday initials, with `.accessibilityElement(children: .ignore)` and one label | 14 columns with 2 pt gaps: 26 pt wide and 52 pt high at a 400 pt content width (22 pt at 375 pt). 9 pt corners. A disc at 72 % of the tile width with the glyph at 62 %, `+N` centered under the disc in 9 pt, the day number centered at the bottom in 10 pt, the weekday initial above in 10 pt secondary. Starts at today | One label: "Next 14 days, 24 Sep to 7 Oct" and then each day with an item, its count, and its total. The three rows below and the section list stay the exact equivalent. Hidden amounts: the label drops the totals and the tiles keep the schedule |

Open items for the native slice. The layout was checked in a browser render at 440 and 375 pt, light and dark, L and xxL, English and Russian, and hidden mode; native Dynamic Type, VoiceOver, and the matched geometry transition are unrun. At 375 pt a runway tile is 22 pt wide and its disc 16 pt; the native slice should decide whether the runway drops the disc below that width. A native `Button` that is disabled keeps a 44 pt hit area, so the strip tiles meet it at both widths.

## Native Add medium presentation (owner decision, 2026-10-22)

Toolbar Add keeps one native sheet on iPhone and iPad: ordinary text starts at medium with native expansion, entry forms use large, and accessibility text opens large. This supersedes the earlier full-screen candidate. Accepted-record Edit remains an independent native sheet. The current Settings host is described below. Preserve the single modal route, current product context, exact raw entry, save/unknown-outcome recovery, draft/discard policy, app-wide privacy and return focus.

Design mode: Preserve. The HTML keeps its earlier medium chooser and large form geometry, without a new color, asset or layout direction. The existing manual/draft fixture keeps its EUR12 raw input through Keep editing and reopening; this synthetic example does not prove financial results. Its new medium expectation was observed red against the full-screen candidate before restoring the medium presentation. Native keyboard, VoiceOver, switcher privacy and system audit acceptance require the integrated Simulator checks.


## Native Settings full-screen presentation (owner decision, 2026-10-29)

Settings uses one native full-screen cover on iPhone and iPad. AppShell keeps the same route binding, dismissal callback and shell environment. SheetScaffold keeps the existing NavigationStack, Close control and focus return; SettingsSheet keeps its Form, scope groups, values, actions, nested destinations and privacy projections. Existing record-edit sheets and nested notices retain their presenters.

The HTML gives the root Settings level and its existing fixed navigation levels one full-window host. It uses a full-window geometry with the current tokens, keeps Back and Close actions, and keeps content-sized notices outside that host. The generic `data-stack="settings"` marker also sizes other large sheets, including the AI change preview; it does not identify this host. The Settings host uses `data-presentation="settings-fullscreen"` instead.

The owner approved this presentation on 2026-10-29. The native A33 preview passed six original phone/M5 Settings methods and fifteen privacy methods. Its Add Close/focus check failed; the same failure also occurs with the production Settings sheet. Focus repair and final composed native checks remain required in `fix-native-settings-page-sizing/evidence.md`. The held HTML passed the selected Settings and adaptive regressions and EN/RU phone/iPad render review; the applied HTML is byte-identical to that candidate. Browser evidence does not qualify native focus, privacy or framework behavior.

## Soft continuity motion (signature move 7, 2026-10-08)

The root mockup shows the motion that DESIGN.md section 10 asks for, as a review aid with one set of tokens: the `--mo-*` custom properties on the page root. The browser timing does not establish native timing. The real values come from an `ios-motion-design` plan and a check on a real screen. The Motion control in the review panel (Full and Reduced, address key `motion`, read by the root mockup only) and the system Reduce Motion setting both replace each change at once, with a 0.1 s crossfade for the tab lens and the chart. The motions apply DESIGN.md section 10, section 5 (scrub), and section 6 (Add zoom). The only proposal is the set of timing constants, which section 10 does not approve. The design hub sets the same `motion` key from its review bar and replays the same `--mo-*` tokens in its motion board, which also shows a goal-reached specimen that this mockup does not have yet.

| HTML surface | Native candidate | Sizes, curves, and color roles | Accessibility, Reduce Motion, and hidden mode |
| --- | --- | --- | --- |
| Motion tokens | Implemented on 2026-10-17 as `Motion` in `Sources/VeyrandiUI/Motion/Motion.swift` (OpenSpec `add-native-motion-tokens`): `Duration` tokens `fast`, `short`, `medium`, `long`, `reduced`, `stagger`, `Motion.settle(_:)` on the settle curve, `Motion.fade`, and `Motion.select` as `.spring(duration: 0.35, bounce: 0.1)` | Durations 0.12, 0.2, 0.35, and 0.45 s. The settle curve never passes its end value. Only the selection curve bounces, by about 0.1. The browser curves are cubic-bezier stand-ins for the springs. No motion adds a color | Every custom animation reads `@Environment(\.accessibilityReduceMotion)` and uses `nil` or a 0.1 s `.opacity` transition. A new animation is a local, interruptible `withAnimation` tied to one state change, never a loop |
| Tab lens | The system `TabView` draws and moves its own selection; do not rebuild it. A custom bar would use a `matchedGeometryEffect` lens with `Motion.select` and `.symbolEffect(.bounce, value: selection)` on the new symbol | Lens 54 pt high with a 27 pt corner inside the 31 pt bar corner (31 minus a 4 pt inset), fill 2, tint symbol. The screen body swaps at once, as `TabView` does: no crossfade and no slide | The selected trait comes from `TabView`. Reduced: the lens appears with a 0.1 s opacity change. No haptic beyond the native tab feedback |
| Segment thumb | `Picker` with `.pickerStyle(.segmented)` moves its own thumb; the HTML thumb is the stand-in | 28 pt high with a 14 pt corner inside the 16 pt track. Travels from the old segment to the new one on `Motion.select`. The labels and the control keep their place | The selected trait and the group label are unchanged. Reduced: the thumb is already in place |
| Hero figure after a period step, a save, or a data change | `Text(value, format:)` with `.monospacedDigit()` and `.contentTransition(.numericText(value: amount))` inside `withAnimation(Motion.medium)`; a sign, currency, unit, or Incomplete change uses `.contentTransition(.opacity)` | Only the changed digits move, 0.9 em up over 0.35 s on equal tabular widths. The currency and the sign never roll. A save plays once, when its sheet closes. No motion on a first view, a tab return, a space change, or a show after hidden mode. Sentence values crossfade over 0.2 s | The `accessibilityLabel` holds the final value at once; the roll is not spoken. Reduced: the final value at once. Hidden: the hidden figure never rolls |
| Over time columns after a mode switch or a period step | Swift Charts `BarMark` with a stable identity per day; heights animate from 0 with `.animation(.smooth.delay(Double(index) * 0.018))` | After a switch to Over time or a period step, the columns rise from the baseline over 0.35 s, 18 ms apart, then the average and the dots fade in over 0.2 s. A first view, a screen visit, or a selection replays nothing | The day list and the readout stay the exact equivalent. Reduced: immediate |
| Chart frame on a mode or range change | A fixed-size container, with both charts in a `ZStack` and `.transition(.opacity)`, and the container height changed inside `withAnimation(Motion.medium)` | The old chart fades out in 0.12 s and the new one fades in over 0.2 s after a 0.12 s delay. The frame height moves in 0.35 s with no overshoot, no growth from zero, and no stagger. The hero, the sentence, and the scope caption do not move | Show as list stays the accessible equivalent. Reduced: one 0.1 s opacity change with no height change |
| Over time scrub | `chartXSelection(value:)` on the day axis, a `RuleMark` guide, the other days at 28 % opacity, the selected day split by category, `.sensoryFeedback(.selection, trigger: selectedDay)`, and `accessibilityChartDescriptor` with an adjustable day value; gate the drag with `LongPressGesture(minimumDuration: 0.25)` only if it fights the scroll view | A tap selects a day; a drag moves the guide one day at a time, the dimming follows in 0.2 s, and the header crossfades in 0.12 s. The HTML stand-in is a transparent native range input over the covered days | The slider value text names the day, Expense, Income, and the record count. Reduced: the readout changes without a crossfade |
| Medium Add chooser and large entry | Native sheet presentation, expansion and navigation within the retained host | One full-window host without detent changes. The HTML retains its capsule-to-full-window morph and fade timings as browser references. Native zoom is not implemented or qualified by this host correction | Focus moves into Add and returns to its origin after dismissal. Reduced: use the native reduced transition; installed native motion remains unqualified |
| More menu | The native `Menu`; its scale from the label is system motion | The HTML stand-in scales from 0.92 and fades over 0.2 s from the top right corner, and fades out in 0.12 s | Reduced: immediate |
| Hide and show amounts | `withAnimation(Motion.short)` on show only; hide runs inside a transaction with animations disabled. The toolbar symbol and the More menu item share one convention, the state: `Image(systemName: hidden ? "eye.slash" : "eye")` with `.contentTransition(.symbolEffect(.replace))` | Hide replaces the values and marks at once. Show fades the money back in over 0.2 s, and a hide stops a running show. No shimmer and no loop. The symbol is replaced over 0.2 s. No haptic beyond the native toggle feedback | Reduced: immediate in both directions. The toolbar label stays the action ("Hide amounts" or "Show amounts") |

Open items for the native slice. The motions were checked in a headless browser: the animations that start, their durations and curves, the cleanup of the temporary copies, the scrub with synthetic pointer events, and Reduced from the control and from the system flag, in light and dark, L and xxL, English and Russian, hidden mode, and the difficult-data fixtures. Unrun: native timing and spring tuning, `numericText` behavior for a digit count change, the `.zoom` source for a toolbar item, the scrub gesture with the system scroll view and a real touch, the Selection haptic, a VoiceOver pass for the rolling hero and the scrub, and an Instruments hitch check. The scrub hold of 0.25 s and the selection overshoot are review values.

## Transactions search and filter tokens (audit finding TX-1, 2026-10-08)

The Transactions lead had a grey search field over four identical grey chips (Account, Type, Category, Currency) that wrapped three and one and showed no selected state. It now has one search field and, only when a filter applies, one row of removable tokens. This brings the filter state in line with DESIGN.md section 9 (tint marks selection) and section 2 (native search and controls). It adds no new DESIGN.md decision, so the DECISIONS entry is applied.

| HTML surface | Native candidate | Sizes, curves, and color roles | Accessibility, hidden mode, and states |
| --- | --- | --- | --- |
| Search field with a trailing filter control | `.searchable(text:)` with `.searchScopes` or a `.toolbar` filter `Menu`/`Button` that presents the filter sheet; the HTML capsule is a stand-in for the system search field | 44 pt high capsule (22 pt corner) in the lead fill; magnifyingglass leading, `line.3.horizontal.decrease` trailing in a 44 pt control. With filters applied the control and its count use the tint | The control reads "Filters" and, with filters, "Filters, 2". The count is a text equivalent. Hidden mode keeps the field, the control, and the tokens, placed on the page below the hidden lead, because that lead has no search |
| Filter choices | One sheet with a row per field (Account, Type, Category, Currency) and the current value or "Any value"; a row opens the existing per-field list, whose "Any" row clears the field | Rows use the standard sheet row. The sheet says "No filters are applied" when nothing is set | The Back control returns to the field list. The empty state is that sentence and the absent token row |
| Applied filter token | A removable token such as `Button { remove } label: { Label }` in a wrapping `Layout`; native iOS 26 search tokens (`searchable(text:tokens:)`) are the closest system form | 32 pt high capsule (16 pt corner), tint at 14 percent fill, label 15 pt medium in the tint mixed 70 percent with the lead ink so the label holds 4.5 to 1 in every palette and lead, trailing xmark 11 pt. Label part reopens the field choices; xmark removes | The label reads "Category: Groceries". The remove control reads "Remove filter Category: Groceries". Both keep a 44 pt hit area. Tokens wrap at large text and never clip or scroll; at xxL they grow to 44 pt. Focus returns to the filter control after a removal. The record summary and the list follow the filters as before |

Not done in this change: a Category token with its Lucide glyph and an Income token with the positive color glyph (the finding offers them; the plain tint token keeps one selection language), a date or amount token, and a Reset all control (the existing "Clear search and filters" note stays).

### Native compact-height empty Transactions results (2026-10-21)

At compact vertical size class with accessibility Dynamic Type, the native empty-result ContentUnavailableView uses the complete existing localized Text as its label, without the decorative magnifying glass. Other native size contexts retain the existing Label and image. This preserves the mockup's empty text-paragraph meaning and native typography; it adds no font cap, fixed height, query, privacy or command change. Reference: root-screens.html at24477ad, recResultList. The original Russian largest landscape capture showed the composite323-point label exceeding its260-point clear viewport. Both complete original phone methods passed on2026-10-21: ordinary English and Russian largest text, each in portrait and landscape. Original PNG/AX review confirms the complete message above the tab bar after native Close; receipt304cbd3c records the strict result and owned cleanup. Active-keyboard empty-result readability, spoken VoiceOver and other profiles remain unverified. See fix-native-empty-result-compact-layout.

## Caption separator and Planning figures (audit findings PL-1 and CA-13, 2026-10-08)

A caption joined its parts with a space, a dot, and a no-break space, so a wrap could put the dot at the start of a line (the Planning lead, the Laptop plan page, Capital, and the trip, category, subscription, and account pages). The separator now ends the part before it: a no-break space and a dot, then a normal space. The dot stays on the line it follows and the break falls after it. This brings every caption in line with DESIGN.md section 4, Localization: a separator dot does not start a line. In SwiftUI the parts are one `Text` built by concatenation or a `ViewThatFits` of one `HStack` and one wrapping stack; use `\u{00A0}` before the dot and keep the status unit as one `Label` with `fixedSize`.

A caption part that is wider than the line, such as a long Russian phrase at the xxL size, wraps inside itself instead of running past the edge. A part that fits a line stays whole and moves to the next line as a unit.

The Planning lead has two rows under the hero. Row 1 is the 15 pt secondary caption: Remaining, Expense limit, and the 24 pt scope button. Row 2 is the shared `.figs` component, two figures with a 13 pt secondary key over a 17 pt semibold tabular value: Even pace with its amount, and Status with the status unit (the symbol in the warning or negative color, the word and amount in the label color). On pace shows the first figure only. Hidden mode shows row 1 only and keeps the tracks. The figures wrap under each other when they do not fit one row, for example in Russian at the xxL size and 375 pt. The even-pace amount and the status unit still appear once on the screen.

| HTML surface | Native candidate | Sizes, curves, and color roles | Accessibility, hidden mode, and states |
| --- | --- | --- | --- |
| Caption row | One `Text` per part joined with a no-break space and a dot, in a wrapping layout | 15 pt secondary; the lead word in the label color, Medium | The dot is not read as a separate item; a line never starts with it |
| Planning figures row | `HStack` of two `VStack` figures, wrapping under each other at accessibility sizes (`ViewThatFits` or a flow `Layout`) | Key 13 pt secondary, value 17 pt semibold with tabular figures; 28 pt gap in a row, 12 pt between wrapped figures; status symbol 1 em in the warning or negative color | Each figure reads as one element: "Even pace, 320.00 euro" and "Status, Over 107.72 euro"; absent in hidden mode |

## Frame mode for the design hub wall (audit finding IX-7, 2026-10-08)

The address key `frame=1` puts the mockup in a frame mode for the Screens wall of the [design documentation index](../index.html): the review header, both side panels, the meta line, and the footnote are hidden and the page background is transparent, so the page shows the device alone. The index loads the root mockup five times, once per screen key, at 471 by 987 CSS pixels (the device with its bezel) and scales each frame to 220 pt wide. The frame mode is review chrome only: it changes no app layer, token, string, or state, and it is never written back by `writeHash`. The other four mockups read the same key and show their boards alone. Nothing here describes native behavior, and the frame mode has no native counterpart.

## Records and entry (2026-10-08)

The Records and entry lane covers every entry path of DESIGN.md section 6 and
the screens around it. All code is in the `LANE:records` CSS and JS blocks of
`root-screens.html`, one sub-block per slice (S1 to S8). Tests are in
`tools/tests/test_root_mockup_records.py` (455 tests); the full root suite is
`python3 -m unittest discover -s tools/tests -p 'test_root_mockup_*.py'`.
This section replaces the earlier statements that root entry saves nothing, that
statement import is deferred, and that Select is not available.

### Entry methods

The Add capsule opens the chooser (level `rec:add`). A method is one entry of
`REC_METHODS`; a later slice adds a method by pushing one entry. Text card and
Voice are entry methods equal to the Form; every method ends in a Save step:

| Method | What the person does | Result |
| --- | --- | --- |
| Form | Fills the Expense, Income, Transfer, Planned payment, or Refund form | Save writes one record, one transfer group, or one plan |
| Text card | Types or pastes up to 600 characters (an example is offered) and taps Analyze | AI draft review: one card per item found, then Save selected |
| Voice | Starts a recording, sees the live transcript, edits it, and taps Analyze | The same AI draft review as the Text card |
| Receipt or photo | Takes or chooses a photo (samples), crops it, and reviews one card with the image next to the extracted values | Save record, with the image kept only when its switch is on |
| File import | Picks an invoice, a statement, or a text bill (samples) and reviews the cards | Planned or Recorded for an invoice, Save selected for statement rows |
| Import a bank file | Picks a CSV, TSV, workbook, OFX, QFX, or QIF sample, maps columns, plans new accounts, and reviews rows | Import {k} records (and create {a} accounts), then Undo import |

Rules that hold for every method:

- Nothing is saved before a Save step. The AI methods never post a record from
  the analysis alone; the person ticks cards and taps Save selected. A card that
  needs a decision (unclear repeat, several totals, missing amount, unreadable
  date) starts unchecked and says why.
- The data path is stated before analysis: On this iPhone sends nothing; a cloud
  route names the recipient and, when Settings > AI analysis asks for it, opens
  Review the data to send first. A hidden-amounts session masks digits in the
  text field and in the transcript.
- Availability is one function (`recMethodState`): off, device not ready, cloud
  offline, microphone denied, speech unavailable. An unavailable tile opens an
  explanation with the cause, the fix, Open the form, and the other method.
  The form is always available.
- Settings > Entry still picks the mode: Input chooser, Amount first (an Expense
  with the amount focused and the other fields under More details), or Full
  form. The same page holds the entry defaults: default account and category,
  date (Today or Last used), optional fields, keypad (Decimal pad or
  Calculator), and amount arithmetic.
- Drafts keep the method that made them (Text, Voice, Receipt, Document) and show
  it as a badge. A draft resumes in the form or the review; Save as draft is the
  middle answer of every discard question.

### Session ledger and its limits

Everything a person saves goes through one write gate (`recWrite`) into the
session ledger `REC`. Balances follow one formula: opening balance plus the
effects on or after its start-of-day date up to today (24 Sep 2026 for the fixture
and the default opening date of a new account). Totals, budgets, charts,
rows, and search all read the same ledger, so a saved record changes them at
once, and Reset or a scenario change restores the fixture.

Limits, stated and not hidden:

- Memory only. A reload restores the fixture; Save and Done say nothing about
  durable storage.
- The reporting currency is EUR. A record in another currency keeps its own
  amount, accepted rate, and source; a reporting currency other than EUR is not
  modelled. Per-currency precision is real (JPY 0, KWD 3, others 2) with
  half-even rounding.
- Rates come from a fixed table with sources, age words (fresh, older, stale
  with a symbol, missing), and the cached caption offline. The converter and the
  manual rate use the same table.
- The record page, Edit, swipe, the row menu, Select, Split, attachments, and
  provenance rows exist for the Personal demo ledger and the records saved into
  it. Records of another space are listed, counted in its balances, and trashed
  with it, but have no record page.
- A typed top-level category saved into the Personal demo ledger is filed as
  Uncategorized with its typed label; a subcategory of a built-in category counts
  in its parent. Charts know only built-in categories.
- Voice, camera, photo library, file picker, location, the rate provider, AI
  analysis (a deterministic parser), the share sheet, and the PDF writer are
  simulated by samples; each sheet says so.
- A plan changes no balance and no actual total. There is no clock: Create a
  draft and Post automatically act only for a plan due today (24 Sep).

### Components

| HTML surface | Native candidate | Native question |
| --- | --- | --- |
| Add chooser, method tiles, Drafts, Templates, Repeat recent | Full-screen entry host with a NavigationStack, grid and Lists | No detents; a design decision may move Templates and Repeat recent behind More |
| Entry form shell: type control, Amount block, Where group, optional fields, docked Save with reason line | Form, TextField, Picker, safeAreaInset button | Keyboard insets, grouping on blur, a blocked Save that focuses the field |
| Currency, Rate, Account, Category, Tags, Type, Unit levels | NavigationStack pushes within the current entry host | Toolbar Add uses its medium/large native sheet; record Edit keeps its own sheet. Preserve Back and focus return in a pushed level |
| Saved level, failure alertdialog, discard questions | Result view within the same entry host, alert, confirmationDialog | Stacked answer order; live-region announcement |
| AI draft review: summary, cards with checkbox, marks, duplicate block, From: source span, evidence block, dock | List with selection | Accessible card actions, masked digits in hidden mode |
| Record page additions: Source and dates, Location, Evidence, Refunds, Split group | List sections | Read-only state in a read-only space |
| Edit record shell and Review changes preview | Form and a review sheet | Trial run of the edit for the Effect block |
| Row swipe, row menu, Select mode, batch bar | swipeActions, contextMenu, EditMode | The prototype anchors the row menu to a per-row anchor button |
| Account page More, Rename, Opening balance, Reconcile, Reorder, Add account | Menu, Form | Balance preview from the real formula |
| Categories, Payees, Rules, Templates, Entry pages | Settings Lists and editors | Conflict and merge rules of equal-rank rules |
| Attachment viewer, Location level | Quick Look, PhotosPicker, CoreLocation | Permission states and failed save |
| Split editor | Form with live remainder | Exact share rounding |
| Import, Export, PDF, Converter, Calendar day | Sheets and Lists | Real adapters, file coverage per format, share sheet |

### Flows and entry points

| Flow | Entry point |
| --- | --- |
| Add (chooser) | Add capsule or toolbar button on a root, the space screen, a trip page (starts linked to the trip) |
| Expense, Income | Chooser Form; Add in Amount first or Full form; `entry:<Kind>`; Calendar day Add a record (dated that day) |
| Transfer, Planned payment, Refund | Type control of the form; Record payment on a plan; Cover with a transfer on an account in deficit |
| Refund (linked) | Record page More > Record a refund |
| Text card, Voice | Chooser tiles; Choose a route returns from Settings > AI analysis |
| Receipt or photo, File import | Chooser source rows; File import also on the AI-off explanation |
| Drafts | Chooser Drafts group and All drafts; Transactions draft rows (resume, delete with ask) |
| Repeat recent, Template, Duplicate | Chooser groups; Settings > Templates > Use now; record menu, row menu, and swipe Duplicate |
| Save as template | Form (draft stays); record page More |
| Edit record | Pencil on the record page, row menu Edit, a fee record (opens the whole transfer) |
| In-place edits | Record page fields (Category, Trip, Payee, Note, Tags, Attachment, Leave out of reports); a failed save shows Could not save with Retry |
| Row swipe and menu | Transactions rows: swipe, long press, context menu, Shift+F10 |
| Select and batch | Transactions More > Select; row menu Select |
| Trash, Undo, Restore | Record page, swipe, row menu, batch; the Trash sheet lists a transfer or split as one row |
| Account page and management | Capital rows (including Credit card debt); More: Rename, Opening balance, Reconcile, Include in totals, Add currency unit, Archive, Statement PDF |
| Add account, Reorder accounts | Capital More; Capital capsule; Settings |
| Categories, Payees and rules, Templates, Entry defaults | Settings > Categories and tags, Payees and rules, Templates, Entry |
| Attachment, Location | Form rows and record page fields |
| Split, Undo split | Record page More (expense purchases) |
| Import (bank file) | Transactions More > Import statement; Settings > Import and export; space screen Import capsule; chooser Import a bank file |
| Export | Transactions More > Export records; Analytics More > Export report; Settings export |
| Record PDF, Account statement PDF | Record page More > Create PDF; account page More > Statement PDF |
| Search, filters, recent searches | Search sheet, Filters sheet, and filter tokens of Transactions |
| Calendar day | Transactions More > Calendar |
| Converter, Travel currency | Settings > Currency and rates; Trip page More; Open converter in the entry Currency level |
| Pending-sync marker, stale shared edit | Automatic when the Connection is Offline; Save changes of an Edit record with a sync conflict |

A read-only space shows none of the changing entry points; hidden-amounts mode
shows no amount, rate, balance, or digit anywhere in these flows; another space
never shows Personal values.

### Review-panel toggles

Each toggle is a failure or environment input of the review panel (section
Records and entry), not an app setting.

| Row | Options | Effect |
| --- | --- | --- |
| Save | Succeeds, Save fails | Every write is refused once and shows Could not save with Retry; the draft or the old value stays |
| Connection | Online, Offline | Cached rate caption; cloud routes cannot finish; saved records wait to sync |
| Microphone | Not asked, Allowed, Denied | System question, recording, or the explanation |
| Speech recognition | Available, Unavailable | Unavailable turns Voice off for the language |
| Camera | Not asked, Allowed, Denied | Receipt capture and Take photo |
| Location | Not asked, Allowed, Denied | Purchase location |
| Attachment storage | Normal, Unavailable | Every attachment is not on this iPhone |
| Import commit | Succeeds, Fails midway | The second set of ten rows fails once |
| Export | Succeeds, Fails | Could not create the file |
| PDF | Succeeds, Fails | Could not create the PDF |

The AI route (off, on this iPhone and not ready, cloud) and the sync state are set
in Settings > AI analysis and the Flows group of the panel.

### Hooks outside the lane

Outside the two lane blocks every edit is a one-line call with a
`LANE:records` comment, so a rebase onto the branch that rewrites `render()`,
`row()`, the sheet and menu presentation, and `readHash` stays small. The
hooks: `clearLedgerEdits`, `applyLedgerEdits`, `editRecord`, `actualSum`,
`deriveFixture` (account total, liabilities, budget records), `parseMoneyText`,
`originalMoney`, `recordField`, `recordType`, `closeSheet`, `retainReviewDraft`,
`resetTransient`, `render` (escaped `data-view`), `renderPanel`, `sheetMarkup`,
`screenTransactions`, `renderRecordList`, `recordFilters`, `filteredRecords`,
the search sheet, `recordView`, `recordHero`, `recordHead`, `recordBody`,
`recordToolbar`, `recordActions`, `trashAsk`, `trashSheet`, `upRow`,
`cpAccountRecords`, `cpRecordRow`, `accountRow`, `accountsSection`,
`plMerchant`, `stSpaceScreen`, `stCapitalScreen`, `stAcctRow`, `stNames`,
`stCatRows`, `stAccountPage`, `privateScreen`, `rootMenuGroups`,
`isMenuOpener`, and the category page. Menus, pages, and handlers that a slice
takes over are reassigned by registry (`ACTION_HANDLERS`, `MENUS`, `ST_PAGES`,
`REC_METHODS`, `REC_TYPES`, `REC_MORE`, `REC_ACCOUNT_MENU`,
`REC_RECORD_SECTIONS`, `REC_PANEL_ROWS`, `REC_OPT_FIELDS`, `REC_FILE_SAMPLES`).
The old entry code (`entryForm`, the review step, `editSheet`) is deleted. Dead
code that stays in the settings lane because it sits outside the lane: the
`st-export-*` handlers, the Settings category, payee, template, and entry
editors, and the `acct` branch of the entry form (all reassigned by the lane).

### Deferred and open

Gap rows still deferred, with the reason:

- Chooser length (row 10): the chooser keeps Drafts, Repeat recent, and
  Templates because DESIGN.md section 6 requires them, so it fills the large
  detent. Moving two groups behind More needs a design decision.
- Typed categories (row 14): a top-level typed category is filed as
  Uncategorized in the Personal demo ledger, because charts know only built-in
  categories; lifting it changes the fixture category table.
- Search (row 27): numeric search does not match transfer amounts and the text
  search does not read notes or tags; the search token for a filter still reads
  like Search: 38.20. Other spaces keep their own list without chips.
- Planned payment date limits (row 8): the seeded fixture plans bypass the date
  limits of the planned-payment form.
- Import (rows 16 and 17): closed in P1 slice B8 below. The adapters for TSV,
  XLS, XLSX, OFX, QFX, and QIF have samples, an Account column that matches no
  account plans a new account with a preview, and account type, groups, repeat
  words, and emoji are mapped. Transfer pair review stays open.
- Other spaces (rows 15, 30, 31, 32): closed by Current-space record journeys
  below. Fresh Personal and shared session records use the common detail, Edit,
  swipe, row menu, Select, attachment, location and supported expense Split flows.
- Hidden-amounts mode offers no swipe or row menu on name-only rows, and no
  transfer edit (a transfer edit needs its amounts on screen).
- Pending marker and stale edit (row 39): the stale warning is raised only from
  Save changes of Edit record, with two synthetic other-device values.
- Calendar (row 33): focus returns to the More button, not to the Calendar item,
  because the item disappears when the menu closes.
- Export, PDF, and attachments in export: simulated; a PDF of a plan or a
  transfer is not offered.
- Receipt and file extraction, voice, and camera are samples; a real provider,
  retained audio, and supported languages are open (F-014).
- Investment accounts are entered like any account; valuation stays in Capital.

Open owner decisions, also in the design index: the category order (the
prototype uses the Settings order; the data model defines none); the import
stage (S1 as product-decisions says, or slice 4 as the delivery plan lists);
the AI route for text parsing; location precision, attachment limits, and shared
deletion (F-017; the prototype uses a place name, 10 MB, and PDF, JPEG, PNG,
HEIC); and the default account per person per space (DESIGN.md section 12).

Not run: the browser smoke covered Chrome with Playwright over the main flows
in light, dark, compact, xxL, and Russian; VoiceOver speech, native
materials, keyboard insets on a device, and iPad adaptation remain unrun.

## Records and entry, review pass (2026-10-09)

The review of the Records and entry lane found one dead control, one injection
hole, one consent hole, and a set of layout and copy defects. Every P1 and P2 finding
is fixed, and so are the P3 findings that were cheap and safe. The decisions and
the open items follow.

Behaviour fixes:

- The per-card checkbox of every AI review (Text card, Voice, Receipt, Invoice,
  Statement) works again. Two handlers shared the key `rec-pick`; the card
  toggle is now `rec-card-pick`, and the option picker keeps `rec-pick`. A test
  fails on any new duplicate non-wrapping `ACTION_HANDLERS` key.
- A typed account name no longer injects attributes: the view key in `render()`
  is escaped (one-line hook). A native app should key an account page by account
  id, so a typed name never reaches the route, the hash, or a detail key; the
  prototype still keys it by name, and this is a recommended refactor that was
  not done.
- Retry after a failed cloud run goes through the same Review the data to
  send level as Analyze, so edited text is never sent without the review that
  Settings asks for.
- The receipt and file consent says Not sent: account numbers, other spaces, and
  your records. The image and the file text are what is sent, so attachments are
  no longer named as an exclusion.
- A finished Voice transcript does not take focus in hidden-amounts mode, so its
  digits stay masked until the person taps the field.
- Settings > Currency and rates shows the Travel group (and the Trip name) only
  in the Personal space with write access.
- Moving a purchase to Trash moves its linked refunds with it, the ask names
  them, and Undo or Restore brings both back. The rule: a refund never stays
  without its purchase.
- A draft whose account is archived resumes with a banner (Reserve is archived.
  Choose another account.) and a Choose account action, instead of switching
  silently.
- Repeat recent raises no Possible duplicate hint for the untouched copy; the
  hint starts when the amount, payee, or date changes.
- The Transactions header counts a saved transfer group once.
- Parser (contract 5.10 amended): a second number or a minus sign in a segment
  marks Check amount with a reason, tomorrow and завтра are read, and a yearly
  repeat with no date is assumed on 31 Dec 2026 and marked. An amount with a
  space accepts groups of exactly three digits only.
- Seeded fixture plans now read Planned, not paid, like created plans. This
  changes the agenda text that `test_root_mockup_audit_p3.py` and the state
  filter test assert; those assertions were updated on purpose.
- The pending-sync marker also shows on account-page rows.

Layout and control decisions:

- The category chips fit in two lines: the chips that do not fit move into All
  (`recFitChips`, a layout pass after render). At the larger text size the form
  keeps the Category cell.
- The type control is one segmented control of Expense, Income, and Transfer
  with a More button; Planned payment and Refund are picked in a Type level, and
  a Planned payment or Refund form shows a Type cell. At the larger text size
  the form shows the Type cell for every type.
- Transactions has one Filters control beside the search capsule (TX-1). The
  Filters sheet lists Account, Type, Category, Currency, Tag, Payee, Date, Amount,
  and State; Amount is absent while amounts are hidden. Each row opens its own
  level with a Back that returns to the Filters sheet, and an applied filter
  (including a calendar Day) shows as a removable token whose label reopens its
  choices.
- The Date filter is one radio group with native date fields, a Today shortcut,
  and an error tied to the fields (first date after the last, or a missing
  date).
- Discard, Discard changes, and Switch method use stacked buttons: Keep editing
  first and bold, Save as draft in the middle, Discard in red.
- The plan row has a labelled Record button; the check mark is kept for what is
  paid.
- Voice: a tinted mic disc, Start and Stop in the dock with the reason line, and
  the Sample picker after the control.
- Import fix rows have a placeholder and the Fix button at the end of the field;
  Exclude stays apart.
- Saved shows the payee once, in the body, with the sign and amount as one unit
  on their own line; the sheet title is the type. The result is announced
  through a live region that is filled after the render.
- Select mode has a two-button bottom toolbar: Edit (Category, Tags, Trip or
  event, Account, in one short level) and Move to Trash. The toolbar uses a
  level, not the pull-down menu, because the menu code places a menu under its
  opener and the bar is at the bottom.
- Smaller: 44 pt wide All chip and Fix button, amount placeholders in the local
  format, the rate label 1 USD in EUR, a Search currencies placeholder, a
  grouped Reconcile list with a symbol on Difference, no stale preview under an
  invalid opening date, a tinted capsule instead of dashed buttons, symbols on
  Deficit and Fully split, an opaque ask panel, a styled Clear search and
  filters button, a Drafts header with a count, untitled drafts named by source
  and day, and one focus ring colour (tint, replaced by red when invalid) on
  every field.
- Accessibility: review cards and split parts name their buttons (Edit coffee,
  Remove coffee, Use remainder, part 2), the plan Name field and the filter
  fields point to their error text, the export run keeps focus in the sheet, and
  a one-period rule keeps abbreviated Russian months from ending in two periods.
- Copy: no em dash, no reference product names in the parser keywords, Russian
  Voice samples, and distinct message keys for the consent title and Choose a
  route so older Russian strings no longer shadow them.

Open items, stated and not decided silently:

- The Add chooser keeps Drafts, Repeat recent (up to three rows), and Templates,
  because DESIGN.md section 6 requires them; so it fills the large detent and
  scrolls. Moving Repeat recent and Templates behind a More group needs a design
  decision.
- Left as they are: one mark line per AI review card, one notice at a time in
  the entry form, the second chip row in the Conflict and no-rule states, the
  repeated selected mark in the currency level (three labelled groups each need
  their own selected state), the redundant Back and Cancel buttons under some
  previews, and the text Back pill of the import steps (the sheet toolbar is
  being rewritten on another branch).
- Other Russian strings that an older entry shadows (for example Statement as По
  выписке, Original as Оригинал) read acceptably in their context and were kept.
- The review harness script for the Conflict state (`s6-shots`) drifted from the
  page; it is not a product defect.

## P1 gaps (2026-10-10)

This section is the index of the nineteen P1 rows that the 2026-10-10 gap report listed. Each row now has runnable behavior in `root-screens.html`, in a `LANE:` block placed after the records lanes. The slice sections that follow (P1 slice B1 to B9) hold the detail of each lane, and the section P1 review fixes (2026-10-11) holds the corrections of the review pass. Everything is memory only, a reload restores the fixture, and no provider, bank, or store is contacted. Product names stay out of the artifact. `tools/tests/test_root_mockup_p1.py` tests every row, and `P1HygieneTests` guards the lane markers, the hook lines, and the unique action keys.

### Rows, entry points, and states

| Row | Slice and lane | Entry points | States and review-panel rows |
| --- | --- | --- | --- |
| 1 File import: TSV, XLS, XLSX, QFX, QIF, new accounts, account type, groups, repeat, emoji | B8, `LANE:import` | Transactions More, Import statement; the Add chooser File method; a space with no account for a file that carries an Account column | An unmatched Account value plans a new account (Create, Import into the target, Skip), with name, type, and opening balance; locked workbook, empty statement, and unreadable file have their own sentences; a second import of the same QFX shows Already imported; Undo removes the batch accounts and plans. Panel: Save and Connection rows of Records and entry |
| 2 Budget create and edit with allocation warnings | B1, `LANE:budget` | Planning More, Edit budget or Set a budget; the empty Planning lead; the budget scope sheet; the Budget block of another space | No budget, budget, over limit; warnings never block Save; Save fails, Offline, Undo, Remove asks; hidden amounts; read-only. Panel: Budget (Fixture budget, No budget) |
| 3 Occurrence actions: Approve, Skip, Postpone, Record early, link a record, one payment for several plans | B2, `LANE:occurrences` | Every Upcoming row of a plan-like payment; the record page, Link to plans | Planned, Remaining, Approved, Paid, Skipped, Postponed, Overdue, Waiting to sync; Undo notice for skip, postpone, and link. Panel: Save and Connection rows |
| 4 Edit, pause, resume, and end a plan; edit this or later; month-end clamp | B2, `LANE:occurrences` | The occurrence sheet; the Repeating payments block and its rule sheet | Active, Paused since, Paused until, Pauses from, Ends after, Ended; clamp choice at the repeat level; split into an old and a new plan. Panel: Save and Connection rows |
| 5 Subscription lifecycle: trial, prepaid, fixed term, paused, cancelling, ended, reactivation | B3, `LANE:subscriptions` | The Subscriptions block header and list sheet; the subscription page and its More menu; the occurrence sheet of a renewal | Active, trial, prepaid, fixed term, paused, cancelling, ended, archived; a currency without a rate is left out of the total; hidden amounts; read-only. Panel: Save and Connection rows |
| 6 Add or edit a subscription | B3, `LANE:subscriptions` | The Add chooser group Plan ahead; Planning More, Add subscription; the list sheet; the empty block; Edit subscription on the page menu and the renewal sheet | Grey dock with the first exact reason, discard ask, Apply from for a changed price or schedule, Undo notice, Save fails with Retry, Offline pending |
| 7 Per-request review before any cloud send | B6, `LANE:ai-trust` | Ask AI composer Send on a cloud route | Where it goes, Scope, Sent, Not sent with counts, Cost, Choose another route; Send is grey while offline, not eligible, or empty. Panel: Ask AI outcome |
| 8 Run states: provisional text, validating, refusal, Stop | B6, `LANE:ai-trust` | Ask AI after Send or after the review | Preparing, sending, generating, validating, answer, refusal, failure (rate, credit, key, timeout, offline), Stop. Panel: Ask AI pace with Next step, Ask AI outcome, the eleven Ask AI state shortcuts |
| 9 Evidence-linked answer | B7, `LANE:ai-evidence` | The answer card: Evidence per claim, Coverage, Show records | Checked, corrected, and withheld claims; stale answer banner with Ask again; partial period, empty scope, missing rate; hidden amounts hide Evidence. Panel: Model total |
| 10 Scope selector | B7, `LANE:ai-evidence` | The scope capsule of the Ask AI page; Change scope in the review and in a scope refusal | Period, spaces, currency, domains, Left out; six domains listed as Not in this preview; discard ask; at least one space stays on |
| 11 On-device readiness reasons with Recheck | B6, `LANE:ai-trust` | The Ask AI readiness block; the Settings route cell and consent sheet; the records text card, receipt, and file checks | Ready, unsupported, off, downloading, language; Check again, Open Settings, Still not ready. Panel: Device model, Recheck result |
| 12 Plans screen with next action | B4, `LANE:plans` | The Planning Plans block; Planning More, Plans | All, Purchases, Expenses; empty, no result, hidden, read-only, other space; Show cancelled plans. Panel: Plans (Fixture plans, No plans) |
| 13 Plans summary | B4, `LANE:plans` | The lead of the Plans page and the Planning block | Estimated, paid, still to pay, assigned, shortage, exposure from one function (`plnSummary`); drafts are not counted; qualifiers for no price, expired quote, no rate |
| 14 New purchase form, duplicate, templates | B4, `LANE:plans` | The Add chooser group Plan ahead; Planning More, New purchase; the Plans page; the plan menu | Estimate in integer minor units, price not known yet, draft, grey dock, discard ask, Save fails, Offline; templates per space with a replace ask |
| 15 New expense or event form: components, stages, deposit | B5, `LANE:plan-estimates` | Planning More, New expense or event; Edit plan on a plan with costs | Component and stage editors, deposit as cash out, booked stage, live lines that never block Save, first revision at creation |
| 16 Plan detail page | B4, `LANE:plans` | A plan row; an occurrence sheet of a stage (Open plan) | Estimate, Funding, Payments, Components, Details, History; Cancel, Reactivate, Delete ask; a stale plan reads This plan is no longer available |
| 17 Estimate breakdown and revision sheet | B5, `LANE:plan-estimates` | The Estimate and Quote cells, cost rows, and Revisions rows of the plan page | Components, Totals, Range, Quote, Why it changed, live Effect line, Revisions; recorded payments never change; a reader sees the sheet without fields |
| 18 Plan funding sheet | B5, `LANE:plan-estimates` | The Funding cells, the Assign money capsule, and the next action Assign money; the Planning goal row | Cash pool and the goal as sources, availability, Funded, Shortage, over-assigned; release on cancel or delete; one allocation store feeds the page, the summary, the sheet, and the goal row |
| 19 iPad adaptive workspace | B9, `LANE:ipad` | Panel: Content width, Sidebar | Five profiles, sidebar visible, overlay, or none, two panes on Transactions, dashboard columns, popover, large, and form sheets, keyboard and pointer. Panel: Content width (seven profiles) and Sidebar (Default, Open, Closed) |

The existing Save fails and Offline toggles of Records and entry govern every new write flow of rows 1 to 6 and 12 to 18. Ask AI writes no record, so Save fails does not apply there.

### Components and native candidates

| HTML surface | Native candidate | Notes |
| --- | --- | --- |
| Budget editor, envelope, and category levels | A `NavigationStack` sheet with a `Form`; a locale-aware decimal `TextField` with the native numbers-and-punctuation keyboard; focused-input Done above Save in the regular-height footer; native navigation Done and Save while input is focused at compact height; `confirmationDialog` for Remove | The check group is a `Section` of `Label` rows; a grey Save keeps its reason in `accessibilityHint` |
| Occurrence sheet and its levels | A sheet with `.presentationDetents`; grouped `Button` rows; `DatePicker` for On a date; `confirmationDialog` for Approve and Delete | The status line is a `status` element; groups follow the DESIGN.md section 5 order |
| Repeating payments block and rule sheet | A `Section` of `NavigationLink` rows with a state `Label`; a sheet for the rule | State is a word plus a symbol, never colour alone |
| Subscription form and levels | A `Form` with `Toggle`, `DatePicker`, and a `Picker` pushed as a `NavigationLink` for currency, repeat, category, and account | The live yearly line is a `Text` below the amount field |
| Subscription page and list sheet | A `ScrollView` of grouped cards with a state `Label`; a `List` in a sheet for the groups | More is a `Menu` whose items follow the state table |
| Plans page and Planning block | A `List` with `Picker(.segmented)` for All, Purchases, Expenses; `NavigationLink` rows; a custom `Capsule` funding track | The track is an `accessibilityElement` with text such as Assigned 300.00 of 1,600.00 |
| Plan detail page | A `ScrollView` with sections; `Menu` for Edit, Duplicate, Save as template, Cancel, Delete; a prominent `Button` for Record payment | Delete and Cancel ask first |
| New purchase, New expense or event, component, and stage editors | A `Form` with `Stepper` or a numeric `TextField` for quantity, `Picker` for category, currency, and kind, `DatePicker` for dates, `Toggle` for flags | The total line is updated in place; Save is grey, never disabled |
| Estimate and Funding sheets | A `Form` with `LabeledContent` rows, a `TextField` per source, and a revisions `List` | The Effect line is `accessibilityLabel` text, not a colour change |
| Ask AI review | A large sheet `Form` with a docked Send; Choose another route is a separate `Button` | Cost rows read Amounts are hidden in hidden mode |
| Ask AI run, refusal, and failure | The VeyrandiUI orb, a card `VStack`, `Button` for Stop and Retry; a `role="alert"` equivalent through an accessibility announcement | A late reply after Stop is ignored by a run id |
| Answer card, Coverage, and Evidence | A card `VStack`; `DisclosureGroup` for Coverage; a sheet for Evidence | Each Evidence button names its claim |
| Scope sheet | A `Form` with `Picker(.inline)` for period and currency, `Toggle` rows for spaces and domains | Cancel with a change asks first |
| Readiness block | An inline card with a reason `Text` and `Button` rows; Open Settings uses the system settings URL | Check again re-reads the system state |
| Import: file, map, review, done | `.fileImporter`, a `Form` with `Picker` menus per column, a `List` of rows, a result `List` | XLSX and QFX parsing needs a library or a parser decision (see the open items) |
| iPad shell | `NavigationSplitView` with a sidebar `List`, a content column, and a detail column; `.popover`; `.sheet` with `.presentationSizing(.form)`; `.keyboardShortcut`; `.hoverEffect`; `horizontalSizeClass` | The width thresholds 700 and 1100 pt are prototype values for the native slice to confirm |

### Deferred and still partial

- Budget cycle, carry-over, and cash assignment are drawn as static cells with a footnote (P2). A typed category cannot be an envelope.
- Plans: plan hold and archive, filters and search, scenarios and comparison, and denied-access states are P2. There is no goal form or goal page; funding sources are the cash pool and the one fixture goal.
- Plan edits: a record saved against a later slot of a plan that is then split stays on the old plan. A postponed row of a plan with the Create a draft policy keeps its draft row on the original day. Swipe actions, a context menu on Upcoming rows, a Handled group, attention filters, and catch-up on resume are P2.
- Subscriptions: the price-change history view, cost views by due and paid, service templates, and discovery are P2. There is no per-subscription reminder; Remind me opens the global Lead time. A date field accepts 2026 only.
- Ask AI: the model picker, usage and spending limits, run history, and follow-up threads are P2. Save fails does not apply. The fixture model correction rule (one currency unit) is a fixture policy.
- Import: transfer pair review for QIF and OFX transfer rows is P2 (they import as ordinary records with a note). A protected workbook fails with its own sentence and has no password prompt.
- iPad: Ask AI as a split view, a pointer drag for dashboard reorder, and a shortcut settings page are deferred. Only the two lead line charts and the flow diagram follow the wider lead.
- Not proved by the Node harness or the browser shots: VoiceOver reading order, native materials, real keyboard insets, real hover, a real file picker, a real Apple Intelligence state, the live orb frame rate, and a native split view.

### Open owner questions and proposals

- Budget envelopes for typed categories need the chart model to know typed categories (open).
- Refundable deposits use exposure, return, and retention purposes. The F03 section below defines the implemented lifecycle.
- The Ask AI answer total leaves a GEL record out when the GEL rate is missing, while Analytics keeps the accepted historical EUR value (open).
- An Ask AI approval is stored on each Send, so with the review switch off a repeat question on the same route, scope, and price date is sent at once (proposal).
- The example price list for the cost row is a fixture; the real source and update rule are not decided (open).
- Import: statement import stage S1 or slice 4, the opening balance of an account created from a file (the start of its earliest row date), and how XLSX and QFX are parsed natively (open or proposal).
- A prepaid period that does not renew ends the subscription, and Apply from Next charge means the first charge after today (proposal).
- Plans: drafts are left out of the summary, and a plan keeps one currency for its stages (proposal).
- iPad: the 700 and 1100 pt thresholds, the overlay sidebar, and the two-pane Transactions are proposals; the contract is DESIGN.md section 11.

## P1 slice B1: budget create and edit (2026-10-10)

Closes the P1 row "Budget create and edit, with allocation warnings; Edit budget and Set a budget wiring" (F-030, F-031, F-032). Code lives in the `LANE:budget JS` block, after the records lane. The lane also owns the shared P1 registries that the later P1 slices push into.

### Entry points and levels

- Planning More: `Edit budget`, or `Set a budget` while the space has no budget (writers only). A shared space or a fresh Personal space gets the same item in its More, because their Planning has no Month calendar group of its own.
- Planning without a budget (Personal demo): the lead shows `No budget yet`, one sentence and the capsule `Set a budget`. No Remaining hero, no pace chart. Upcoming, Trips, Subscriptions and Goals stay below. A read-only space reads `This space has no budget.` and the read-only line, with no capsule. Hidden amounts keep the capsule and show no figure.
- The budget scope sheet (the info button of the Planning caption) ends with an `Edit budget` button for writers. The editor is a level above the scope sheet: Cancel, Save and Discard return to it, and it shows the new envelopes.
- Another space and a fresh Personal space: a `Budget` block on Planning (name, `Spent of limit`, the envelope bar, the scope line) with an `Edit budget` or `Set a budget` row. A space with a budget is treated as a space with content, so its Planning shows the lead, Upcoming and the block instead of the empty-space page. An empty space with no plans keeps its empty page and reaches `Set a budget` through More.
- Levels: `bud:edit` (scope cells, Envelopes, Check, Remove budget, docked Save budget), `bud:env` (category, Limit field, Spent so far, Check, Remove envelope; Done), `bud:cat` (radio list of the unused built-in expense categories).

### Rules

- One envelope per built-in expense category. A typed category cannot be an envelope, because the charts know only the built-in ones. Cycle, carry-over and cash assignment are not drawn (P2): the editor shows `Month · September 2026`, `EUR` and `Expense limit` as static cells.
- Limit is parsed with `recParseAmount(text, 'EUR')`. Save is grey with the reason: the first envelope with a bad or empty limit (named), `Add at least one envelope.`, or `No changes to save.` A grey Save moves the focus to the envelope that blocks it. Typing patches the help line, the Check group and the Save button in place.
- Check group (never blocks Save): limits above income this month, or no income; limits above eligible cash; an envelope below what it already spent (the envelope still saves); categories with spending and no envelope. Cash is `recAccountsTotal()` in the Personal demo space (the demo total plus accounts added in this preview) and the sum of included, non-archived, non-debt accounts converted to EUR in another space (`budCash`); a missing rate skips the cash warning. Spent comes from the month records of the open space up to 24 Sep, refunds reduce it.
- Write path: `recWrite` only, so the review-panel Save fails toggle refuses Save, Remove and Undo, and keeps the draft with the banner `Could not save` and Retry. Offline marks the budget `pending` and the notice reads `Budget saved. Waiting to sync.` Undo (notice on Planning) restores the previous budget through `recWrite` as well. Remove budget asks first.
- Stores: `BUD.by[key]` with key = space id, and `personal:fresh` for a fresh Personal space. The Personal budget derives `input.envelopes` for the demo ledger (D is always the Personal ledger), so the hero, pace chart, envelopes, Cover donors and the scope sheet follow. The scope sheet text that named the three fixture categories is now built from the envelopes (`budIncluded`).
- Cover with fewer than two envelopes (no donor) shows the existing sentence `Select a source envelope and use a positive amount within the source envelope available limit.` and a disabled review button. A stale Cover form for a removed envelope closes instead of throwing.

### Review panel

Row `Budget`: `Fixture budget` and `No budget` (acts `p1:bud-fixture`, `p1:bud-none`). The existing Save and Connection rows of Records and entry govern every new write.

### Shared registries (for the later slices)

`P1_RESET`, `P1_RESET_TRANSIENT`, `P1_APPLY`, `P1_PANEL_ROWS`, `P1_DIRTY`, `P1_SPACE_BLOCKS`, `P1_SPACE_HAS` (new: a space with content for Planning without a budget), `P1_MENU_ITEMS.planning`, `P1_CHOOSER`, `P1_PLANNING` (`{after, html}` or `{wrap: 'goal', fn}`), with `p1PlanningBlocks`, `p1NoticeMarkup` (a notice with `p1: true` shows at the top of Planning), `p1AskDiscard` (`p1-keep`, `p1-discard`) and `p1Leave` (back to the sheet that opened a form, or close). A form level calls `p1Sheet(...)` so it is marked as a P1 form level, and a closing level with a dirty store asks first.

### Hooks outside the lane

One short line each, comment `LANE:budget`: `clearLedgerEdits`, `applyLedgerEdits`, `resetTransient`, `renderPanel` (markup and click), `screenPlanning` and `privatePlanning` (first line, and the return line), `rootMenuGroups`, `recSpaceHas`, `recSpacePlanning` (the notice and `p1SpaceBlocks`; an in-place hook instead of the reassignment that the contract named, so the Upcoming markup exists once), `budgetScopeDetail` (the dynamic included line and the Edit budget button), `coverForm` and `review-cover` (no donor, removed envelope). Three blocks of Planning moved into named constants so the no-budget screen reuses them: `plUpcomingBlock`, `plGoalBlock`, `plHiddenUpcomingBlock`. The `ST_NA` copy for the Edit budget stub is deleted.

### Limits

Memory only; a reload restores the fixture. The monthly-only and typed-category limits are closed by Budget workflows below. One budget per space remains; periods and terms are explicit. The envelope order is the order of creation. The Undo notice also shows on the Transactions list while it is set, as the other notices do.

### Tests changed on purpose

None of the existing tests changed. `tools/tests/test_root_mockup_p1.py` holds `BudgetTests`, `RegistryTests` and `P1HygieneTests`. The contract expected the Health envelope to show 18.03 spent (the Pharmacy record alone); the September ledger also holds a Clinic record of 30.00, so Health spent is 48.03 and the test states that figure.

### Native Budget input completion (2026-10-18)

Done ends the native keyboard session and retains raw input and the unfinished editor. It does not save or close the form. At regular height, one localized Done action appears above Save in the form-owned footer. At compact height with input focus, Done and Save move to the owning navigation bar and the footer returns after completion. Both commands retain their identifiers and existing actions; each requires a complete 44-point target, and Save keeps its original eligibility. Compact command labels keep their intrinsic width. The focused row uses stable identity and native scrolling when the Form size or safe-area insets change, so its label and value stay together. The Form, focus binding, parser and privacy observers stay in place. Limit and the optional rollover cap use the native numbers-and-punctuation keyboard with autocorrection disabled; the exact locale parser determines validity.

The input action is separate from the mockup's envelope-level Done action, which closes that level. HTML does not emulate the system keyboard. Native qualification must prove complete active-field and label visibility, minimum 44-point commands, complete Done text in the actual pixels, ordinary one-tap keyboard dismissal, raw input and Save eligibility at normal and largest text, through both rotations. Visibility checks include any native prediction panel and use the actual capture grid for containment; the minimum target remains 44 points. Current native qualification confirms both rotations and ordinary Done activation on largest-text iPhone and normal-text iPad, with complete labels, values and Done text. The original Save/edit, draft, EN/RU decimal and rollover-cap checks also passed the matching form composition. Selected-source checks, full semantic analysis and the unsigned Simulator build passed. The separate phone full contrast audit is still red.

### Native Budget detail scroll edge (2026-10-18)

Use the native hard bottom scroll-edge effect on the existing Budget detail List. Original light-phone captures confirm that it prevents financial glyphs from bleeding through the tab controls. Preserve the native hierarchy, all rows, values, labels, privacy projections, bars, scrolling and accessibility leaves. A plain VStack did not change the native viewport and is rejected. This visual improvement does not qualify the full phone contrast audit: the SDK still flags an occluded €0.00 leaf under the tab bar. The full audit remains unfiltered and open; do not infer an SDK cause or broader appearance acceptance from this light-phone comparison. HTML does not model the UIKit viewport.

### Native Account input completion (2026-10-26)

Account correction retains inline Save and focused native Done in its navigation bar. Done ends editing without saving or closing. The hidden mask is a native prompt outside editable text, and the retained name stays concealed without changing its raw value. On 26 October 2026, all three English Account methods passed on phone and M5: ordinary/largest `450.25` input and complete Done/Cancel through portrait/landscape, explicit Save/relaunch, and hidden fresh `400`, one Done, known Save failure and discard/relaunch preserving the same `Salary500more` account and original `500` with no unfinished intent. Original PNG/AX and empty warning results were reviewed. The four current Account files match those six H6 bodies, the passed full S7 check and the passed full S8 semantic analysis; see the [bounded Account closure](../../../openspec/changes/fix-native-account-input-completion/evidence.md#account-scope-integration-closure-2026-10-26). This closes only the matched Account scope. The whole latest Main composition, hosted CI, actual VoiceOver speech, unknown outcomes, device lock and the full Simulator gate remain outside these results.

### Native Investment input completion (2026-10-27)

New holding and opening correction keep their native numeric fields and exact locale parser. Done ends input without saving. Compact-height input places Done in the leading toolbar and the sole Save or Review command in the confirmation action; regular accessibility-size input keeps Save or Review in its footer. The whole Done control uses its ideal width so its complete label stays inside its native target. Numeric fields use the native numbers-and-punctuation keyboard, and the focused row responds to visible viewport size changes.

G18 passed the complete largest-text phone input journey through both forms, rotation, exact financial values and relaunch, with native/strict exits 0 and empty SDK warning results. See the [bounded Investment result](../../../openspec/changes/fix-native-investment-keyboard-completion/evidence.md#g18-complete-phone-input-qualification-2026-10-27). M5 input, recovery, current full analysis and the full Simulator gate remain open. This result does not accept those routes or actual VoiceOver speech.

### Native Goal input completion (2026-10-22)

Goal creation, target correction and cash assignment share `NativeGoalInputActions`. Regular-height input uses a form-owned footer. Done and Save use one row when both full labels fit; otherwise, Done sits above Save. Focused compact-height input uses native navigation actions. Both amount fields use the native numbers-and-punctuation keyboard with autocorrection disabled; the existing locale parser decides validity. Cancel, Pause, retained review, unknown outcome, privacy and financial commands retain their existing behavior.

On 26 October 2026, G16 passed the two complete phone GoalFunding methods at ordinary and largest text, with native and strict exits 0, empty SDK warnings and no matching emitter events. The largest journey retains complete Target amount and Assignment amount captions with raw values 300 and 100, full native Done/Save targets and one-tap keyboard dismissal without saving through portrait and landscape; original explicit Save/relaunch and financial assertions pass. This accepts only those two phone methods. Current M5 and the remaining three Goal cases (target correction, near-complete owner/ring and light contrast), final-source check/analysis and the full Simulator gate remain open. Fixture preparation keeps the exact Form/owner and reveals an offscreen row before its one action. See the [Goal evidence](../../../openspec/changes/fix-native-goal-keyboard-completion/evidence.md#g16-phone-funding-qualification-2026-10-26) for the bounded result and retained failures. Actual VoiceOver speech remains unverified; HTML does not emulate the native keyboard.

## P1 slice B2: occurrence actions and the plan lifecycle (2026-10-10)

Closes the P1 rows "Occurrence actions: Approve, Skip, Postpone, Record early, link an existing record to a plan, one payment covering several plans" (F-004, F-022, F-037, F-039) and "Edit, pause, resume and end a plan or rule; edit-this-or-future choice; month-end clamp" (F-036, F-004, J-022). Code lives in the `LANE:occurrences JS` block (and a one-rule `LANE:occurrences CSS` block), after the budget lane.

### Entry points and levels

- Every Upcoming row of a plan-like payment (Planning agenda, Overview, the month sheet, the Planning of another space, the Transactions Planned filter, and the hidden-amounts rows) routes to `rec-plan:<planId>:<iso>`, which opens the occurrence sheet (key `rec:plan`, title `Planned payment`). The three fixture plans are now seeds (`OCC.seeds`: Weekly groceries, Rent monthly on the 1st, Gym monthly on the 5th). Their rows replace the fixture rows with the same day, amount and order, so `D.upTotal` stays 828.89 and `D.upcoming` keeps 6 rows. The long-names fixture keeps its suffix.
- The Planning block `Repeating payments` (between Upcoming and Trips and events; also on the Planning of another space) lists the rules with a repeat line, the next payment and a state word with a symbol: `Active`, `Paused since 24 Sep`, `Paused until 20 Oct`, `Pauses from 1 Oct`, `Ends after 31 Oct`, `Ended 30 Sep`. A row opens the rule sheet (`occ-rule:<planId>`, title `Repeating payment`): the same cells with `Next payment`, no occurrence actions. The block is absent without a repeating payment. A plan that was split by Edit this and later is listed once (the newer half).
- The record page More menu has `Link to plans` (writers; a record that has free amount and no plan of its own). The record page lists the plans that a record pays under `Plans`, each with `Unlink`.
- Sheet body: payee, status line (`role="status"`, symbol and word: Planned, not paid; Remaining {amount}; Approved; Paid; Skipped; Postponed to {date}; Overdue; with `Waiting to sync.` while Offline holds a change), the cells (Amount with About when estimated, Due date with `Moved from the 31st to the last day of the month` when clamped, Repeats with the clamp rule, `Plan status` for a paused or ending plan, When due, account, category, note), `Payments` (records and links that cover the occurrence; a link has `Unlink`), then the action groups in the order of DESIGN.md section 5: `Approve` (primary; only a fixed amount that is due) and `Record payment` or `Record early`; `Link a record`, `Postpone`, `Skip this payment` (or `Restore this payment`, or `Back to {date}`); `Edit plan`, `Pause plan` or `Resume plan`, `End plan` (the last two only for a repeating plan); `Delete plan`. A read-only space shows the facts and the payments, no group.
- Levels (all return to the occurrence sheet; Back returns the focus to the cell that opened the level): `occ:postpone` (Tomorrow, In a week, On a date), `occ:link` then `occ:alloc` (amount to link, default is the smaller of what the record has free and what the payment still plans), `occ:scope` (This payment only, This and later payments) then `occ:one` (Amount, Due date, Note) or the entry form with `UI.entry.planEdit`, `occ:pause` (Until I resume, Until a date), `occ:end` (After this payment, Today, On a date), and `occ:linkrec` from the record page (one amount field per unpaid occurrence of the space, up to eight, with a live `Left on this record` line).

### Rules

- Statuses follow contract 3.2. An approved record that is moved to Trash stops counting, so the occurrence returns to planned (a skipped or approved row never hides an unpaid occurrence for good). Links to a trashed record pay nothing.
- Approve asks first (the body names the amount and date, the hidden variant names the date only), then saves one actual record through the records writer, and the status becomes Approved. It has no undo. A second tap adds no second record.
- Record early: a payment that is not due yet is recorded today (`planDate` stays the slot, so the row leaves Upcoming or keeps `Remaining`). This changes the earlier behaviour, where the record carried the due date.
- Postpone moves the row to the new date and names the old one (`Postponed from 1 Oct`); the slot key never moves, so the next slot of the rule is unchanged. Tomorrow and In a week count from the later of today and the due date, so the new date is always after the due date. A date beyond 7 Oct removes the row from the 14 day window.
- Link: the sum of the links of a record is at most its amount, and each link is at most what is still planned on its occurrence. A link adds no record and moves no balance. Candidates are the records of the open space with the same direction, not a transfer or a refund, not saved against a plan, with free amount, within 45 days of the due date (the Personal demo ledger lists the fixture records too).
- Edit: a non-repeating plan, the first slot and a rule edit in place. A later slot of a repeating plan asks for the scope. This payment only stores an override (amount, note, and a later date that behaves as a postpone). This and later payments ends the old plan the day before and starts a new plan (`prev` set) at the chosen date. Saved records are never changed.
- Pause stores `{from, to?}` ranges: paused slots disappear without backlog (catch-up is not offered). Resume asks first and ends the open range today. End sets the last allowed date (inclusive). Dates are checked as in the other forms.
- Month-end clamp: the repeat level shows `When the month has no such day` (use the last day, or skip that month) when the intended day is above 28. A monthly plan on the 31st gives 30 Nov and 31 Dec with the first choice, and 31 Oct and 31 Dec with the second.
- Every write goes through `recWrite`: Save fails keeps the state, shows `Could not save` with Retry (focus on Retry), and Retry applies the change once; Offline marks the change pending. Skip, Postpone and Link also set an Undo notice on Planning.
- Hidden amounts: the sheet and its levels without money (Postpone, Pause, End, Scope) keep working and show names, dates and status words; Link and Change this payment open the shared `Amounts are hidden` sheet; Approve confirms by name and date.

### Extension points for the later slices

`OCC_PLAN_SOURCES` (functions `(id) => planLike | null`), `OCC_GROUPS` (`source => (plan, iso, rule) => html` for the plan-level groups), and the helpers `occStatus`, `occRow`, `occAmount`, `occDraftFor`, `occCommit`. An undated stage uses the key `open`: the sheet reads `No date` and offers Record payment and Link a record only.

### Hooks outside the lane

One short line each, comment `LANE:occurrences`: `selectReviewScenario` (derives through `applyLedgerEdits`, so the seeded rows exist after a scenario change), `recFormTitle`, `recFormBody` (the type control and Choose method are hidden for Edit plan), `recAskDiscard` (a changed Edit plan offers Keep editing and Discard only), the hidden Upcoming rows of Planning and Overview (route to the occurrence sheet), and the deleted `recPlanBody`, `rec-plan`, `rec-plan-delete`, `rec-plan-delete-keep`, `rec-plan-delete-confirm` (replaced by `occ-delete`, `occ-delete-go`, `occ-delete-keep` and the lane's `rec-plan`). Wrapped by reassignment, once each: `recPlanDates`, `recPlanPaid`, `recPlanLine`, `recPlanItems`, `recPlanPay`, `recUpRow`, `recRepeatBody`, `recSavedBody`, `recLarge`, `closeSheet`, and `REC_TYPES['Planned payment']` (`save`, `saveLabel`, `saved`).

### Limits

Memory only; a reload restores the fixture. No clock. Swipe actions and a context menu on rows, a Handled group, attention filters and catch-up on resume are not built (P2). A link, a postpone or a skip can be undone from the sheet or the notice; an edit cannot. A record that was saved against a later slot of a plan that is then split stays on the old plan. A postponed row of a plan whose policy is Create a draft keeps its draft row in Transactions on the original day. An edited transfer plan re-reads its amounts from the form. Not proved by the Node harness or the Playwright shots: VoiceOver reading order, native materials, real keyboard insets, real hover.

### Tests changed on purpose

In `test_root_mockup_records.py`: the plan sheet test and the Russian levels test use `occ-delete`, `occ-delete-keep` and `occ-delete-go` (the handlers moved); the Record payment test and the planned transfer test expect today as the record date of a payment that is not due yet (Record early); the pay capsule test picks its own plan, because the seeded rows carry the same capsule; the Russian levels test lists only the plan rows that it created, because the seeded rows hold fixture names. In `test_root_mockup_audit_p3.py` the agenda row test reads the seeded row under its new key `occurrence:seed-groceries:2026-09-26`, and its click now opens the occurrence sheet instead of the generic detail. In `test_root_mockup_more_menu.py` the record menu list gains `Link to plans`. `tools/tests/test_root_mockup_p1.py` holds `OccurrenceTests`, `PlanLifecycleTests`, `OccurrenceExtraTests` and `OccurrenceFailureTests`, and `P1HygieneTests` covers the new lane.

## P1 slice B3: add and edit a subscription, and the subscription lifecycle (2026-10-10)

Closes the P1 rows "Subscription lifecycle: trial, prepaid, fixed term, paused, cancelling, ended, reactivation" (F-060, F-061, F-062) and "Add or edit a subscription from the app" (F-060, F-061). The stubs `Pause`, `Cancel subscription` and `Open merchant` (and the `Not available in this preview` level behind them) are gone. Code lives in the `LANE:subscriptions JS` block (and a one-rule CSS block), after the occurrences lane.

### Entry points

- Writers only. The Add chooser has the group `Plan ahead` with the tile `Subscription` while Planning is the screen; the Planning More menu (Personal and every other space) has `Add subscription`; the Subscriptions list sheet has an `Add subscription` button; a space or a Personal ledger with no subscription shows the block `No subscriptions yet` with an `Add subscription` cell; the subscription page More menu has `Edit subscription`; the occurrence sheet of a renewal has `Edit subscription`. A read-only space shows none of them.
- The Subscriptions block header opens the list sheet (`sub:list`): the button `Add subscription`, then the groups `Active` (active, trial, prepaid, fixed term), `Paused and ending`, `Ended` and `Archived`, each row with its state words. Under the block a cell `Paused, ending and ended` with a count opens the same sheet (shown only when such a subscription exists).
- The page `subscription:<name>` is rebuilt: the merchant mark, the charge amount in its own currency as the hero, a caption (`Monthly · renews 2 Oct`, or `{interval} · next {date}` for any other schedule), a state chip with a symbol and a word, a second line with the dates of the state, then `Coming up` (the next charge with `Renews` or `First charge`, `Trial ends`, `Access ends`; the next charge opens its occurrence sheet), `Payments` (this payee's records of the month), `Terms` (`From 1 Oct · 12.00 monthly`, one row per term), `History` and the actions of the state.
- Action arguments are subscription ids, not names (the contract said names): seeds use a slug (`internet`), a new subscription uses `u1`, `u2`. The page route stays `subscription:<name>`.

### The form (`sub:form`; levels `sub:cur`, `sub:repeat`, `sub:cat`, `sub:acct`)

Amount, Currency row, a live line (`About 119.88 a year`, or `Free until 1 Oct, then 9.99 monthly, about 119.88 a year`, plus `No rate for GEL. Left out of the total.` when the currency has no rate), Name, Price varies (Lowest and Highest, with the rule lowest <= amount <= highest and `Estimated` renewal rows), the Schedule group (Repeats, Free trial, Prepaid, Fixed term), the date fields of the switches that are on, Next charge (absent while a trial is on, and for a prepaid period that does not renew), Started on, Category, Account, Remind me (opens Settings, Lead time), Website, Note. Edit adds `Apply from` (Next charge, Today, On a date) as soon as the amount, the currency or the schedule differs from the stored term. The dock is grey with the first reason, never the `disabled` attribute; a field is marked after the first input or the first tap on Save. Free trial and Prepaid are exclusive and the helper line says which one turned the other off.

Validation (first failing field wins): name (required, 80 characters, unique among subscriptions that are not archived, case-insensitive), amount, range, repeat (custom 1 to 365, day 1 to 31), trial end and first charge (today or later, first not before trial end), prepaid until (today or later) and next charge after it, next charge, access end (today or later and not before the first or next charge), started on, apply date, account, website. A bad draft creates no row, no record and no store entry. Back inside a level never asks; Cancel or Close with a changed draft asks `Discard changes?`, and Keep editing keeps the typed text.

### Model

`SUB.items[space key]` holds subscriptions; the key is the space id, with `personal:fresh` for a fresh Personal space (the same split as the budget). The Personal demo ledger is seeded from `FIXTURE_INPUT.subs` (five subscriptions, monthly, with the next dates of the fixture); another space and a fresh Personal space start empty. A subscription holds `terms`: effective-dated conditions `{from, cur, minor, interval, anchor, until?}`. Each term is projected to one plan-like payment (`source: 'subscription'`, id `sub-<id>` for term 0 and `sub-<id>~<k>` for term k, registered in `OCC_PLAN_SOURCES`), so the occurrence sheet of B2 (Approve, Record payment or Record early, Link a record, Postpone, Skip) works on a renewal, and a payment stays with its slot because ids never change. `OCC_GROUPS.subscription` replaces the plan group with `Open subscription`, `Edit subscription`, `Pause` or `Resume`, and `Cancel subscription`; the plan actions (Edit plan, Pause plan, End plan, Delete plan) are never offered for a renewal.

State, first match wins: archived, ended (an end date reached, a cancel date reached, a fixed term over, or a prepaid period that does not renew and ran out), paused, cancelling (a cancel date still ahead), trial, prepaid, fixed term, active. D.subs lists active, trial, prepaid, fixed term and cancelling subscriptions; the totals (`D.subsMonth`, `D.subsYear`) count active, prepaid, fixed term and cancelling only, in integer minor units with half-even rounding (weekly x 52 / 12, quarterly x 4 / 12, yearly / 12, custom by its unit), converted to EUR. A currency without a rate stays in the list with `No rate for {cur}. Left out of the total.`, has no Upcoming row and no share. The renewal rows of the next 14 days come from the same projection and replace the fixture `renews` rows with the same day, amount and order (`D.upTotal` stays 828.89; the long scenario keeps its suffix); their label is `Renews` or `First charge`.

### Lifecycle

- Pause (`sub:pause`): Until I resume or Until a date (after today). `pause = {from: today, to?}`. Charges inside the range disappear and later dates do not shift. Resume is one action (`pause.to = today`). Both offer Undo.
- Cancel (`sub:cancel`): the intro says Veyrandi stops tracking and does not cancel the service with the provider. The choices are the end of the period (access until the day before the next charge; absent when no charge is left), Today, and On a date. The state is cancelling until the date, then ended (derived, no timer); a cancelling subscription is costed until then and has no charge after the date. Keep subscription clears the date; Access has ended asks first and ends it today.
- Reactivate (`sub:form`, mode reactivate): Amount, Repeats and Next charge (today or later). Same identity: the earlier terms end the day before the old end date, a new term starts, the cancel, end, pause, trial, prepaid and term data are cleared, and earlier payments and terms stay.
- Archive (asks first), Restore, Delete permanently (archived only, asks first; a seed id is kept in `SUB.deletedSeeds` until the scenario reset). Recorded payments stay in every case.
- Open merchant: with a saved website a sheet `Open {name}'s site?` and a button `Open website` that closes the sheet with the notice `Preview: the browser is not opened.`; without one `No website is saved.` and, for writers, `Edit subscription`.
- Edit with a changed price, currency or schedule adds a term from the chosen day (Next charge is the first charge after today, Today, or a date), drops terms that would start on or after it, and never touches recorded payments. A change on the first day of a term replaces that term. A change that does not touch money edits in place (a moved first charge or next charge re-anchors the schedule).

### States

Hidden amounts: the form, Edit and Reactivate open the shared `Amounts are hidden` sheet; Pause, Resume, Cancel, Keep, Archive, Restore, Delete and Open merchant keep working; rows, the page and the list show names, state words and dates and no amount, yearly figure, share fill or percentage. Read-only: no Add, no menu item except Open merchant, no capsule, no field; rows and the page still open with the same facts. Other space: its own store, no seeds, its own block (header with the totals, rows, the `Paused, ending and ended` cell, `Add subscription`) and its renewals in its Upcoming. Failure: every write goes through `recWrite`; Save fails keeps the draft or the state and shows `Could not save` with Retry (in the open level, or on the page when none is open; focus on Retry); Offline marks the subscription pending and the notice reads `Subscription saved. Waiting to sync.`; Undo (a notice on Planning and on the page) restores the list as it was and goes through the write path too. Russian covers every level.

### Hooks outside the lane

`subscriptionISO` accepts an ISO date and any month (and an empty value sorts last), comment `LANE:subscriptions`. In the planning lane the page, its handler `subscription`, the handler `pl-sub-noop` and the `MENUS['pl-sub-menu']` entry were deleted; the lane defines them again. Wrapped by reassignment, once each: `recPlanDates` (the start of a term, a trial or a prepaid period), `recPlanItems`, `recUpRow`, `recLarge`, `closeSheet`, `deriveFixture` (the totals count costed states only), `sectionDetail` (the block header opens the list sheet), `plSubRow`. No hook line is duplicated (P1HygieneTests checks).

### Limits

Memory only; a reload restores the fixture. No clock (today is 24 Sep). No provider is contacted, and Veyrandi never claims that the service changed. The price-change history view, cost views by due and paid, service templates and discovery are P2. Renewals are not offered in the `Link to plans` picker of a record (the list reads the plans of the open space only); a record is linked from the occurrence sheet instead. A year other than 2026 is not accepted in a date field; a charge that falls in 2027 shows its year. Not proved by the Node harness or the Playwright shots: VoiceOver reading order, native materials, real keyboard insets, real hover.

### Tests changed on purpose

`test_root_mockup_more_menu.py`: the Planning menu lists `Add subscription` for a writer, and the subscription page menu lists `Edit subscription`. `test_root_mockup_localization.py`: the Internet renewal row now opens the occurrence sheet, which writes the due date with the weekday (`пт, 2 окт.`). In `test_root_mockup_p1.py`: the fixture rows of Upcoming now carry plan ids `sub-music-streaming`, `sub-internet` and `sub-mobile-plan`; the long-scenario occurrence test reads the `seed-` rows only; the check that `recPlanDates` is reassigned once now reads the occurrences lane.

## P1 slice B4: Plans screen, Plans summary, Plan detail, New purchase (2026-10-10)

Closes the P1 rows "Plans screen (All, Purchases, Expenses) with next action", "Plans summary: estimated, assigned, paid, cash need, exposure", "Plan detail page" and "New purchase form; duplicate and templates" (F-200, F-201, F-203, F-207 as far as this slice reaches). Code lives in the `LANE:plans JS` block (about 700 lines) and a small `LANE:plans CSS` block. No `Not available in this preview` placeholder is left for these rows.

### Entry points

- The Planning block `Plans` (after `Repeating payments`, before Trips and events): the header and the chevron open the page, up to three rows in plan order, a total in the header, the footer `{shown} of {count}`. With no plan the block says `No plans yet. Plan a purchase before you pay for it.` and, for writers, the creation capsules. A space or a fresh Personal space with no data shows its own empty state, as before; the block appears once it holds a plan (`P1_SPACE_HAS`), and the creation paths still work from the empty state through More and Add.
- The Planning More menu (Personal and every other space) has `Plans` for everyone and `New purchase` for writers. The Add chooser has one group `Plan ahead` with the tiles `Subscription` and `New purchase` (writers). The Plans page lead and its empty state offer one capsule per creation entry. Every creation surface renders the registry `PLN_CREATE` (`{id, label, icon, sub, action}`), so a later lane adds an entry in one place. A plan row opens `plan:<id>`; an occurrence sheet of a stage has the cell `Open plan`.
- Back: the Plans page goes back to Planning (focus on the block header, or on More when the page came from the menu). The plan page goes back to the Plans page or to Planning, whichever opened it (`UI.plnFrom`), and the focus returns to the row.

### The Plans page

Lead: the title row, the estimated total as the hero, the caption `Estimated · {count} plans` (with `Partial` when a rate or a price is missing), two figure rows (Paid and Assigned; Still to pay and Exposure), the summary sentence, one line for each thing the figures leave out (`{n} without a price`, `{n} with an expired quote`, `No rate for {cur}: {n} left out of the total`), and the views `All`, `Purchases`, `Expenses` (an event counts as an expense). The More menu has `Show cancelled plans` (a checked item), `Templates`, and, for writers, the creation entries. Rows: the mark (category glyph when a category is set, else a Lucide mark), the name, `{Type} · {timing}` with a symbol and a word for a draft or a cancelled plan, the funding track with `Assigned {x} of {y}` (y is what is still to pay), the line `Next: {action}`, the target with `Estimated`, `Range` or `Quoted`, and the words `No price` and no number for an unresolved price. Order: the earliest unpaid dated stage, then the target date, then priority, then name; cancelled plans last and only when shown. A view with no result says `No purchases yet.` or `No expenses yet.` with `Show all plans` and the creation capsule.

### The plan page

Lead: the name as a chip, the target as the hero (`No price yet` for an unresolved plan), `{Type} · {category} · Quantity {n}` (the quantity only for a purchase), a status chip, the sentence `{paid} of {target} is paid. {need} is still to pay.` and, for a writer with an unpaid stage that has a price, the capsule `Record payment` (it opens the entry form for the first unpaid stage; Hidden amounts open it with an empty amount). Sections: Estimate (a cell for the target with the range, a cell for the quote with source, dates and confidence), Funding (Assigned, Still to pay, Shortage or Funded, and a track), Payments (one row per stage with its status word; the row opens the occurrence sheet of the stage, and the saved payments and links appear under `Linked records`), Components, Details (timing, priority, category, notes, the link or note as plain text, the trip) and History (`Created`, `Copied from {name}`, `Cancelled`). The More menu (writers): Edit plan, Duplicate, Save as template (only for a plan whose structure fits a template), Cancel plan or Reactivate, Delete plan. Cancel and Delete ask first and say that recorded payments stay; Delete removes the plan, its links and its allocations and keeps the records. A page for a plan that is gone reads `This plan is no longer available.`.

### Model and calculations (shared with the next lanes)

- `PS.by[space key]` holds the plans (the Personal demo ledger and a fresh Personal space have separate keys), `PS.templates[space key]` the templates, `FUND = {goals, alloc}` the funding data (the funding sheet of P1 slice B5 writes `FUND.alloc`; with no allocation `Assigned` is 0.00). The review panel row `Plans` (`Fixture plans`, `No plans`) restores the seeds or removes every Personal plan.
- Seeds (Personal demo ledger only): `Laptop` (purchase, 1600.00 from `AN_LAPTOP`, one Payment stage) and `Tbilisi trip` (event, 900.00 from `TP.plan`, window 3 to 9 Oct, stages Flights 480.00 and Daily spending 420.00, partly paid by a link of 30.00 to the record `transport-14`). The stages have no date, so no seed adds an Upcoming row and `D.upTotal` stays 828.89 with six rows.
- A stage is a plan-like payment `ps:<planId>:<stageId>` (registered in `OCC_PLAN_SOURCES`), paid through the occurrence sheet of the occurrence lane; its key is the due date or `open`. A dated stage of an active plan adds one Upcoming row in the next 14 days (`recPlanItems` is wrapped once). `OCC_GROUPS.plan` gives the occurrence sheet of a stage the one cell `Open plan`.
- Estimate (integer minor units, half-even): a component line is quantity times price; an included component adds 0 but stays visible (`Included in price`); a percentage component reads the required base; required, optional, target. `plnEstimate` is the one place; a later lane wraps it. Quantity 2 at 100.00 with a separate delivery of 20.00 gives 220.00; flagged included it gives 200.00. An unknown price is `est.mode = 'unknown'`: no number, `Set a price`, and the plan adds nothing to the totals (never zero). An expired quote keeps its total and is named. A foreign currency converts with half-even rounding (GEL 150.00 at 0.35 is 52.50); a currency without a rate leaves the plan out of the EUR total with the qualifier.
- Summary figures: estimated, paid (records and links of the stages), still to pay (target minus paid, floored at zero per plan), assigned (an assignment is consumed by payments first and never counts above what is still to pay), shortage, exposure (refundable deposit stages that were paid). `plnSummary()` returns them; the page, the block and the tests read the same function.
- Next action registry `PLN_NEXT` (first answer wins): draft `Finish the plan`; unresolved `Set a price`; expired quote; an unpaid dated stage within 14 days `Pay on {date}` (`Pay {stage} on {date}` for a plan with several stages); unpaid money `Record the payment`; paid `All paid`. A later lane inserts its own rule before `Record the payment`.

### The form (`pln:new`, levels `pln:cat` and `pln:cur`; title `New purchase`, `Edit plan`, `New plan` for the copy of a plan with a structure)

Name, Category (a radio list of the built-in expense categories and None), Quantity, the switch `Price not known yet` (hides the price fields), Price each, Currency (EUR, GEL, USD, RUB), Delivery or fees with the switch `Included in the price`, the live line `Total {amount}` (`Price not set` while the price is unknown; `No rate for {cur}. The plan is left out of the EUR total.` when the currency has no rate), Confidence, Timing (Flexible, By a date, Window), Priority, Notes, Link or note (200 characters, plain text, never opened), the cells `Save as draft` and `Save as template`, and the docked `Save plan` (`Save changes` for an edit). The dock is grey with the first exact reason (no `disabled` attribute); typing patches the total, the dock and its reason in place, so the caret stays. First failure wins, in field order: name (required, 80), quantity (a whole number 1 to 99), price, delivery, dates (2026, today or later), window order. A draft needs only a name; a draft with a bad date keeps the plan flexible. Cancel with a changed draft asks (the shared `Discard changes?` ask); Keep editing keeps the typed text.

- Save: one `recWrite`. Success opens the plan page with the notice `Plan saved` and Undo (offline: `Plan saved. Waiting to sync.` and the plan is marked pending). Failure keeps the form with `Could not save` and Retry (focus on Retry). Undo restores the plans and the templates as they were, through the write path.
- Edit: the fields of the draft are written back, the auto stage follows the new target, recorded payments never change. A plan with a structure that this form cannot edit (several stages or components, an expense or an event such as the Tbilisi trip) opens the event form of P1 slice B5 instead (`plnOpenForm` is wrapped); its costs are edited there and in the estimate sheet.
- Duplicate: the same form with `Copy of {name}` and the line `Links, funding and payments are not copied.`; the copy has new ids, no links, no allocations, no payments, no revisions, `from` set, a history line `Copied from {name}`, status active (a copy of a draft stays a draft). A copy of a plan with a structure keeps the components and the stages.
- Templates (manual, per space): `Save as template` stores name, type, category, quantity, currency, price, delivery, priority and notes (no dates, links, funding or history); a taken name is refused (`A template with this name exists.`). The menu item of the plan page asks for a name in a small sheet. The Plans menu `Templates` lists them; a row opens a summary with `Use` and `Delete template` (asks). The form shows `Start from a template` when the space has one; replacing typed text asks first.

### States

Hidden amounts: no amount, rate, percentage, range or financial warning on the block, the page or the detail (tests check with a regex over the text); names, dates, status words, next actions and neutral tracks stay; the form, Edit and Duplicate open the shared `Amounts are hidden` sheet. Read-only: no creation entry, no menu item that changes data, no capsule, no field; rows and the detail still open. Other space: its own plans and templates, no seeds, never a Personal value. Russian: every key and message has a value. Save fails and Offline apply to create, edit, template save, cancel, reactivate, delete and undo.

### Hooks outside the lane

`isMenuOpener` (one condition for `pln-menu`), the shared registries of the budget lane: `P1_PLAN_AHEAD` (the tiles of the one `Plan ahead` group of the Add chooser; the subscriptions lane tile now joins it instead of making its own group) and `p1MenuItems` (a registry entry may return one item or a list). `sectionDetail`, `recPlanItems`, `recLarge` and `closeSheet` are wrapped by reassignment from the lane. No other line outside the lane changed.

### Limits

Memory only; a reload restores the fixture. No clock (today is 24 Sep). No provider is contacted. The estimate breakdown and revision sheet, the new expense or event form, components and stages editing, the funding editor and the goal row line were built in P1 slice B5, which wraps `plnEstimateGroup`, `plnFundingGroup`, `plnComponentsGroup`, `plnCancelAsk`, `plnDeleteAsk` and `plnStagesGroup`. Deposit return and retention, plan hold and archive, plan filters and search, scenarios, and denied-access states stay P2. Not proved by the Node harness or the Playwright shots: VoiceOver reading order, native materials, real keyboard insets, real hover.

### Tests changed on purpose

`test_root_mockup_p1.py` (B2 tests): the Tbilisi seed adds one link (`ln-pln-1`) to `OCC.links`, so the B2 tests that count links count only the links that they made.
`test_root_mockup_more_menu.py`: the Planning menu lists `Plans` for everyone and `New purchase` for a writer, so the expected lists gain those items (a read-only space gains `Plans` only).

## P1 slice B5: New expense or event, Estimate breakdown and revision, Plan funding (2026-10-10)

Closes the P1 rows "New expense or event form: components, stages, deposit", "Estimate breakdown and revision sheet" and "Plan funding sheet: assigned, unassigned, shortage" (F-202, F-203, F-204, F-206, F-207 as far as this slice reaches). Code lives in the `LANE:plan-estimates JS` block (about 600 lines). It adds no CSS: every surface is built from `stCell`, `stGroup`, `recField`, `recDock` and `plnSeg`. No `Not available in this preview` placeholder is left for these rows.

### Entry points

- New expense or event: the registry `PLN_CREATE` gets a second entry, so the Planning More menu, the Add chooser group `Plan ahead`, the Plans page menu and the empty states of the Plans page and the Planning block offer it with no other edit (writers only). Edit plan on a plan with costs and stages (an expense, an event, a purchase with more than a delivery cost) opens the same form with the title `Edit plan`.
- Estimate sheet: the cells `Estimate` and `Quote` and the cost rows of the plan page, the row `Add a cost` of a plan with no costs, and the rows of the new `Revisions` section (they open the sheet with the history in view). A reader opens the same sheet without fields and without the dock.
- Funding sheet: the three cells of the `Funding` section, the capsule `Assign money` on the plan page lead (writers, active plan, money still to pay) and the next action `Assign money` (a shortage on an active plan; `PLN_NEXT` gets the rule before `Record the payment`). A reader opens the sheet without fields.

### The event form (`pev:new`, levels `pev:cat`, `pev:cur`, `pev:trip`, `pev:comp`, `pev:stage`)

Type (Expense, Event), Name, Category, Timing (Flexible, By a date or Event date, Window), Trip or event (a level that lists `TRIP_OPTIONS` and None; the link only labels the plan, so a record linked to a stage and to the trip is one record), Priority, Currency (new plans only), the group Components, the switch `Price not known yet` and the field `Estimate` (both only while the plan has no cost), the group Payment stages (`Add a payment stage`, `Add a deposit`), live lines, Notes, `Save as draft`, and the docked `Save plan` (`Save changes` when editing). The dock is grey with the first exact reason; a tap on a grey Save marks the field and moves the focus to it. Validation order: name, dates, estimate (`Add a cost or enter an estimate.`).

- Live lines (patched without a redraw): `Estimated {amount}` (`Price not set` while a price is missing, `Partial: no rate for {cur}`), `Stages add up to {x}`, and the notes that never block Save: `Stages add up to {x}, more than the estimate {y}.`, `{x} of the estimate has no stage yet.`, `A payment is due after the event: {stage}.`. With a stage that follows the estimate (auto), the over and rest notes are skipped.
- Component editor: Name, Kind (Transport, Tickets, Service fee, Delivery, Tax, Contingency, Other), Quantity (1 to 99), Price each (empty means the price is not known: the row reads `Price not set` and the total is qualified), Currency level, the switches `Included in the price` and `Optional`, Assumption, `Remove component` (asks). Tax and Contingency show `Percent of required costs` (0.01 to 100, two decimals, stored as basis points) instead of quantity and price.
- Stage editor: Name, Kind (Deposit, Payment, Balance), Amount, Due date (optional, today or later), the switch `Refundable` (on for a deposit added with `Add a deposit`; the helper says a refundable deposit counts as cash out, not as spending), the switch `Booked` with a required `Booking note`, `Remove stage` (asks). A stage that has payments keeps its date and cannot be removed. A stage with a due date inside the next 14 days is one Upcoming row; a missed deadline reads `Overdue` and creates no payment and no booking.
- A plan with no stage of its own gets one `Payment` stage that follows the estimate. A draft needs only a name and is saved as `Draft`.
- Save: one `recWrite` through `plnCommit`. Success opens the plan page with `Plan saved` and Undo; a first revision records the estimate. Failure keeps the form with `Could not save` and Retry (the existing `pln-retry`, focus on Retry). Offline marks the plan pending.
- Discard: Cancel or the close button asks `Discard changes?` when the draft changed; Back from a level never asks; Keep editing keeps the typed text.

### The estimate sheet (`pev:est`)

Components (rows open the component editor; `Add a cost`), Totals (Required, Optional, Contingency when there is one, Target; `Partial: no rate for {cur}` and `Quote expired {date}` as qualifiers), Range (`Use a range`, Lowest, Highest; order low, target, high, with the footnote that the target is an assumption), Quote (Source, Observed on up to today, Valid until not before observed, Confidence), Why it changed (200 characters), a live Effect line (`Still to pay {before} to {after}. Shortage {before} to {after}.`), Revisions (newest first, signed change against the previous one, the reason) and the footnote `Payments you recorded do not change.` The dock `Save revision` is grey when nothing changed or a field is invalid. A plan with no costs edits a typed `Target`. Save appends a revision (a plan with no revision first gets its earlier estimate as the base row), replaces the estimate and the costs, and lets the stage that follows the estimate follow it; the ledger and the links are never touched (a test compares them byte for byte). Undo restores the plan and the assignments.

### The funding sheet (`pev:fund`)

`Still to pay`, Sources (the cash pool, and the Emergency fund goal for the Personal demo ledger only) with a field and `Available {amount}` for each, Result (`Assigned`, `Still to pay`, and `Shortage` or `Funded`), the line `This is more than the plan needs. The extra stays reserved until you release it.` when the assignment exceeds what is left, and `Expected income and credit are not counted.` An empty or zero field releases that source. A field above the availability of its source is refused with `This is more than the money available on {source}: {available}.`; the sum is not capped by the need.

- One identity: `FUND.alloc` feeds the plan page, the Plans summary, the sheet and the goal row. Availability of a source for a plan is its balance minus what the other plans of the space still hold (`pevHeld`: payments consume the allocations of a plan in array order). Eligible cash is the signed sum of active cash, bank, and savings units with funding enabled, plus deposits with explicit funding permission. This policy is separate from Capital display inclusion. Credit, card, and investment value do not fund plans. All spaces use `recEligibleCash`; the initial Personal fixture remains EUR 11,855.00. Missing balances or required rates make the result incomplete and block increased assignments, while releases remain available. The pure rule of F-204 is `pevFundCalc` (eligible 500, held 300, a request of 250 leaves a shortage of 50).
- The goal row on Planning shows the line `Assigned to plans {x} · Available {y}` under the row once a goal is used.
- Cancel a plan that holds money: the ask lists `Release {amount} from {source}` and offers `Cancel and release` (one write that cancels and releases) and `Cancel and keep reserved`; Delete releases everything and the ask says so; Reactivate restores nothing (the funding section says so). In hidden amounts mode the ask names no amount.
- Write: one `recWrite`. Save fails keeps the previous allocations with Retry; Offline marks the allocations pending and the notice reads `Funding saved. Waiting to sync.`; Undo restores them. No account balance changes.

### Hidden amounts, read-only, other space

Hidden: the form, the estimate sheet and the funding sheet open the shared `Amounts are hidden` sheet (a regex test checks the plan page and the ask). Read-only: no creation entry, no capsule, and the two sheets show facts without fields. Other space: its own plans, its own cash pool, no goals, no seeds. Russian: every key and message has a value; the words `Deposit`, `Balance` and `Other` already mean a savings deposit, an account balance and a category group in Russian, so the stage and component kinds use their own messages (`pevDeposit`, `pevBalance`, `pevOther`, `pevSpent`).

### Hooks and edits in the plans lane

No hook line outside the lanes. Three lines inside the plans lane carry the marker `LANE:plan-estimates` because the contract needed a registry there: `PLN_ACTIONS` (capsules of the plan page lead; the lane adds `Assign money`), the line in `plnDetailBody` that renders them, and `plnDeleteAsk` (so Delete can be wrapped). Wrapped by reassignment, once each: `plnFigures` (adds `consumed`: paid minus refundable deposits), `plnOpenForm`, `plnCommit` and `plnUndo` (the snapshot of an Undo also holds the assignments), `plnEstimateGroup`, `plnComponentsGroup`, `plnFundingGroup`, `plnStagesGroup`, `plnStageStatus` (`Paid, refundable`, `Booked`), `plnCancelAsk`, `plnDeleteAsk`, `recLarge`, `closeSheet`. Registered: `PLN_CREATE`, `PLN_NEXT`, `PLN_ACTIONS`, `P1_RESET`, `P1_RESET_TRANSIENT`, `P1_DIRTY`, `P1_PLANNING` (a wrap of the goal block). The review panel gets no row.

### Limits

Memory only; a reload restores the fixture. No clock. No provider is contacted. A plan keeps one currency for its stages: changing the currency of a plan with stages reads the amounts in the new currency. A cost in another currency keeps its currency and the total converts; with no rate the total is `Partial`. A percentage reads the priced, required, non-included costs (not the other percentages). Funding sources are the cash pool and the one goal of the fixture; there is no goal page. Plan hold and archive, scenarios and comparison, and denied-access states stay P2. Deposit return and retention are implemented by F03 below. A cancelled plan with kept money can be released again from its funding sheet (set the fields to zero). Not proved by the Node harness or the Playwright shots: VoiceOver reading order, native materials, real keyboard insets, real hover.

### Tests changed on purpose

`test_root_mockup_p1.py` (B4 tests): the registry `PLN_CREATE` has two entries; a plan with a shortage reads `Next: Assign money` (rows, hidden page, the rules test); the reduced form test is now the event form test (a plan with several stages opens the event form, a rename adds no revision). `test_root_mockup_more_menu.py`: the Planning menu of a writer ends with `New expense or event`.

## P1 slice B6: Ask AI per-request review, run states, on-device readiness (2026-10-10)

Lane `LANE:ai-trust` (JS, plus a small CSS block). Rows: per-request review (F-076, F-160, F-161, F-195), run states (F-165, F-166, F-181, F-186), on-device readiness reasons with Check again (F-180, F-083, F-160). No provider is called. Every answer is a labelled fixture.

### Entry points

The composer Send (also Enter) and the two suggestions start one function, `aitStart`. A device route that is not ready shows the readiness block and sends nothing. A cloud route opens the review sheet `ait:review` (title Review request) when the review switch in Settings is on, when no approval exists, when the route is not eligible, or when the route, the scope key or the price date differs from the approval (`AIR.approved`). A short line then says what changed. A device route and the Off route open no review. The Off route keeps its old fixture example.

### The review

Order: a sentence, `Where it goes` (recipient, route, paid by, model, account), `Question`, `Scope`, `Sent`, `Not sent` with counts from the records of the scope (notes, tags, attachments, location, other spaces; a row with no count says None), `Cost`, a `Choose another route` cell (a separate action, never automatic) and the docked Send. Send is grey with the first reason: offline, route not eligible, empty question. Cost comes from `aitEstimate(count)`: input tokens 300 + 40 per record, output cap 400 tokens, an example price list of 0.50 and 1.50 euro per million tokens, integer ten-thousandths of a euro, half to even. Below one cent the row says Less than; the ChatGPT plan shows no figure. Hidden mode keeps names and counts and writes Amounts are hidden on the cost rows.

### Run states

`AIR` holds one run: phases `preparing`, `sending` (cloud only), `generating`, `validating`, then a terminal (answer, refusal, failure, stop). The orb state follows the phase (searching, connecting, composing, solving). Provisional text appears at `generating` with the label Draft, not checked, names a category and shows no amount, and is replaced by the validated answer. Review-panel rows: Ask AI outcome (answer, refuses, rate limit, credit used up, key rejected, timeout), Ask AI pace (automatic with one 400 ms timer per phase, or hold with Next step) and the extended Ask AI states list. `AIR.sync` runs to the terminal at once for tests. A late reply after Stop, a failure, a new request or leaving the page is ignored (run id and page guard). A question that asks to change records, pay or reach another space is refused as out of authority; the panel outcome Refuses refuses any question as out of scope. A rate limit allows one visible retry (Attempt 2) on the same route and approval; credit and key have no retry; a timeout and an offline failure reopen the review first. Every cloud failure that offers a route action or a retry says Veyrandi did not switch routes (the rejected key does not; see the dated section The route promise once per surface). Stop says Canceled. Nothing changed. and, for a cloud run that already reached the sending phase, that the provider may still charge.

### Readiness

`ST.aiDevice` replaces `ST.aiDeviceOk`: ready, unsupported, off, downloading, language. One reason sentence per state (`aitDeviceReason`) is used on the Ask AI page, the Settings route cell and consent sheet, and the records receipt, file and text-card checks. Check again applies the panel row Recheck result (same keeps the state and adds Still not ready; ready clears the block and focus goes to the composer). A device that becomes unready no longer drops the route to Off: the route stays and the page shows the reason.

### Hooks outside the lane

Deleted from the analytics lane: `aiPage`, `anAiScope`, the handlers `ai-submit`, `ai-example`, `ai-example-move`, `ai-cancel` (replaced by lane handlers and `ait-stop`). One-line hooks with `LANE:ai-trust`: the `ST` initial state (`aiDevice`), `stAiReason` and `stAiRoute` (device), the Settings route list (device cell sub), `recMethodState` and `recRxReason` (device), the Ask AI states list in `renderPanel`, and the orb options in `render` (the canvas names its own state). The AI routes panel row keeps only the ChatGPT plan buttons; the device buttons moved to the new Device model row. Registered in the P1 registries: `P1_RESET`, `P1_RESET_TRANSIENT`, `P1_PANEL_ROWS`. Wrapped by reassignment: `recLarge`, `anReviewAiState`.

### Limits and choices

Memory only; a reload restores the fixture. Save fails does not apply (Ask AI writes no record); the change preview keeps its own failure path. The Choose another route cell sits above the dock, not below it, because the dock is sticky. Check again shows in the consent sheet only for states that can change (not unsupported). Stop adds the charge line only when the sending phase was reached. A failure outcome on a device route falls back to an answer, because a device run has no provider; the Failed shortcut still shows a cloud failure banner on a device route for review. The Russian refusal pattern matches imperative and infinitive forms only, so a question such as "Что изменилось?" is a read question. Model picker, usage limits, run history, follow-up threads and scope editing stay later rows (B7 and P2). Not proved by the Node harness or the Playwright shots: VoiceOver reading order, native materials, real keyboard insets, real hover, real Apple Intelligence state.

### Tests changed on purpose

`test_root_mockup_settings.py` (device panel acts replaced by `ST.aiDevice`, the route stays set, a cloud submit opens the review), `test_root_mockup_records.py` (the device reason sentence), `test_root_mockup_signature.py` (panel state list, status row text, Stop, a device question runs), `test_root_mockup_actions.py` and `test_root_mockup_localization.py` (a device question shows the fixture answer; they set `AIR.sync`).

## P1 slice B7: Ask AI evidence-linked answer and scope selector (2026-10-10)

Lane `LANE:ai-evidence` (JS plus a small CSS block). Rows: the evidence-linked answer with assumptions, warnings, coverage, a corrected value and the model identity (F-162, F-165, F-182), and the scope selector with period, spaces, currencies, domains and omitted data (F-161, F-164). No provider is called. Every answer is a fixture and is calculated from the records and the stores in integer minor units.

### Scope

`AIR.scope` holds the period (week, month, last month, year), the spaces, the currency (all with EUR basis, only EUR, only GEL with the original amounts) and the domains (Records always on, Budgets, Subscriptions, Planned payments and plans). A stable key joins the parts and drives the approval check of the review. The capsule at the top of the page shows `September 2026 · Personal · EUR` and opens the sheet `aie:scope` (title Data scope): Period and Currency as radio groups, Spaces and Domains as switch rows with counts, six domains that are listed but not selectable (Not in this preview), and a computed Left out group. Done applies the draft, Cancel with a change asks `Discard changes?` (own buttons `aie-keep` and `aie-discard`), at least one space stays on. The same sheet opens from the Change scope cell of the review (Done returns to the review, which then names the changed scope) and from a refusal for scope reasons. The old line All accounts is gone: the contract scope has no account part.

### The answer

`aieAnswer(scope, run)` builds `AIR.result`: claims (total, rank, and budget, subscriptions, planned when their domain is on), assumptions, warnings (partial period, history start for the year, no rate with a count, no records), coverage (period days, one row per domain, left-out rows) and the model identity with the cutoff `24 Sep 2026, 9:41`. A run keeps the scope it started with and a snapshot of its completed source data. Data changes show a stale-data banner; an answer whose scope key differs from the current scope shows the banner `This answer used an earlier scope.` with Ask again (`aie-ask-again`), which starts a new request and renews the review for a cloud route. An empty scope (last month, or no records) makes no claim. A missing GEL rate leaves the GEL records out of the EUR claims and says how many. Each claim has an Evidence sheet (`aie:evidence`, not privacy safe, so hidden mode shows the shared sheet and no Evidence button appears) with the calculation reference, the period, the scope and the source rows.

Fixture model check: the review-panel row Model total sets what the next fixture run says. Completed runs keep their validated claims. `aieValidate` passes an equal number, corrects a total that is off by at most one currency unit from the records (shown with the chip Corrected and the line `The answer first said ...`), and withholds any other disagreement and any wrong rank (the sentence `This number could not be checked, so it is not shown.` and no number). This one-unit rule is a fixture policy, not a product rule.

### Hooks outside the lane

Deleted from the analytics lane: `anAiAnswer` and the read-only `ai-scope` handler (both defined in the lane), and two Russian lines of the old sheet. `ai-records` stays in the analytics lane with a one-line `LANE:ai-evidence` hook so that Show records lists the records of the shown scope. Four one-line hooks inside the ai-trust lane (not listed in the contract): `aitScopeKey` calls `aieKey()`, the Scope group of the review calls `aieReviewScopeGroup()`, the Sent group adds `aieSentExtra(sc)`, and the Not sent group maps `aieExcludedCell` (each row now has a reason). Wrapped by reassignment from the lane: `aitScope`, `aitExcluded`, `aiScopeText`, `aitMake` (snapshots the scope of a run), `aitDeliver` (calculates the answer), `aitRefusalCard` (Change scope for a scope refusal), `p1AskDiscard` (own ask for the scope sheet, because the shared Discard resets every P1 draft and would end a run), `recLarge`. Registered with no hook line: `P1_RESET`, `P1_RESET_TRANSIENT`, `P1_DIRTY`, `P1_PANEL_ROWS`.

### Limits and choices

Budget, subscription and plan figures exist for the Personal demo ledger only, so a selected Home space adds records but no domain data. The budget claim applies to the month period only, and the EUR stores give no claim in the GEL-only currency view. `Ask again` uses `aie-ask-again`; `ait-again` keeps its B6 meaning (empty conversation). The fixture model says numbers only for the total and the rank. Not proved by the Node harness or the browser shots: VoiceOver reading order, native materials, real keyboard insets, real hover.

### Tests changed on purpose

`test_root_mockup_p1.py` (B6 tests: the scope text, the rows of the Not sent group now carry a reason and Drafts replaces Drafts and planned payments, the scope renewal uses the scope sheet instead of the Analytics range, the scope refusal offers Change scope), `test_root_mockup_signature.py` (the capsule text and the scope sheet words).

## P1 slice B8: file import adapters and mapping (2026-10-10)

Lane `LANE:import` (JS plus a small CSS block, placed after the ai-evidence lane). Row: file import adapters, an Account column that matches nothing, and the mapping of account type, groups, repeat, and emoji (F-023, F-024, J-010). The file picker is still simulated: a sample stands for a file, and the sheet says so. Nothing is created by the map or the review step.

### Samples and readers

The sample list now holds the two CSV samples, then `Bank-export.tsv`, `Workbook.xlsx`, `Workbook.xls`, `Protected.xlsx`, `Statement.ofx`, `Statement.qfx`, `History.qif`, and the two failure files. Each sample has `imp.format`; a plain CSV sample keeps the earlier path. `recImpTable` and `recImpGuess` are wrapped by reassignment. The readers are `impfParse` (dispatch), `impfSniff` (tab, semicolon, pipe or comma, by the highest column count that the first five lines share), `impfReadBook` (XLSX and XLS: typed cells, the header row found below title rows, Excel serial dates from 1899-12-30, a formula read as its cached value and counted, a sheet picker), `impfReadOfx` (SGML or XML tags, one row per `STMTTRN`, `FITID` kept, the account number never read), and `impfReadQif` (account blocks, `M/D'YY` dates, split lines as one row each with the note `Split {i} of {n}`, `[Account]` as the note `Transfer to {account}`). A failure names its reason in `IMPF.err`: a locked workbook, an OFX with no transaction, a QIF with no record, or the earlier unreadable text.

A statement or history file with more than one account gets an Account and an Account type column with synthetic names (`Checking 1`, `Card 2`, never the account number). A file with one account has no Account column, so its rows go to the account that the person chose, as the earlier OFX sample did (the existing import tests rely on this). The earlier `ofx` sample is now a real statement file with the same 24 rows. A transaction that carries its own `CURRENCY` aggregate is read in that currency.

### Planned accounts

An Account value that equals no open account (compared with `recKey`, archived accounts do not match) becomes a planned account (`impfPlanned`). The earlier fallback to the target account is gone. Each planned account has a choice in the map step: Create account (default), Import into the target account (only when there is a target), or Skip these rows. A skipped row has the state `skip` (a new state: it is listed under All, never counted as valid, duplicate or failed) and the reason `Account skipped`. A created account has a name field (`impf-name-<i>`, 40 characters, unique among open and planned accounts, checked while typing with the dock patched in place), a type level (`impf:type`), a read-only currency (the most common one among its rows), and an opening balance of 0.00 dated the day before the earliest row (never before 1 Jan 2026). Account types come from `IMPF_TYPES`; an unknown word defaults to bank with the note `Type not recognised. Check it.`

While a file is evaluated, `recAccounts` also returns the planned accounts (virtual, not stored), so quotes, units and the balance preview use one formula. The review shows `{n} new accounts will be created.`, one balance line for each (`{name}: 0.00 to {after}`, from a trial run that creates the accounts and puts everything back), and the button `Import {k} records and create {a} accounts`. When every selected row goes to a new account, the target account has no balance line.

### Categories, groups, emoji, repeat

A category cell `Group:Category` (or `Group > Category`) splits. An existing category is used as is: its group and icon do not change (`Groups apply to new categories only.`, `Icon kept: {names}`). A new category gets the group (an existing group by name, or a new one) and an icon from the emoji through `IMPF_ICONS` (17 icons that the page has), or the default icon (`{name}: icon dropped`). Emoji are removed from category, name, and note text, and from the column previews; no emoji is ever drawn. Columns named Account type, Group, and Repeat are new targets of the column selector. A Repeat word (`daily`, `weekly`, `monthly`, `quarterly`, `yearly`, `annual`) becomes a proposal in the review group `Repeating payments`; each proposal is a checkbox that is off by default, and only ticked ones create a plan at commit (next date after the row and on or after today, so a row dated today does not repeat itself). An unknown word shows `Repeat not recognised` and imports an ordinary record.

### Commit, undo, failures

`impfMakeAccounts` creates every needed account once, inside the first chunk's `recWrite` (idempotent); `impfMakeRules` creates the ticked plans with the chunk of their first row; `impfUndo` removes the batch's accounts, groups, and plans when nothing else uses them. Save fails keeps every store untouched (no account, category, group, or plan). A midway failure keeps chunk one with its accounts, and Retry the rest creates no second account. Offline marks the accounts, plans, and records pending and the result says `Waiting to sync.` The result lists the created accounts and repeating payments and their balances. The dedupe key is `file#FITID` for OFX and QFX and `file#row` otherwise.

### Entry points and states

The entry points are the earlier ones (Transactions More, Settings, the chooser, the space Import capsule). In a space with no account, files that carry an Account column (TSV, workbook, QFX, QIF) can be opened and create their accounts, and the banner `Add an account first` stays for the others. Hidden amounts: names, types, and counts show; the opening balance line and the balance lines read `Amounts are hidden` or are masked, and the earlier ask before the commit stays. Read-only spaces have no import entry. Another space creates its accounts, categories, groups, and plans in that space only. Russian: every key and message has a value.

### Hooks outside the lane (inside the records import block)

One short line each, marked `LANE:import`: the OFX generator and sample removed (a comment line replaces them), `REC_IMP_TARGETS` and the guess table (three targets), `recImpEval` (the account, the key, and the category text), `recImpMakeLabels` (the category entry), `recImpCommit` (accounts before the labels, rules after the rows), `recImpUndoNow` (`impfUndo`), `recImpFileBody` (the error sentence and the file cells of a space with no account), the `rec-imp-file` and `rec-imp-next` handlers (a file with an account column needs no target; focus on the name that cannot be used), `recImpMapBody` (the three conversion groups are kept apart; the sheet, the new accounts, and the labels are inserted), and `recImpReviewBody` (the new accounts line, the repeating payments group, and the button label). The wrapped functions (`recImpTable`, `recImpGuess`, `recImpEval`, `recImpMissing`, `recImpOneRow`, `recImpTrial`, `recImpDoneBody`, `recImpReviewBody`, `recImpColValues`, `recAccounts`) are reassigned from the lane.

### Limits and choices

- The label `Quicken file` of the contract is `History file`, because the artifact keeps product names out.
- Transfer rows (`[Account]` in QIF) import as ordinary records with the note `Transfer to {account}`; pair review is P2. A protected workbook has no password prompt.
- Date cells are found by the header name (date, booking, posted, day); a number in another column stays a number. A number cell is read as typed (`-25` stays `-25`).
- A single-statement OFX or QIF has no Account column (rows go to the chosen account); only a file with two or more accounts plans accounts.
- Payee and note emoji are dropped on import, not only category emoji.
- Not proved by the Node harness or the Playwright shots: VoiceOver reading order, native materials, real keyboard insets, a real file picker, real files in each format.

### Tests changed on purpose

`test_root_mockup_records.py`: the sample list of the import sheet (the new samples) and the Russian import levels test (the file names of the new samples are allowed). Both changes follow the new samples; no behaviour of the earlier import changed.

## P1 slice B9: iPad adaptive workspace (2026-10-10)

Closes P1 row 19. The lane is `LANE:ipad` (JS and CSS, function prefix `ipd`, action prefix `ipd-`). An iPad window of 700 pt or more is a regular width: the iPhone tab bar gives way to a sidebar, Transactions becomes a list and a detail pane, the other screens flow in columns, sheets change their presentation, and a hardware keyboard layer and pointer states apply. A window narrower than 700 pt (the iPhone profiles and iPad Split View) runs the iPhone code path unchanged: a hash of the stage markup of both iPhone profiles, five screens, light and dark, a record page, and a sheet is identical before and after the slice.

### Native adaptive placement (2026-10-18)

The native shell uses one sidebar-adaptable TabView with automatic placement. The system may show top tabs before the sidebar opens; the HTML width rules are review approximations. Native qualification must open and use the sidebar in both orientations, retain all five destinations and their stacks, and check the SDK runtime-warning inventory. The complete English and largest-Russian Search journeys and three original iPad navigation methods passed on the owned M5 with empty warning inventories. Portrait overlay and landscape side-by-side sidebar captures were inspected. The full composed Simulator and ten-case iPad gates remain open.

### Profiles and size classes

Five profiles join `PROFILES` by `Object.assign` from the lane. The sizes are review values for the iPadOS 27 reference, not hardware claims. Each entry carries `kind: 'ipad'`, and the profile hash (`profile=ipad11l`) works.

| Key | Frame | Size class | Sidebar default |
|---|---|---|---|
| `ipad11p` | iPad Pro 11 inch, portrait, 834 × 1210 | regular | overlay, closed |
| `ipad11l` | iPad Pro 11 inch, landscape, 1210 × 834 | regular | visible |
| `ipad13p` | iPad Pro 13 inch, portrait, 1032 × 1376 | regular | overlay, closed |
| `ipad13l` | iPad Pro 13 inch, landscape, 1376 × 1032 | regular | visible |
| `ipadsplit` | Split View, one third of an 11 inch landscape screen, 400 × 834 | compact | tab bar |

`ipdWidthClass()` is `regular` when the width is 700 pt or more. `ipdSidebarMode()` is `visible` from 1100 pt, `overlay` from 700 to 1099 pt, and `none` in compact width. The frame of an iPad profile has a 36 pt radius, no island, and no side buttons, and the stage scrolls sideways because a 1376 pt frame is wider than the browser. The layout width is the profile width, never a transform. The review panel lists all seven profiles in the Content width row, and a Sidebar row (Default, Open, Closed) sets the sidebar choice.

### Shell, sidebar, and toolbar

The `.app` element gets the class `ipd` and the attributes `data-wc`, `data-sb`, `data-sb-open`, `data-cols`, `data-panes`, and `data-cap`, plus the variables `--ipd-sb` (the inline sidebar width), `--ipd-dw` (the detail width), and `--ipd-cols`. The sidebar is a `nav` named Sections, in the markup before the toolbar, so the Tab order is sidebar, toolbar, list, detail. It holds the space button (the avatar, the space name, and its line; it opens the same space menu), the five destinations in tab bar order with `aria-current="page"`, a separator, and Settings at the bottom. The destination buttons carry `data-go` and run `ipd-go`, which does what the tab bar does and then closes an overlay sidebar. The sidebar looks the same in a read-only space, in hidden mode, and in another space (it shows that space).

The sidebar choice is `UI.ipdSb` (`'open'`, `'closed'`, or null for the default of the width). A choice equal to the default is stored as null, so a rotation gives the default of the new width. A visible sidebar collapses with the toolbar button Hide sidebar and returns with Show sidebar. An overlay sidebar opens over the content with a transparent scrim (`ipd-sidebar-close`), has `role="dialog"` and `aria-modal="true"` only while open, moves focus to the current item, closes on a destination, on Escape, on the scrim, and on its own hide button, and returns focus to the toggle. A sheet and the overlay sidebar never stand together: `showSheet` closes the overlay first. A space switch closes an open overlay; a hidden sidebar stays hidden. The choice survives profile changes, scenario changes, and a keyboard.

At a regular width the toolbar is the iPhone toolbar of the same screen, with the space avatar swapped for the sidebar toggle (a pushed page keeps its Back button and gains the toggle). The context item, More, and the labelled Add are unchanged.

### Panes, columns, and chart widths

Transactions at a regular width shows two panes: the list (36 percent of the content width, between 340 and 420 pt) as region `Records`, and a detail pane as region `Record details`. `UI.page = 'record:<id>'` stays the single truth, so every record action, menu, and sheet works as before. The selected row has `aria-current="true"` and a fill, and focus stays on it. With no selection the detail pane says `Select a record`. Move to Trash empties the pane. In hidden mode the detail pane shows `Amounts are hidden` and no record, because the record page prints its amount (a selection made before the amounts were hidden is kept and returns when they are shown). A read-only space shows no edit or menu control in the header. A record opened from another screen is a pushed page in one pane, capped at 720 pt and centred; the Ask AI page is capped at 640 pt. Resizing to compact turns the detail pane into the pushed page of the same record, and back, with the selection and any draft entry kept.

Overview, Planning, Capital, and Analytics keep the lead at full width and flow the blocks in CSS columns (`break-inside: avoid`, a 24 pt gap, a notice or banner spans all columns). `cols = clamp(1, 3, floor((content width - 40) / 330))`, one fewer at xxL (minimum 1), where the content width is the profile width minus the 320 pt sidebar when it is inline. The result is 2, 2, 3, 3 for the four large profiles. Block order and Customize are unchanged. `ipdW(col)` gives a chart its width: the lead width, or the column width inside a block. The cash flow Flow diagram and the category strip label read it, and the two line charts (the budget pace chart and the net worth history) take the lead width as their viewBox width at a regular width and keep 400 on an iPhone.

### Sheets, menus, popovers

`ipdSheetKind(sheet)` is a pure function of the key, the title, and the parent chain (a level pushed over a sheet takes the kind of the sheet that opened the chain). A popover (340 pt wide, at most 420 pt tall, no scrim, no grabber) opens under its initiating control, flips above it near the lower edge, and closes on Escape or an outside click, with focus returned: the valuation basis, the budget scope, the evidence sheet, why-this-method, the filter picker, and Summary actions. Full-window Add and Settings hosts take precedence over this sizing fallback. A large form sheet (720 pt wide, up to 88 percent tall) is the month calendar, import and export, Customize, Snapshots, Trash, and the estimate and funding sheets. Every other sheet is a form sheet (540 pt wide, up to 86 percent tall, dimmed scrim). Alerts keep their markup and roles and are capped at 420 pt and centred. While a sheet, a menu, an alert, or the lock is open, the sidebar, the detail pane, and the toolbars are inert. The More and space menus keep their anchored menu presentation.

### Keyboard and pointer

Shortcuts are bound once on `document`, only at a regular width, and ignored while a sheet, menu, alert, or lock is open (Command+[ still goes back) and, without a modifier, while a text field has the focus. Command on macOS and Control elsewhere. Every shortcut has a visible control.

| Shortcut | Action | Visible control |
|---|---|---|
| Command+N | Add | the Add button |
| Command+F | search records (Transactions) | the search button |
| Command+1 to Command+5 | the five destinations | the sidebar items |
| Command+comma | Settings | the sidebar item Settings |
| Command+[ | back one sheet level, or close a pushed page | the Back button |
| Escape | close the sheet, menu, popover, or overlay sidebar | the Close button, the scrim |
| Up and Down | move focus between rows of the list | the rows |

On a fine pointer (`@media (hover: hover) and (pointer: fine)`, scoped to `.app.ipd`) rows, cells, sidebar items, and toolbar buttons get a fill; hover never reveals a control. Every control has a 2 pt tint focus ring (`:focus-visible`). The sidebar slide uses `moAnimate` with the medium duration and is instant under reduced motion; the change names `moCause('sidebar')`.

### What stays iPhone-only

The bottom tab bar and its lens motion, the status bar island and the home indicator, the bottom sheet detents and grabber, pushed navigation of the record page in Transactions, the single-column page flow, and the edge swipe back. They render in compact width: the iPhone profiles and `ipadsplit`.

### Hooks outside the lane

One short line each, marked `LANE:ipad`: the `.app` element (the class and the attributes, in one line that also holds the `page-record` condition), the body ternary of `#scroll` and the toolbar record condition (`&& !ipdTwoPane()`, three edits), the first lines of `toolbar()` and `tabbar()`, the class of the sheet backdrop, the two width lines of the flow diagram and the strip label, the two `W = 400` lines of the pace and net worth charts, the Content width row of the panel, the Notes line about iPad, and three lines that are not in the contract: the two `.tabbar` inert lines became `?.` (a regular width has no tab bar), and the `[data-go]` selector excludes the sidebar items (they run `ipd-go`). The lane wraps `render`, `stAfterRender`, `showSheet`, `openRecord`, and `categoryBreakdown` by reassignment, once each. The Sidebar panel row registers through `P1_PANEL_ROWS`, and the overlay reset through `P1_RESET_TRANSIENT`.

### Limits and choices

- The sidebar items are buttons with `data-go` (the contract says links), so the dialog Tab trap of an overlay sidebar covers them.
- The sidebar toggle appears twice while an overlay is open (the toolbar button behind the sidebar and the hide button in the sidebar head); both run `ipd-sidebar-toggle`.
- The Planning pace chart and the net worth chart stretch to the lead width; other fixed-size SVG charts are not stretched. A seven-day calendar strip in a three-column layout uses a 2 pt gap to keep its tiles 44 pt wide.
- The detail pane header has no Back button; the selection clears only by Move to Trash, another screen, or a profile without the pane. A pointer-driven drag for reorder, Ask AI as a split view, and a shortcut settings page are not built (named deferrals).
- The Ask AI page shows two unstyled default buttons (Try processing example, Choose a route) on the iPhone profiles too; it is an earlier Ask AI defect, not part of this slice.
- Not proved by the Node harness or the Playwright shots: VoiceOver reading order, native materials, a real hardware keyboard on a device, real hover on a trackpad, and the native split view. The harness has no layout, so popover placement is tested through a pure function and shots.

### Tests

`tools/tests/test_root_mockup_p1.py`, class `IpadTests` (profiles, panel rows, the iPhone path without any `ipd` marker, size classes and thresholds, sidebar content and modes and their focus, panes, selection and draft survival across profiles, columns, chart widths, sheet kinds, popover placement, keyboard, pointer CSS, motion tokens, Russian, hidden, read-only, another space), and the `ipad` lane in `P1HygieneTests`. No existing test changed.

## P1 review fixes (2026-10-11)

This pass closes the findings of the P1 review. Each behaviour change has a test in `tools/tests/test_root_mockup_p1.py` (classes `FixAiTests`, `FixPlanTests`, `FixLifecycleTests`, `FixCapitalTests`). The key tests were run against copies of the page with the fix removed and fail there.

### Consent and data path (Ask AI)

- Retry after a rate limit runs the same gate as the first send. A changed scope, a changed key or route, an off review switch, or the Review the data to send switch opens the review again. A retry with the approval unchanged still sends at once.
- The Ask AI scope belongs to the space it was set in. A space switch gives the new space its default scope, computed after the space changes, and an approval is valid for one space only. Another space never reads Personal records and a cloud route never sends them.
- The refusal pattern matches an English verb only in a command or request shape ("Pay my rent", "Can you send 20 to Anna"). Read questions such as "How much did I pay?" are answered.
- With the review switch off the review sheet says that later questions with the same route, scope, and prices are sent without the review.
- A typed amount in the question bubble is replaced by the hidden-amounts wording when amounts are hidden. Evidence buttons name their claim. A row of another space in the Evidence sheet names its space and is not a control.

### Money

- The goal balances are part of the eligible cash, so the Cash pool and a goal draw from the same euros. The cash left for a plan is the eligible cash minus every hold of every other plan, and the sources of one plan together cannot pass it.
- The totals of the Capital screen include the accounts that were added or imported (`recTypedSum` inside `recAccTotal`). `render()` redraws the derived totals when the sum of added accounts changed.
- Decision: a draft plan does not count in Estimated, Still to pay, the plan count, or the Assign money next action. It is not a plan until it is finished.
- Decision (corrected by F03): a refundable deposit is cash out and exposure, without spending. A linked return reduces exposure without income. A retained portion reduces exposure and becomes spending without another cash movement.

### Lifecycle

- Linking one record to several plans shows the Record linked notice with one Undo for all links. The link list includes subscription renewals and dated plan stages (`OCC_LINK_SOURCES`).
- Pause, resume, end, delete, cancel, and Remove budget say Waiting to sync when the connection is offline. Plan cancel and delete use a Done notice because they have no Undo.
- Back from a subscription page returns focus to the row that opened it.
- The postpone choices read Next day and A week later. Skipping a postponed payment keeps the postponement, and Restore brings it back. A slot inside a pause offers no payment actions. A plan with an end date offers Change end. The renewal sheet is titled Subscription renewal.
- The rule row of a split plan shows the earliest next payment across the chain. The first term of a subscription shows no date when it has no start date and its anchor is in the future.

### Interface

- The budget editor shows its fixed facts as one caption and has no roadmap sentence. A limit that cannot be saved stays visible in its row as Not valid: value.
- The Plans lead shows each figure once: the hero total, the figure grid (Exposure only when a deposit is paid, with a one-line explanation), and a sentence that says only what the grid does not. A plan row hides Assigned 0 of X.
- Tokens: the secondary label is 0.75 alpha in light mode (4.5:1 on the grouped background), empty values and placeholders use it, and disabled controls keep the tertiary colour. Saved-notice Undo and segmented controls are 44 pt. The facts of a grouped cell stay on one line when they fit at the compact width.
- Ask AI: the processing example and Choose a route are tinted 44 pt controls, the example is offered only on an empty conversation, and its caption is part of the button. The composer input is 44 pt.
- The subscription page and the import result use grouped cards; the New account tag marks the first row of each new account. The Funding sheet has a label over its first card, the component editor lists Quantity and Price before Kind, and the New purchase total is a prominent line.
- iPad popovers drop the Close control (Escape and a tap outside close them) and point at their initiator with an arrow.

### Not changed

- The 24 pt info buttons already have a 44 pt hit area from a pseudo element. The Net worth history points keep their 28 pt hit circles because wider circles would overlap their neighbours.
- The occurrence primary action is a full-width button in the sheet, not a docked bar, because a sheet can have two primary actions (Approve and Record early).
- Open: three-column rows of Repeating payments at 13 inch, the Close item of the detail pane, and the Details title of a hidden-amounts sheet opened from a form.

## Daily expense on Over time (owner decision, 2026-10-11)

Sources: the owner's review of the weekly paired columns (a salary week flattened the other columns and left empty tracks), DESIGN.md section 5 (owner decision 2026-10-11), and the root ledger fixture. The owner first rejected a running-totals line chart as not Apple-like, then chose daily spending bars from three drawn options.

- Chart: `cashChart()` draws one ink column per day with recorded expense (18 days), a dashed rule at the average per covered day (EUR 1378.22 / 24 = EUR 57.43), green dots under 1 and 19 September for income, and 3 pt stubs for 25–30 September. Gridlines follow the 1-2-2.5-5 step of `netWorthChart` with trailing compact labels. The day axis labels the week starts and today (bold).
- Outlier clip: when the largest day is above twice the next largest, the scale fits the next largest day. The rent column of EUR 702.00 reaches the top with a 2.5 pt surface-colored break and prints its whole-euro amount. Native: a `BarMark` clipped by `chartYScale(domain:)` plus an annotation; the list and the slider value keep the exact amount.
- Readout (superseded by the interaction pass below: Daily average at rest, Spent and the day's categories on a selection): at rest it showed Month to date, Expense, Average per day, and Income; with a selection it showed the date, Expense, Income, and Records. The label swatches (column, dashed rule, dot) replace the legend. It is not a live region, because the slider value text speaks the day.
- Selection: a transparent native `input type=range` lies over the covered days. A drag (`input`) moved the band (now: dimming, a guide, and the category split; see the interaction pass) and swaps the readout in place; a release or a key press (`change`) renders the Selected card. List rows (`cash-day:N`) make the same selection and return focus to the slider. The week chips, the column legend, the touch-and-hold scrub code, and the per-mark height animation are removed.
- Sources: Show operations lists the records of the selected day. A day without records has no Show operations button.
- Hub: `docs/design/index.html` draws the same chart in the Over time tile from `GAL_FIXTURE.daily`; `test_design_index_charts.py` compares the marks, labels, and slider value with the root at 400 pt.
- Checked at the time: `python3 -m unittest discover -s tools/tests` ran 1563 tests with one failure outside this change (a duplicate `sub-add` handler of the concurrent sub-setup lane); browser renders at iPhone L light, xxL dark Russian, and iPad 11 landscape, with no horizontal overflow; a real pointer click on the plot selects the day under the pointer.
- Not changed at the time: the widgets artifact and its DESIGN.md row described weekly Over time columns, and the hub motion board used abstract weekly columns. The audit docs pass of 2026-10-11 below fixes both.
- Unrun: VoiceOver on the slider, touch scrolling over the plot on a real iPhone, and Swift Charts rendering of the clipped column.

### Interaction and motion pass (2026-10-11)

Sources: the owner request for a more Apple-like chart with interaction and animation, and the 60fps reference of a scrubbed ratings chart (the other bars fade, the header text crossfades, and release restores).

- Header: `cashReadout()` follows the Health header. A small label, a 30 pt value, the dates, and a line of parts. At rest: Daily average EUR 57.43, then Spent EUR 1,378.22 and Income EUR 3,410.00. On a day: Spent and the day's categories (22 Sep: Groceries EUR 52.75, Subscriptions EUR 12.99), and Income +EUR 3,200.00 on 1 Sep. A day without records reads No records. Native: a `VStack` above the `Chart` that reads `chartXSelection`, with `.contentTransition(.numericText())` on the value.
- Marks: capsule columns (`cashColumn()`: two thirds of a day slot, corner = half the width). The average sits in a capsule in the label gutter, and a tick label that would touch it gives way.
- Selection: `.picking` dims the other columns to 28 %. A guide line drops from the top of the plot. The selected column splits into category segments inside a capsule clip, largest at the bottom, with 1.5 pt gaps (`cashMarker()`). An income day rings its dot. Native: `BarMark` with `.foregroundStyle(by: .value("Category", ...))` for the selected day only, `RuleMark` for the guide, `.opacity` on the others.
- Hover: a pointer that is not pressed previews the day under it (`cashPreview()`) without a selection; `pointerout` restores. Touch does not hover. Native: `onContinuousHover` on iPad.
- Rise: `cashIntro()` raises the columns from the baseline, `scaleY` from 0 over `--mo-dur-medium`, staggered by the new `--mo-stagger` token (18 ms), then fades in the average, the dots, and the clip label. It plays after a switch to Over time or a period step only: a first view, a screen visit, shown amounts, a selection, a scrub, or a hover replays nothing, as section 10 requires. Reduced motion: no rise. Native: animate the bar heights from 0 with `.animation(.smooth.delay(Double(index) * 0.018))` after the mode or period change.
- Plot height: 176 pt (216 pt at xxL), up from 156 pt, to balance the larger header.
- Checked: browser renders at iPhone L light (rest, hover on 17 Sep, 22 Sep selected) and xxL dark Russian with Reduce Motion; 18 staggered rise animations with delays from 0 to 306 ms after a mode switch; no rise on a first view or a selection. Tests: `test_root_mockup_cashflow.py`, `test_design_index_charts.py`, and the signature motion probes.
- Unrun: hover on a real iPad pointer, the native Selection haptic, and VoiceOver on the new header.

## Subscription setup and costs (2026-10-11)

Sources: the owner request to add subscription setup screens and a cost visualization, with reference screenshots of a subscription tracker (an add sheet with import sources and a service grid, a review list of found subscriptions, a subscription detail card, a searchable list, and a yearly cost chart); [product decisions](../../product-decisions.md) (local discovery needs at least three similar merchant and currency charges with a recognizable interval; a variable price shows a range; a dismissal stays keyed to the source pattern); DESIGN.md sections 4 and 5. The references are ideas only; no product name, logo, or image from them is in the artifact. This section supersedes the P2 note of the P1 gaps list that service templates, discovery, and cost views wait for P2. The code is `LANE:sub-setup` (CSS and JS) and small edits in `LANE:subscriptions` (`subListBody`, `subDetailCells`, the icon of an added subscription).

- Add subscription is now a picker (`sub:pick`) before the form. Every entry point (Planning More, the Plan ahead tile, the list sheet, the empty block) opens it. It has Search services, Found in your records (with the count to review), Custom subscription (the empty form, as before), and Common services: 13 synthetic services with a page Lucide glyph in the category color, the usual category, and the usual repeat. A service that is already tracked says Added and opens its page. A service fills the name, the category, the icon, and the repeat; the amount stays empty and gets the focus, and no price is guessed. The preset is not a change, so Cancel does not ask. A search miss offers `Add “<text>” as a custom subscription`, which fills the name.
- Found in your records (`sub:found`) lists the candidates of the Personal demo ledger: Utilities (EUR 46.20, 48.90, 50.50 on 10 Jul, 10 Aug, 10 Sep; variable, range EUR 46.20 to 50.50), Bank fees (EUR 26.50 on the 12th), and Bus pass (EUR 30.00 on the 19th). The September charge of each is a record of the demo ledger; July and August are synthetic history before the open month. Each row is a checkbox (nothing is chosen at first) with the repeat, the next charge, the range when the price varied, and the dates seen, plus a Not a subscription button. The dock names the count (`Add 2 subscriptions`) and is grey with a reason at zero. One `subCommit` write adds the chosen ones with the latest charge as the amount, the observed range for a variable price, the first seen date as the start, and the next charge as the anchor; the notice offers Undo. A dismissed pattern leaves the review for the session; Review dismissed charges brings it back. Another space shows the empty state with the three-charge rule.
- Subscription costs (`PAGES['sub-costs']`) opens from the cell Next 12 months under the Subscriptions block and from the list sheet. The hero is the planned total of October 2026 to September 2027 from the same projections as Upcoming (`subProjections`, `recPlanDates`, `occAmount`); a skipped occurrence costs nothing; a postponed one stays in its original month (`ponytail:` note in the code). Figures: Average a month (half-even of total / 12) and Largest month (Same each month when all months are equal). The chart has 12 columns on neutral tracks; planned values are hard-edged stripes with an ink top rule, no gradient; the tallest column fills four fifths of the track. Each column is a button with the month, the amount, and the count; a selection shows the readout and a Charges in <month> list, and a second press clears it. By subscription rows have the 12-month cost and a share track; By category shows the category strip when more than one category has charges. Hidden amounts keep the names and drop the hero value, the chart, the tracks, and the amounts.
- The list sheet has the cost link and Search subscriptions; typing patches only the groups. The subscription page has a Details group: Category, Account, Remind me (the global lead time), and Cost a year for a costed state.

Expected values, checked independently of the page: the fixture plans EUR 24.90 + 12.99 + 12.00 + 9.99 + 2.99 = 62.87 a month, so 12 months are EUR 754.44, equal to Subscriptions a year in Analytics. By subscription: Internet 298.80, Video streaming 155.88, Mobile plan 144.00, Music streaming 119.88, Cloud storage 35.88. October has 5 charges: 2, 7, 12, 22, 28 October. Adding Utilities and Bus pass makes the monthly total 62.87 + 50.50 + 30.00 = 143.37. A yearly Software suite of EUR 99.00 on 15 November makes November 161.87 and the 12 months 853.44.

- Checked: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_sub_setup.py'` (15 tests) and the updated entry-point tests of `test_root_mockup_p1.py` (Add subscription now needs `sub-custom` after `sub-add` to reach the empty form; the P1 hygiene test lists the `sub-setup` lane and its key prefixes `ss-`, `sc-`, `sub-custom`, and `sub-costs`). Browser renders over `python3 -m http.server --directory docs/design`: the picker, the found review, and the cost page at iPhone L light and dark, and the cost page at xxL in Russian; no horizontal overflow. The Russian range uses full dates (с 1 октября 2026 г. по 30 сентября 2027 г.), because only a full date gives the genitive month.
- Native mapping: the picker is a `List` with `.searchable` and a `LazyVGrid` of service tiles; the found review is a `List` with toggle rows and a bottom `safeAreaInset` button; the cost chart is Swift Charts `BarMark` per month with a `chartXSelection`, a hatched `foregroundStyle` for planned values, and `accessibilityChartDescriptor`.
- Chart audit (2026-10-11): the planned columns use thin 135 degree ink stripes over a faint ink base with a 2 pt ink cap, the same mark as the calendar forecast. The browser tool could not open the root file after this change, so this render is unrun.
- Unrun: VoiceOver on the checkbox rows and the chart columns, touch selection on a real device, Swift Charts rendering of the stripes, and a native discovery engine. Discovery here is a fixture, not a matcher.
- Radial plan (2026-10-11): the cost page chart is now the radial plot of DESIGN.md §5 with a By month and By subscription control (`sc-view:month|sub`). By month: 12 spoke buttons (`sc-pick:<yyyy-mm>`), a smooth closed curve, and rings at €30, €60, and €90 for the fixture. By subscription: one spoke button per subscription (`sc-sub:<id>`) with a neutral mark, and straight edges; fewer than three subscriptions show a sentence instead of the plot. The readout above the plot (`#sc-readout`) follows Over time: `Average a month` with the largest month at rest, `Planned amount` with the month, the charge count, and the largest charge on a selection, and the share of the 12-month total in By subscription. It replaces the Average a month and Largest month figures. A selection draws a thin ink guide, enlarges its point, and dims the others. Owner feedback removed the purple discs and the floating glass card of the first pass. The five fixture subscriptions are all monthly, so By month is a circle until a person adds a yearly or quarterly one (the yearly test adds €99 in November). Checked: `test_root_mockup_sub_setup.py` (EN and RU), browser renders in light (EN) at L in both views and in dark (RU) before the restyle. Unrun: xxL, VoiceOver order around the ring.

## Overview tiles (owner request, 2026-10-11)

Sources: the owner request to add compact chart cards under Cash flow, with widget-style references (a week of columns, a month trend, a share bar with a legend, a milestone ring, a trend line with its direction, and a category donut), and DESIGN.md sections 4 and 5. The fixture has ledger records for September only, so the month charts read the net worth snapshots of `D.trend`; no spending history was invented.

- Later sections below change this first version: the order and the questions (A question for each tile), the routes and headings (Tile structure), the hidden and empty states (One arrangement for every mode), and the edge values. Layout: six new dashboard blocks follow Cash flow in the default order: `week`, `growth`, `assets`, `goal`, `debts`, `spending`. `ovGroupTiles()` wraps each run of adjacent tiles in one `.tiles` grid with two columns; xxL uses one column. Each tile is a `--sheet` card with a 22 pt radius. Its header button (symbol, title, chevron) covers the whole tile and opens the detail. Customize lists, hides, and moves the tiles like any block.
- Week (`ovWeekTile()`): the recorded expense of the week that contains today, from the week-start setting. 21–27 Sep: EUR 137.97 (22 Sep 65.74, 23 Sep 30.43, 24 Sep 41.80; 21 Sep none). Ink capsule columns on neutral tracks. Today's label is bold. The days after today show their tracks only. Opens the daily records list.
- Net worth (`ovGrowthTile()`): the change between month-end snapshots, April to September. September runs to today: +EUR 2,075.78 (the difference plus the valuation change). Opens Capital.
- Assets (`ovAssetsTile()`): EUR 12,979.00 as a neutral share strip in ink strengths, because accounts are not categories. Rows: Savings 67%, Everyday 17%, Global equity index fund 9%, Other 7%. The whole percents use the largest remainder, so the rows add up to 100% (plain rounding gives 101%). Other is the rest of the asset total, so it also holds the GEL part of Cash and the accounts added in the session. An incomplete total shows its state and no strip.
- Goal (`ovGoalTile()`): Emergency fund from `FUND.goals`, EUR 3,000.00 of 5,000.00, as an ink ring at 60% with Target and Remaining. Below the target, the round caps keep one stroke width of track between them (DESIGN.md §5 ring rule). Opens Planning.
- Debts (`ovDebtsTile()`): liabilities from EUR 2,520.00 on 31 Mar to EUR 1,920.00 today, −24%, with the words Decreasing and an arrow symbol. The earlier periods are neutral, and the current period and its end dot are in the tint (trend rule). No area fill, because DESIGN.md forbids gradients. Opens Capital.
- Top spending (`ovSpendingTile()`): the September expense by category as a ring of segments with 3 pt gaps. The hero is the top category: Housing EUR 752.50, 55%. A part whose arc is shorter than its gap plus 1.5 stroke widths joins Other, so no segment hides under its round caps. Here Transport (7%), Health, Subscriptions, and Fees form Other. The accessible label lists every category. Opens the Categories list.
- States: hidden mode and the empty Overview leave the tiles out, like the other value blocks. The missing-rate scenario shows Incomplete on Net worth and Assets.
- Design exception: DESIGN.md §5 uses rings for a single progress measure and bars or ranked rows for category comparison. The Top spending ring follows the owner request and is recorded as an exception in DESIGN.md §4. The Categories block below keeps the ranked rows.
- Native mapping: a two-column `Grid` (one column at accessibility sizes) of `GroupBox`-style cards whose header button opens a sheet with the detail (Tile structure below). Week and Net worth use Swift Charts `BarMark` with a `RectangleMark` track, the Assets strip uses horizontal stacked `BarMark`s, Goal uses `Gauge(.accessoryCircularCapacity)` or a trimmed `Circle`, Debts uses `LineMark` with a `PointMark` at the end, and Top spending uses `SectorMark(innerRadius:angularInset:)` with `cornerRadius`.
- Checked: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_tiles.py'` (9 tests: order and routes, the week sums for both week starts, monthly changes, asset shares with the GEL part, the ring gap, the debt change, category grouping, incomplete states, hidden mode, Customize, and Russian copy). Browser renders: iPhone L light English, dark Russian, and xxL light.
- Unrun: iPad dashboard columns with the tile grid, VoiceOver order inside a tile, Increase Contrast on the ink strengths of the Assets strip, and the hub mirror of the tiles.

### Edge values (audit, 2026-10-11)

Sources: the chart audit of 2026-10-11 (Assets shares of 109% in the negative scenario, a loss month drawn as a zero, spoken and shown percents that differ) and DESIGN.md §5 (a valid zero differs from a missing value; the share strip conditions).

- `ovShares()` returns whole percents that add up to 100% by largest remainder, or null for no positive total, a negative part, or parts that do not make up the total. Assets and Top spending read the same array for the rows, the foot, and the accessible label. `pctText()` puts a no-break space before % in Russian.
- `ovColumns()` uses one scale that includes zero. Gains rise from the zero line, and losses hang below it (`i.neg`). With a loss, one zero line (`.tz`) crosses the row. A valid zero draws the track only; a missing month (null) draws a dashed empty track (`.trk.na`). Negative scenario: September −EUR 1,334.22 hangs below the line; missing-rate: September is the dashed track.
- Assets: an overdraft (Everyday −EUR 1,230.00 in the negative scenario) hides the strip and the rows, and the caption says "Shares are not shown: the total holds a negative balance." The total stays in the scope line.
- Categories: `categoryBreakdown()` shows no strip for an incomplete total or a category with a negative net amount and prints the reason in the strip caption. No fixture triggers it; the test calls the function.
- Goal: the percent stays exact above the target (120% at EUR 6,000.00 of 5,000.00), and the arc closes. No goal or a target of zero shows a state instead of failing.
- Debts: a first snapshot of zero has no percentage (capital-life-models), so the figure is the amount owed. The scope date comes from the first snapshot.
- Checked: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_tiles.py'` (14 tests). Browser: the negative scenario at iPhone L light.

### One arrangement for every mode (audit, 2026-10-11)

Sources: the chart audit of 2026-10-11 (a hidden or empty Overview dropped Cash flow when it was not first; hidden mode and the empty period removed every tile) and DESIGN.md §4 and §5 (hidden mode keeps the tracks; a useful empty state).

- `overviewScreen(mode)` replaces `screenOverview`, `arrangeOverview`, and the arrangement half of `privateOverview` and `emptyActualPeriod`. `overviewBlocks(mode)` returns builders for `normal`, `hidden`, and `empty`; a block that a mode cannot show truthfully is absent. `overviewCash(mode)` is the Cash flow block without the screen header, so the section form needs no string replace.
- Cash flow: the lead when it is first, a `Cash flow` section otherwise, in all three modes. Order Accounts, Cash flow, Upcoming: normal shows +EUR 2,031.78 in the section, hidden the neutral tracks, empty "No records" with Add a record.
- Hidden tiles (`ovHiddenTile()`): the 7 day and 6 month tracks and the goal and spending ring tracks stay; no figure, share, direction, category name, strip, line, or legend shows. Assets and Debts say "Amounts are hidden".
- Empty period: Net worth, Assets (EUR 12,979.00), the goal, and Debts (−24%) stay, because their values do not come from the period records. Week says "No records this week" with no figure, and Top spending says "No spending yet". Categories, Insight, and Subscriptions stay out as before.
- Checked: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_tiles.py'` (17 tests).

### One category grouping and Flow labels beside their nodes (audit, 2026-10-11)

Sources: the chart audit of 2026-10-11 (Flow labels for Eating out, Transport, and Other sat beside the Difference node; the Flow list, the Other sheet, and the Top spending ring each grouped the categories their own way) and DESIGN.md §5.

- `flowRows()` gives each right node a row as tall as its label slot or its node and centers both in the row, so every label sits beside its node. Node heights stay proportional. The plot may grow by `FLOW_GROW` (1.25) before the nodes shrink: 284 pt becomes 355 pt (450 pt at xxL). Housing 42.6, Groceries 13.8, Eating out 9.5, Transport and Other 8 (the minimum), Difference 115.0 pt. `flowLabelTops()` and the bent leaders are gone; a leader is a straight line.
- One grouping: `flowList()`, the `flow-other` sheet, and `ovSpendingTile()` read `categoryGroups()`, like the Flow chart and the Categories strip. With 7 categories: Housing, Groceries, Eating out, Transport, and Other; with 5, the single leftover (Health) stays its own part everywhere.
- Top spending: stroke 10 pt with 2 pt gaps, so Transport (7%) keeps round caps; a segment too short for round caps draws flat ends instead of hiding.
- Hub: `galFlowRows()` and `GAL_FLOW_GROW` mirror the root; `test_design_index_charts.py` compares the marks, the label slots, and the constant.
- Checked: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_tiles.py'` (18 tests), `test_design_index_charts.py`, and `test_root_mockup_signature.py` (each label centered on its node). Browser: Flow at iPhone L light with the ink lead.

### A question for each tile (audit, 2026-10-11)

Sources: the chart audit of 2026-10-11 (Top spending repeated the month's Housing figure of the summary sentence and the Categories block; Week drew the same days as Over time; the Net worth change mixed cash flow and valuation without saying so; Debts showed every liability under another name than Capital).

- Order: Week and Top spending, then Net worth and Liabilities, then Assets and the goal (`OV_TILES`, `UI.dashboard`).
- Week: the foot compares the week so far with the same weekdays of last week: EUR 137.97 for 21–24 Sep against EUR 197.98 for 14–17 Sep reads "EUR 60.01 less than at this point last week". A day before the first ledger day leaves the comparison out.
- Top spending (`ovWeekCats()`): this week's records, from the week start to today. Groceries EUR 90.95 of EUR 137.97 (66%). The tile opens `ov-week-cats`, the week's categories with exact values. An empty week says "No spending this week".
- Net worth: the foot splits the change: "Cash flow +EUR 2,031.78 · valuation +EUR 44.00", shown only when the two add up to the change (+EUR 2,075.78).
- Liabilities: the Debts tile is now `liabilities` with the Capital name; the line and the label are unchanged in value.
- Checked: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_tiles.py'` (20 tests; the tests find a tile by its title, so only the order test pins the order).

### Tile structure (audit, 2026-10-11)

Sources: the chart audit of 2026-10-11 (the tiles had no headings, Assets and the goal put their result in the scope line, Top spending read its amount before its category, a goal over its target read 100%, and four tiles opened a tab instead of a detail) and DESIGN.md §4.

- `blockHead(level, title, action, o)` builds the header of a section (level 2) and of a tile (level 3 with its symbol): a heading with one button, the title, and a chevron. `sec()` output is unchanged.
- Details: Net worth opens `capital-snapshots`; Liabilities (`ov-liabilities`) and Assets (`ov-assets`) open their rows, built by the Capital rows `capDebtRow` and `capInvestmentRow` and `accountRow`; the goal (`ov-goal`) opens Target, Remaining or Reached, and Open Planning (`ov-go:planning`).
- Figures: Assets shows EUR 12,979.00 with "As of 24 Sep"; the goal shows EUR 3,000.00 saved. A goal at or over its target shows "Status · Reached" with a check, and the ring label stays exact.
- Top spending: the category and its share ("Groceries · 66%") follow the figure, then the ring, so the reading order is the screen order.
- Checked: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_tiles.py'` (22 tests).

### Locale and accessibility polish (audit, 2026-10-11)

Sources: the chart audit of 2026-10-11 (three Russian percent forms, a slider value without the day's categories, tile text that kept 13 pt at xxL, Assets strip strengths under 3:1, and axis ticks that ignored the week start).

- `percentText()` is the one percent sign: `54,60 %` in Russian with U+202F before the sign, `54.60%` in English. The Categories rows and strip label, `cpShare`, `anPct`, the tiles (`pctText`), and the Liabilities figure use it.
- The slider value adds the day's categories: "Thu 24 Sep: Expense EUR 41.80 (Groceries EUR 38.20, Eating out EUR 3.60), Income EUR 0.00, records: 2". The hub value text does the same from `GAL_FIXTURE.daily`.
- `cashAxisDays()` labels day 1, each week start of `S.weekStart`, and today: 1, 7, 14, 21, 24, 28 from Monday; 1, 6, 13, 20, 24, 27 from Sunday. The hub axis follows its own `weekStart` key.
- xxL: the tile notes and feet are 17 pt, their symbols 19 pt. Assets strengths are 1, 0.8, 0.64, and 0.5 of the ink, at least 3:1 against the tile in both appearances (the test computes the contrast).
- Checked: `test_root_mockup_tiles.py` (24 tests), `test_root_mockup_cashflow.py`, `test_design_index_charts.py`, and `test_root_mockup_categories.py`.

### Specs and docs (audit, 2026-10-11)

Sources: the documentation audit of 2026-10-11 (DESIGN.md §4 named the old default order and had no tile rows; the dashboard spec had no kinds for the tiles; the hub and the widgets kept weekly text, a stale motion card, stale decisions, and stale week totals).

- DESIGN.md: §4 names the new default arrangement and has a row for each tile; §5 notes that the Week tile keeps its tracks and that a share strip of parts that are not categories uses ink strengths; §10 notes the Over time rise after a period step; §16 calls the widget columns weekly expense columns, not the daily Over time chart.
- OpenSpec: `openspec/changes/add-overview-tiles/` modifies the dashboard block identity of `service-models` with the tile kinds and the new default arrangement. It defines the contract only; the Swift `DashboardBlockKind` change follows in a TDD slice.
- F-079, the hub (Flow text, motion board, decisions), the widgets fixture and handoff, and the mockups README follow the same facts.
- Earlier dated sections of this handoff stay as records; superseded statements now say so.

### Clean-up (audit, 2026-10-11)

- `CASH_COL` (0.62) names the column width share that the comment called "two thirds"; the future stubs use it too. `cashGeometry()` returns `dot` (the income dot row, base + 8 pt) for the dots and the ring.
- The dimmed list of a selection no longer holds `.cash-break` and an override after it.
- The Over time Show as list says that it opens a sheet (`aria-haspopup="dialog"`), like the Flow one.
- Assets shares are computed in cents, so the parts make up the total exactly.
- The weekly totals (`D.weeks`, `cashWeek()`) are not dead code: the month story and the hub planned chart read them; their comment now says so.

### Tests (audit, 2026-10-11)

- `test_root_mockup_cashflow.py`: the scale test checks properties instead of reading the scale back: a 1-2-2.5-5 step, even ticks from zero, a top tick that covers the largest shown day and the average with no empty interval, and at most three intervals, for six value sets.
- `test_root_mockup_tiles.py` (28 tests): the goal and Top spending rings read their radius, stroke, caps, and dash from the markup and compare the drawn arcs with the ledger shares; new cases cover a tile that leads the screen, Russian copy of all six tiles, the iPad dashboard columns, and Liabilities with a missing GEL rate.
- The stale hub motion test now checks the rise and the daily selection (Specs and docs above).

### Goal tile layout (2026-10-11)

Sources: the owner review of the goal tile (a figure with no label, Target repeating the scale of the ring, a dead gap above the ring, and no next step) and Mobbin references of compact goal cards: saved of target under the figure (Rocket Money, Cleo), the rest read value first (Copilot "to go"), and the next deposit with its date (KOHO, Monzo).

- `ovGoalTile()`: the figure EUR 3,000.00 with "of EUR 5,000.00" under it (`.tile-of`); the ink ring at 60% and "EUR 2,000.00 to go" right under the figure; the foot "Next EUR 250.00 on 1 Oct" at the bottom, like the feet of Week and Liabilities. The Target figure is gone, because the "of" line states it.
- The next contribution comes from the goal fixture (`FUND.goals[0].next`), the same EUR 250.00 on 1 Oct that the Planning goal row states.
- Reached: the ring closes, the percent stays exact (104% at EUR 5,200.00), "to go" becomes "Reached" with a check, and the foot is absent.
- Checked: `test_root_mockup_tiles.py` (28 tests); browser renders at iPhone L light, dark Russian, and xxL light with no overflow.

### Liabilities, Top spending, and the Categories strip (2026-10-11)

Sources: the owner review of the three charts and Mobbin references: a debt card that leads with the amount owed and its line (Rocket Money Total Debt), paid of total (Buddy), and the next amount due (Tabby); category rings with their center used and a short legend (Origin, Starling, Revolut; category icons on the ring in Rocket Money); share bars and rows with whole percents (YNAB, Commons).

- Liabilities: the figure is the amount owed, EUR 1,920.00 (Family loan 1,500.00 and Credit card 420.00). Under it the change in words with its scale: "Down EUR 600.00 since 31 Mar · −24%" (from a start of zero, "Up ... since ..." without a percent). The line has a neutral dot at the first snapshot and the tint dot today. The foot names the next payment of a debt: "Next payment EUR 250.00 on 15 Oct" (the Family loan repayment). The scope line and the lone direction word are gone.
- Top spending: the top category's symbol fills the ring in its color, and a legend under the ring names the other segments in ring order with whole percents that add up to 100% with the top share (Health 13%, Eating out 12%, Subscriptions 9%; Groceries 66%). The legend is hidden from assistive technology, because the ring label already lists every category with its amount and share.
- Categories strip: unchanged. Its label keeps "Housing 54.60%", because category shares keep the two decimals of the rows (decision of the 2026-10-08 insight pass); the references round to whole percents, which is left to the owner.
- Checked: `test_root_mockup_tiles.py` (29 tests) and the strip tests of `test_root_mockup_signature.py`; browser renders at iPhone L light, dark Russian, and xxL light with no overflow.

### Percent precision (owner decision, 2026-10-11)

- Compact tiles show whole percents that add up to 100% (`ovShares`, largest remainder): Top spending 66, 13, 12, and 9; Assets 67, 17, 9, and 7; the goal ring 60%; Liabilities −24%.
- Full category views keep two decimals: the Categories strip label and rows ("Housing 54.60%"), the week's categories sheet that Top spending opens, the category pages, and Analytics. The code comments of `ovShares` and of the Analytics share state the rule.
- One percent sign: the subscription cost views (share of the month, the comparison with the last 12 months) and the price row now use `percentText`, so Russian has the narrow no-break space there too.
- Checked: `test_root_mockup_tiles.py` (30 tests; one test reads every percent of the tiles, of the Categories rows, and of the week sheet).

## Subscription tracking (2026-10-11)

Sources: the owner request to implement the six tracking improvements proposed after the radial plan: a renewal timeline with decision points, price-change history, plan against records, a usage check, overlaps, and account and currency exposure. Lane `sub-track` (actions `sw-*` and `sub-review`).

- Entry points: the Planning cell `Subscription review` under the Subscriptions block (`6 to review` in the fixture: 1 decision, 3 payments not found, 2 usage questions) and the same cell in the Subscriptions list sheet. The page `sub-review` shows the 60-day total as the hero (€128.74, 10 charges, 24 Sep to 22 Nov).
- Needs a decision: a free trial that converts (decide by the trial end), a price change (decide by the day before), a renewal with four or fewer charges a year (decide by the day before), and a fixed term that ends. The fixture adds one announced price rise: Video streaming €12.99 to €15.99 from 22 Nov 2026, as a second term in `subSeedList`. Current prices, D, Overview, and the yearly rate stay the same; the 12-month plan grows from €754.44 to €787.44 (11 x €3.00).
- Charges in the next 60 days: every live occurrence in date order; the price rise applies from 22 Nov.
- Price history: the row says `price changes 22 Nov (+23%)`, Coming up has a `Price changes` cell (`€12.99 → €15.99`), and Terms draws a step line with a Today rule; the line is dashed after today because those prices are planned. Hidden mode drops the chart and the percentage.
- Checked against records: each expected slot checks eligible unlinked expense candidates in the same space and original currency, by counterparty or payee within 3 days. It uses original minor units, independently of reporting-currency conversion. States: Matching record found, Possible match with a different amount, multiple possible records with their dates, Not in your records yet, and No matching record found. A candidate never asserts that a slot was paid. See the repair below for current evidence.
- Still using these?: a subscription with no answer, or a yes older than 90 days, asks `Yes, I use it` or `Not really` on the review page and on its own page. Fixture answers: Internet and Mobile plan on 14 Jul, Cloud storage on 30 Aug, so Music and Video streaming ask. `Not really` moves it to Could save with the yearly cost, Pause and Cancel (the existing lifecycle sheets), and a footnote that nothing changes until the person acts. Each answer is one write with Undo; focus moves to the next question, else to Back.
- Overlaps: two or more live subscriptions of one type, except Other and Insurance. The type comes from the service icon, and a Type row under Details opens a radio sheet to change it (`sw-type-set:<id>:<type>`). The fixture has no overlap; set Music streaming to Video to see one.
- Paid from: the charging subscriptions by account with count and monthly EUR, and In another currency with the original amount and `about €X a month`, or `No current rate`.
- Open owner decisions: the matching rule (payee name and a 3-day window), the 90-day usage interval, the 60-day horizon, the large-renewal threshold, and a stored subscription type all need entries in `docs/product-decisions.md` and `docs/domain-model.md` before native work. The type list is a proposal.
- Native mapping: the review page is a `List` with sections; the usage buttons are bordered buttons in a row; the price line is a Swift Charts `LineMark` with `.interpolationMethod(.stepEnd)` and a dashed style after a `RuleMark` at today; the type sheet is a `Picker` in a sheet.
- Checked: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_sub_track.py'` (11 tests, EN and RU), `test_root_mockup_sub_setup.py` with the new plan totals, the P1 lane hygiene tests, and the full suite (1,609 tests; the scenario module now expects 8 review fixtures and was rerun). Browser (hidden pane, DOM checks): the review page and the Video streaming page render with no console errors and no horizontal overflow, the answer buttons are 44 pt high. Unrun: screenshots, xxL, dark appearance, VoiceOver order, and the calendar mockup, which has no review page.

### Candidate check repair (2026-10-12)

The product-decisions subscription tracking contract owns this check. Reviewed
links to any plan, transfer/refund records, another space, and another original
currency are ineligible. Counterparty identity wins over the payee text when
available. The first slot in date/id order consumes a candidate for this check
only; no link, record, or paid status is written. A missing reporting rate does
not block matching native amounts. Hidden mode keeps uncertainty without amounts
or direction words. English and Russian use the same candidate states.

`test_mockup_subscription_candidates_f04.py` observed the prior payment claims
and eligibility failures, then passed its six tests across both mockups. The
root tracking suite passes all 12 tests, including Russian and hidden output.
The first native slice should check eligible candidates and unchanged actual
links at the public subscription charge-check boundary. Browser focus and
VoiceOver speech, native persistence and device behavior remain unrun here.

## Subscription cost views (2026-10-11)

Sources: the owner request to implement the seven visualization options proposed for subscription tracking. Lane `sub-viz` (actions `sv-*`). All views are on the Subscription costs page, between Charges in a month and By subscription. Hidden mode drops every view and the month or year switch and keeps the names.

- Renewal calendar: 12 month tiles (Oct 2026 to Sep 2027) with the whole-euro month total and a dot per charge; a charge above €20 has a larger dot; a month more than 15% above the average month is bold. A tile is a button (`sv-month:<yyyy-mm>`) that shares the month selection with the radial plot and opens Charges in that month.
- Charge stream: one row per subscription, largest first, on a 12-month axis: a striped bar from the first to the last planned charge, a dot per charge, and a tint triangle at a price change (Video streaming, 22 Nov). Each row is a list item with a label such as `Internet: 12 charges, 2 Oct to 2 Sep`.
- By type: stacked planned columns by month in ink strengths by rank, with the planned stripes over each column; the rows below are the legend with the 12-month total and share (Internet €298.80 38%, Video €188.88 24%, Mobile €144.00 18%, Music €119.88 15%, Cloud storage €35.88 5%). The type is the type of the subscription review (the service icon or the Type row). One type shows no chart.
- Compared with the last 12 months: cumulative lines on a month axis (DESIGN.md §5 period comparison). The last 12 months are solid and neutral: a fixture history `SV_HISTORY` of the Personal space from October 2025 to August 2026 (€630.62) plus the Subscriptions category recorded in September to date (€43.47). The next 12 months are the plan, dashed in the tint: €787.44. Headline: `€113.35 more than the last 12 months, 17%`. Other spaces have no history and show no comparison.
- Share of the month: the planned average month (€65.62) against the recorded September spending (5% of €1,378.22) and income (2% of €3,410.00), each with a share track. The footnote names both bases.
- A month or 12 months: a segmented switch above By subscription; A month shows the 12-month amount divided by 12, half-even (Video streaming €15.74), with `Average a month` as the subtitle.
- What if: a switch per subscription leaves it out of a comparison of two bars, the current plan and the what-if (outlined, not filled). Internet and Music streaming out: `Save €418.68 in 12 months, about €34.89 a month`, what-if €368.76. It writes nothing; the footnote says so. The switches reset with the session.
- Design notes: the views are neutral ink on the grouped cell surface; the tint marks only the planned comparison line, the end point, and the price change. Type columns use ink strengths because types have no identity colors. A charge stream and a renewal calendar are new chart kinds for DESIGN.md §5 and need owner acceptance there.
- Native mapping: the calendar is a `LazyVGrid` of buttons; the stream rows are a Swift Charts `RuleMark` span with `PointMark` charges per row; By type is a stacked `BarMark` with `foregroundStyle(by:)` mapped to ink opacities; the comparison is two `LineMark` series with a dashed style for the plan; the what-if bars are `Gauge`-like capsules.
- Checked: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_sub_viz.py'` (10 tests, EN and RU), the sub-setup, sub-track, and scenario modules, the P1 lane hygiene tests, and the full suite (1,628 tests; the two ellipsis rules failed on the stream names, which now wrap, and those modules pass on a rerun; one motion probe timed out in Chrome and passes alone). Browser (hidden pane, DOM checks) at L and xxL: no console errors, no horizontal overflow; the calendar uses three columns at xxL. Unrun: screenshots, dark appearance, VoiceOver order, and the calendar mockup.

## Subscription tracking contracts (2026-10-11)

Sources: the owner request to implement the remaining improvements. The open owner decisions of the tracking and cost-view sections are now contracts: OpenSpec change `define-subscription-tracking` (five planning-model requirements), `docs/product-decisions.md`, the domain and data models, F-060, F-062, F-064, and the DESIGN.md owner decision for the review page and the cost views.

- Stored type: a subscription now stores `kind`. The seeds carry it, a service template sets it through the picker (`SUB_SERVICES[].kind`), a found candidate stores transport for the bus pass and other otherwise, and a custom subscription starts as other. The icon guess is removed.
- Account expiry: the fixture credit card expires on 31 Oct 2026 (`SW_EXPIRES`), so Video streaming has a second decision point, `Credit card expires on 31 Oct. Give the service the new card details.`, decide by 31 Oct; Paid from shows `expires 31 Oct`. The review count is now 7 (2 decisions, 3 payments not found, 2 usage questions). Hidden mode keeps this sentence, because it has no amount.
- Checked: `test_root_mockup_sub_track.py` (12 tests), the other subscription modules, `./tools/openspec.sh validate define-subscription-tracking --strict`, and the full suite. Unrun: the native implementation, which the change leaves as open tasks.

## Adaptive tile repair (2026-10-12)

Audit finding 9: the iPad dashboard column now decides how many compact tiles fit. Normal text uses a minimum tile width of 180 CSS points, capped to the available width; larger text keeps one tile per row. Phone composition is unchanged. This avoids nesting two 155-point cards inside a 323-point dashboard column.

`OverviewTileGeometryTests.test_ipad_tile_values_fit_their_cards_at_both_text_sizes_and_languages` failed on the previous 13-inch landscape layout (Net worth overflowed by 8 pixels), then passed across nine iPad profile/text/language/appearance combinations. The check measures rendered hero figures, goal rings, remaining amounts, and category legends in Chrome. The full suite and screenshot inspection are recorded in the native-readiness change. Native Dynamic Type, split-view resizing, and VoiceOver remain unrun; use available container width instead of copying this CSS threshold into SwiftUI.

## Places report: spending map (owner decision, 2026-10-11)

Sources: the owner's request for an expenses map on the root mockup with a reference screen (pins with amounts on a map, a place card with Total spent, Visits, and Last visit), the owner decision that a place keeps its map position, DESIGN.md section 8 (maps have a location/list equivalent; denied location leaves the page usable; conversion basis on a total), section 11 (reading order), and the root ledger fixture.

- Entry: Analytics, Reports, Places (`places-page`), above the inert Trips and events row, and Places report in the Analytics More menu. The row shows the scope and the part of the expense spent at places: 1–24 Sep · EUR 459.53 spent at 7 places. The page is `PAGES['places']` in the analytics lane, with the `spm` prefix. The toolbar subtitle (`navigationSubtitle`) shows the scope. Back returns focus to the Places row.
- Fixture: `AN_PLACES` is the place store. It gives seven synthetic Tbilisi places a name, an address, and a pin position in percent of the visible map region; a place without a map position has a null position. The index in `AN_PLACES` is the place key (append only). A record refers to its place by `placeKey` and shows the place name in `location`, so two places with one name stay apart; selection and actions use the key, so a re-sort after an edit keeps the selected place. `ids` seeds the fixture records. Tbilisi, city centre (the Use current place value and the person's position) has a position and no records. Native: `LedgerEventAnnotations.place`, a `ScopedReference<Place>` in the space of the event, and `FinancialReport.grouped(by: .place)` (openspec change `add-place-spending-report`).
- Totals: the places use the ledger rules (`recIsSpend`, `actualSum`), as Core does with `netSpending`. A refund lowers the total of its place. A refund linked to a purchase keeps the place of the purchase, from the record menu and from Link purchase in the Refund form. A record left out of reports counts nowhere: not in a total, a record count, Latest record, or Show records. The places and Not on the map always add up to the expense of the scope. September to date: seven places with EUR 459.53 and eight expense records not on the map with EUR 918.69; the sum is the month expense of EUR 1378.22.
- Map: the SVG streets are a stand-in for a MapKit `Map` in `.mapStyle(.standard(emphasis: .muted, pointsOfInterest: .excludingAll))`; they scale evenly (no stretch on iPad). Native: one `Annotation` per place with the category Lucide glyph on the color of its largest category, the amount in a capsule under it, and `Map(selection:)`. The accessibility label names the place, its address, the category, the total, and the record count, so two places with one name are told apart. The selected pin scales with the selection easing. It gets a ring in the label color, which stays apart from every category fill, and its amount capsule is filled. Keyboard focus draws a separate outline. A tap on the selected pin keeps it, as in MapKit. The pin region is measured between the toolbar and the card with the attribution row (the MapKit safe area, native `.safeAreaPadding`), so no pin is ever under them, and the map never pans. A tap on the map or Escape closes the card. The map attribution (Maps, Legal) stands above the card; MapKit draws the real one. The water is a light tint of the palette.
- Place card: one detent. The summary and every place card share one height: the tallest state, measured after each render, at most a third of the map. Taller content scrolls in the card, so selecting a place changes no height and moves no pin; the content crossfades. Native: an overlay card in `.safeAreaInset(edge: .bottom)` above the tab bar, not a `.sheet`; a sheet with detents shows as a centered form sheet on iPad and covers the tab bar on iPhone. It comes first in the reading order. Without a selection it shows EUR 459.53 spent at 7 places, the scope and status, the conversion basis, the location line when access is off, and Not on the map with the count and total, which opens those records. With a selection it shows the place name (focused for VoiceOver, with no focus ring, also on iPad), the address on its own line, the category line (the largest category; "Mostly Groceries" when the place has records in more than one), Total spent, Records, and Latest record, the scope and status, the conversion basis when a record was converted, and Show records (a capsule), which opens the records with their count and total. At xxL the three figures stack as label and value rows and never break a number.
- List: the toolbar button (`list.bullet` / `map`) switches to a list with the hero total, the caption 1–24 Sep · spent at 7 places, the conversion basis, one row per place in the same order with its address, record count, and latest date, and a Not on the map row. It is the location/list equivalent of DESIGN.md section 8. Both views share one header: the inline title Places with the period subtitle, and no space menu (the space stays the one of Analytics). On a compact phone the subtitle stays visible; at xxL the card shows the period. A row opens its place on the map with the place card, as a pin does.
- Filters: the Filters toolbar button (`line.3.horizontal.decrease`, labelled with the count) opens a sheet. It holds Period (Week, Month, and Year, the same control as Analytics, and Previous and Next period), one account, and one category; it lists only accounts and categories with expense in the scope. Active account and category filters show as removable chips in the summary card and the list. The period is the Analytics period, so Analytics and Places stay in one scope. The account and category filters reset when the page opens.
- Not on the map: the row uses `list.bullet` (it opens a list of records), so `location.slash` means only that location access is off. The sheet splits the records into No place (add a place in the Location field) and No map position (search for the place to keep its position), each with its count.
- Location button: with location access on, a user location button (native `MapUserLocationButton`) stands at the trailing end of the attribution row. It closes the card and shows the person's position, which always uses the current-place entry of the store. MapKit shows the compass only after a rotation and the scale only while zooming, so the stand-in draws neither.
- States: hidden amounts remove the pin amounts and mask the card figures and sheets; location Not asked shows no position, Allowed shows the person's position in the tint (the native user location follows the app tint), Denied adds Location is off. Saved places are shown. to the summary card. A scope without places says No expense in this period has a place. and Add a place in the Location field of a record. A Location edit on the record page moves the record to the new place.
- Location search: the Location level of a record searches as the person types. It matches the name or the address. Saved places come first, with the address or No map position; Apple Maps results that are not saved yet follow (`REC_PLACE_SEARCH`, synthetic; native `MKLocalSearchCompleter`, then `MKLocalSearch` for the chosen completion). The rows are radio buttons; the chosen one is checked. Done saves, in this order: the chosen saved place; the chosen result, as a place with its address and position (its `ref` stands in for the map item identifier); the current place when its name was retyped; the one saved place with exactly the typed name; else a new place without a map position, which the report lists under Not on the map. Two saved places with one name need a choice. A new place is added only in the same write as its record: a failed save, Cancel, or a discarded draft adds no place, and Retry adds it once. A draft keeps a new place until the entry is saved. Use current place picks the current-place entry. Search works with location access off, and the banner says so. The suggestions refresh in place while the field keeps focus; only their click handlers are bound again (`bindClicks`). The place store is one list for the prototype; native places belong to one space, as the event place reference requires.
- Privacy: the consent (`NSLocationWhenInUseUsageDescription`) says that Veyrandi saves the place and its map position with the record, and that Apple Maps receives the position to name the current place (reverse geocoding). The Location level says that place search and the map use Apple Maps, which receives the search text or the map area; in a shared space, that members of the space see the place; and that location is not sent for analysis. Neither text says that the data stays on the person's devices. Native work saves `Place.location` (`GeoLocation`) and `Place.address`, and must review the usage description and the privacy manifest for precise location.
- iPad: the card and the attribution float at the trailing bottom corner, 360 pt wide. The pins use the full map width above them.
- Shell: `render()` reads the lead height as optional, because the map page has no lead. `backToolbar` takes an optional subtitle.
- Audit (2026-10-11): an independent review found 21 issues. Fixed: the denied note covered a pin and was glass on content (moved into the card); the total read as the whole expense (labelled as spent at places, with the not-on-map total and the scope on the row); selection by sort index showed the wrong place after an edit (place key); the card hid pins (measured pin region and pan); 34 pt hidden-amount pins (44 pt); numbers broke at xxL (no wrap, stacked figures); reading order; focus after select, close, and Back; Escape; the conversion basis on every total; the scope on the selected card; corner and capsule shapes; stretched streets; selection motion and a separate focus ring; Visits and Last visit counted records (renamed Records and Latest record); counts and totals in the record sheets; the category in labels; the More menu entry and the row order; copy. Not changed: place names, counts, and dates stay visible with hidden amounts (the totals are masked), and the person's position keeps the tint. A re-check of the fixes found six new issues; fixed: selection motion ran with Reduce Motion (now a static change), the iPad pan ignored the horizontal position of the pin, a size or language change kept a stale pin region, the iPad pins were squeezed into the leading half, and the attribution looked like a link. Not changed: after a pan, other pins can pass under the toolbar, as with a MapKit camera move (the scroll edge effect keeps the title readable; a smaller pan would hide the selected pin), and dates have no year because the period line of the card names it.
- Audit P1 (2026-10-11, second audit): refunds were left out of the place totals, excluded records still counted, places matched by name, a typed place could not get a map position, the consent claimed that the data stays on the person's devices, and Core had no contract for a place of a record. Fixed: all six, as above. A review of the fix found more, also fixed: SwiftLint line length; a retyped name moved the record off the map; each keystroke added global key listeners; an event accepted from a draft lost its place (`DraftReviewDetails.annotations(applying:)`); places were added before the save; Link purchase did not copy the place; search did not match the address; data-model.md listed a second place link. Not changed: Tbilisi, city centre is not translated in Russian (an older defect); a place with only refunds in the scope shows a negative total. The P2 items of the audit are not in this change.
- Audit P2 (2026-10-11, second audit): fixed the card covering pins and the attribution, the jumping card height, the iPad focus ring, the card spacing, the address wrap, the category reading as the type, the weak selection ring, the two headers, the missing filters, the list row that lost the map, the mixed Not on the map, the missing location button, the native mapping, the Russian short months (now the Intl form, 22 сент.), the tap on the selected pin, the water color, and "partial fixture" in the scope status (now "partial data"). Also fixed: the person's position used the last place of the store after a place was added. Not changed: the summary card has empty space when a place card is taller, the price of one detent.
- Checked: `test_root_mockup_places.py` (21 tests: P2, the list row and the shared header, filters by category, account, and period, the two causes of Not on the map, the location button and the person's position, a mixed place, a tap on the selected pin, and the partial status, of which 8 failed against the P1 mockup before the fix; earlier, exact totals, order, keys, and labels with addresses; the card, its records, and focus; the selection after a re-sort; a Location edit; a refund at a place; an excluded record; search with a kept position and two places with one name; a typed place without a position; Escape, a map tap, and Back; the More menu and the row order; hidden amounts, location states, and an empty scope; the privacy text with and without a shared space; Russian copy, search, and privacy text; a saved-place pick, a retyped name, an exact name, a failed save, Cancel, and Retry; a draft place added on save, a discarded draft, and Link purchase; address search, escaping, and no listener growth). Against the committed mockup before the fix, the new tests failed: the refund had no place, the excluded record left Central Market at 2 records, the device-only claim was present, and there was no search. Swift: `LedgerEventPlaceTests`, `FinancialReportPlaceTests`, and `AcceptedAnnotationsTests.theReviewedPlaceReachesTheAcceptedEvent`. Mutation checks: without the retyped-name rule, or with the old global rebinding, the tests fail. In the browser (P2): 576 states (iPhone large and compact, iPad 11 portrait and landscape, iPad 13 landscape, iPad split; L and xxL; EN and RU; location asked, denied, and allowed; the summary and each of the seven places) had no pin or position under the toolbar or the card with the attribution row, no two overlapping pins, one card height for each configuration, and a detent of at most a third of the map. The pin region is 200 pt on a compact phone at xxL and 359 pt on a large phone at L. The iPad place name has no outline with keyboard focus. Renders: iPhone light with a selection and with the summary and location button, compact xxL Russian with a scrolling card, and the filtered map and list.
- Open: annotation clustering, place edit and merge (see the open decisions of the index), and the search states for no network and for a slow result.
- Unrun: MapKit rendering, VoiceOver output, map gestures, and performance with many places.

## Opening-day balance repair (2026-10-12)

The ledger contract owns the boundary: an opening anchors the start of its day.
A EUR 1000 opening and EUR 25 expense on that day leave EUR 975. A query before
the anchor returns Unknown balance, not zero or the future opening. Statements
use the anchor itself for a period that starts on that day. Imported accounts
anchor at the first row date. Opening edits preview same-day effects; failed
writes keep the accepted opening. Source: ledger-models and domain-model dates
and balances. Runtime regressions cover these boundaries; native storage,
reconciliation and Simulator checks remain unrun.

## Destination route repair (2026-10-12)

Audit finding 11: phone tabs, Overview destination links, and iPad sidebar items save and restore the destination's pushed page and record return route. Back still returns within that destination. A deleted record selection returns to the list. A space switch, lock/setup reset, or fixture reset clears stored routes. Transient sheets and menus close on a destination change. Regression tests exercise phone and iPad switches, independent account and record selections, Back, deletion, and a space switch. Native navigation remains unchanged and unrun; retain the native per-destination navigation paths.

## Completed answer evidence repair (2026-10-12)

Audit finding 6: a completed simulated AI run retains a deep snapshot of its records, rates, budgets, subscriptions, planned sources, coverage, and validation inputs. Evidence and Show records read that snapshot. Data or scope changes mark the answer stale and offer Ask again. Language and hidden-amount presentation read the snapshot without replacing the saved answer. The Model total review selector applies to the next run. A fresh run explicitly captures new data.

The new regressions first failed for missing data-stale detection, then passed with unchanged answers and source figures after ledger, rate, budget, subscription, and planned-payment edits. English/Russian and hidden/visible toggles retain the saved run; Ask again incorporates the edit. These are offline fixture checks, not provider, native persistence, or recovery evidence.
## Eligible plan funding repair (2026-10-12)

`Use for plan funding` in the account menu controls liquid backing separately
from `Include in totals`. Cash, bank, and savings default on; deposits default
off; credit and investment accounts cannot enable the setting. Archived accounts
do not supply backing. Signed balances are summed before clamping availability
at zero. Missing balance or rate coverage shows Incomplete and prevents increased
assignments. A release can still remove an existing allocation. Budget cash
warnings use this same eligible pool. Runtime tests cover class eligibility,
negative balances, separate display inclusion, missing rates, failed policy
changes and retry. Native funding and persistence acceptance remain unrun.

## Cumulative refund review repair (2026-10-12)

Refund review sums every effective link to the purchase in its own currency.
The draft replaces its old coverage when edited; trashed refunds do not count.
An excess appears in the form and purchase detail. All received cash remains
accepted without clamping. Cross-currency coverage retains the reviewed native
amount derived from the accepted reporting bases; current market-rate changes
do not rewrite it. Hidden amounts conceal the excess. Failed saves preserve
the previous linked total and the draft. Tests cover two full refunds, edited
partial refunds, trash/restore, cross-currency bases and failed writes. Native
command and persistence checks remain unrun.

Funding coverage follow-up: changing account liquidity can reduce backing for an existing allocation. The accepted assignment stays saved; effective coverage uses current cash in accepted allocation order after consumed payments. Plan totals and the funding form show Shortage when cash no longer backs the assignment. Two plans cannot count the same backing twice. This closes the integration-review case where zero eligible cash still showed Funded.

## 2026-10-12 — F03: refundable deposit lifecycle

Sources: `financial-model`, `docs/product-decisions.md`, and the authorized
`fix-mockup-native-readiness` change. The previous expense-until-refund behavior
was a mockup defect.

A refundable deposit stage records `deposit-exposure`. Its payment reduces the
account balance and creates exposure; Overview, categories, budgets, and Ask AI
exclude it from spending. The Payments section and record details open the
Refundable deposit sheet. It shows paid, returned, retained, and outstanding
amounts, with Return deposit and Retain deposit actions. The linked
`deposit-return` restores cash without income. `deposit-retention` records the
expense component with a zero cash movement. The plan's consumed total includes
retention, while exposure subtracts both settlements. Payment allocation is not
consumed twice.

Settlements use the original account and currency and accepted reporting basis.
A missing current exchange rate cannot revalue an accepted deposit. A changed
account or currency, an earlier settlement date, or an amount above outstanding
exposure blocks Save. Editing excludes the old settlement from the limit.
Retention and return have a fixed purpose; ordinary refund, split, template,
duplicate, and plan-link actions cannot turn them into ordinary cash records.
Trash removes a deposit with its active settlements; restore restores that group
and preserves settlements that were already in Trash. An independent settlement
restore that would exceed exposure is refused. Failed writes preserve all amounts;
retrying a saved draft does not add another record. Hidden amounts and EN/RU
controls use the shared privacy and localization state.

Cross-currency or different-account settlements are explicitly unsupported in
this mockup; the form requires the original account and currency. This is an
in-memory design simulation, not native persistence or financial acceptance.
The new Node tests exercise real artifact handlers and generated markup. Browser
layout inspection and the combined repository gates belong to integration.

### F03 follow-up: accepted coverage during edits and restore

Editing a paid deposit must cover its active settlements in all three units:
original currency, account currency, and accepted reporting currency. A changed
rate cannot reduce the deposit below cash already returned or expense already
retained. A settlement quote with a negative or unavailable accepted remainder
is refused rather than producing a negative return. Restore rechecks account,
currency, account unit, date, and all accepted amounts against the current
deposit. This also covers a deposit edited while its earlier return was in Trash.

## One space until spaces persist (design audit P1, 2026-10-12)

Source: DESIGN.md §3, owner decision 2026-10-08. While spaces do not persist, the
space menu lists the active space with a checkmark and a Settings command, and the
app shows no space switching, New space, Join, or disabled placeholder.

- Default app layer: one space, Personal. The space menu has two items: Personal
  (checked) and Settings. Settings shows the active space without the Space actions
  group, and the private Members and sharing page has no New shared space row. The
  `st-new` and `st-join` handlers refuse to open while the gate is closed.
- Review panel, Spaces: "One space (current rule)" is the default. "Persisted
  spaces (later change)" restores the Home space and the existing create, join,
  switch, member, invitation, leave, and backup flows of the later change. The
  address key `spaces=persisted` opens it; the default writes no key.
- Closing the gate returns to Personal with the space-switch reset and keeps the
  other spaces in memory (`ST_LATER`); nothing is deleted. The tables above
  describe the persisted scenario where they name Home, New space, or Join.
- Native: the shell change already ships one in-memory space with no switching
  (`add-app-navigation-shell` D2 and D4). The change that makes spaces persist
  owns the switcher, its reset policy, and these flows.

Evidence: `tools/tests/test_mockup_design_audit_p1.py`
(`OneSpaceUntilSpacesPersistTests`) and the browser check in
`openspec/changes/fix-mockup-design-audit-p1/evidence/f01.md`. Existing tests
that exercise Home, create, join, or switch flows now enable the persisted
scenario explicitly. VoiceOver and native menu rendering are unrun.

## Harbor covers without middle and pale colors (design audit P1, 2026-10-12)

Superseded on 2026-10-13: Harbor and the other earlier palettes are removed. See "Color system rebuild (2026-10-13)".

Source: DESIGN.md §9, owner decision 2026-10-08: Harbor adds no middle or pale
tokens and uses neutral faces with the existing semantic colors.

- `.app[data-pal=harbor]` now sets `--cv-mid:var(--deep)` (`#1F6F7F`),
  `--cv-pale:#FFF`, and `--cv-ink:#FFF`. The trip cover card and the trip page
  lead use the deep tint with white text (5.77:1) and white artwork in both
  appearances. The proposal values `#26808F` and `#8FD3DD` are removed.
- Lagoon, Verdant, Twilight, and Copper keep their accepted middle and pale colors.
- The design index palette board shows "—" for the Harbor middle and pale colors,
  one deep band, and a cover in the deep tint with white artwork; it no longer
  marks Harbor colors as a proposal.
- The sticker tile on the cover also uses the deep color; its white keyline keeps
  it separate from the cover.

Evidence: `HarborCoverTests` in `tools/tests/test_mockup_design_audit_p1.py`
(Chrome computed colors) and the updated index tests. See
`openspec/changes/fix-mockup-design-audit-p1/evidence/f02.md`. Native color
assets and Increase Contrast covers are unrun.

## AI change preview as a large sheet with results (design audit P1, 2026-10-12)

Source: DESIGN.md §7, owner decision 2026-10-04 (the change preview is a large
sheet over Ask AI) and the design default (pinned footer with Cancel and
"Apply N changes"; locked per-row results; Done).

- The preview opens at the large detent (`data-stack="settings"`, the large sheet
  of this artifact). The nav holds the title only. The pinned footer holds Cancel
  (secondary) and the prominent "Apply N changes" side by side; the two wrap to
  two rows when larger text does not fit. The backdrop runs Cancel.
- Apply validates the package against the current records, then locks the
  include controls and keeps the sheet open. Each row keeps its before value and
  shows one result: Saved; "Not saved: the change could not be stored. The record
  keeps its category." when the storage write fails (Records panel, Save fails);
  or Not changed (Excluded by you, a conflict, or a missing record). A saved row
  shows the recomputed category totals. The footer then holds Done only, and the
  backdrop runs Done. Done closes the sheet and focuses the applied banner.
- Apply with every change excluded still cancels: "Canceled. Nothing changed."
- The sheet infrastructure gains two options: `large` (the large detent for any
  sheet) and `nav.bare` with `nav.dismiss` (a title-only nav with a named
  backdrop action).
- Native: a `.sheet` at the `.large` detent with a `safeAreaInset(edge: .bottom)`
  footer; the result state disables the toggles and replaces the footer with Done.

Evidence: `AiChangePreviewTests` in `tools/tests/test_mockup_design_audit_p1.py`
and `openspec/changes/fix-mockup-design-audit-p1/evidence/f03.md`. VoiceOver
announcement of the results, native detents, and interactive dismissal are unrun.

## Readable dark sticker chip glyphs (design audit P1, 2026-10-12)

Source: DESIGN.md §9 (restrained stickers adapt to dark surfaces) and the mark
rule of the card catalogs: dark identity colors carry a near-black mark.

- The Overview sentence chip in the sticker style (`.chip.sticker .stk .lc`) drew
  a white glyph in every appearance. It now uses `--on-identity`, the mark ink of
  the other sticker tiles: white in light appearance, `#1C1C1E` in dark appearance
  and on the Ink lead.
- Dark Housing (`#B78A66`): white 3.07:1, now `#1C1C1E` 5.54:1. The lighter dark
  identity colors (Groceries, Transport, Eating out) had 1.4 to 1.8:1 with white.
- Native: draw the chip glyph in the same mark color as the other sticker tiles.

Evidence: `StickerGlyphInkTests` in `tools/tests/test_mockup_design_audit_p1.py`
and `openspec/changes/fix-mockup-design-audit-p1/evidence/f04.md`. The two
sticker implementations (`.chip.sticker` and `.chip.st-stk`) remain separate;
their consolidation is a P2 item.

## Review follow-up to the P1 fixes (design audit P1, 2026-10-12)

An independent review of the P1 commits found these gaps; each now has a
regression in `tools/tests/test_mockup_design_audit_p1.py`.

- AI change preview, inputs changed during review (DESIGN.md §7): when an included
  change became a conflict, went missing, or became read-only before Apply, Apply
  now writes nothing. It refreshes the preview with the reason ("… is already in
  Eating out. The preview was refreshed."), clears the include of that row, and
  keeps Cancel and Apply. A second Apply saves the rest.
- AI change preview, partial result: after Apply the summary sentence counts the
  saved rows only, and it is hidden when nothing was saved. When every write fails,
  Done leads to the banner "Nothing was saved. The records keep their categories."
- "Apply N changes" is disabled at zero included changes (for example in a
  read-only space); Cancel stays available.
- Escape in a sheet with a named dismiss runs that action, as the backdrop does:
  Cancel before Apply and Done after it.
- Spaces gate: closing the gate now always clears transient state, including an
  open New space, Join, or invite flow, so no created space remains in the
  one-space layer.
- Known limit: the Sync conflict review state is a conflict with Anna in the shared
  Home space, so it names Home even in the one-space default. A conflict with
  another person needs a shared space; use it with the Persisted spaces scenario.

## Design audit P2 (2026-10-12)

The T1 text-token values and the T2 Fees values below are superseded on 2026-10-13 by the token source; see "Color system rebuild (2026-10-13)".

Source: the 2026-10-12 design audit and `openspec/changes/fix-mockup-design-audit-p2/`.

- T1 Text tokens: `--label2` and `--lead-ink2` use the iOS secondary label
  (`rgba(60,60,67,.60)` light, `rgba(235,235,245,.60)` dark) in every artifact.
  Financial captions and the hero currency use the caption token (`--cap` /
  `--lead-cap`: `rgba(60,60,67,.80)` light, `rgba(235,235,245,.60)` dark).
  Connective words in a summary sentence stay in the secondary label.
  Root: `--label2` was .75 and the dark `--lead-cap` .72; the tile and trip-card
  hero currency and the category share now use `--cap`.
- T2 Fees color: olive, light `#6A7B27` and dark `#BCD155` (owner decision
  2026-10-12, DESIGN.md §9). The earlier teal was 5 to 7 degrees of hue from the
  Harbor tint. Increase Contrast values in visual-system.md: `#57651A` / `#CFE56A`.
- R1 Icon tiles: the dashboard tile rules (`.tile`, `.lead .tile`) also matched
  the 40 pt icon tiles (`.g.tile`): padding `10px 14px 14px` and column layout
  squashed every category glyph to 22×16 and the Laptop plan insight glyph to
  16×4, and icon tiles in the lead lost their identity mix. The rules now select
  `section.tile` only.
- R2 Sheet buttons: `.preview-sheet button` gave every button in a sheet the
  action look (fill 2, radius 14). Filters and Envelopes rows (`.row-main`)
  became separate grey cards and unselected entry-form segments got their own
  fill. The rule now excludes `.row-main` and segment buttons.
- R3 Segmented controls: a global `min-height:44px` on `.seg` and its buttons made
  every track 48 pt with radius 16 (not a capsule), and the entry form drew the
  selected segment in the tint. Tracks are now 32 pt with a 28 pt thumb
  (visual-system.md); a transparent `::after` keeps the 44 pt hit area. Every
  selected segment uses the label color on the thumb.
- R4 List sections: `.grp` had radius 20 and 46 pt rows; on a white page it was
  white on white. Sections now use radius 26 at the 20 pt margin, rows of at least
  52 pt (68 pt with a second line), the grouped surface (`--lead`) on a page, and
  the cell color in a sheet. Cell buttons in sheets no longer take the sheet action
  look (completes R2).
- R5 Category marks: in the sticker chip style, `entityMark` drew die-cut sticker
  tiles on the record detail lead, the subscription rows, and the trip mark in a
  report; DESIGN.md §9 (2026-10-08) accepts stickers only on a sentence chip and a
  trip cover. These marks are now flat identity tiles in every chip style, and the
  "Sticker entity marks" proposal entry is removed from the notes. "Repeat recent"
  rows draw the category tile instead of a bare glyph, and the Category filter list
  shows each category's tile. (The neutral Analytics tile was the `.lead .tile`
  leak fixed in R1.)
- R6 Lead repetition: with nothing assigned, the Plans sentence repeated Still to
  pay ("€2,470.00 of the amount still to pay has no money assigned"). It now reads
  "No money is assigned to the amount still to pay." when the shortage equals Still
  to pay. Not changed: the Planning hero, the Status unit, and the chart readout
  each show the overspend, but they are accepted elements (PL-1: the Status unit
  carries the status word and symbol; DESIGN.md §5: the pace readout), and the
  Overview chart readout (daily average, dates, Spent and Income) is the owner
  decision of 2026-10-11.
- R7 Chart status label: the Planning pace readout drew "Over €107.72" as red text
  on a pink capsule with no symbol. The readout now draws the SF
  `exclamationmark.circle` outline in the negative color, the text in the label
  color, and a neutral capsule (visual-system.md status rule). The design index
  chart gallery uses the same markup.
- R8 Tab bar labels: `.app.xl .tabbar .tab-item{font-size:12px}` grew the labels at
  larger text, so "Планирование" left its 77 pt slot at RU xxL. Bar items now keep
  their 10 pt label at every size (visual-system.md: the Large Content Viewer shows
  them). Labels still do not end in an ellipsis.
- R9 Line breaks: the Liabilities tile line could start a line with "· −24 %" and
  split "31 / Mar"; it now glues the date with a no-break space and the dot to the
  part before it. Tile titles hyphenate in Russian ("Обязатель-ства") instead of
  breaking inside a word. The pace readout uses the Status word "Перерасход" in RU
  (it said "Превышение").
- R10a Detail pages push (owner decision 2026-10-12): a block header pushes its
  detail page; sheets stay for tasks (entry, edit, filters, pickers, previews).
  `sectionDetail` opens `section:<Title>` (Envelopes, Upcoming, Categories,
  Accounts, and every other list header) and the Subscriptions header opens the
  `sub-list` page with its Add capsule, cost and review links, and search. Back from
  a detail opened on a list page returns to that list. In hidden mode a list page
  shows the hidden note only. Correction of R4: pages on the grouped surface
  (record, places, subscription pages) give their sections the cell color through
  `--grp-bg`, because the grouped color made them invisible there.
- R10b Record on a planned payment: the form opened from Record (the row menu,
  the occurrence sheet, or a plan draft) now starts with "Settles the planned
  payment: <name>, due <date>." (RU "Закрывает плановый платёж: …, срок …."). It
  used to look like a plain Expense form. The record still links to the occurrence
  through `planId` and `planDate`.
- R10c Trips report: the Analytics "Trips and events" row opened a read-only stub
  sheet. It now uses the trip detail key and pushes the trip page; Back returns to
  Analytics (DESIGN.md §7 and §8: report rows lead to their source).
- R11 Entry form: an untouched form showed "Enter an amount above zero." twice;
  the field helper now stays empty until input (a typed 0 still shows it), and the
  docked Save keeps its reason. The date shows in the app format ("Thu 24 Sep") on a
  compact capsule that opens the system picker (native compact DatePicker); the
  hidden date input keeps the value. Methods that are Off (Text card, Voice, File
  import) use an outlined tile with a dimmed symbol, so they do not look like Form;
  they still open how to turn them on.
- R12 Ask AI: the "Try processing example" control was a review aid in the app
  layer; the review panel (Processing example › Start example) now starts it, and
  the app layer shows no demo control. "AI analysis is off" uses the headline style
  instead of the browser h2. In the off state "Choose a route" is the one prominent
  action. The processing example Cancel and the run row use the same Cancel control
  and word (the run row said "Stop"; RU "Отмена"). Kept on purpose: the "Fixture
  response" and "Shortened list in this preview" labels, because simulated content
  must stay visibly simulated (docs/design/AGENTS.md Fixtures). Superseded on
  2026-10-14 (AS-5): the app layer carries no prototype text; the review panel
  says what is simulated.
- R13 iPad: Capital takes at most two columns (its two page blocks), so the third
  column of the 13-inch landscape profile is no longer empty. On a regular-width
  iPad the net worth chart is at most 720 pt wide and 200 pt high (230 at xxL), so
  it no longer reads flat at about 7:1. A context cover is at most 560 pt wide, so
  its artwork stays inside the card. Lead lists (the Analytics category values) are
  at most 720 pt wide, so the amount stays near its name. Sidebar rows are 44 pt
  (visual-system.md), not 48.
- R14 Net worth chart labels: at RU xxL, "+2 076 €" overlapped the value label
  "12 тыс. €" and "6 тыс. €" overlapped the date "24 сент.". The value gutter now
  fits its widest label, the axis dates stay inside the plot, and the current delta
  label ends before the gutter.
- R15 App lock: the "Set up app lock" quick control drew its glyph in the tint while
  the lock was Off; the quick controls now take the tint only while on (Lock now),
  as Hide amounts already did. The lock cover's app icon is a neutral tile, not a
  tint decoration (DESIGN.md §9 neutral first).
- R16 Week grid and section headers: the weekday row of the calendar grid and the
  Capital "Assets" / "Liabilities" headers no longer use `text-transform:uppercase`
  (the copy rule: no case change in code); the strings keep their case. The selected
  day outline uses the tint, as every selection does (DESIGN.md §9).
- RV1 (review of R2): the sheet action-button rule uses `:where(:not(...))`, so the
  exclusions do not raise its specificity; the Add chooser tiles, text links, and other
  component buttons keep their own style.
- RV2 (review of R10a): Back returns to a list page only when that list page opened
  the detail; a reset, a review scenario, or a tab change forgets the list parent. Focus
  returns to the row that opened the closed page. On a regular iPad, a list page is one
  column capped at 720 pt, like a record page.
- RV3 (review of R11): the planned-payment form uses the date capsule for Due date. A
  failed date check focuses the capsule, not the hidden input. An empty date shows
  "Choose a date" (RU "Выберите дату").
- RV4 (review of R12 and R3): after Cancel of the processing example, focus moves to
  the query field (or Back), because the start control is in the review panel. The dead
  `orb-start` page rules are removed. A wrapped segmented control has a 16 pt row gap, so
  the 44 pt hit areas of two rows do not overlap.

## 2026-10-12 taste audit, Overview and shared rows

Source: the taste review of 2026-10-12 and the change `fix-mockup-taste-audit`
(task 2). DESIGN.md decides. Regression module:
`tools/tests/test_root_mockup_taste_overview.py`.

| Finding | Change |
| --- | --- |
| MA-1 | `entityMark` returns the flat tile in every chip style. The design audit P2 of the same day (main) already removed the die-cut branch and the "Sticker entity marks" proposal (DESIGN.md §9), so no review option brings it back. The Chips option still sets the sentence chip and the trip cover sticker. |
| MA-2 | `upcomingRunway` returns nothing unless the new review option Overview Upcoming · 14-day runway (`S.runway`, default `off`) is on. The default Upcoming block is the compact list of DESIGN.md §4. |
| MA-3 | Planned rows have no inline Record button (`recPlanPayButton` is removed). `upRow` wraps a live planned row with `occRowWrap`: a hidden menu anchor (`occ-row:{plan}:{date}`, also the context menu, Shift+F10, and the ContextMenu key) and a trailing swipe (`occ-swipe`) with Postpone and Skip (DESIGN.md §5). The row menu lists the actions of the occurrence sheet in the sheet order: Approve (a due fixed payment only), Record payment (Record early before the due date), then Link a record, Postpone, and Skip this payment. Record payment and Skip run directly. Approve, Link a record, and Postpone open the occurrence sheet and run its own step (`occ-row-sheet`), so no new behavior is added. The occurrence sheet keeps Record payment. A read-only space, a paused plan, and a handled occurrence show no menu or swipe; a payment with no date has no swipe, Postpone, or Skip. |
| MA-3, one line | A planned row reads "{Category} · Planned, not paid" and a renewal "{Category} · Renews", in words only. The ring marks a planned item (DESIGN.md §5, owner decision of 2026-10-05), so the row has no `calendar.badge.clock` symbol. DESIGN.md §5 keeps the word Planned with a planned value; the root wording was already the status line of the occurrence sheet, so `upcoming-calendar.html` now uses it too, and "Handled" for a row before today. A postponed row keeps its clock symbol and "Postponed from {date}". **Superseded on 2026-10-15 (owner decision 13):** the line "{Category} · Planned, not paid" is replaced by one caption above each list of planned payments and a category-only row; see the section "Owner decisions of 2026-10-15". |
| MA-8 | The Overview Categories header shows no total while the Cash flow block shows the summary sentence (`ovSentenceShown`). When Cash flow is hidden, the header keeps the month expense. Analytics does not change. |
| MA-10 | The Net worth tile foot reads "Difference {amount} · valuation {amount}" (RU "Разница"). DESIGN.md §4 splits the change into cash flow and valuation; the cash-flow part is the value that the Overview hero names the Difference, so the smaller change keeps the split and uses the hero term. |
| MA-11 | `anNew` shows the visible word New (`.nmark`, secondary color) after the title. The dot is removed. |
| MA-12 | The avatar shows an `exclamationmark.circle` badge in the warn color on a background disc for a sync conflict. The accessible name of the avatar still names the conflict. |
| MA-14 | The Liabilities and goal tile footers have no `calendar` glyph. The direction arrow of the liabilities change stays. |
| MA-18 | One label, "Add a record": the empty-period sentence ("Add a record or import a statement."), its button, the empty state of `difference-card.html`, and the record sheet, its title, and the add bar of `upcoming-calendar.html`. RU stays "Добавьте операцию" and "Добавить операцию". |
| PR-1 | `.app .tile .hero` and its currency use the system font, semibold, tabular figures, and no negative tracking. The goal ring percent uses the system font, semibold. The lead hero and the summary sentence keep Geist. |
| MI-1 | Not changed: the owner decision of 2026-10-04 in DESIGN.md §7 fixes the label form ("About 0.5 of a monthly net pay") and the qualifier on the card ("A money comparison, not time lost"). |
| MI-3 | Repeat recent in the Add chooser has no footer. The locked group of the record detail is "Amount, account, and date" (RU "Сумма, счёт и дата"). |

New review option (review layer only, not in the address): Overview Upcoming
(Compact list default, 14-day runway proposal). The proposals list shows the
runway only when it is on.

Observed in headless Chrome (440 pt frame, light, L, EN): the tile figures in the
system font, the tile footers without a glyph, the Net worth foot, the conflict
badge, the New mark, the fact card with its qualifier, the open trailing swipe with
Postpone and Skip, and the row menu (Record early, Link a record, Postpone, Skip
this payment). Unrun checks: dark appearance, xxL, Russian layout, the menu position
on a device, pointer swipe gestures, and VoiceOver for the row menu anchor and the
swipe. A programmatic scroll followed by `render()` closes an open swipe, as it
does for the Transactions swipe. The Node harness checks generated text, labels,
classes, and dispatched actions only.

## 2026-10-12 taste audit, Planning, Capital, and Analytics

Source: the taste review of 2026-10-12 and the change `fix-mockup-taste-audit`
(task 3). DESIGN.md decides. Regression module:
`tools/tests/test_root_mockup_taste_planning.py`.

| Finding | Change |
| --- | --- |
| MA-4 | Over the limit, `plBudgetFigs` shows Even pace only. The pace chart readout ("Over €107.72") states the overshoot once, as DESIGN.md §5 asks the chart to label the distance at today. The Ahead state keeps its Status figure. The Envelopes header reads "2 over · €114.62 above envelope limits" (RU "сверх лимитов конвертов"; one "over" per header): the envelope figure sums the two over envelopes, and the budget figure nets the €6.90 left in Groceries. |
| MA-5 | One yearly subscription figure: the 12-month plan of the cost page with the known price change (€787.44; Video streaming €188.88). `subPlanOf(key)` reads `scData`. The Planning Subscriptions header shows "€787.44 / year"; the "Next 12 months" entry under the block opens the cost page without the amount. The Analytics insight "Subscriptions a year" and its page use the same plan ("Next 12 months, with known price changes"). The flat `D.subsYear` and the overridden planning-lane `plSubRow` are removed. A readout on the cost page keeps the visible qualifier ("38% of the 12-month total"). |
| MA-6 | The Capital caption reads "Net worth · Estimate"; the title row keeps "As of 24 Sep". The lead figures keep the Assets and Liabilities totals. The balance-sheet group headers name their sections only (the unused `.bs-total` CSS is removed), and Debts, the only section of Liabilities, shows no header total. The net worth history caption keeps its own snapshot basis. |
| MA-7 | The Analytics Insights list has no share insight, because the Categories list on the same screen shows the largest share. The insight page `share` and its messages are removed. The header counts three insights. |
| MA-9 | Upcoming owns the dated occurrences. A Repeating payments row shows its rule and next date with no amount. A Subscriptions row shows its renewal and its 12-month plan, not the monthly charge. Planning shows the trip once, as its plan in Plans; the Trips and events card stays on Overview and on the trip page. |
| MA-13 | `occRuleWord` marks the Active state; a rule row shows a state word only for Paused, Ends, and Ended. The rule sheet keeps its status line. |
| MA-15 | The pace chart has no area fill under the line or over the limit. DESIGN.md §5 names a step line, an Even pace line, the limit rule, and a today marker; the soft fill under a line is the widget idiom of §16. The chart gallery in `index.html` matches. |
| MA-17 | The month grid opens as a large sheet: attached to the bottom from y = 62, 38 pt top corners, the opaque grouped background (visual system: large sheet). `upcoming-calendar.html` uses the same shell (`.sheet` from 54 to 62). An iPad sheet keeps its own class. The fill is the grouped background in both artifacts: `--sheet` in the root and `--lead` in the calendar have the same Paper values (#F2F2F7 light, #1C1C1E dark); they differ only under the Ink lead, a proposal that the owner did not accept. |
| OQ-2 | A percent on a secondary line, a caption, or a change label shows a whole percent and keeps the exact value in hidden text (`exactPct`, `pctPair`). Parts of one total use largest remainder (`wholeShares`): Accounts 91% and Investments 9% of assets, the subscription rows and the cost page rows (38, 24, 18, 15, 5), the By category and By type rows. Single values: Debts 15% (14.79%), the price change +23% (+23.09%) in the row and in the decision sentence, the 12-month comparison 17% (16.82%), and the share of the month 5% and 2%. A row description keeps the exact value. |

Unrun checks: dark appearance, xxL, Russian layout of the changed headers, and
VoiceOver reading of the hidden exact values. Observed in headless Chrome
(440 pt frame, light, L, EN): the Planning lead and Envelopes header, the
Repeating payments rows, the Capital groups, and the month sheet shell.

## 2026-10-12 taste audit, records and fixtures

Source: the taste review of 2026-10-12 and the change `fix-mockup-taste-audit`
(task 4). DESIGN.md decides. Regression module:
`tools/tests/test_root_mockup_taste_records.py`.

| Finding | Change |
| --- | --- |
| BL-1, rows | A converted record row shows its original amount first, with the sign of the record (−₾150.71), and the converted reporting amount second with the approximate sign (≈ −€52.75), as the Accounts rows do (DESIGN.md §4 Rows). `recRowAmounts` serves Transactions, the category and account pages, refunds, the month sheet Recorded list, the budget scope, and the Analytics rows. |
| BL-1, detail | The record detail leads with the same original amount; hidden mode shows the masked hero and the Reporting amount without ≈. The Conversion group shows the Rate and the Reporting amount (≈ −€52.75); the Original amount cell and the amount in the caption are removed because the hero shows them. |
| BL-1, totals | A total that includes a converted record shows ≈ (DESIGN.md §6): the Transactions summary (Expense and Difference; Income has no converted record), Select (as before), the Categories values and their accessible total, the category page hero and its largest-record sentence, the Analytics hero, the Week and Top spending tile figures and the Week change line, the Net worth tile figure and its Difference part, the Planning Groceries envelope (spent and left), the Analytics Reports Cash flow row, the category page amount left, and the Ask AI total, rank, and the corrected value of a correction line. A total without a converted record stays exact. Hidden mode shows no sign. |
| BL-1, summary cards | The Overview Cash flow card, the Planning budget card, and the Capital net worth card (its sentence "Your estimated net worth …" and its history label) follow the estimate state of DESIGN.md §4: the caption adds the word Estimate (RU Оценка) and the sentence says "spent an estimated" (RU "потратили примерно"). The heroes carry no ≈, as in the difference card catalog. |
| MA-16 | The Rate cell reads "1 GEL = 0.35 EUR · Tue 22 Sep": the stored direction and precision of the fixture (`REC_FX`, the Capital valuation basis), or the accepted rate of a record that stores one. The 2.857 derived from the two amounts is gone. |
| MI-2 | RU: the Estimated qualifier is "Оценка" (DESIGN.md §5 keeps the word Estimate; `RU_COPY` Estimate is Оценка), also in the plan estimate line. The trip dates read "3–9 окт.". "Not available in this preview" has one translation, "Недоступно в этом примере". |
| MI-4 | The Add chooser Rent template is €702.00, as the planned Rent. The fixture payees are invented names without category words: Supermarket → Vela, Market → Kalia, Coffee → Little Nook, Clinic → Arden Care, Lunch → Pomo, in the ledger, the sync queue, and the import samples that mirror ledger records (so duplicate detection still finds them). Place names, the voice scripts, and the Coffee template keep their names. Not changed: the round €30.00 amounts, because every reconciled total depends on the ledger, and a fixed €30.00 pass or fee is realistic. |
| MI-5 | New review scenario Subscription lifecycle (`sub-lifecycle`): the ledger stays; the subscriptions add a yearly plan (Photo vault), a trial (Language course), a pause (Music streaming), an end date (Mobile plan), and a skipped Internet charge on 2 Dec. The cost page footer names these cases only when the plan holds all of them (`scLifecycleShown`); the default footer no longer claims them. The default totals stay (€787.44). |

Observed in headless Chrome (440 pt frame, light, L, EN): the Transactions summary
with ≈ on Expense and Difference, the renamed payees, and the record detail that
leads with −₾150.71. Unrun checks: dark appearance, xxL, the Russian layout of the
two-line converted rows, and VoiceOver reading of the converted hero label.


## Confirmed UI coverage audit repairs (2026-10-12)

### A01: current wage-equivalent basis

The Laptop card, insight detail, hours bar, spoken label, and sentence use the current salary record and the fixture's 160 paid hours. EUR 1600.00 against corrected EUR 6400.00 shows 40 hours and 0.25 of pay (25 percent). EUR 3000.00 shows 85.33 hours, with localized decimals. Missing or nonpositive net pay leaves the equivalent unavailable; hidden mode conceals its figures and bar. The purchase cost and paid hours are synthetic fixture inputs, not a native job/pay model.

Public regression: edit the salary through the existing record form, then open the insight. `WageEquivalentTests` also covers invalid/missing basis, fractional RU presentation, and hiding. Native F-144 validation still needs job/hour selection, currency/basis compatibility, refunds, source correction, and VoiceOver on real SwiftUI views. No native integration is performed.

### A02: transactional profile replacement

Replace the key opens a sheet-local input draft. The active profile and selected route remain until valid confirmation; closing or rejecting the draft changes neither. Only a synthetic masked suffix is retained in this HTML session. `st-ai-key-replace` replaces the misleading clear action name at all call sites. Hidden mode masks the suffix; full input is never retained after confirmation.

Public regressions drive create, replace, cancel, reject, confirm, and hidden projection. The preview's prefix rule remains synthetic; no provider or Keychain is contacted. Native F-190 needs bounded validation, secure credentials, replacement failure/cancellation, and a distinct removal contract before implementation.


### A03: current fields, original amounts, and historical search

Search reads current notes, tags, payee/merchant, category names, and subcategory labels. Numeric queries support known currency codes or symbols and each currency's precision. Original amounts and both transfer legs are searchable; principal remains excluded from actual income/expense totals. The Amount filter is explicitly in EUR and matches EUR transfer legs; it does not invent a conversion for a non-EUR leg. Hidden mode disables amount lookup and excludes numeric recents.

Date and day filters select retained current-space records before text matching. Ordinary month/cutoff behavior remains; future records still use the future state. Historical result summaries show the requested date range, and the result line shows the selected month or range. Other-space data does not enter the search source. Fresh/shared record-detail and correction flows remain the separate deferred gap from the audit.

Public regressions drive search and filter actions, verify original USD and transfer amounts, unchanged actual totals, saved note/tag/payee/category matches, and retained August history. Native F-013 still needs a durable current-space index, all supported currency boundaries, protected/system search, and real focus/context retention. HTML storage remains session-only.

### A04: displayed Capital hit regions

History hit radii account for the displayed SVG width, so each point has a 44-point region at compact, large-phone, and iPad widths. Range segments have a minimum width of 44 points; their existing vertical hit expansion remains. Browser regressions measure both dimensions at normal EN and larger RU text, and verify that each point center resolves to its own snapshot. The existing exact snapshot list remains available when the chart is dense.

Native acceptance still needs touch scrubbing, keyboard and VoiceOver selection, target spacing, window resize, and the list alternative. Browser geometry and script events do not prove those platform interactions.


### Observed repair validation

`test_mockup_confirmed_defects` passes 12 cases, including current-space source isolation and KWD/JPY precision. The shared/fresh search chrome remains unavailable; that source-isolation check does not prove a positive shared search journey. Browser captures under `.local-output/confirmed-*` show settled wage card/detail, profile draft/cancel, historical note search, and Capital in compact EN/light/normal and landscape iPad RU/dark/larger text. Source freshness was checked after full reload. Captures of closing animation ghosts were replaced; settled historical/Capital states contain no dialog or ghost.

The repository gate passed after its machine-wide build slot became available: 1918 Python tests, Swift package tests, project/skill/privacy/lint/security checks, and production coverage 93.13 percent (floor 93.08 percent). Native UI, VoiceOver, provider validation, and durable storage checks remain unrun and out of scope.


## Current-space record journeys (2026-10-12)

Sources: DESIGN.md sections 2, 4, 6, 7 and 10; F-003, F-013, F-017, F-070,
F-071 and F-093; the current-space record requirement in
`openspec/changes/complete-space-record-journeys`.

Fresh Personal and the Persisted spaces review scenario use the common record
and transfer row controllers. Stable IDs resolve only in the active space and
review mode. Each row opens detail, Edit, its row menu and supported swipe
actions. Select and batch controls operate on the current-space list. A space
switch ends selection. Entering Select from the iPad list toolbar clears its
open detail so Select remains active. Transfer principal does not count as selected spending.

The first EUR 60.00 expense from EUR 1000.00 leaves EUR 940.00. An Edit preview
shows the current-space account and actual effects. EUR 65.00 replaces the
payment effect once and leaves EUR 935.00. Failure or loss of write access keeps
the draft for retry. Duplicate is an unsaved draft. Custom category names and
marks survive detail, in-place correction and batch review. The existing payee
rule review changes only the current-space matching records in one write.

Atomic batch failure keeps selection and changes no record. Current-space
Trash lists only that space, counts grouped transfers once and supports restore.
Batch undo and single restore recheck write access and storage failure. A missing
shared membership grants no write access. Foreign record, transfer and split
routes do not expose or change another space. A stale Split undo command also
checks its target space at confirmation.

Attachments can be opened, replaced and removed through the current detail.
Location can be typed or explicitly selected; saved-place suggestions are scoped
to the active space. The device-position sample is copied into the target space
only when selected and saved. Failure adds no place. These metadata changes do
not move money. A Viewer can read retained attachment and location evidence and
cannot edit it. Denied permission and unavailable files use the existing review
states; no real permission or file service is called.

The existing expense Split supports EUR 35.00 plus EUR 25.00 from EUR 60.00.
The account stays at EUR 940.00, classifications total EUR 60.00, and source
evidence remains linked to the first part. Failed confirmation changes nothing.
Undo previews the current-space classification changes and restores the source
once. Income and refund splits remain outside the supported Split contract.

Hidden mode retains the existing protected-value behavior. At regular iPad
widths the current-space list and detail share the two-pane workspace. EN/RU
and larger text use the same controls. Writes are synthetic, in-memory and reset
on reload. Native F-003/F-013/F-017/F-093 acceptance, durable storage, real files,
permissions, sharing transport and remote authority enforcement remain open.

Regression commands, browser observations and material gaps are recorded in
[change evidence](../../../openspec/changes/complete-space-record-journeys/evidence.md).


## Budget workflows (2026-10-13)

Design read: Planning for configuring periods and allocating received cash;
mode Preserve; main question how much budget capacity or funded money remains.
Sources: DESIGN.md sections 2, 4, 5, 6 and 10; F-030, F-032, F-100, F-101,
F-102; the canonical planning-models budget/funding requirements and
`BudgetEngineState.swift`. The original P1 monthly-only limitation is closed by
this section. Native implementation remains excluded.

### Cycles and limits

The editor supports daily, weekly, biweekly, monthly, yearly and custom inclusive
financial-day periods, repeating or one-cycle. Monthly and yearly boundaries
clamp to the last valid day, then return to the original anchor day. Periods do
not overlap. Custom month starts affect budgets; reports retain calendar months.
The prototype cutoff remains 24 September 2026; it uses date-only UTC arithmetic,
not a live clock. The budget reporting fixture remains EUR.

Period navigation and paged history use the accepted cycle. Invalid dates retain
the previous budget. Limit periods support none, positive-only and signed outgoing
rollover with an optional positive cap. The basis shows stated allocation,
incoming carry, confirmed limit changes, spending and remaining. Carry from an
unfinished period is provisional. Terms changed in a historical period apply to
that period and later; earlier terms stay. Closed snapshots retain spending while
actual corrections recalculate live spending, divergence and subsequent carry.
Cycle replacement retains previous closed evidence in configuration history.

Expense-limit Cover has one source picker with no preselection and an amount.
The review shows both capacities and unchanged total. Confirmation changes only
the selected period's quota, not cash, spending or received funding. Failure keeps
input for retry. A later correction or empty period does not erase a confirmed
quota change from rollover replay. The default September composition and its existing chart remain.
Custom limit periods use a daily step chart and the existing synthetic evenly
spread illustration. Cash mode has an actual-spending chart and capacity rule;
it has no invented even-pace policy.

### Cash and targets

Cash-assignment mode has no period limit or rollover. Envelope input is a desired
amount; it is not received money. Capacity comes from accepted dated allocations;
Remaining is their outstanding funding, as in the Core calculation. Funding uses
are capped by their accepted assignment. Linked returns restore covered uses and remove the returned unfunded cost.
Restored card claims leave the repayment reserve; outstanding covered card
purchases retain that reserve. The shared current-space refund lookup supplies
purchase links, totals and detail for fresh/shared records. New allocation does
not post a cash movement. Review uses the same spending coverage as confirmation;
funding an earlier cash payment does not invent another outstanding hold.

The unassigned pool nets signed eligible bank/cash/savings units, then clamps
available backing at zero. Source details show included and excluded accounts,
deficit, unknown rates, expected income, goal/plan reservations and all dated
budget assignments. Credit, asset value and unreceived pay do not create backing.
Current and future budget holds share the same pool. Existing goal-sourced plan
holds stay within the goal reservation; pooled plan holds reduce the unassigned
pool separately. These remain synthetic source snapshots, not a native storage
or provider proof.

Targets support refill, fixed, recurring and amount-by-date rules; contribution
amount is separate from a known target balance. Priority orders higher first,
then explicit envelope order, then stable identity. Budget inclusion rank orders
lower first; an actual selects the first matching rule and is counted once.
Native categories and typed categories use the same editor. Minimum and protected
reserves remain explicit. Local selected-category proposals support partial or
all-or-nothing funding. Preview alone changes nothing; confirmation writes only
the selected amounts in one command. A recurring/by-date slot retains its
request and cannot be paid twice by retry or repeated review.

Assignments retain their period. A target's earlier held funds can reduce its
refill request; they do not silently become the current period's capacity. Moving
money between those periods requires separate review. Future shortfalls and
backing shortages are distinct from desired targets and from cash/card payments
without accepted funding.

### Moves and recovery

An envelope opens its funding detail. Move and Release live there; Cover is the
resolving action for an unfunded payment. A move names the source and destination
periods, before/after values, unchanged cash/spending and any new future target
shortfall. A protected source requires an explicit alert confirmation. A minimum
reserve cannot be breached. During backing shortage, new allocation/reassignment
is refused; a valid release can reduce the shortage without clearing it fully.

Configuration and funding confirmation recheck active space, current write role
and captured generation. Failure retains input; changed generation requires
refresh review. Operation IDs retain one result on retry. Foreign confirmation
renders a neutral access message and changes no funds. Removing a budget releases
its own assignments and retains operation/configuration evidence. Protected
removal requires release confirmation. Undo checks current backing and refuses
to replace a newer configuration or restore unfunded reservations.

### Presentation and acceptance

The budget lead keeps one Remaining hero, compact basis figures and its chart.
Plain envelope rows open the appropriate actions. Pool/proposal controls belong
to a separate Funding section. Grouped Form/TextField/Picker/DatePicker/Toggle,
List/Menu, sheet and confirmationDialog/alert are native candidates. iPad uses
the existing workspace and centred sheets. Larger text wraps; hidden mode masks
values, signs, status comparisons and chart marks. EN/RU preserve typed names.

Public regression and browser results, including focus and hit-region checks, are
in [change evidence](../../../openspec/changes/complete-budget-workflows/evidence.md).
Escape cancels the discard alert and keeps the edited amount.
HTML writes reset on reload. Real Liquid Glass, VoiceOver speech, keyboard insets,
durable atomic storage, CloudKit authority, notifications and provider execution
are unverified. Native TDD starts with the accepted cycle/rollover and cash
funding read adapters, then the corresponding editor/review actions. JavaScript
minor-unit examples do not accept the native exact financial implementation.


## Capital and life workflows (2026-10-13)

Design read: complete the named capital and life-tool journeys; mode Preserve.
Use existing grouped Form/TextField/Picker/DatePicker, List, Menu, sheet and alert
candidates. One current-space command captures a generation, previews effects,
then writes through the session boundary. Native execution remains excluded.

### Goals

Source F-040 and the shared funding contracts. Planning More/Add > Life tools >
Goals owns create/edit, target currency/date, starting funds, image metadata,
linked EUR-unit savings account, protected/minimum reserves, contributions,
withdrawals and history. Pooled contributions reserve received backing without
spending; linked contributions move two account units atomically. Recurrence is
an unpaid suggestion until reviewed; its slot can be accepted once. Reversal
retains its reason and undoes its own records. Linked plan holds constrain release
and share the same purpose; goals do not add wealth. Unknown conversion blocks
dependent commands. Browser/native evidence is recorded in the change below.

[Observed evidence](../../../openspec/changes/complete-capital-life-workflows/evidence.md)
separates synthetic events and browser renders from native, durable and remote
acceptance. Native first TDD slice: received goal contribution and failed linked
transfer through the funding/ledger read and command adapters.

### Debts

Source F-044/F-104 and capital-life-models. Debt creation and dated terms are
noncash. Settlement separates principal, interest, fees and overpayment credit;
excess requires confirmation. Waiver needs a reason. History supports reversal
of its linked actuals. Payoff preserves all active debt minimums before applying
snowball, avalanche or the entered numeric priority. Dated payment pauses preserve
accrual and skip payments. Its retained schedule and story stay
separate from actual repayment and show changed source inputs. No lender terms
or payment execution is inferred.

### Investments and valuation

Source F-041/F-042/F-043/F-106 and canonical lot/valuation contracts. Investments
own exact quantity precision, optional unknown opening basis, buy/sell cash
links, fees, FIFO/average/selected-lot basis, stock splits, quantity corrections
and distributions. A reversal preserves its reason and linked records. Manual
quotes retain price/currency/date/source, explicit selection, freshness and
history. The seeded position uses the same optional price and name as the
selected review fixture, including missing price and long names. Ownership, inclusion, allocation targets and economic identities are
separate from cash. Portfolio review compares current and target weights and
shows adjustment estimates only when prices are known, the total is positive,
and targets total 100 percent. Noncash assets/liabilities and growth assumptions have their
own editor; snapshots retain inputs and show source changes. There is no trade
execution, automatic rebalance or guaranteed return.

### Jobs and shifts

Source F-054 and exact work-pay requirements. A job has ordered, dated hourly,
fixed or piece terms and user deductions. UTC shifts retain unpaid breaks,
overtime, pieces/periods and correction history; overlap is refused. Estimates
are separate from independently confirmed income receipts. Purchase hours retain
a chosen pay basis; fixed/piece conversion requires stated reference hours. No
employment-law or automatic payroll calculation is implied.

### Business

Source F-055. Contexts and client roles own explicit source allocations, confirmed
income/expense entry, unpaid requests, period summaries and user tax labels.
Claims across businesses cannot exceed one actual. Refunds, invalid source links,
unknown classification/rates and ineffective tax periods remain visible.
Client editing preserves allocation references. Excluded allocations stay in
cash flow and stay outside the user tax base. A local
CSV uses source/client rows and escapes formula-leading text; no filing or client
message is sent. Shared scope uses the same active-key and role checks.

### Shopping

Source F-056. Lists have quantity/unit/optional price, line discount, user tax,
category and basket state. Check and edit change estimates only. Checkout takes
an explicit actual amount/account, retains the original estimate and links one
expense. Failure/retry and reversal preserve that boundary. Missing prices stay
unknown; zero prices remain known. Activity unavailable has an in-app fallback;
no WidgetKit/ActivityKit permission or execution is accepted by this mockup.

### Habits and weekend windows

Source F-058. Nominal schedules, baseline currency, explicit avoided/consumed/unknown
results, pause intervals, older-history navigation and corrections drive an explainable streak and avoided
cost estimate. Explicit occurrence estimates retain their own basis; unspecified
estimates use the current rule. Weekend budgets read actuals by stated dates and
category. Nothing creates income or funding automatically; a linked goal opens
its own reviewed contribution. Activity unavailable preserves the in-app view.

### Owned items and warranties

Source F-059. Wishlist reuses purchase plans and preserves wanted, postponed,
removed and bought records. Bought requires a confirmed purchase; its original
proof/amount stays separate from later plan-price edits. Owned items retain image
and proof references, selected job/goal bases, stated terms, dates and reminder
requests. Missing terms/proof stay unresolved; last stated day has zero days left,
expired has none. These are informational dates, not legal coverage or a submitted
claim. Real file bytes, reminder permissions and notification delivery remain unrun.

### Review and native acceptance

All nine families use PAGES and the common generation/role/space command boundary.
A stale review needs refresh; a failed save keeps input; retries retain one result.
Managed principal/trade records are corrected through their source history.
Hidden views mask values, signs and derived figures. EN/RU keep typed names;
larger text stacks field values in the existing centred iPad sheet. Observed
source/browser checks and material gaps are in the linked evidence.

Native first slices: goal funding/transfer and debt principal/credit commands;
trade quantity/cost/cash reconciliation and dated valuation reads; work estimate
and actual receipt; business allocation/tax scope; one shopping checkout; nominal
habit correction; warranty date/actual proof read. Use Core unit checks first,
then native UI/e2e and reviewed snapshots for the affected adapters and screens.
There is no native UI, durable storage, remote authority, provider execution, real
file proof, system activity or notification acceptance in this artifact.

Observed final validation: all 32 capital/life regressions and the gated repository
check passed (1992 Python tests, 2150 Swift package tests and 93.13 percent
production Swift line coverage). Strict OpenSpec and staged whitespace checks
passed. Browser evidence is limited to the sampled states in the change evidence.

## Complete plan workflows (2026-10-13)

Sources: F-200, F-205, F-206 and F-208; planning-models estimate, forecast,
completion, selected-variant, payment and funding contracts; DESIGN.md sections
3–7, 11 and 13. See
[workflow evidence](../../../openspec/changes/complete-plan-workflows/evidence.md)
and [regressions](../../../tools/tests/test_plan_workflows.py).

### Discovery

Plans keeps the existing five destinations and the All/Purchases/Expenses views.
Search matches names, notes and costs without searching money. Filters combine
plan type, status, target/payment date range, category, current book and archive
visibility. Books change through the existing space picker; a filter never reads
another space's plans. Filters and search are per-book view state. A filtered
empty view offers clearing and both creation paths. Summary figures cover the
matching active/on-hold intentions; draft, completed and cancelled costs do not
become new future expenses. Rows retain their status and original currency.

### Lifecycle, fulfilment and milestones

The detail opens one reviewed status command for draft, active, hold, completed
and cancelled. Cancellation and reopening in More use that same command; the
old unreviewed confirm/release handlers are removed. Hold/cancel/reopen retain
reasons and dates. Archive changes list visibility and preserves commitments.

Booking records dated evidence. Delivery or event completion records fulfilment
by component. Neither fact proves payment. Completion reads required current
components, settled or reasoned-waived stages, and done or reasoned-waived
required milestones. An actual correction can invalidate the current completion
read; the retained completion date stays historical and offers review/reopening.
Payments and refundable deposit exposure survive cancellation. A reviewed
release retains consumed allocation and releases only unused funding. Reopening
recreates no payment, deposit or allocation.

Milestones have a kind (saving/quote/payment/booking/event), date, order, required
flag, state, evidence and optional reasoned waiver. Removed milestones stay
inspectable. Reminder requests have in-app/disabled states. Hold/cancel pauses
requests; notification unavailability leaves milestones readable. There is no
native scheduler or notification-delivery acceptance.

Non-repeating stage identity stays with the stage when a deadline changes.
Current paid reads exclude future actuals; the forecast counts an accepted
future movement and remaining obligation separately. A paid 40 remains paid
after moving a 100 deadline; current cash is 960 and projected ending cash 900.
Fresh goal sources bind to the current funding editor and remain one purpose.

### Affordability and timing

A scenario retains its name, 1–24 month horizon, signed EUR floor, selected stage
and date, component price/priority or candidate variant, explicit receipt inputs,
current signed liquid cash, original currencies, captured rates and source basis.
Plan stages, bills/subscriptions and dated debt plans appear once. Undated or
unpriced receipts, debt commitments and rates qualify coverage. Inactive plans
qualify excluded uncommitted stages. Funding is not an extra receipt. Monthly
contribution needs use the compatible remaining purpose and dated slots.

The result shows a dated balance path, known minimum/end, floor shortfall,
contribution basis and coverage. It is not a guarantee of affordability. Starting
cash 100, another obligation 30 and purchase 90 reach -20 before receipt 50.
Moving the scenario payment after that receipt leaves 30. Saving a snapshot
changes no deadline or money. Rerun retains the original snapshot; changed
sources are marked. Applying selected date/target/price/priority or candidate
costs uses another current review and creates no payment or funding allocation.

### Option comparison

Candidate options support buy-now/later and repair/replace, target date,
1–120 month horizon, optional resale and provenance. Costs use whole quantities
1–99, original currency, unknown or known-zero price, one-time/monthly/yearly
frequency, optional/required scope, included-parent relation, source/expiry and
optional linked running obligation. A linked obligation does not create another
scheduled running payment on selection. Refundable exposure stays separate from
consumption. Comparison explicitly aligns differing horizons and uses one
reporting currency and included-cost scope.

Repair 100 plus monthly 10 over 12 months is 220; replacement 200 plus monthly 2
is 224. Net hourly 10 gives 22 and 22.4 hours. Monthly net pay, saving amount or
a selected dated job basis can supply another stated equivalent. Missing/zero
pay or missing job reference hours leaves that equivalent unavailable. Missing
price/rate/resale qualifies the affected comparison. The result retains the
basis, rate/currency/source/date, horizon and costs. Choosing an option revises
estimates and scheduled intentions after review, retains accepted payments and
makes no purchase. Manual comparison needs no AI route or provider.

### Recovery, presentation and native handoff

Commands capture source generation and reviewed input. Current role/key and
idempotent identity are checked at confirmation. Failure, conflict and dirty
cancel keep input; a late field event cannot change an approved review. State,
fact and filter sheets are privacy-safe and mask amounts; money-entry sheets
keep the existing reveal boundary. Typed option/cost names survive EN/RU.
Search uses a system-font native-style field with a 44 pt target and focus ring.
The scope caption sits inside the sheet body rather than the footer treatment.

Native candidates: NavigationStack/List/searchable, Form/Pickers/DatePicker,
sheets and confirmation controls, with NavigationSplitView on iPad. The existing
iOS 26 minimum and iOS 27 visual reference stay unchanged. First native TDD
boundaries are discovery scope, completion evidence, lifetime stage payment,
one funding identity, dated forecast, aligned comparison and reviewed command
acceptance. Follow with affected UI/e2e and reviewed snapshot checks.

Browser checks and exact commands are recorded in the linked evidence. These
are synthetic in-memory HTML journeys. Native UI, durable atomic storage,
VoiceOver, real keyboard insets/materials, sync authority, source services,
notification permissions/delivery and purchase execution remain unverified.

Observed final checks: all 21 new plan regressions and the gated repository
check passed (2015 Python tests, 2150 Swift package tests, production Swift
coverage 93.13 percent). Strict OpenSpec and staged whitespace checks passed.
Two unrelated browser timeouts passed in isolation; the final full run passed.

## Complete purchase-decision workflows (2026-10-13)

Sources: F-260–F-269, J-170–J-178, `docs/purchase-decisions/{screen,calculation-rules}.md`, DESIGN.md, the domain and data models, and [the bounded change](../../../openspec/changes/complete-purchase-decision-workflows/design.md). Preserve mode: existing native-style grouped rows, sheets, menus, and approved tokens. No new tab and no native UI change.

| Feature | Routes and state ownership |
| --- | --- |
| F-260 | Add > Plan ahead > Check a purchase; Plans empty state/menu; plan detail > Purchase decision. Transient item, exact price/currency, category, link/note, repeat and financing fields. Equal Buy now/Wait/Skip actions; no Wait below the first tier. Check and dismissal write no plan or actual. Budget, allowance, goals, earnings and similar-purchase rows show their basis and missing-input fix. |
| F-261 | Planning/Plans > Waiting > purchase. Start/extend wait, local start/end, retained tier and zone, optional 1–5 segmented desire ratings and reflection. The review clock is outside the app. A 240.00 wait on 22 Oct 19:30 ends 29 Oct 19:30 in Europe/Berlin. Ready stays ready until a decision. |
| F-262 | Decide now or Buy now > candidates > explicit match review; Add new opens the existing Expense form. A saved new expense has a separate match card on record detail. Matching creates one existing `OCC.links` plan-actual link and shows actual-minus-last-price variance. Skip has a labeled estimate; Move to goal opens the existing reviewed goal contribution. A failure changes no goal. Not spent and moved figures stay separate and a later bought link removes only the skip estimate. |
| F-263 | Record detail > Worth it? / Return by; Analytics > Purchase reviews. Linked actuals qualify at any price; selected categories use 50.00. Review date is financial date + 14 days. Return reminder is return-by minus two days at 09:00. An earlier return date is rejected. Refund uses the existing Refund form. Edits keep answers; refund marks the review refunded and removes its reminder; deletion excludes it from every pattern. |
| F-264 | Analytics or Purchase decisions > Purchase patterns. Category, payee, weekday, local time band and days after income groups link to records. Below five answers there is no rate. Small purchases show count and net total for the month with no savings projection. AI explanation remains unavailable; local grouping works without AI. |
| F-265 | Settings > This space > Spending commitments. Wait thresholds, weekly/monthly category caps, fixed 48-hour loosening, cancellation, immediate stricter edits, and the per-space Wait by price rules. Effective rules appear in checks; cap crossing names actual or forecast and links records. Rules never block entry. |
| F-266 | Planning > Spending challenges. Editable period, category/payee/tag scope and zero or stated allowance. Confirmed actuals and refunds determine spending. Over precedes Unknown, which precedes On track. Day states and source records are visible. Wallet/capture drafts remain unknown until review. No badge, check-in savings or celebration. |
| F-267 | Purchase decisions > Shortcuts and Wallet > Check a purchase · Shortcuts and Siri, plus App is opened setup guide. Missing fields stay missing. Rendering is read-only. Every choice opens a confirmation boundary; Cancel writes nothing. The user builds the automation. Locked/hidden snippets show generic text. |
| F-268 | Shortcuts and Wallet > Wallet tap feedback > Capture review. Synthetic event identity deduplicates repeated triggers. Declined remains an unconfirmed draft; rejection changes no total. Timeout creates no draft/feedback. Confirm opens the existing Expense review and posts only on Save. |
| F-269 | Check > Pay in parts > Save installment plan. User supplies count, first date, fees and interest; both costs require a value, including zero. Monthly and weekly dates retain the anchor; custom dates are explicit and ordered. Every schedule retains the final minor-unit remainder. Saving creates plan stages used by the existing forecast, with price counted once. Record payment uses principal settlement plus separate fee/interest expense and the same stage links; principal is not another expense. |

Session limits: stores are scoped to the current book and reload resets writes. The review clock controls decision timing; ledger account balances retain the existing 24 Sep fixture cutoff. Foreign combined lines need the existing dated conversion. Allowance uses received cash after assignments and the existing forecast's unpaid obligations; unavailable forecast input remains a gap. Pay/saving comparisons use explicitly entered source/date values. A stated return date is no proof of a legal return right. Product links are not fetched. No payment, bank provider, AI provider, Shortcuts automation or notification is executed.

Recovery and privacy: review snapshots detect changed source data; storage failure retains input; retry has one effect; all write actions recheck current-book roles. Leaving the space clears transient forms and the Shortcuts and Wallet previews. Hidden amounts cover forms, effects, figures, patterns, challenges, and snippets. Read-only spaces retain reading routes and expose no editor controls.

Native mapping: NavigationStack/NavigationSplitView for list/detail, Form/TextField/Picker/DatePicker for terms, segmented Picker for desire, native sheet and review controls, List for source records, Menu for commands, and native App Intent/notification/capture adapters only in their future authorized slices. Minimum iOS 26; platform runtime gates still require device-version evidence. First native TDD slice: public purchase-check boundary with envelope 50.00, price 90.00, and hourly net pay 18.00; assert Over by 40.00, 5 hours, missing-basis reasons and no write. Native unit/UI/e2e/snapshot, VoiceOver, durable relaunch and real system surfaces are unrun.

Observed template and browser evidence: [evidence.md](../../../openspec/changes/complete-purchase-decision-workflows/evidence.md). Source templates prove labels, dispatch, selection, exact fixture effects and failure recovery; they do not prove native behavior.

## Complete connection workflows (2026-10-13)

Sources: F-090–F-092, F-094–F-095, user-facing F-240–F-252; connector architecture/source contracts; integration and security/recovery contracts; DESIGN.md; [bounded design](../../../openspec/changes/complete-connection-workflows/design.md). Preserve mode. Native UI and live provider integrations remain deferred.

| Boundary | Routes, ownership and outcomes |
| --- | --- |
| Discovery | Settings > Connections > Add a connection. Filter exact region (GE/DE/US/RU), account type, dataset, authentication, availability and fees. The source page discloses read access, recipient, source states, available history, fee/unknown values and unsupported datasets. Backend-bound or unsupported coverage has file/manual alternatives. Source manifests and callbacks are synthetic review fixtures; no real institution eligibility is established. |
| Authorization/binding | Read authorization has separate prepared, returned, additional-verification, cancelled, denied, stale-contract and mismatched-callback states. Execution authority remains None. After accepted scope, select external identity, ledger account identity and start date. A new account requires a reviewed opening amount/date. Reported current and available balances stay distinct and never overwrite an existing ledger balance. |
| Backfill/review | Refresh stages normalized source ID/revision, amount, currency, date/state and coverage. Pending stays Not confirmed. Equal-value distinct IDs remain distinct; repeated accepted revisions have no extra effect. Explicit matching links an existing actual. Corrections preserve user labels by default, retain provenance and need review. Refunds use RefundLink; owned transfers/cash withdrawal/card repayment use the existing paired Transfer boundary with explicit destination. Malformed or unsupported source items block acceptance. Partial coverage retains evidence but does not advance the complete cursor/freshness. |
| Lifecycle/recovery | Connection detail exposes freshness, cursor, health, scoped access and retained history. Offline/outage/rate limit/expired access/schema/cancel/unknown/partial have recovery routes. Pause/resume, account unlink and disconnect invalidate the generation; local credentials are removed separately from remote revocation confirmed/unknown/unsupported/failed. Source retirement blocks new reads/acceptance and offers file recovery. Accepted history stays available. History deletion has a separate typed confirmation and uses Trash. Reconnect reuses connection and known source IDs, with explicit ledger account and cutover review. |
| Personal interface | Connections > Personal data API > scoped named grant, rights, expiry, limit and foreground request. The grant handle is shown once as a session reference, not a real token. Read records uses current-book pagination and opaque observed versions; a current reader may use an existing read grant. Expense/Income/Transfer/Refund creation, simple record updates, paired transfer correction and reviewed deletion reuse the existing boundaries. Owner-specific settlement/investment corrections use their owner commands. Replay returns the accepted result; reused identity with different values, stale version, expiry/revoke/role loss and limits change no record. Write rights affect only the ledger; they grant no bank authority. No internet endpoint or actual local transport is created. |
| Spreadsheet delivery | Connections > Spreadsheet destinations > separately authorize export > choose destination, period, category, fields and optional transaction/income/expense/chart sheets > review > deliver. The selected snapshot supplies exact rows and totals. Partial copies contain only delivered rows; retry extends one stable copy. Unknown results first check original identity and cannot offer blind retry. Revocation prevents new delivery and keeps external copies under separate access. Export neither publishes a link nor invites collaborators. Copies and provider outcomes are represented in the session, with no cloud account or external write. |

Data examples: the selected North spending history from 24 Sep proposes EUR 42.80 and pending EUR 20.00. Before review, the Pocket account stays 1000.00; acceptance gives 957.20. Correction to 45.00 gives 955.00 with one actual and the chosen label. A 20.00 refund is not income. A 30.00 owned transfer changes both accounts and creates no principal expense. A new connected account with the reviewed opening 950.00 ends at 907.20; the original Pocket remains 1000.00. Export of expenses 60.00 and 20.00 previews 80.00; partial/retry creates one copy with two rows and no ledger write.

Access/privacy: every review rechecks book, role, connection generation, source contract and source snapshot. Failed/stale saves retain input and prior effects. Amount hiding masks forms/responses/copies/charts. Loss of space access hides inaccessible stores. Source access, personal-interface delegation, spreadsheet access, AI consent and provider execution remain separate. No credentials, authorization codes or real payloads were used. Native Keychain, OAuth/PKCE, request-origin enforcement, durable cursors/replay, provider rights/fees, callbacks and receipt lookup remain unverified.

Components: native navigation/list/detail; Form, Picker, DatePicker and TextField; sheet review; Menu and alert for access changes; chart share strip plus table equivalent using existing roles. No new motion or artwork. Keep orchestration, source decoding/import, local interface and external delivery in separate native service boundaries; this avoids merging their authority. Native implementation costs additional services and tests, and the separation prevents unintended execution authority.

First native TDD slice: selected source account/range stages EUR 42.80 plus pending 20.00; assert no accepted cash effect until confirmation, then one 42.80 expense, unchanged pending, replay without duplication and failed/stale acceptance without cursor advancement. Native unit/UI/e2e/snapshot, VoiceOver, keyboard, durable recovery, providers and transport remain unrun. Observed template/render evidence is in [evidence.md](../../../openspec/changes/complete-connection-workflows/evidence.md).

## Complete provider action workflows (2026-10-13)

Sources: F-130–F-133; provider terms/result/evidence in service-models; domain/data/product and integration contracts; DESIGN.md. Preserve mode. [Design and scenarios](../../../openspec/changes/complete-provider-action-workflows/design.md). Native execution remains deferred.

| Flow | Reviewable behavior |
| --- | --- |
| Payment, transfer, exchange | Settings > Connections > Provider actions. Separate account/action/expiry execution grant; read-only source and personal ledger API rights are insufficient. Review recipient or owned destination, both exchange amounts, fee and quote expiry. Draft/review sends nothing. Prepared, handed-off, pending, confirmed, failed, cancelled and unknown results retain original identity and outcome history. Unknown/pending opens the original provider request or checks its receipt; only proved not-sent failure can retry that identity. Stale review, revoked authority, wrong identity/terms and failed storage change no money. |
| Financial reconciliation | Confirmed reference and source evidence enable a separate ledger review. Match a compatible existing actual or create through Expense/Transfer/Refund. Matching checks account, currency, date and both transfer amounts/fees. A source row with proved matching provider reference links the existing economic event. Expected payment/refund, a quote or provider reopening creates no paid record. |
| Provider autopayment | Create named fixed-date, bill-triggered or threshold-triggered mandate with payee, funding, amount cap, start/end/next dates. Edit/pause/resume/skip/revoke needs review and changes last confirmed state only after a receipt. Local reminder is independent. Execution has stable mandate/period identity, insufficient-funds and rejected-limit states, receipt recovery and one reviewed charge. |
| Card controls | Provider-owned card label, whole-card/merchant scope and currency limit; freeze/unfreeze, limit and block/unblock confirmation. Unknown freeze retains last confirmed state until lookup. Reusable/single-use choices show recurring, deposit, refund and unknown-wallet restrictions. No card number/security code is stored; a merchant block cannot cancel a service. |
| Dispute/refund | Actual charge detail > Dispute or refund handoff, or eligible charge in Provider actions. Inspect existing dispute/refunds, select transaction/note/receipt evidence, reason and recipient before sending. Submitted, needs-information, in-review, resolved, rejected and unknown histories. A separately confirmed partial refund needs receipt evidence and a second ledger review; its original purchase link and remaining amount survive replay. |

Synthetic examples: payment EUR 100.00 leaves Pocket 1000.00 until financial review, then 900.00 once. A 100.00 purchase followed by a confirmed 25.00 refund ends at 925.00, with one linked refund and 75.00 remaining. Unknown-confirmed receiver outcome stays Unknown in the app until original identity lookup. Mandate pause and card freeze remain Active while mutation outcome is unknown.

Components: native list/detail, Form/Picker/DatePicker, explicit review sheet, status history and alert. Existing amount, privacy and symbol roles; no new artwork or motion. Native implementation should keep read credentials, execution grants, immutable provider requests and ledger reconciliation in separate service boundaries. This costs separate adapters and tests and prevents a read grant from becoming payment authority.

Session-only receiver/grant/reference evidence is synthetic. Unrun: real eligibility/approval, OAuth/provider handoff, quote/recipient verification, mandate/card creation and limits, wallet capability, evidence delivery, receipt lookup, remote refund and durable replay. Native UI/unit/e2e/snapshot, VoiceOver and keyboard remain unrun. Evidence: [provider checks](../../../openspec/changes/complete-provider-action-workflows/evidence.md).

## Complete AI session workflows (2026-10-13)

Sources: F-160–F-167, F-180–F-188, F-190–F-195; AI architecture/provider plan, service-models and DESIGN.md. Preserve mode. [Design and scenarios](../../../openspec/changes/complete-ai-session-workflows/design.md). Native UI and actual inference remain deferred.

| Flow | Reviewable behavior |
| --- | --- |
| History and follow-up | Ask AI or Settings > AI analysis > Analysis runs now lists completed and terminal attempts. Inspect immutable result, scope/cutoff, conversation, model/profile/payer/recipient and usage. Save/dismiss, explicit export disclosure, local 30-day Trash and restore are routed. Source edits show Stale; access loss blocks disclosure. Same-scope follow-up retains the conversation and snapshot; changed scope/profile/model/source starts a fresh thread with renewed external review. New request stops old delivery; late/cancelled/inaccessible output cannot publish. |
| Model/profile | Model choice > bounded synthetic catalog > capability detail > Use this model. Catalog presence, account permission and required structured/read-only-tool/context capability are distinct. Unknown/stale/retired/changed alias blocks. Profile detail exposes account/workspace, payer, recipients, retention and validation. Edit/rotate validates before replacing; rejected replacement retains the prior profile. Local removal stops future requests and periodic work without claiming remote revocation/deletion. Secrets are not retained in the session profile or exports. |
| Eligibility and usage | Identity-only, missing registration/callback/region, revoked/unknown plan permission, expired/rejected/locked/offline profile, credit/key/rate/allowance and app-funded authorization/quota states. No paid fallback, credit purchase or automatic recipient/model change. Request review names profile/model/recipients/payer. Estimates, reported tokens, calculated cost, reported charge and unknown settlement remain distinct. Original request receipt lookup resolves uncertainty without another attempt. An unavailable later lookup retains previously reported charge evidence. Partial stream, model mismatch, permission, overload and retention failure cannot become a completed financial result. |
| Apple cloud | Profile > Conditional Apple cloud exposes unavailable entitlement/runtime states. Synthetic Ready enables explicit cloud choice; payload review still names Apple Private Cloud Compute before a send. Missing readiness, network, model capability or allowance blocks it. Local failure never chooses cloud automatically. This is a review fixture, not entitlement evidence. |
| Periodic review | New policy reviews cadence, fixed scope, route/profile/recipients/payer, period allowance, consent expiry and private/off notification. Edit/pause/resume/revoke and manual current-period generation; due/missed controls stay outside the app. Expired consent/profile/access/allowance blocks; missed periods coalesce into latest eligible review. Stable policy/period identity prevents duplicate reviews. Denied notifications retain the result in history and do not claim delivery. |

Data example: completed spending result retains EUR 1378.22 and Housing 752.50 from the existing evidence calculator. Editing Video from 12.99 to 112.99 marks the stored result stale; it does not rewrite the result or its evidence. A remote timeout retains Unknown charge until its original usage receipt is reported. No AI path writes a ledger record or grants provider authority.

Components: native pushed analysis page, list/detail and review sheets, Form/Picker/DatePicker, status/alert and source-evidence levels. Hidden mode masks question/financial result/cost and export snapshot. EN/RU copy uses existing translators. Keep immutable financial evidence, conversation transport, provider profile, consent and periodic policy in separate native boundaries; the additional adapters/tests prevent consent or explanation from becoming execution authority.

All catalogs, model responses, profile handles, usage receipts, eligibility and notification/due states are synthetic, in-memory session evidence, reset on reload. Native secure persistence/Keychain, model/token counting, provider prices/discovery/usage, ChatGPT registration/callback/limits, app-funded enforcement, Apple cloud entitlement, background execution, notification delivery and durable history remain unrun. Native unit/UI/e2e/snapshot, VoiceOver and keyboard remain unrun. Evidence: [AI checks](../../../openspec/changes/complete-ai-session-workflows/evidence.md).

## Complete statistical fact workflows (2026-10-13)

Sources: F-140–F-143, F-147–F-153; insights calculation/source contracts, service-models, product/domain/data decisions and DESIGN.md. Preserve mode. [Bounded design](../../../openspec/changes/complete-statistical-fact-workflows/design.md). No native UI or production statistical source activation.

Source routes: Analytics (including fresh/hidden books) > Personal facts > Statistical sources > exact metric contract > retrieve or import permitted release. Synthetic approval is fixed, not a production approval action. Queries have only source/series/geography/period/unit/release. Complete identity/unit/coverage validation and bounds precede atomic activation; incomplete/invalid/rate/cancelled/timeout/checksum/stale responses preserve allowed last-good data. Rights, release/publication/reference/retrieval/validation dates, source-specific cadence and retention stay distinct.

Private comparison routes: per-book reviewed income/consumption/wealth components, missing vs zero, explicit population/household rule, tax/year/currency/cohort, stock valuation/ownership and read-only ledger proposals. Incomplete or incompatible input cannot rank. Thresholds bracket without interpolation/tail extrapolation; weighted observations distinguish strict-below/ties/above. Population uses matching unit/year/geography/cohort and outward bounds. Source or topic failure leaves normal reports and manual tracking available.

Cost context routes: compatible basket index, PPP-purpose/benchmark and published mean context; source units and periods remain explicit. EUR 80 × 110 / 100 gives EUR 88, never an item-price claim or personal wage. The original amount and ledger remain unchanged.

Design read: statistical comparison and retained evidence for choosing compatible inputs and inspecting conclusions; mode Preserve. Initial audit: only a country preference and three local insights existed; missing positive routes were the primary meaning/flow defect. Sources and ordinary reports keep their established role.

Retained routes: Personal facts > current eligible feed or Retained facts. Filter/search by topic/state, favorite, hide/revisit, source/input correction, separate recalculation, 30-day Trash/restore/permanent deletion. A CPI snapshot at 88.00 keeps its original index 110 after revision to 121; recalculation creates 96.80 separately. Missing/revoked rights, withdrawn release, source expiry, book loss or lock blocks disclosure; an allowed old snapshot can remain historical with a stale notice.

Privacy routes: per-book topic and lower-value wording choices; explicit exact share preview with field omission, required attribution, target, comparison basis, date and qualification. Hidden mode excludes personal values/inputs even if those fields were selected. Current shared-book output needs write authority and explicit book selection. Generated session copies are separately inspectable/deletable; local fact deletion cannot recall an exported copy. Fact reminders default to generic; value previews require opt-in and current access/privacy. Notification denial keeps facts and never claims delivery. Public refresh policy is separate: fixed source cadence, missed/blocked/due status, coalesced eligible window and public-only query. It is a synthetic system-window review, not a working background scheduler.

Worked inputs: income 65000 lies in the 60–70% supported strict-below band; matching 10000 adults gives 6000–7000 (outward display 6000–7200 at quantum 400). Weighted 10,20,20,30 at 20 yields below 25%, ties 50%, above 25%. Assets 240000 minus liabilities 260000 give -20000. Source-approved household split of 130000 among two adults gives 65000; a child is not an adult. Harmonized world example uses 1000000–1100000 covered adults, not all-age world population.

Components: native navigation/list/detail, Form/TextField/Picker/DatePicker, review/evidence sheets, menus and deletion alerts. One primary rank/count readout, source-supported precision and a text/list equivalent. Search/pickers use 48-point minimum controls and the current Dynamic Type size; no new chart form, palette, motion or artwork. Native implementation should separate private comparison inputs, public licensed retrieval, immutable calculation/fact storage and outward disclosures. This costs distinct adapters/tests and prevents public queries or source revision from leaking/replacing private facts. Native four-layer checks, protected storage, real source rights/access/payload authentication, background refresh/notifications and VoiceOver/keyboard remain unrun. See [evidence](../../../openspec/changes/complete-statistical-fact-workflows/evidence.md).

## Automation workflows — 2026-10-13

Design read: Shortcuts and Siri for installing, inspecting and recovering a bounded finance workflow; mode Preserve for Settings, New for its pushed workspace. The screen answers which destination, policy and operation is approved, and what was actually observed. Before change, the entry ended in an unavailable explanation (taste A6 and missing positive/recovery meaning). Existing system tokens, native-style rows, toolbar/sheet navigation and review controls remain the visual system.

Sources: DESIGN.md §3 system surfaces and privacy; F-220–F-237; J-130–J-149; `docs/automation/action-contracts.md`; domain command/batch/date/trash rules; canonical service-models profile/invocation/checkpoint/outcome requirements; `complete-automation-workflows`. The latest user scope remains mockups only. No new native UI or production dependency is introduced.

| Feature | Route and states |
| --- | --- |
| F-220 | Install Record expense/income/transfer; select explicit current book, stable account/category IDs; exact typed amount/currency/date; real ledger validator; invalid precision/currency/date and no inferred destination. |
| F-221 | Find finance records; bounded record/account/category/plan/goal/budget/service/due queries, original-currency signed totals, filters and empty/truncated coverage; no query write. |
| F-222 | Explicit scoped entity picker and current resolver; missing/replaced/archived entity fails, with no name substitution; hidden/protected output is withheld. |
| F-223 | Selected capture JSON rows carry distinct source row IDs; manual batch is atomic, selected import subset is atomic and retains unresolved rows; same app operation replays its result, distinct identical purchases stay separate. |
| F-224 | Guided action graph, source/trigger/processing/recipient/zone and recording policy review; no-write synthetic validator; local active/paused/archive/Trash/restore state, user-reported system setup, observed invocation health. |
| F-225 | Message/email source setup, supplied row/classification review; balance is no expense, invoice is an unpaid draft; ambiguous/model input uses review. No inbox or bank feed is read. |
| F-226 | Selected text/image/screenshot trigger setup and editable supplied capture rows; non-financial content is ignored; existing capture owner remains the manual alternative. No OCR, screenshot trigger or source-app identification is claimed. |
| F-227 | Opaque checkpoint reference; reset retains app-owned command receipts. Templates omit personal names, books, accounts, private input, checkpoint and credentials. |
| F-228 | Import is inactive and unbound; explicit local rebind and new test precede activation; overlapping current profiles are candidates, with user steps to disable system triggers. |
| F-229 | User-selected opaque shortcut name, separate launcher request/completion unknown, conditional iOS 27 review state and app-owned quick entry alternative. No shortcut graph inspection or real launch. |
| F-230 | Review controls for foreground/background, authentication, protected data and approved execution target; reviewed writes defer to foreground, deterministic unattended writes need active reviewed policy; unlock denial and access change produce no private output or write. |
| F-231 | Cancel before commit, failed save/input retention, unknown response/original receipt resolution, replay, version-checked local inverse to Trash; later edits block undo. No outside payment is reversed. |
| F-232 | Repeated result rendering has no ledger effect. Confirmation rechecks payload, profile, entity, access and source revisions; hidden review masks amounts. |
| F-233 | Intelligent workflow processing/recipient selection, separate model disclosure and supplied generated draft review; Prepare AI review enters the existing AI owner. App-local rules do not approve an external model or its transcript. |
| F-234 | Time/NFC/location/app/keyboard templates carry captured zone and manual equivalent; unobserved schedule and coalesced foreground review are distinct from execution. Context creates no payment. |
| F-235 | New/find/edit plan, category/goal/plan funding, contributions, due/payment matching and purchase check enter existing owner commands. Navigation does not pay, reserve cash or create an expense. |
| F-236 | Report text/CSV or retained statistical fact; explicit book/period/fields, original-currency basis, coverage/provenance and exact disclosure preview; output creation and recipient delivery identities differ. Unknown delivery resolves before retry; consumption/cancel/expiry clears temporary content, external copies remain. |
| F-237 | Reviewed named Run/Edit URL, encoded components, no-input default and separate bounded text disclosure; pending route/request/state validation; success is unverified workflow output, cancellation/error/missing/unknown stay recoverable. Returned text cannot choose accounts or assert a ledger save. |

All stores, receipts, system execution states, output files and external copies are synthetic in-memory examples and reset on reload. The installed shortcut graph is opaque; the app-defined template graph and user-reported configuration are separate. The book is selected through the existing space switch before installation; the binding picker confirms that current book. Shortcuts storage is not the financial store. Personal API/source permission and provider execution authority remain separate from automation consent.

Independent financial examples: fresh EUR 1,000.00 minus reviewed EUR 8.00 = EUR 992.00 once, including replay/unknown resolution. Two distinct operations give EUR 984.00. Adding EUR 10.00 income then transferring EUR 100.00 with EUR 2.00 fee gives source EUR 908.00 and destination EUR 100.00. A reviewed plan alone leaves EUR 1,000.00. Invoice/balance information is not payment evidence. Cancellation, invalid input and denied unlock leave the initial ledger unchanged.

Native mapping: NavigationStack/List/Form, explicit scoped entity Pickers, TextField/DatePicker, review sheet and independent Button command, AppIntent typed result, protected app-owned invocation/review/receipt adapter, genuine inverse command and protected temporary export owner. Minimum application OS stays iOS 26; conditional launcher/system modes need selected SDK and real-device eligibility checks before native implementation.

Native TDD first slice: install an explicit foreground reviewed expense profile, invoke with EUR 8.00 on the synthetic EUR 1,000.00 account, render/revisit the review without writes, confirm one matching command, then replay with the same operation and assert one expense and EUR 992.00. Follow with stale profile/access/entity, denied protected data, before/after-commit cancellation, atomic selection and output disclosure tests. Native persistence, Shortcuts installation/runtime/background execution, actual callbacks/delivery, VoiceOver speech, process eligibility and system removal of copies are unrun.

Browser renders and final validation are recorded in the change evidence. Mobbin and 60fps reference tools are unavailable in this session; the existing approved row/form structure and repository native component mapping guide the design. Taste A–C review checks meaningful controls, one title, neutral content, localized recovery and scrollable large-text forms. Browser geometry evidence does not establish native accessibility or system execution.

Observed validation: 33 focused automation regressions, 10 handler hygiene checks, strict OpenSpec validation and the complete repository gate passed. The gate ran 2,166 Python tests and 2,150 Swift tests with 93.13% production coverage. Browser checks covered EN/RU, light/dark, phone/iPad, large text, hidden/protected review, unknown URL return and independent report delivery recovery; see the change evidence for exact screenshots and simulation limits.

## Recovery and entitlement workflows — 2026-10-13

Design read: recovery and purchase access for understanding what is locally saved, remotely acknowledged, restorable or permitted; mode Preserve for Settings, New for its recovery workspace. The prior restore created an empty space and reported success, backup was a flag, and cloud/provider/purchase outcomes lacked commands. Meaning and actionable recovery were the primary taste findings. The approved native-style rows, sheets, toolbar navigation and tokens remain the layout system.

Sources: DESIGN.md §§3, 11, 12; F-072–F-075, F-088, F-115; J-012, J-043, J-045, J-053; storage-and-sync and security-and-recovery; domain/data/product decisions; service-models archive-family, transfer-state and restore-selection contracts; `complete-recovery-entitlement-workflows`. Only HTML behavior is authorized. No native UI, production dependency, schema migration or compatibility path is introduced.

| Feature | Route and reviewable outcomes |
| --- | --- |
| F-072 | Entry save, plus review-only Local storage Full: a failure keeps entered values, changes no balance and offers the existing Retry. Temporary financial edit calculations do not enqueue speculative uploads. |
| F-073 | Sync and backup > Delivery and recovery: local command queue, distinct upload/device acknowledgement, original identity lookup before unknown retry, storage full, background/Low Power deferral, unavailable account/protected data/key, stale access and competing revisions. Transfer/split groups and tombstones use one complete operation envelope. Repeated receipt cannot create another local financial effect. |
| F-074 | Backups > Create complete snapshot: selected authorized books, all ten current families, actual inventory, drafts/settings/attachments and explicit runtime exclusions; local snapshot and external delivery are separate. New private book is the default; replacement preserves current data in a recovery copy. Format/shape/key/coverage/attachment errors fail before mutation; interrupted commit rolls back, and an unknown committed restore resolves its original operation. Existing dated Settings fixtures use the same current-format executor. |
| F-075 | Data > Delete, or recovery > deletion scope: exact book/record/attachment/member/device/copy review; local removal does not establish cloud/provider/device deletion. Pending/failed/denied/unknown/confirmed receipts have original check/retry. Selected app-owned provider file requires separate DELETE review. Unsupported/retention is explicit; a read-only bank source is not deletion authority. Leave removes local participation, not source records of other members. |
| F-115 | User-owned file sync: named storage account/file, contents/recipient/key consequences, separate device authorization, upload and deduplicated validated device receipt. Missing/damaged/conflicting file, key loss, expired/revoked access and disconnect retain local data. Conflict selects a reviewed current file or restores the remote snapshot into a separate private book. No routine retry deletes a remote file. |
| F-088 | Settings > Purchases and access: clearly unapproved example subscription/prepaid/lifetime/support terms, price/currency/period/renewal/trial/covered capability and conditional Family Sharing. Pending/unknown/unverified/cancelled/failed purchase grants no new rights. Matching verification or Store-history restore changes the named capability only. Grace/expiry/refund/revocation preserve local read/entry/export and queues. Buyer, payer/quota owner and book role are independent; a Viewer may restore their own purchase without gaining book write rights. |

Snapshot families are ledger, planning, capital, life, access, settings, analysis, attachments, sourceEvidence and audit. Financial openings, records, transfer/split groups, budgets/history/assignments/goal funding, recurring/subscription links, capital/life records, historical access metadata, preferences/automation profiles, retained analysis/facts, attachment descriptors, drafts/source evidence and command history have scoped adapters. Restore remaps scoped identities and relations. User-entered names stay verbatim. Original members stay current during replacement; new copies are private. Person-wide preference application is explicit.

Excluded: credentials, device authorizations, replica/checkpoint/conflict state, active key grants/envelopes, feed checkpoints, provider profiles, publisher observations, active consent and verified purchase rights. A restored automation profile requires setup/test and activation. A restored statistical fact retains provenance, while its publisher cache must be retrieved again. Historical access metadata never authorizes a new device. Restore does not renew paid access or reconnect providers.

Files and attachment descriptors are synthetic in-memory payloads. The session checksum detects changed fixture content; it is not authentication or a cryptographic guarantee. No real encrypted archive, protected file, CloudKit namespace, provider copy, purchase transaction, receipt signature or family configuration is created. Automatic backup is opt-in and best effort; its policy does not prove an invocation. Complete native archives still need real bytes, protection, integrity, atomic persistence, authority and relaunch evidence. Unrelated retained exports and backup copies cannot be recalled through book deletion.

Independent examples: EUR 1,000.00 minus an offline EUR 8.00 expense = EUR 992.00 throughout full/deferred/unknown delivery and repeated receipt. Conflict replaces one EUR 10.00 expense by reviewed EUR 12.00, leaving EUR 988.00 and one record. A EUR 992.00 snapshot followed by EUR 3.00 later spending leaves source EUR 989.00; new-space restore has EUR 992.00 and one record. Replacement returns source EUR 992.00 and keeps the EUR 989.00 later state in its recovery book. Transfer EUR 100.00 without a fee gives EUR 900.00 / EUR 100.00 and one grouped delivery. Purchases, restored rights and cloud-only deletion create no financial ledger entry.

Native mapping: NavigationStack/List/Form, scoped entity Picker/Toggle, disclosure sheet, explicit Button/confirmationDialog, progress/outcome model, protected local command journal and replay boundary, encrypted archive/file owner, validated transfer envelope and current device/access grant, separate StoreKit verification and purchase restore adapter. Minimum OS remains iOS 26; actual file/storage/StoreKit availability requires the selected SDK and separately authorized runtime checks.

First native TDD slice: save EUR 8.00 offline against EUR 1,000.00, restart into the same durable store, deny cloud storage and background time, then acknowledge the original upload and one authorized device application. Assert one financial effect and EUR 992.00 at every step. Follow with complete snapshot/identity/link restore, late-data recovery copy, atomic failure and original unknown lookup, deletion acknowledgements and signed Store receipt/membership separation. Native UI, physical/device/cloud/provider actions, encryption, secure bytes, durable replay/relaunch, StoreKit and VoiceOver are unrun.

Browser and final gate results are recorded in change evidence. Mobbin and 60fps are unavailable in this session; the existing approved Settings and native component map guide the layout. The source of truth remains the product contract, not a successful fixture.

Observed verification: 25 focused recovery/purchase regressions, 10 handler hygiene tests, four affected legacy Settings tests, strict OpenSpec and the full repository gate passed. The gate ran 2,191 Python tests and 2,150 Swift tests, with 93.13% production coverage. Browser checks covered EN/RU, light/dark, phone/iPad, large text, restored content, cloud-full recovery, pending/verified rights, hidden price and protected review. See the change evidence for exact paths and unrun native/provider/security checks.
## Five-finding audit repair (2026-10-13)

Sources: DESIGN.md §2 and §3 (accepted hero sizes and avatar),
`docs/design/AGENTS.md` (app and review layers), and
`openspec/changes/archive/2026-10-13-fix-five-mockup-audit-findings/`.

- F2: the default AI-off page shows the unavailable provider and Choose a route.
  Prototype notices and route-off fixture examples stay in the review panel.
  Enabled routes retain suggested questions and their request-review path.
  The cloud route caption asks the person to review the selected data; the
  on-device privacy caption keeps its meaning. Both new phrases have complete
  EN/RU translations. A stale example action does nothing while the route is off.
- The existing Fixture answer and Recategorize example review controls still
  select their synthetic states. Their current scope and evidence checks remain
  covered; the affected tests now dispatch those review controls. No provider is
  called, no key is added, and no native or durable command is introduced.
- F4: the notes mark 48/34 pt heroes as accepted on 2026-10-07 and the leading
  space-avatar route as accepted on 2026-10-08. Monogram rendering details have a
  separate proposed row. Ink and other unresolved proposals keep their status.
- F5: Select-state synchronization runs before Records panel markup is returned.
  The panel no longer concatenates its undefined return value into visible text.
- Observed browser checks: the default AI-off page at the compact 375 pt profile
  in EN/RU, L/light and xxL/dark. Text and the Settings action fit, with no
  horizontal app overflow or default fixture-question controls. Explicit fixture
  selection, corrected decision dates, the separate monogram proposal, and the
  absence of undefined panel text were also observed. Screenshots and geometry
  files are in ignored `.local-output/mockup-fixes-2026-10-13/`.
- Regression boundary: generated app/review content and dispatched events in
  `tools/tests/test_mockup_audit_oct13.py`, plus the retained action, Settings,
  annotation, and AI-evidence tests. The change evidence records actual checks.
  First native TDD slice: opening Ask AI with analysis off exposes its Settings
  route and no fixture example controls. Native rendering, VoiceOver speech,
  provider access, and durable application remain unrun.

Validation: `./tools/check.sh` passed (2,020 Python tests, 2,150 Swift package
tests, 93.13 percent production line coverage). Strict OpenSpec validation and
`git diff --check` passed. Autoreview reported no actionable findings at its
default P0 scope. The fixture review controls retain their regression coverage.

## Device chrome audit (2026-10-13)

Sources: Apple iPhone 18 Pro Max technical specifications, the iOS 27.0 Simulator,
a native SwiftUI probe in the ignored `.local-output/ios27-chrome-probe/`, and
`openspec/changes/fix-mockup-device-chrome-ios27/`. The body (471 x 987 pt), the
screen (440 x 956 pt), and the 62 pt screen corners were correct and did not change.

- Camera Control: the frame now draws the flush strip on the right side at
  623.4 pt from the body top, 103.2 pt high, as the visual system lists it.
  Checked: `HardwareControlTests`. Unrun: a comparison with a device photo.
- Status bar: the time is SF 19 Semibold (was 17) centered at x = 90.5 with its
  baseline at 39.3. The signal (22.33 x 15), Wi-Fi (20.67 x 15.33), and battery
  (32.33 x 15) glyphs run from x = 302 to 394 with 8 pt gaps (were 19 x 12,
  17 x 12, and 27 x 13, ending at x = 402). Source: an iOS 27.0 Simulator
  screenshot of Settings. Checked: `StatusBarTests` in headless Chrome.
  The iPad status bar keeps its earlier values; iPadOS 27 is not measured.
- Scroll edge: the band behind the toolbar now ends hard at y = 116 with a
  0.33 pt hairline at 10 % ink (`--edge-line`), and it has no fade. It was a
  150 pt band with a soft alpha fade (the iOS 26 style). Source: the iOS 27.0
  native probe (a SwiftUI `List` under a large title, scrolled). The band keeps
  the page or lead color of the mockup. Checked: `ScrollEdgeTests` and a
  headless Chrome screenshot of the scrolled Overview.
  On iPad the band ends at the toolbar row (y = 86); iPadOS 27 is not measured.
- Glass: the light rim is 20 % black (was 10 %) and the light shadow is
  `0 4px 14px` at 5 % (was `0 8px 24px` at 8 %). The dark fill and rim already
  matched the probe (gray levels of 255: the bar is 32 on black and the rim about 90) and did not change.
  Source: the iOS 27.0 native probe and the Files tab bar. Checked: `GlassTests`.
- Tab selection: in dark appearance the selected tab lens is black 68 %
  (`--tab-lens`), darker than the bar, as in iOS 27 (gray level 10 on a 32 bar, of 255). It was a
  lighter fill. Light keeps the quiet `fill-2` lens. Checked: `GlassTests` and a
  dark headless Chrome screenshot next to the probe.
- Menu: the menu now covers its opener (its top is the opener top), with radius
  31, 42 pt rows, 10 pt vertical padding, the symbol leading in a 24 pt column
  in the label color, and no row separators. It was below the opener with
  radius 22, 48 pt rows, separators, and trailing grey symbols. The group band
  keeps its earlier color through `--menu-sep`. Source: the iOS 27.0 native probe
  (a toolbar `Menu`). Checked: `MenuAndSheetTests` and a screenshot of the open
  More menu next to the probe.
- Medium sheet: 8 pt inset with 38 pt top and 54 pt bottom corners (concentric
  with the 62 pt screen) over a 20 % backdrop. It was a 12 pt inset, radius 50,
  and a 32 % backdrop. The large sheet (y = 62, 38 pt corners) already matched.
  The iPad form sheets share the backdrop; iPadOS 27 is not measured.
- Review follow-up: a row context menu (`rec-row:`, `occ-row:`) opens below its
  row, or above it when there is no room, so it does not cover the row; the probe
  measured only a toolbar menu. Every menu stays below the safe-area top (62 pt;
  iPad 32 pt). The Places edge now ends at the toolbar bottom (116 pt, was 118).
  Every iPad profile, Split View too, keeps its earlier status bar; the Split View
  edge ends at its drawn toolbar (116 pt). Prominent buttons, map pins, and the
  place card keep their earlier shadow through `--lift-shadow`; only `.glass` uses
  the iOS 27 shadow. In dark appearance the `.glass` shadow shape also changed
  (`0 4px 14px` at 40 %); the probe did not measure a dark shadow.
- Open: the mockup toolbar buttons sit at y = 67 to 111 (centered in the 62 to 116
  row). The native probe puts 44 pt toolbar buttons at y = 62 to 106. This audit
  did not change the toolbar row.

## Liquid Glass review (2026-10-13)

Sources: the visual system reference (glass states, effects, native reference), the native
probe (`tools/native-chrome-probe.sh`, iOS 27.0 Simulator, iPhone 18 Pro Max), and
`openspec/changes/add-mockup-glass-review/`.

- Glass states: the shared key `glass` (`regular`, `clear`, `tinted`, `reduced`,
  `contrast`) and the Glass control in the review panel change only the glass tokens.
  `reduced` is Reduce Transparency (opaque, no blur). `contrast` is Increase Contrast for the
  glass only, from the probe; it does not show the text and control color changes. Clear
  and Tinted are estimates. Native: system glass follows the device settings; no app code
  selects a state.
- Press feedback: a pressed glass control scales to 0.96 and brightens; with Reduce Motion
  it only brightens. Native: the system button styles give this.
- Glass effects (`glassfx=on`, Glass effects in the review panel; default off): lensing at
  the tab bar and toolbar rims in Chromium (other browsers keep the blur), a rim highlight
  that follows the pointer (once per frame, on the glass elements), and a button menu that
  morphs from its glass capsule and back while its items fade. A row context menu keeps the
  scale motion. Reduce Motion returns the light to the top and keeps the plain menu motion.
  The Ink lead toolbar has its own rule for each glass state. The Ask AI box of the root keeps
  its own near-opaque sheet surface in every state.
- Checked: `test_mockup_glass_review.py` (states in light and dark, the address, the panel,
  the index, press rules, lensing and its fallback, the pointer light, the morph) and
  headless Chrome screenshots of every state and of the lensing over text. Unrun: Safari
  and Firefox rendering, real device glass, and VoiceOver.

## Tab bar audit (2026-10-13)

Sources: the iOS 27.0 native probe with the Veyrandi tab set (`tools/native-chrome-probe.sh`)
and `openspec/changes/fix-mockup-tab-bar-ios27/`.

- The bar is 62 pt high (was 66). The tabs follow their content with equal gaps of about
  29 pt (native centers 71.3, 153.5, 233.7, 299.8, 368.5; equal slots put Planning 12.7 pt
  off), and their 54 pt frames tile the bar, so every tab keeps a wide hit area.
- The selected lens is a capsule that fills the tab frame and reaches 4.7 pt from the bar
  edge at the two ends (Overview x 25 to 109.6, black 8 % in light), not the 77 x 65
  rounded rectangle of the tab button. The
  lens travel motion moves this capsule. A pressed tab shows the capsule at scale 1.08;
  Reduce Motion shows it without the scale.
- Unselected labels are SF 10 Medium; the selected label is SF 10 Semibold. Every tab uses
  the filled symbol variant, as native does (was: only the selected tab). Symbols are 23.5 pt
  (were 22), with the label about 7 pt below the symbol.
- Open: the Capital tab uses `building.classical.columns`, a 2026 symbol that needs iOS 27;
  the reference asks for a tab symbol that exists on iOS 26.0. Not changed here.
- All glass: a neutral fill (was slightly blue), hairline rims with a light top and darker
  sides (`--glass-side`), as on the native bar.
- Checked: `test_mockup_tab_bar.py` and a 3x screenshot next to the native bar. Native: the
  system `TabView` draws all of this; do not rebuild it. Unrun: the native press animation,
  which no screenshot captures.

## Color system rebuild (2026-10-13)

Sources: `openspec/changes/archive/2026-10-15-rebuild-color-system/` (design D1 to D10, task 8), `docs/design/color-tokens.json`, and DESIGN.md section 9.

- Tokens. `tools/color_tokens.py --write --target docs/design/mockups/root-screens.html` writes the region between the `color-tokens:begin css scope=".app" ink-lead=".app.ink:not(.dark){pal} .lead"` and `color-tokens:end css` markers: the system, status, and identity tokens per mode, the palette tokens per `[data-pal]`, the Increase Contrast values in `@media (prefers-contrast: more)`, and the dark values inside the Ink lead. The `color-tokens:begin js` region holds `COLOR_TOKENS`. Do not edit these regions by hand; `--check` reports drift.
- Hand tokens are component tokens only, in rules before the region (they share no property with it; the device chrome and tab bar tests read the glass tokens from the first `.app` rule), plus `.app.ink:not(.dark) .lead{--bg:var(--lead)}` after it: the glass emulation, edge lines, the tab lens, the menu separator, the lead surfaces (`--lead` `#F2F2F7`, `#1C1C1E`, Ink `#131315`), and the lead aliases (`--lead-ink:var(--label)`, `--lead-ink2`, `--lead-ink3`, `--lead-cap`, `--lead-fill`, `--lead-track`, `--lead-pos`, `--lead-warn`, `--lead-neg`, `--lead-mix`), which the Ink lead resolves again on its sheet.
- Palettes. `PALS`, `S.pal`, the review panel, and Settings > Appearance come from `COLOR_TOKENS`: Slate (default, marked Default), Sage, Stone, Graphite. An unknown or removed `pal` (for example `harbor`) selects Slate, and the address is rewritten to `pal=slate`. The review notes list the Slate palette as accepted on 2026-10-13.
- Removed: `--tint-text`, `--tint-lead` (now `--tint`; the Ink lead gets the dark tint from the generated rules), `--deep` (now `--cv-deep`), `--cv-ink`, every `color-mix(in srgb,var(--tint) 86%,#000)` darkening, the hand `--on-identity` overrides on stickers, strips, dice, and chips, the hand Ink lead category and status values, and the `.page` reset of the Ink lead.
- Literals replaced: the calendar disc glyph uses `--on-identity`; the calendar day number and count use `--label2` (was `.55` and `.5` alpha); the destructive swipe action text uses `--bg` on `--neg`, because white on the dark negative is about 2.2:1.
- Covers: the cover is `--cv-deep` with white text, the artwork is `--cv-pale`, and the sticker tile on the cover is `--cv-mid` with a white glyph and keyline. A context disc is `--cv-deep` with a white glyph.
- Non-color cues (D9): the Liabilities trend line draws earlier periods at 1.5 pt in the neutral and the current period at 2.5 pt in the tint with a 10 pt end dot; the net worth line keeps 2.5 pt and an end dot of radius 5 against 2 pt and radius 3; an entry-sheet text link (`.rec-link`) is underlined, except the one with a button shape; `.link` keeps its chevron.
- Kept literals: shadows (`rgba(0,0,0,...)`), the glass emulation tokens, the sticker and die keylines (`#FFF` in light), the calendar tile surfaces (`#E4E4E9`, `#2A2A2D`) and disc rim, the white cover text and the white glyph on a context disc, `--sheet` and `--sheet-cell`, merchant brand colors, the review chrome outside `.app`, and the `--review` color.
- Checked: `tools/tests/test_root_mockup_colors.py` (palette list and default, `pal=harbor` fallback and address, review panel, Settings list, Ink lead dark values per palette in Chrome, and the three D9 cues), the updated template tests, `token-matrix.py --gate` (0 failures), and `color_tokens.py --check` (exit 0).
- Rendered in headless Chrome with DevTools media emulation (2026-10-13): Overview in Slate and Graphite, light and dark; Overview at xxL; the Ink lead in normal and emulated `prefers-contrast: more`; Overview light and Graphite dark in `prefers-contrast: more`; Settings > Appearance in Slate light and Graphite dark; Capital net worth chart in Slate light, Graphite dark, the Ink lead, and Slate dark with `prefers-contrast: more`; the Overview tiles with the Liabilities trend line; the trip cover in Slate light, Graphite dark, and Stone with `prefers-contrast: more`; the entry sheet link in Slate dark; and Reduce Transparency glass. Observed: the tint controls, the current-period stroke and end dot, the underlined link, and white cover text on the deep color; in Graphite dark the tint and the neutral are close, and the stroke and dot carry the difference.
- Open: the toolbar Add button sits outside the lead element, so on the Ink lead it keeps the light tint; its fill against the near-black sheet is about 2.9:1 (about 1.7:1 in Increase Contrast). The Ink lead is a proposal; fix it with the Ink lead decision. Borderless text buttons in sheets (for example Cancel and Retake in action rows) keep the native borderless style with the tint as their color; a Button Shapes state is not emulated. Palette names in Russian Settings stay English (design open question).
- Unrun: Safari and Firefox rendering, the Differentiate Without Color state, VoiceOver, and native rendering.

## Application state: No transactions — 2026-10-13

Design read: the existing owner routes for state recovery; mode Preserve. Sources: DESIGN.md section 13, the application-wide audit matrix and `complete-application-state-matrix`.

Fresh/shared empty roots have Add or account setup; first save opens scoped detail and correction. The two cross-root regressions verify cancellation and EUR 1,000.00 minus corrected EUR 9.00 = EUR 991.00.

Native roots, durable first-save/relaunch and OS accessibility remain deferred. Session-only state is not a persistent ledger.

Existing behavior was already implemented; TDD production red is not applicable. `mise exec -- python3 -m unittest discover -s tools/tests -p test_matrix_no_transactions.py -v`: 2 tests passed. The initial broader Add assertion was corrected to the approved Capital Add account route; it was a test-scope error, not a behavior red.

## Application state: Unsupported/stale statistics — 2026-10-13

Design read: the existing owner routes for state recovery; mode Preserve. Sources: DESIGN.md section 13, the application-wide audit matrix and `complete-application-state-matrix`.

Profiles, source eligibility/rights/freshness, compatible results and retained facts now have positive routes. Cross-route regressions retain an EUR 88.00 historical fact after failed refresh and keep ordinary category reports and record detail usable.

Native retrieval, approved production series, real source rights and offline durable storage remain unrun; statistics never replace local financial data.

Existing statistical behavior was already implemented; production TDD red is not applicable. `mise exec -- python3 -m unittest discover -s tools/tests -p test_matrix_statistics.py -v`: 2 tests passed after correcting the test to select the Saved fact filter and the existing timed-out copy.

## Application state: Offline — 2026-10-13

Design read: the existing owner routes for state recovery; mode Preserve. Sources: DESIGN.md section 13, the application-wide audit matrix and `complete-application-state-matrix`.

Local expense and complete transfer operations queue separately; deferred delivery, original unknown lookup and duplicate device receipts preserve EUR 892.00 source and EUR 100.00 destination. Connector backfill/cursor replay and resume have existing regressions.

Real disk/cloud queues, cryptographic grants, native background delivery and relaunch acceptance remain deferred.

Existing behavior was already implemented; production TDD red is not applicable. `mise exec -- python3 -m unittest discover -s tools/tests -p test_matrix_offline.py -v`: 1 mixed-command integration test passed. Accepted expense and complete transfer group are verified separately; transfers are not stored as duplicate expense rows.

## Application state: Permission denied — 2026-10-13

Design read: the existing owner routes for state recovery; mode Preserve. Sources: DESIGN.md section 13, the application-wide audit matrix and `complete-application-state-matrix`.

Denied location keeps a manual alternative and its draft. A Viewer cannot save it; restored current write access permits the location correction with no second payment. Protected/background automation and capture alternatives retain existing regressions.

Native microphone/camera/location/file/service prompts, system execution and secure protected storage remain unrun.

Existing behavior was already implemented; production TDD red is not applicable. `mise exec -- python3 -m unittest discover -s tools/tests -p test_matrix_permissions.py -v`: 1 cross-permission/current-role test passed. EUR 992.00 remains unchanged throughout the location command.

## Application state: Shared access changed — 2026-10-13

Design read: the existing owner routes for state recovery; mode Preserve. Sources: DESIGN.md section 13, the application-wide audit matrix and `complete-application-state-matrix`.

Record, life, connector, automation and recovery commands recheck current scope/role/revisions. A queued shared expense is retained under Viewer access and the original delivery resumes only after current authority is restored, without a second payment.

Real transport enforcement, removed-member encrypted access, durable offline conflict and server authority remain native/security acceptance boundaries.

Existing behavior was already implemented; production TDD red is not applicable. `mise exec -- python3 -m unittest discover -s tools/tests -p test_matrix_access.py -v`: 1 queued shared-access integration test passed, with zero remote receipts while denied and one after current authority resumes.

## Application state: Save/apply failure — 2026-10-13

Design read: the existing owner routes for state recovery; mode Preserve. Sources: DESIGN.md section 13, the application-wide audit matrix and `complete-application-state-matrix`.

Entry/edit/import, life, provider, connector and backup owners expose preserved input and exact failed/partial/unknown results. A failed automation expense can be resumed from history after an unrelated accepted entry; replay saves each operation once.

Durable acceptance/relaunch, real cloud atomicity, live provider results and protected byte writes remain unrun.

Existing behavior was already implemented; production TDD red is not applicable. `mise exec -- python3 -m unittest discover -s tools/tests -p test_matrix_failure.py -v`: 1 cross-owner failure/resume test passed. Failed save leaves EUR 1,000.00; independent EUR 2.00 and resumed EUR 8.00 leave EUR 990.00, two records, one effect per operation.

## Application state: Hidden/locked — 2026-10-13

Design read: the existing owner routes for state recovery; mode Preserve. Sources: DESIGN.md section 13, the application-wide audit matrix and `complete-application-state-matrix`.

Hidden record/detail, attachment closure, map and accessible labels mask money in EN/RU; deliberate reveal restores the same record. The lock cover names no financial context and makes app controls inert. Names remain visible in amount-hidden mode where DESIGN.md permits them.

Browser DOM is bounded privacy evidence only. Native spoken values/focus, map/system surfaces, exports and app-switcher lifecycle still need native acceptance; no complete privacy acceptance claim.

Existing behavior was already implemented; production TDD red is not applicable. `mise exec -- python3 -m unittest discover -s tools/tests -p test_matrix_privacy.py -v`: 2 tests passed, including EN/RU variants. Reviewed against DESIGN.md sections 5 and 12: hiding values does not require hiding every record name. EUR 936.73 and the stored EUR 63.27 expense remain unchanged.

## Application state: Uncertain/duplicate capture — 2026-10-13

Design read: the existing owner routes for state recovery; mode Preserve. Sources: DESIGN.md section 13, the application-wide audit matrix and `complete-application-state-matrix`.

Transfer duplicates review the complete directional pair, currencies, principal, date and fee, with View original and explicit Keep both. Connected overlap waits for a match/separate decision; pending settlement and correction retain group identities. Source removal and Trash restore cover the complete pair.

Incoming source evidence without an owned sending account remains unaccepted with a manual transfer alternative. Real source adapters, durable evidence/protected workbook storage and native capture remain unrun.

Worker TDD observed missing duplicate warning, default source-overlap acceptance, lost correction destination, incorrect positive-source debit and half-pair tombstone; minimal fixes passed. Parent `mise exec -- python3 -m unittest discover -s tools/tests -p test_matrix_duplicate_capture.py -v`: 10 tests passed. Worker affected legacy suites: 66 transfer/connection tests and final 30 duplicate/connection tests passed. Browser EN L/light and RU xxL/dark show the review and save controls with zero dialog horizontal overflow; screenshot inspections are in `.local-output/state-matrix-renders/`. Palette unchanged; taste A–C review found no new composition/copy issue. Source fingerprint warnings never auto-merge distinct approved payments.

## Application state: Empty context — 2026-10-13

Design read: the existing owner routes for state recovery; mode Preserve. Sources: DESIGN.md section 13, the application-wide audit matrix and `complete-application-state-matrix`.

Nine life contexts have explicit empty lists and first creation routes. Empty spending challenges now name the absence. Filtered connector catalogues explain no supported match and provide filter reset, manual entry and bank-file import under current write access.

Native/durable context creation and real connector eligibility remain unrun; resetting filters or opening an alternative grants no source access.

Worker expected reds covered missing catalogue recovery/challenge copy and undersized unstyled recovery controls. Parent `mise exec -- python3 -m unittest discover -s tools/tests -p test_matrix_empty_context.py -v`: 6 tests passed. Worker legacy connector/purchase/life sweep: 69 tests passed. Browser EN L/light and RU xxL/dark have zero horizontal overflow, >=44pt normal filters and 52pt large filters/recovery rows; screenshot `.local-output/state-matrix-renders/matrix-empty-fixed-ru-xxL.png` inspected. Brokerage/Balances and recovery copy are translated. Taste A–C review found no new clipping/target/copy defect after the layout correction.

## Application state: Missing comparison inputs — 2026-10-13

Design read: the existing owner routes for state recovery; mode Preserve. Sources: DESIGN.md section 13, the application-wide audit matrix and `complete-application-state-matrix`.

Analytics work equivalents now use explicit dated current-book jobs, one/multiple net or gross earnings bases, reference hours or observed shifts, and fixture or accepted purchase cost with linked refunds. Missing hours/terms/FX/cost name the gap and open optional setup; corrections update card, detail, bar and accessible values.

Native calculations, durable comparison choices, live rates and spoken VoiceOver remain unrun. Work equivalents are estimates; the Personal salary example is an explicit fixture choice, not inferred pay.

Worker TDD observed missing basis routes, invalid-hours crash, incomplete dated-currency disclosure and dead observation field. Parent `mise exec -- python3 -m unittest discover -s tools/tests -p test_matrix_comparison.py -v`: 15 tests passed; 12 existing confirmed-defect tests also passed in the worker. Exact examples: EUR 200 / 10 hours gives EUR 20/hour and 80 hours for EUR 1,600; EUR 160 plus USD 160 at 0.92 gives EUR 307.20 for 16 paid hours. Snapshot restore remaps job/cost/override identities and restores no authority. Parent browser EN L/light and RU xxL/dark setup has zero horizontal overflow and >=52pt review controls; `.local-output/state-matrix-renders/matrix-comparison-ru-xxL.png` inspected. Observation start appears only for shifts; hidden setup conceals values. Mobbin/60fps are unavailable; existing approved form/list components guide Preserve mode. Taste A–C review found no remaining layout/copy defect.

## Application state: Cancelled task — 2026-10-13

Design read: the existing owner routes for state recovery; mode Preserve. Sources: DESIGN.md section 13, the application-wide audit matrix and `complete-application-state-matrix`.

Entry/AI/automation cancellation and transactional API key replacement are already represented. Connector Cancel/Close/Back now preserve scoped dirty input until explicit discard, invalidate late returns and retain external-access uncertainty. Import review and accepted chunks support discard/pause/resume through actual lock/book changes, with original identity and current-account/access checks.

Runtime notices and credentials do not restore authority. Native cancellation, real remote revocation/delivery, protected bytes and durable restart remain unrun. Discarding remaining rows never recalls accepted financial effects or unknown external delivery.

Worker public reds covered lost dirty connector/import input, half-retained paused review, actual lock loss, hidden owner cleanup, rollback/shape failures and new-store deletion leaks. Parent final runs: 23 cancellation tests, 16 comparison tests and 20 chart tests passed. Worker affected sweep passed 115 collected cases plus its separately added precommit-account case. Complete snapshots include pending import review and acceptance markers; restore remaps scoped identities and rolls back imports and comparison choices together. Local deletion clears only its book and retains other books/backups. Parent observed a blank required comparison date accepted into an unrestorable choice; `.local-output/state-matrix-comparison-date-red.log` records the expected red, and the current 16-test comparison run verifies retained draft instead. EN L/light and RU xxL/dark discard review has zero horizontal overflow and 54pt large-text actions; screenshot `.local-output/state-matrix-renders/matrix-cancel-ru-xxL.png` inspected. Native component mapping remains Form/List/sheet/confirmationDialog; first native TDD is partial10/remaining14 import, actual lock, restart and original receipt recovery. No composition/copy finding after scoped recovery review.

## Application state: Too little chart data — 2026-10-13

Design read: the existing owner routes for state recovery; mode Preserve. Sources: DESIGN.md section 13, the application-wide audit matrix and `complete-application-state-matrix`.

All current root report chart owners now have zero/one/partial event coverage: cash/day/flow/category/story, budget pace, Capital/Overview, subscription forecast/price and delivered spreadsheet charts. Sparse Capital keeps exact values and list/detail routes; missing intervals break lines/bands/deltas. Unknown forecast totals retain scheduled terms and known subtotals with direct rate recovery; known-zero refunded expense is not incomplete data.

Native chart rendering, VoiceOver, device layout, real source/rate delivery and durable history remain unrun. Browser evidence covers named representatives, not every device/setting combination or planned native chart.

Worker TDD observed omitted one-point history, bridged missing observations, fabricated Overview changes, false complete subscription totals, known-zero share wording and date-label collision. Parent `mise exec -- python3 -m unittest discover -s tools/tests -p test_matrix_sparse_charts.py -v`: 20 tests passed. Worker existing targeted42 and final Capital8 tests passed, plus handler hygiene10. Headless geometry covers EN L/RU xxL in All/3M, exact endpoint dates retained and no axis collisions. Parent partial RU xxL browser inspection confirms split segments, zero horizontal overflow, no NaN/Infinity and no axis overlap; `.local-output/state-matrix-renders/matrix-capital-fixed-ru-xxL.png` inspected. Native mapping is the existing Swift Charts/List boundary; first native slice is zero/one/two/missing-middle snapshots and original-currency forecast recovery. The worker handoff owner/case mapping is mirrored by named test classes; examples EUR 12 plus EUR 12 refund = zero net expense, EUR 120 known plus USD 240 at 0.92 = EUR 340.80 complete only after conversion. Full repository gate is pending below.

### Comparison input access and literal names — 2026-10-13

Viewer setup explains read-only access and offers the existing job list without creating a draft or write. The accepted-cost picker keeps user-entered names verbatim even when they match interface translation keys. The salary caption supplies hours and period as structured parts, so the shared no-break separator rule also holds in EN/RU. Public expected reds and green checks are recorded in `complete-application-state-matrix/evidence.md`; native permission and spoken output remain unrun.

### Combined state-matrix validation — 2026-10-13

All twelve state families have current mockup routes and dedicated `test_matrix_*` coverage. The five added Capital scenarios stay in the external review panel; resetting them restores the original fixture. The report's application-wide matrix records the current routes and remaining native/live boundaries.

Headless geometry checks use one temporary Chrome profile per launch. This keeps test browsers separate from each other and from the user's profile. Existing deadlines and assertions remain unchanged. The six previously timed-out checks passed with four parallel workers; final repository validation is recorded in `openspec/changes/complete-application-state-matrix/evidence.md`.

The full repository gate remains blocked by three headless-browser timeouts, with no assertion or import failures in its 2,383-test Python run. Strict specifications and security checks passed. The remaining exact stages passed separately, including 2,150 Swift tests and 93.13% production coverage. Task 13.1 remains open; this is not a claim of complete repository acceptance.

All three final timeout cases subsequently passed once in a direct three-worker run on unchanged source. This is recovery evidence, not a passing aggregate gate. The evidence file names the exact direct check and next aggregate command.

Native implementation remains deferred. Browser checks do not establish persistent restart, real provider execution or revocation, cryptographic access enforcement, protected-byte delivery, OS permissions, or spoken VoiceOver behavior. Implement those at their existing service and native view boundaries before claiming native acceptance.

## Design audit repair: Overview and Transactions (2026-10-14)

Sources: `plans/design-audit-2026-10-14.md`, the owner decisions of 2026-10-14, DESIGN.md sections 3, 4, 5, and 6, and `openspec/changes/archive/2026-10-15-fix-design-audit-overview-transactions/` (evidence per finding). Native implementation follows these rules; the mockup is a reference, not acceptance.

- **Estimates (decision 4).** Every estimated or converted figure carries "≈" bound to its amount with U+00A0, so the mark cannot stand alone on a line (OT-08). This covers the Overview hero, sentence, readout, tiles, the Cash flow detail, the Transactions summary and day totals, Planning and Capital sentences, and planned estimated amounts. The word "Estimate" stays once, in the Overview caption. The Cash flow detail that the sentence opens says why ("Includes amounts converted at the rate of each record"). DESIGN.md of 2026-10-07 keeps the conversion basis out of an Info button on this card, so no Info button was added. Sentences do not say "estimated".
- **Summary sentence (decision 5).** "…went to Housing: €752.50" in EN, and RU keeps its colon, both flush to the chip (the colon takes back the sticker padding). The Transactions summary leads with Difference; Income and Expense follow at caption size on one line (no 2 + 1 wrap).
- **Overview tiles (decision 2).** Week and Top spending read one week window, Net worth reads the month, and an empty period empties both week tiles together. The mockup has September only, so a past month shows no tile; a test guards the rule. Top spending names its category above the figure (OT-06); the Net worth tile names its part "Cash flow" (OT-05); the Upcoming header names the payment count (OT-04); the resting daily average is a body line.
- **Customize Overview (OT-02).** An ordered list: drag handle, name, and one row menu (Move up, Move down, Move to top, Move to bottom, Hide; only the moves that apply). Cancel and Done sit in the navigation bar. The prototype moves rows through the menu only. Native symbols: `arrow.up.to.line`, `arrow.down.to.line`, `eye.slash`.
- **Transactions.** The filtered state names its scope once (tokens plus one result line; Clear ends the token row). The day-total bar is removed (OT-09). Hidden mode labels the hero and says "Amounts are hidden" once; rows keep date and category · account (OT-15). Rows say how a record came in in spoken words: Typed, Dictated, From a bank alert, From a document.
- **Sheets.** The Daily records sheet is a ledger (OT-10). A selected day offers one Show operations command; a second tap on the selected column clears it, and Escape clears it for the keyboard (OT-24). Native needs a custom VoiceOver action "Clear selection". The Add chooser uses the medium detent, short pickers are not large, and template rows align with Repeat recent (OT-11, OT-12). A docked Save bar stacks above sticker marks (OT-13). The record detail drops the repeated Amount row and empty rows (OT-14). The Transfer form says a missing amount once (OT-18). The planned payment type does not wrap, and the amount comes before the amount type (OT-19). Rows without a lead mark have flush separators, and the filter token remove target is 44 pt wide (OT-20). Draft review pairs Select all with Select none (OT-22). A record with no payee and no category reads "Uncategorized" (OT-26).
- **Shared.** One 44 pt row in the shared menu component (OT-21, PC-24, AS-24). The native probe of 2026-10 measured 42 pt rows. Superseded on 2026-10-15: owner decision 10 draws the measured 42 pt (see "Owner decisions of 2026-10-15"). The iPhone keeps the Add label at the compact width and at the larger text size; it hides only after the large title has scrolled away at the compact width, and on iPad at xxL (iPad lane, IP-09) (OT-27). Lead chart viewBoxes use the content width of the iPhone profile (400 large, 335 compact), so chart labels keep their size. The RU category Health keeps «Здоровье»; the Workflow run status has its own key "Run status" (OT-01, AS-1).
- **Declined.** OT-16 (live search field with scope tokens): the toolbar magnifier is the scrolled-state path, the sheet flow carries about 60 tests, and the token syntax needs an owner decision. Not in this lane: prototype text (AS-5, OT-03), iPad layout, Planning, Capital, Analytics.
- **Unrun.** Native Simulator, VoiceOver, real Liquid Glass, and touch gestures. The render checks are single headless Chrome states (`.local-output/fix-ot/`, ignored).

## Design audit repair: Planning and Capital (2026-10-14)

Sources: `plans/design-audit-2026-10-14.md`, the owner decisions of 2026-10-14, DESIGN.md sections 4, 5, and 7, and `openspec/changes/archive/2026-10-15-fix-design-audit-planning-capital/` (evidence per finding, with the declined parts). Native implementation follows these rules; the mockup is a reference, not acceptance.

- **Subscription yearly figures (PC-03, PC-02).** One yearly basis everywhere: the next 12 months with the known price changes. The Planning block, the Active group of the list, the detail ("Next 12 months"), and the review use it and name it. The detail adds "At today's price" only when a price change makes the two differ. A whole-unit figure (the renewal calendar tiles) rounds once, half-even, and the spoken label keeps the exact amount.
- **Plan detail (PC-04, PC-09).** The requirements are a count ("7 open requirements") that opens a list. The hero of an estimated plan carries "≈" and the state word (Estimate, Quoted, or Range). The Estimate group is one cell (source, range, confidence). Shortage shows a figure only when it differs from Still to pay. A plan row marks the figure with "≈" and does not say Estimated.
- **Debt (PC-05, PC-06, PC-16).** The debt detail leads with a timeline of the next planned payments at the minimum payment, and the line "Planned payments do not change the remaining amount." Defaults (zero interest, zero fees, priority) are not rows. The payoff is a story page: a neutral cover titled "Debt-free in January 2027", four short paragraphs, then the schedule rows; with no saved plan it names the next step. A debt row has the same icon and "Next €250.00 on 15 Oct · 6 payments left" on Capital and on the debt list. The Liabilities total stays in the lead (figure once).
- **Capital pages (PC-08, PC-11, PC-12, PC-15, PC-30).** A two-currency account leads with its converted total ("≈ €157.50", Estimate once with an Info button) and the units are rows below. The goal page opens with "60% of €5,000.00 is funded. €2,000.00 to go." Edit and Archive moved to the More menu of the record pages. A group with no cell prints no heading. Converted positions carry "≈", and the net worth hero too. An empty list says what to add.
- **Planning screen (PC-07, PC-17, PC-18, PC-26, PC-27).** An envelope row opens the limit of that envelope (a viewer sees its figures). The over state of the pace callout reads "€187.72 ahead" (the amount ahead of even pace, DESIGN.md section 5) and a line under Envelopes bridges "€114.62 over" to the hero. The ahead status reads "Ahead of even pace". The Add chooser lists the plan entries before the record extras. Upcoming opens on the next day with a payment.
- **Charts (PC-13, PC-14, critic).** Dots and the price-change mark of the charge stream are HTML marks, not shapes in a stretched viewBox. The radial plot labels are 44 pt targets, its ticks are text that follows the text size, and equal months have no single "largest". The net worth chart marks the open month "so far" and has no bare band label.
- **Other.** Record payment for an undated stage has no due date (PC-01). The scroll edge follows the scroll distance (PC-25). The affordability scenario leads with its answer and uses plain names (PC-10). The subscription search is the Plans search pill (PC-19); the Plans search and filters share one row (PC-28). Seeded fixture names show in the app language (PC-21). The month grid total names its days (PC-22). Paid from rows use account icons (PC-23). Price steps name their date (PC-29). Capital labels: "6 payments left", a larger group label, the as-of date in the caption (critic).
- **Shared components from the catalogs lane.** The sticker pill has a 0.5 pt edge and every chip style sits on the sentence baseline (CC-09, CC-19). Every lari sign is its own span with the system font and a gap (CC-18). The hidden summary sentences are full sentences (CC-12).
- **Declined.** The planned-row status line, the plan "Next:" action, and the bare Even pace label (they follow MA-3 and DESIGN.md); the Debts header total (figure once); the budget entry in the Add chooser (no route yet); the "Waiting over Waiting" part of PC-12 (not reproduced). Not in this lane: prototype text (AS-5, OT-03), iPad layout, Analytics, and system surfaces.
- **Unrun.** Native Simulator, VoiceOver, real Liquid Glass, and touch gestures. The render checks are single headless Chrome states (`.local-output/fix-pc/`, ignored). The gallery copy of the pace chart in `docs/design/index.html` needs the same over-state label (hand-off, below).

## Design audit repair: Analytics, Ask AI, and system surfaces (2026-10-14)

Sources: `plans/design-audit-2026-10-14.md`, the owner decisions of 2026-10-14, DESIGN.md sections 2, 4, 5, 6, 12, and 13, and `openspec/changes/archive/2026-10-15-fix-design-audit-analytics-system/` (evidence per finding)

- **No prototype text in the app layer (AS-5, OT-03).** The app layer reads every string through `tr()` and `msg()`, so `RU_COPY`, `MESSAGES`, and `ORB_STATES` list all of its text. `test_root_mockup_audit_oct14_as.py` scans them in EN and RU for demo, fixture, synthetic, mock-up, prototype, sample, simulated, stand-in, preview, browser, and example (and the Russian words for them). Only product uses stay, listed by name in the test: the preview of a change, a file, a share, or a restore (RU предпросмотр), the system browser that a link opens in, and a site-name placeholder. Where a sentence only described the simulation, it is gone from the app: the passcode and the sample join links stay in the review panel (they already were), and the panel now also holds the recovery kit words note, the Voice sample row (the sentence that Voice plays instead of the microphone), and the Receipt image row (the image that Take photo and Choose photo return; before this the app listed "Use a sample receipt" with three cells). The file pickers list their files as a Files group with no disclaimer. Where a sentence described product behavior, it is rewritten without "preview" or "demo": the Customize intro, Search ("Amounts match in EUR and in the original currency."), the empty period ("No records for Aug 2026."), Settle up ("Settled", "Settling up changes no records."), the trip sheets, the lock and notification captions ("On the Lock Screen", "In a notification"), the backup line ("Backed up just now"), the version ("1.0"). The placeholder sheets of routes that the mockup does not draw lose "In the full app," and read as the description of the route; a placeholder with no text says "Not available yet". Fixture names lose their suffix: the statistical series ("Georgia income"), the source ("Statistical office"), the offers ("Monthly access", "Price"), the salary comparison ("Recorded salary", "Laptop plan"). The Ask AI answer label reads "Answer" and the progress rows read "Working…", "Listening…", "Connecting…", "Preparing the answer…", and "Reading your input…". The Russian "Suggested questions" was «Вопросы для примера» and is «Предложенные вопросы». The AI preview copy reads "Nothing is saved until you apply it." (AS-20, with the same commit).
- **Cash flow and Categories reports (AS-2).** The Cash flow report opens a large sheet with the scope line, the Income, Expense, and Difference figures, the same Over time and Flow control and component as the Overview block (the mode is the shared `UI.flow`, so the report opens in the mode last used on the block), and a By week group: one row for each covered week (dates, Expense and Income, signed Difference), which opens the income, expense, and source records of that week. The component draws the scope of the Analytics control (the month to date, or the week; see the follow-up below). The chart width is the sheet width (`inSheetChart`), and the scrub, hover, and keyboard code finds its own chart in the sheet (`cashHost`). The Categories report keeps its filter bar and adds the share strip of the block and a By account group (the same expense by account); a row applies the account as a filter chip, and under an account filter the group is not offered. The Income, Expense, and Difference figures of the report no longer break the "≈" mark from its amount (a CSS rule that made every inner span a block).
- **Ask AI opens on the conversation (AS-3).** The lead holds the title, the space, the scope capsule, and one 44 pt route line (the route name and the one sentence about where the data goes; it opens the AI settings). The route card, the model row, and the four settings rows are gone from the page: Model choice (with the model name as its value), Profile detail, Usage and limits, and Periodic reviews are the Settings AI page only. After a run, one Analysis runs row sits between the conversation and the composer. The fixture model "Grounded review model" is "Standard model" (RU «Стандартная модель»). The review sheet keeps the instruction to review the data before a send.
- **Personal facts (AS-4).** The hub is two groups, Facts (Income distribution and Wealth distribution with their band as the value once a profile exists, Population and cohorts, Personal fact feed, Retained facts) and Setup (Comparison profiles, Published cost context, Statistical sources, Fact topics and privacy, Earning and saving equivalents). With no comparison profile it opens on one card, "Set up a comparison profile", that names the missing basis and offers the setup (DESIGN.md section 13, missing comparison inputs). The Income distribution and Population and cohorts pages replace the bare "Unavailable" row and its two actions with the same kind of card: no profile, a reference release or a stale source (Open statistical sources), or another gap (Review comparison inputs), each with the gap sentence and one action. A banner action on a page without its own rule is a 44 pt capsule.
- **Week over week (AS-6, AS-18, and the critic item on the Analytics hierarchy).** The card that said "What changed in September?" over a two-week comparison is titled "Week over week" (the one entry to the comparison; the Reports row "Compare periods" is gone, and the More command stays). It leads with one sentence in the summary sentence style: "Expense rose €42.36 from 7–13 Sep to 14–20 Sep." (rose, fell, or did not change), then the largest category change. In the Week view, where no comparison exists, the card shows nothing (the 22-word apology paragraph is gone). The sheet opens on the same sentence, then the two week totals, one basis line, and the category contributions with the caption "Second week minus first week" once; each row shows its two weekly figures ("€0.00 → €107.50") instead of repeating the caption. A figure in a sentence, caption, or note never breaks between its sign and its amount (`p .tab` is `nowrap`).
- **The Cash flow report follows the scope (AS-2, follow-up).** In a Week scope the report draws that week: the slider, the columns, the average, the Flow totals, and the lists that the report opens cover the seven days (the days of the week, "By day", instead of "By week"). The window (`cashWin`) exists only while a sheet with a key that starts with `an:cash` is open on Analytics, so the Overview block and every other use draw the month as before. A Month or Year scope draws the month to date.
- **Settings values and captions (AS-7).** A rule of the recovery lane (`[role=dialog]:has([data-action^=sr-]) .cell .v`, which allows a break anywhere) matched the whole Settings sheet, because the Settings root holds a recovery row. It now applies only to the recovery pages and sheets (`.sr-content`, or a dialog whose navigation has an `sr-` action), so "10 categories" wraps at its space. A caption under a row label wraps at its spaces and does not hyphenate (`hyphens: manual`), so "before" is not printed as "be-fore". The render audit check `word-break` reports nothing on the Settings root, categories, payees, templates, import and export, members, about, notifications, privacy, sync, recovery, connections, and AI pages in EN and in RU at xxL.
- **Income chip (AS-8).** No `--c-income` token exists (Income is not a category color), so the income sticker took no fill and drew a white glyph on a near-white disc. One helper, `chipTone(id)`, gives every category chip and sticker face its color: income takes the positive tone (`--pos`, the tone of its row tile and its marks), every other id keeps `--c-<id>`. It serves `chip()` (the summary sentence), `renderChip()`, and `stkFace()` (the entity chip of the catalogs), so the Laptop insight sentence and the other income chips agree. The stylesheet defines no `--c-income`.
- **Face ID caption (AS-9).** The Require Face ID row says what its state means. On: "Face ID or the passcode opens the app. Turning this off asks for Face ID or the passcode." Off: "The app opens without Face ID. Turn this on to lock it." The old line "Normal opening is the default." is gone.
- **Restore group header (AS-10).** Verified, not changed in this lane: the shared group builder (`stGroup`) already prints no heading over no rows (the Planning and Capital lane, PC-12), so the Restore page and the recovery lane's Recent backups group show nothing when empty. A test guards the page.
- **Filters on the connection catalog and the fact feed (AS-11).** The six browser selects of Find a connection are one Filters row that names the selection ("Georgia · Bank account · Transactions", with "· +1" for each other filter that is set) and opens a sheet with the six selects; the results start on the first screen. The Personal fact feed keeps its search field on the page and moves the two selects (topic, list) into the same kind of sheet. The sheets have a Done button. The selects keep their ids, so the tests open the sheet first (`click('cn-filters')`, `click('sa-feed-filters')`).
- **Connections marks (AS-12).** The six rows that shared the `link` glyph have their own: Personal data API (`key`), Spreadsheet destinations (`square.grid.2x2`), Capture review (`document.viewfinder`), Bank notifications (`bell`), Provider actions (`wand.and.stars`), and Shortcuts and Siri (`microphone`). The mockup symbol table already holds these outlines.
- **Places card (AS-13).** The card keeps its one detent (the tallest state, so selecting a pin changes no height), and the summary state fills it: below the total, the dates, and the estimate note, the three largest places are 44 pt rows (name and amount; no amount in hidden mode) that select their pin, then the Not on the map row. The empty 140 pt are gone at L and at xxL in RU.
- **Insights (AS-14).** The Insights header no longer counts what the rows already mark: each unopened insight carries one New mark, and the header is only the title. The "September coverage / 24 days" row and its page are gone (a status is not an insight; the September story already says the coverage). The Insights list page (the block header) holds every insight: the Laptop plan, which the root shows as its lead card, and Subscriptions a year. The row of the Laptop plan reads "80 work hours".
- **Critic items: the Ask AI button and the work-time fact.** The Analytics toolbar button shows its name next to the sparkle ("Ask AI", RU «Спросить ИИ»); the other context buttons (Search, Hide amounts) stay icons. At the compact width the label is a little smaller, and it is hidden once the large title has scrolled away and at xxL, as the Add label is at the compact width; the accessible name is always the same. The Laptop plan card says "80 work hours" (the hero unit was "h") and its bar ends read "0" and "160 paid hours" (they read "160 h paid"). Declined: the qualifier "A money comparison, not time lost" is the owner decision of 2026-10-04 in DESIGN.md section 7, so the critic's negation finding is a DESIGN.md wording question (hand-off).
- **One row style on Analytics (AS-15).** The rows below the Insights lead card all lead with the neutral tile (a plain icon, a tile, and a card group of cells were three styles): the four Reports rows (Cash flow, Categories, September story, Places) have SF Symbol tiles, Purchase reviews and Purchase patterns are Reports rows (`AN_REPORT_ROWS`, which a lane fills; hidden mode lists the same rows), and Personal facts is a row of the Insights block (also on the Insights list page).
- **Setup and the lock cover (AS-16).** The step 1 intro is "Totals and reports use the reporting currency. Every record keeps its own." (RU «Итоги и отчёты считаются в валюте отчётов. Каждая операция сохраняет свою.»); "Step 1 of 3" already says there are three steps. The amount fields (the opening balance of the setup and of the Add account form) show the shape of the answer as a placeholder, "0.00" or "0,00". The lock cover shows a lock glyph in the tile instead of a "V" letter tile that imitated the app icon.
- **Review request navigation (AS-17).** The Review request sheet has Cancel on the left and no second close button on the right. The shell rule that now does this for every form sheet is in the section "Design audit repair: sheet dismissal and caption separators (2026-10-14)".
- **Laptop caption line (AS-19).** The qualifier "A money comparison, not time lost" is its own caption line on the Laptop plan page (for both bases), not the last item of the dotted line, so the dotted caption ("monthly net pay · 160 paid hours · September") no longer wraps to leave " ·" at the end of a line in EN. The general caption builder (`capLine`) is wrap-safe too: see the section "Design audit repair: sheet dismissal and caption separators (2026-10-14)".
- **Back button label (AS-21).** The back button of a pushed page names the page it returns to. `backTarget` reads the title of the target page (a page reached from the Settings sheet, such as Personal data API, said the tab behind the sheet, "‹ Planning", while its back control led to the Connections page); the tab name stays for `page-close`. This applies to every pushed page that has its own back target (Connections, Personal facts, Find a connection, Provider actions, Shortcuts and Siri, and others). The Settings sheet still closes when a connection page opens; the Connections page that the back control returns to is the page of the Connections block, not the sheet page (hand-off: native needs the Settings stack to keep its own navigation).
- **Trip page (AS-23).** The lead sentence names the payee as plain text ("€48.03 is linked so far. First booking: Nordlight Air, €30.00 on 14 Sep."; RU «Связано … Первая бронь: …»), so the payee has one mark, the category tile of its row, and not a merchant mark in the sentence and another in the row. The Plan by category rows no longer repeat "Planned · no actual records yet" five times: a row says "Spent €30.00" when linked records of its category exist, and nothing otherwise (hidden mode shows no amount).
- **Remove device (AS-25).** On Sync and backup the iPad row is information (name and last sync), and removing it is its own destructive row, "Remove iPad" (RU «Удалить iPad»), in the danger style that Leave space and Remove member use, in a group of its own. It was a grey "Remove device" value at the end of the device row. The confirmation is unchanged.
- **Thinking orb in the progress row (AS-26).** The progress row of a run draws the orb engine's 64 preset (more and brighter dots) at 36 pt; the 20 preset at 20 pt was a faint ring. The processing example of the review panel keeps its own 20 and 64 size options. The engine and its presets are unchanged (the pinned copy has presets for 20 and 64 only).
- **Ask AI answers (AS-27).** Each claim of an answer ends with a numbered citation (a 20 pt chip in a 44 pt target; the number is a CSS counter, so the control text and its accessible name stay "Evidence: <claim>") instead of an Evidence row under it. The Coverage toggle is the one Details row, and the coverage, the source line, the model, the cutoff, and Show records sit behind it (`aie-meta`, hidden until opened; the toggle keeps its action `aie-coverage` and its `aria-expanded`). A two-claim answer is about 240 pt high where it was about 495 pt. The correction note of a corrected claim stays under its claim.

## Design audit repair: partly fixed findings (2026-10-15)

Sources: `plans/design-audit-2026-10-14.md`, DESIGN.md sections 3, 4, and 6, and `openspec/changes/archive/2026-10-15-finish-design-audit-partials/` (evidence per finding).

- **Add on Planning has a budget route (PC-26).** The Plan ahead group of the Add chooser holds one budget entry, named by state like the More menu and the sheet title: "Edit budget" when the space has a budget, "Set a budget" (RU «Задать бюджет») when it has none. It runs `bud-open`, which opens the existing edit or create sheet. A read-only space does not offer it. The group is `P1_PLAN_AHEAD`; the budget lane pushes its entry first.
- **Seeded account names follow the app language (PC-21, rest).** The seeded fixture names of accounts, debts, and investments (`SEED_NAMES`: Everyday, Savings, Cash, Lari account, Credit card, Family loan, Global equity index fund) show in the app language through `acctLabel(name, space)` and `tr()`: RU «Основной», «Сбережения», «Наличные», «Счёт в лари», «Кредитная карта», «Семейный заём», «Глобальный индексный фонд акций». A name that a person typed, or gave in a rename (`REC.alias`), shows exactly as typed, and only the demo Personal space holds seeded names. The English name stays the key of every route, match, and stored record; only the text that a person reads goes through the label (account and debt rows, the Capital and Overview lists, record rows and pages, the Add chooser and form, transfer and balance lines, pickers, filters and their tokens, Settings default account, statement title, subscription account cells, hidden-mode lines, aria labels). `msg()` labels the `{account}` parameter itself. The `goalSummary` RU message says «Сбережения» and `missingCurrentRate` no longer holds English names. This replaces the earlier rule "account names stay as typed" for the seeded names only.
- **No heading over a row of the same name on Planning (PC-12, rest).** The Waiting page itself is clean in every state. The repeated heading was on Planning: the section "Waiting" held a row "Waiting" (and "Purchase decisions"), and the section "Spending challenges" held one row of the same name. Both blocks now draw their rows with no visible heading (`plBare`, a section with an accessible name and no `h2`), in Personal and in another space; the rows name the destinations. The Subscription review block already had no visible heading.
- **Customize Overview drag (OT-02, rest).** The handle of a visible row drags the row with pointer events (`pointerdown` on `.grip`, then `pointermove`, `pointerup`, `pointercancel` on the document; the handle is a 44 pt wide target with `touch-action: none`). The row follows the pointer inside the list; the rows it passes move aside by one row with the medium duration on the settle curve (`--mo-dur-medium`, `--mo-ease`), with no lift, shadow, scale, or jiggle (the dragged row only draws above its neighbors). On release the order commits to the draft (hidden blocks keep their places) and every row settles from where it was shown (`settleBlocks`); with `motion=reduced` or Reduce Motion the neighbors move with no transition and the drop settles at once. A cancel or a drop on the same slot restores the rows. The row menu keeps Move up, Move down, Move to top, Move to bottom, and Hide, which is the keyboard and VoiceOver path; the handle stays `aria-hidden`. Native: a SwiftUI `List` with `onMove` and edit mode gives the drag and the VoiceOver reorder actions.
- **Settings keeps its navigation stack (AS-21, rest).** A page that the Connections level of Settings opens (Personal data API, Find a connection, Spreadsheet destinations, Provider actions, Shortcuts and Siri, Capture review, a connection detail) opens inside the Settings sheet, one level above Connections, and its Back button returns to Connections and then to Settings (DESIGN.md section 3). The prototype keeps `UI.page` as the name of the page, so the page code and its handlers are unchanged. While a page is hosted (`HOST.on`), `UI.page` reads the hosted page, the stage behind the sheet is drawn with the tab page (`HOST.tab`, `HOST.stage`), and the sheet draws the page body in a `.host-page` (the page title row is hidden, the sheet title names the page). A deeper page (for example a source of the catalog) shows a text Back that names its parent page, and that Back runs the page's own back action. A draft sheet that a page opens is one more level above the page; closing it shows the hosted page again. `page-close`, the legacy hub page (`cn-hub`), and the sheet Back of the first hosted level return to Connections; `UI.page = null` (a reset) and the close button close Settings. Test helper `screenText()` reads the hosted page when one is open. Native: one `NavigationStack` inside the Settings sheet.
- **Hand-written dotted captions (AS-19, rest).** `capHtml(html, ...parts)` turns a caption written as one string of HTML with ' · ' between its parts into the `capLine` parts (the separator in a clipped margin). It serves the captions that `capLine` did not build: the Overview caption and its hidden and empty states, the Transactions hidden caption, the Capital snapshot and Net worth change captions, the record page and its read-only line, the Assets and Liabilities sheets, the Estimate detail, the Cash flow daily records scope, the month grid and Analytics report captions, the comparison basis, the Places caption, the budget lead caption, and the Capital records and statistical fact captions. No line of these starts or ends with a dot at the default size, at xxL, and in RU (Chrome test over 13 states). The widgets mockup follows the same rule (widgets handoff).

## Color follow-up decisions (2026-10-14)

Sources: `openspec/changes/archive/2026-10-15-rebuild-color-system/design.md` D11 and task 10.2, DESIGN.md §5 and §9.

- Price change (D11.1): the charge stream of Subscription costs draws the price change in the chart ink (`--ink`), not the tint. The mark is an `arrow.up` symbol for an increase or `arrow.down` for a decrease, followed by the new price as text (Video streaming: up arrow, €15.99 from 22 Nov). It sits on a second line of the row under the bar, at the change date. The row label adds "price changes to €15.99 on 22 Nov", and the key reads "an arrow is a price change, with the new price". Native: draw the mark with the chart ink, an SF Symbol, and a `Text` of the new price; keep the tint for interactive controls.
- Standalone text actions (D11.2): one shared rule, `#stage .act-shape`, gives a capsule (`border-radius:999px`, padding 6 × 14 pt) with `--fill` and a `--tint` label. `#stage` outranks the component rules of the converted buttons. Under Increase Contrast (`prefers-contrast: more`) the capsule drops the fill and draws a 1 px tint outline. `.btn-mini.act-shape` drops the old 1 px outline in the normal contrast. Native: `ActionCapsuleButtonStyle`.
- Converted (33 emitters, 40 tags): the notice action (Undo and others); AI answer Evidence and Show records; AI progress Cancel; Thinking orb review Cancel; Places "Not on the map"; lock Use passcode and Use Face ID; search Clear search and filters; capture review Accept all and Select none; import review Select valid and Select none; import rules Select all and Select none; draft card Edit and Remove; removed draft Undo; Not understood Add manually and Ignore; possible duplicate Keep both and Remove; import duplicate Exclude; import row Exclude or Include again; Could not save Retry; Could not apply Retry and Cancel; record selection Select all, Select none, and Cancel; budget Cover (overspend row) and the budget editor Cover or Move; business records Save CSV; the purchase check choices.
- Exempt, with the reason: the space switcher, Expand, Show as list, the context Add row, Evidence and Coverage disclosures (a chevron); the entry link (an underline); the `.act` capsules, cash and analysis actions, the default sheet buttons, the Filters capsule, `rec-add`, Fix, and Choose a route (a fill of their own); budget period arrows, steppers, info, map, close, and reorder buttons (no text label); grouped `.cell.action` rows (a row in its own rounded container); `.ask` buttons (a system dialog); the selection batch bar, toolbar, and sheet navigation-bar buttons (toolbar glass); tabs, segments, and menu items.
- Toolbar Add on the Ink lead (D11.3): the `ink-lead` marker lists `.app.ink:not(.dark){pal} .tb.add` beside the lead, so `tools/color_tokens.py --write` gives the toolbar Add the dark tint and on-tint (the IC dark values under Increase Contrast). The Paper lead keeps the light values.
- Checks: `test_mockup_color_followups.py` (red, then green: `RootPriceChangeTests`, `InkLeadToolbarAddTests`, `StandaloneTextActionTests`), all `test_root_mockup_*.py` modules (the Ink-lead rule selector in `test_root_mockup_signature.py` now includes the toolbar Add), `color_tokens.py --check` (exit 0), and `token-matrix.py --gate` (0 failures). Headless Chrome screenshots, light and dark, Slate and Graphite: the charge stream, the budget Cover capsules, Places "Not on the map", Clear search and filters, and the Ink lead toolbar Add in light appearance.
- Unrun: real `prefers-contrast` emulation (the outline rule is checked in the source only), the record capture, import, AI, and lock states in a browser (their classes are checked in the source), Safari, and native rendering.

## Design audit round 2: visual system (2026-10-15)

Sources: `plans/design-audit-2026-10-15.md` (report R2S), DESIGN.md sections 9 and 11, `openspec/changes/archive/2026-10-15-fix-design-audit-r2-system/` (evidence per finding).

- **Increase Contrast text on fills (R2S-01, R2S-09).** Every text token (`--label`, `--label2`, `--cap`, `--tint`) now holds 7:1 on `--fill` and `--fill2` under Increase Contrast, over the page, the lead sheet (`#F2F2F7`), and the elevated surface (`#2C2C2E`); the IC dark sheet row `#363638` carries no fill (`noFill` in `docs/design/color-tokens.json`). The IC tints are `#213E56`, `#20433E`, `#46392D`, `#3B3B3B` in light and `#D4EBFF`, `#CFEEEA`, `#F3E6DB`, `#E8E8E8` in dark (Slate, Sage, Stone, Graphite); the IC `--label2` alpha is .98 in both appearances. Both gates compute these pairs (`token-matrix.py` rows "on --fill over the lead sheet" and "over the elevated surface"; the old rule that skipped them is removed), and the generated regions and the native color sets follow the token source.
- **Selected segment (R2S-03).** The thumb and its label are the tokens `--seg-thumb` and `--seg-on` (white and black in light and in IC; white at .26 and white in dark). `.seg button[aria-pressed=true]` and the lead variant use them; the lead rule that set a separate dark pair is gone. The matrix and the tool gate check the label on the thumb over the segment track.
- **Space button hit region (R2S-06, R2F-24).** The `.spacebtn::after` rule (a transparent region 6 pt above and below the button) is removed: the button is already 44 pt tall (`min-height`), and the region reached 6 pt into the Transactions search field (the render audit reported an overlap of 74 by 6 pt). The button box is the hit area.
- **Accessibility sizes (R2S-11).** The `size` key accepts `L`, `xxL`, `ax3`, and `ax5` (the review panel has AX3 and AX5 buttons). An accessibility size keeps the xxL layout (`S.size` is `xxL`, the class `xl`) and adds `S.ax` and the classes `a11y` and `ax3` or `ax5` on `.app` (`a11y`, because `.ax` is the chart axis). `.app.ax3` and `.app.ax5` hold the Dynamic Type table of the visual system reference as tokens (`--ax-body` 40 and 53, `--ax-title` 52 and 60). The artifact sets text sizes per component, so `axScale()` runs after each render and multiplies the size and line height of every text element of the xxL layout by `--ax-body` over 21 (a text of 30 pt or more by `--ax-title` over 40). The toolbar, the tab bar, and the status bar keep their size (Large Content Viewer), and SVG chart text keeps the xxL size. A partial update that does not call `render()` is not rescaled. In an accessibility size, a row amount takes its own line under the row text, aligned with it, and a two-currency amount wraps between its parts (`.app.a11y .row-main .amt`).
- **Add sheet method tiles (R2S-02).** At xxL and the accessibility sizes the tiles (`.rec-tiles`, also the Common services tiles) are one column of rows with the icon leading (`.app.xl .preview-sheet .rec-tile`); three across stays at L. The label no longer uses `overflow-wrap: anywhere`, so a word never breaks.
- **Hero fit (R2S-07).** `fitHeroes()` runs after each render at every size. A hero figure that is wider than its line shrinks as one unit (`zoom`) down to 0.7. When 0.7 is not enough the sign, the approximate mark, and the currency take their own line above the digits (`.hero-own`) and the digits keep shrinking, never below the body size. The figure never wraps or truncates (DESIGN.md sections 2 and 11).
- **Large titles (R2S-08).** `.lead .trow h1` uses `overflow-wrap: normal` and `word-break: normal`, so a multi-word title wraps between words and a word never breaks. A word that is wider than the line (Transactions at AX5 on a 375 pt screen) shrinks to fit, down to 0.7 of its size (`fitTitles()`); it does not truncate, because critical text wraps or shrinks and only the inline toolbar title may end in an ellipsis.
- **Selected tab cue (R2S-10, owner decision 1 kept).** The selected tab item keeps the tint and the lens, and has two more cues that do not depend on color, so Graphite (no hue) still marks it: the 600 label (the other items 500) and a heavier symbol (`.sf-heavy`, an outline stroke of 34 glyph units). Every symbol stays the filled variant, as native draws it (the tab bar test pins this). The heavier symbol is a mockup cue; check in the native build that the selected item stays distinguishable in Graphite without it, and add `.fontWeight(.semibold)` to the selected item if it does not.
- Checks: `test_token_matrix.py` and `test_color_tokens.py` (red, then green), `color_tokens.py --check --gate`, `token-matrix.py --gate` on the six pages, and an Increase Contrast contrast scan of the five screens in four palettes, light and dark (a scratch copy where the media query always applies). `test_mockup_design_audit_r2_system.py` covers the space button, the segment tokens, the AX state, the Add tiles, the hero fit, the large titles, the tab cue, and the calendar hidden mode (red, then green). Unrun: AX1, AX3 on the compact profile for every screen, other sheets at AX5, VoiceOver, and Safari.

## Design audit repair: iPad and adaptive layout (2026-10-14)

Sources: `plans/design-audit-2026-10-14.md` (section "iPad and adaptive layout"), the owner decisions of 2026-10-14, DESIGN.md sections 2, 3, 9, and 11, and `openspec/changes/archive/2026-10-15-fix-design-audit-ipad/` (evidence per finding, with the renders)

- **Transactions panes (IP-03, IP-04).** The scroll band (`.edge`) of a regular width covers the whole toolbar row (116 pt, 124 pt at xxL; it was 86 pt, so rows showed through behind the buttons and the inline title). The inline title leaves the list toolbar when the list pane is narrower than 400 pt or the size is xxL (`data-lt="off"` on `.app`; the sidebar item already names the screen), so it is never cut to "Trans...". A regular-width Transactions screen opens on the newest record: after a render with no open record, `render()` sets `UI.page` to the first record row of the list and renders again, and `UI.ipdAuto` holds that default value. The default is a `UI.page` value, so Edit, the record menu, and every detail command work on it. It is not a choice: it leaves with the two-pane layout (a compact window shows the list, not a pushed record page), and a record that the person opens clears `UI.ipdAuto`. There is no default in Select mode or hidden mode, and the empty state ("Select a record") remains for Select mode and for a list with no record.
- **Dashboard columns and reading order (IP-05, IP-08).** A dashboard column is at least 380 pt wide (456 pt at xxL; `IPD_COL_MIN`), so 13 inch gets two columns like 11 inch, not three of 322 pt, and 11 inch at xxL gets one. The `.page` of a screen with columns is a grid, not CSS multi-columns: the compact tiles form one strip that spans the page (`--ipd-tcols`: 3 across when three tiles of 180 pt or more fit, which is every iPad profile; at xxL a tile needs 440 pt, so 13 inch shows two across and 11 inch one column, a judgment on DESIGN.md section 4 because a single tile 1,016 pt wide has no use), and the other blocks sit row by row in the order of Customize. Accounts and Upcoming share a row; the old column flow put Upcoming above Accounts for a reader who scans across. A short block leaves white space under it in its row; that is the cost of a reading order that follows Customize.
- **Pushed pages are one readable column (IP-02, IP-14).** At a regular width every pushed page (`UI.page` set, outside the Transactions panes) is one centred column of 720 pt (`ipdCap()`; the Ask AI page keeps 640 pt, the map page fills the window). The account page was a record list in the left half of two columns with an empty right half, and the subscription page flowed into three uneven columns. DESIGN.md section 11 keeps one content column on the other root screens and allows two panes for Transactions only, so the account page gets no second pane and no balance-history column; a trailing column with a balance history stayed an open design question (hand-off). Superseded on 2026-10-15: owner decision 11 adds the history column at 1100 pt and wider (section "Owner decisions of 2026-10-15"). The fixed 320 pt charts of the subscription page (`swPriceChart`) and of the subscription costs page (`svCompare`) take their width from `ipdChartWOr()`, which returns `ipdChartW()` less the inset of their card on a regular width and the old 320 pt on a phone, so their 11 pt text keeps its size (it was drawn at 0.95 to 1.5 times, and would have been 2.1 times in the new column).
- **Record form measure (IP-12).** A record form is 600 pt (560 pt of content) in the detail pane of Transactions and as a pushed page (`data-cap="600"`, and the same padding on `.ipd-dscroll`), so a label and its value are at most 560 pt apart; the group was 628 to 680 pt wide.
- **Lead width and measure (IP-01, IP-06, IP-07).** The net worth chart of the Capital lead fills the lead (it was capped at 720 pt, which left about 300 pt empty on 13 inch). Its height is `max(200, 230 at xxL, width / 4)`, so a wide lead gives a taller chart and never a strip steeper than 4:1; the width comes from `ipdChartW()` only (the sheet width while `inSheetChart` runs, as before). A lead sentence (`.lead .sent`, `.lead > p`) is at most 720 pt wide, about 100 characters a line at 17 pt. On Analytics the share strip (`#category-chart-*`) and the category rows share the 720 pt column. The test `test_the_wider_net_worth_chart_keeps_its_labels_apart_in_both_languages` runs the label overlap check of the earlier lane on iPad in EN and RU at both text sizes.
- **Add and Ask AI labels on iPad at xxL (IP-09, OT-27).** The rule that hid the Add label on every iPad profile at xxL (`.device[data-profile^="ipad"] .app.xl .toolbar .tb.add`) is gone: DESIGN.md section 3 asks for a labeled Add, and the label fits on all four regular profiles in EN and RU at both text sizes, also in the 340 to 420 pt Transactions list pane, where the inline title has left the toolbar (IP-03). The Ask AI label (`.tb.group .ib.lbl`) had no iPad xxL rule; checked: it shows and fits at both sizes on the four profiles. `ToolbarLabelTests` measures the toolbar boxes (no overlap, nothing outside the bar, the labels visible) on 4 profiles x 3 screens x 2 languages x 2 sizes. The Split View window (`ipadsplit`) runs the iPhone layout and now also keeps its Add label at xxL; its toolbar also measured without overlap. The iPhone rules (the label hides at the compact width once the large title has scrolled away) are unchanged.
- **Sidebar material, selection, and scrim (IP-10, IP-11).** The sidebar is an inset glass panel: 8 pt from the window edges, 304 pt wide inside the unchanged 320 pt column, radius 28 pt, on the glass tokens (`--glass-fill`, blur, saturation, rim, edge, shadow), so the five glass states of the review panel apply to it; it carries the `.glass` class (the only user of the glass shadow token, as `test_only_glass_uses_the_glass_shadow` requires), and `.app .ipd-sidebar.glass:active` cancels the press scale so that a tap on a row does not scale the whole panel. The selected destination and the hover state are 44 pt capsules (they were 14 pt rounded rectangles); the selected item alone takes the tint (owner decision 1), the other items stay on the label colors. The overlay sidebar (700 to 1100 pt) keeps its slide-in and gets a scrim: `.ipd-scrim` is 20 percent black (40 percent in dark), the same dim as a sheet backdrop, over the whole window; a tap on it closes the sidebar. The panel keeps the full window height, as the iPadOS sidebar does, so the empty space under the five destinations stays; a sidebar that only hugs its list would not match the native shell.
- **Glass states over content on iPad (IP-15).** The iPad toolbar has no tab bar under it, and its scroll-edge band was a 96 percent fill, so the glass pills sat on a flat band and the five glass states (Regular, Clear, Tinted, Reduce Transparency, Increase Contrast) differed by at most 26 of 765 summed channel levels. The band is 80 percent on a regular width (`.app.ipd .edge::before`), so a dark card that scrolls under the pills, such as the Tbilisi trip cover, shows through them (the difference between Clear and Reduce Transparency is 81). The band still covers the whole toolbar row and blurs what is under it (IP-03), so the title stays readable. To check the states: open Overview on an iPad profile, scroll until the trip cover passes under the toolbar, and switch the Glass row of the review panel. Real Liquid Glass (lensing, adaptive tint) is native behavior and stays unrun; Increase Contrast changes only the dark fill and the menu edge, as the earlier probe found, so Regular and Increase Contrast match in light.
- **Keyboard shortcut overlay (IP-16).** The state that iPadOS shows while the person holds the Command key: a glass panel over a dim (`.ipd-keys`, a `role="group"` named Keyboard shortcuts) with the menu bar commands of DESIGN.md section 11 in two groups, Actions (Add ⌘N, Search ⌘F, Settings ⌘, and Back ⌘[) and Go to (the five destinations, ⌘1 to ⌘5), in EN and RU. A command that cannot run now is dimmed with `aria-disabled` (Search outside Transactions, Add in a read-only space, Back without a pushed page), as the system dims it. It appears after the Command key (Control elsewhere) has been held for 0.6 s (`ipdHold`), and goes with the key, with any other key, with Escape, or when the window loses focus; the Keyboard shortcuts row of the review panel (Hidden or Shown, `UI.ipdKeys`) shows it for a render or a review. It exists at the regular widths only. Every command keeps its visible control (the Add and Search buttons, the sidebar, Settings, Back); the shortcuts themselves were already wired (`ipdKey`), and a test runs each listed key. The native menu bar (swipe down from the top edge) is not drawn: no HTML render matches its system chrome, and the overlay is the discoverability state that iPadOS shows for the same commands. Native `UIKeyCommand` or `CommandMenu` wiring, the system menu bar, and real hardware keyboard behavior are unrun.

## Design audit repair: sheet dismissal and caption separators (2026-10-14)

- **Cancel and close on form sheets (AS-17).** The sheet shell (`sheetMarkup`) draws no close button when the sheet navigation has a leading Cancel (`nav.left.label === 'Cancel'`); the trailing slot then holds the confirm action (`nav.right`, for example Done) or stays empty. This covers every form sheet in one place: budget limit, subscription form and picker, plan forms, estimate and funding, expense or event form, template name, ledger forms, plan filters, command, purchase decision, connection form, provider action, comparison profile, automation, recovery, comparison inputs, and the Review request sheet. The shell option `nav.noClose` is removed. The confirm action of these sheets (Save, Apply) stays in the pinned footer of the body; moving it into the navigation bar is a separate layout decision. A sheet with no Cancel keeps the close button: information and detail sheets, a sheet with only Done, a pushed level (Back plus close), a step of a flow whose leading action is Back (the import map and review steps), and the hidden-amount Details sheet. The Connection health sheet is read-only: its leading text "Close" is gone and it shows the standard close button.
- **Dismissal paths.** The backdrop tap runs the Cancel action of the sheet (as before). Escape and the close button run `closeSheet()`, which every form lane wraps to ask "Discard changes?" when the draft changed; Escape therefore still asks on a changed form and closes a clean one. The Cancel action asks the same question through its own handler. A test covers Escape on the budget, subscription, plan, and expense or event forms.
- **Caption separators (AS-19).** `capLine` no longer joins its parts with an inline " · ". A caption of two or more parts (class `capsep`) draws each part after the first as `<span class="ci"><span class="cs" aria-hidden="true">NBSP· </span>part</span>`, with `<wbr>` between parts. The separator sits in a margin of 0.8 em to the left of its part (`.cs`, absolutely positioned); the caption starts 0.8 em to the left of its column and clips that margin (`clip-path`). A part that starts a line therefore has its separator out of sight (DESIGN.md section 4, Localization: a dot does not start a line), and a part that follows another on the same line shows it, so no line ends with a dot either (the earlier glued-dot rule let a line end with " ·", for example "месячный доход после налогов ·" on the Laptop plan page at xxL). The text content of the caption is unchanged ("part, no-break space, dot, space, part"), and the separator is hidden from assistive technology as before. A caption of one part has no wrapper. A plain message that already holds a separator (the subscription caption "Monthly · renews 2 Oct") is split into its parts by `capLine`. Dotted captions that are written by hand and not built by `capLine` (for example "Net worth · As of ...", "No actual records · ...", and the Overview caption) keep the inline dot and are not changed here.

## Owner decisions of 2026-10-15

- **Work-time qualifier (decision 12).** The qualifier of the Laptop plan fact, the insight page, the story basis, the purchase check work-hours line, and the Compare plans note reads "Shown in money terms" (RU «Показано в денежном выражении»). It replaces "A money comparison, not time lost" of the owner decision of 2026-10-04 and "An earnings comparison, not time lost". The story basis reads "Work hours are shown in money terms." and the Compare plans help reads "Cost equivalents are shown in money terms." The notes above that quote the old words (MI-1, the 2026-10-14 sections) are history. The qualifier still sits on its own caption line (AS-19). Tests: `test_root_mockup_audit_p3`, `test_root_mockup_signature`, `test_root_mockup_taste_overview`, `test_root_mockup_audit_oct14_as`.
- **Planned rows (decision 13, replaces the one-line part of MA-3 of 2026-10-12).** A list of planned payments has one caption above it, `plannedCap()` ("Planned payments are not paid yet", RU «Запланированные платежи ещё не оплачены»; class `list-cap`), and a planned row shows the category only (with the date before it when the row is not inside a day group). The caption sits above the Overview Upcoming block (also in hidden mode), the Planning agenda (above the day groups, once), the Upcoming list page, the month sheet list in the Planned view, the Planning page of another space, the hidden Planning Upcoming block, and a Transactions result that holds planned rows only (the Planned status filter). `row()` has a new option `spoken`: a planned row sets `aria-label` to "{name}, {day} · {category} · Planned, not paid, {amount}", so the accessible name still says planned and not paid. A list that mixes planned and recorded rows (search results) has no caption, so there the planned row keeps "{Category} · Planned, not paid" (`upRow(u, { mixed: true })`). A renewal keeps "Renews". The ring still marks a planned item. The record and occurrence sheets keep "Planned, not paid" as their status line. Tests: `test_root_mockup_audit_p3`, `test_root_mockup_taste_overview`, and the other modules that read the page text.
- **Account page at 1100 pt and wider (decision 11, IP-02).** On an iPad profile of 1100 pt or wider (`ipdAcctSplit()`: 11 inch and 13 inch landscape) the account page shows its records in a left column (`.acct-l`: the banner, the currency units, Recent records) and a trailing balance-history column (`.acct-r`: the Balance history block) under the hero. The page is a two-column grid (`.page.acct-split`, `data-acct="split"` on `.app`). The history column is 42 percent of the content width less the gutters, at least 300 pt (`ipdAcctRightW()`), and the records keep the rest, never less than 456 pt at xxL on the 11 inch window. The page loses its 720 pt cap there (`ipdCap()` is 0 and `ipdCols()` is 1 for the split). The chart width comes from `ipdChartWOr(320)`: `ipdW()` returns the width of the history column for a chart built with `IPD.col` set, so the chart draws at scale 1 and its 12 pt text stays 12 pt (15 pt at xxL). The block is the closing balance of the first currency unit on each day from 1 Sep to 24 Sep, from `recBalanceAt()`, so the line, the three rows (Opening balance, Lowest balance, Latest balance), and the balance in the hero share one formula. Hidden mode keeps the neutral tracks and the two dates and shows no line, no row, and no value. A narrower window (iPad portrait, Split View, iPhone) keeps one 720 pt column and omits the history. The history is a mockup addition for this decision: no earlier artifact held a per-account balance series, and the native build needs a balance-history query for one account (the data model owns it). Tests: `AccountSplitTests` and `PushedPageTests` in `test_root_mockup_audit_oct14_ip`.
- **Card height when amounts are hidden (decision 9, CC-20).** When the hide or show toggle changes the height of the lead card, because the hidden sentence is shorter and the hidden lead draws no chart columns, the card animates from its old height to the new one over the medium duration (0.35 s) on the settle curve, with no overshoot (`moCard()`, called by `moPlay()`; the snapshot of the old lead rectangle comes from `moSnapshot()`). The card clips its content while it moves (`.mo-card`: `overflow:hidden`, `box-sizing:border-box`, so the animated `height` is the border box that the snapshot measured), and the content below moves with it. Under Reduce Motion, in the system setting and in the review control, nothing animates and the height changes at once. A tab or screen change plays no card height motion (the snapshot must come from the same view), and the catalogs and renders show final states. Measured in headless Chrome: Overview 802 pt to 556 pt at the default size, 1002 pt to 705 pt at xxL; Planning 707 pt to 655 pt. Test: `test_the_card_animates_its_height_when_hiding_amounts_shortens_it_and_changes_at_once_in_reduced_motion` in `test_root_mockup_signature`.
- **Row menu height (decision 10, OT-21).** The row menu (Move up, Move to top, and every other menu) is the native SwiftUI `Menu`, and iOS sets its row height. The contract fixes no value. The mockup draws the 42 pt that the iOS 27.0 probe measured: `.menu button` has `min-height:42px` (it was 44 pt after the brief of 2026-10-14). This replaces the 44 pt row of the OT-21 fix. The render audit reports a `small-target` finding on these rows. It is accepted as native, and no audit rule or mockup rule hides it. `test_mockup_device_chrome` measures the rows of the open More menu at 42 pt, and `test_the_shared_menu_row_is_the_native_42_pt_row` pins the rule and says that no menu variant has another row height. Native: use `Menu` and `ControlGroup` as they are, and set no row height.

## Design audit round 2: entry, import, export, and AI preview (2026-10-15)

Sources: DESIGN.md sections 2, 4, 6, 7, and 13; plans/design-audit-2026-10-15.md, findings R2F-05, R2F-06, R2F-10, R2F-12 to R2F-19, R2F-25, and R2F-27. Tests: `test_root_mockup_audit_r2_flows_entry`. Native notes follow each item.

- **AI change preview edits a change (R2F-05).** The After row of each change is a button (`an-ai-cat:<id>`, a pull-down glyph at the trailing edge) that pushes a Category level of the same sheet with Back. The list holds the categories of the space except the record's own (that choice is the conflict state). A choice sets the target, returns to the preview, and the sentence, After, and Result follow it. After Apply, in a read-only space, and for a row that cannot apply, the row is not a control. Exclude per change stays the trailing check. Native: a `Menu` or a pushed picker on the After row, bound to the proposal, not to the record.
- **Result and sentence follow the state (R2F-06, R2F-17, R2F-18).** The Result of a row names the period once ("September totals") and then one line per category: "Groceries total €190.35". The sentence counts only the included changes (after Apply, only the saved ones). One record names its categories ("Move €52.75 from Groceries to Travel."). Several records state their count ("Move 2 records (€90.95) to other categories."). After Apply the verb is past ("Moved", RU "Перенесено"). With nothing included, nothing saved, or in a read-only space the sentence is absent, and the disabled button reads "Apply" (not "Apply 0 changes"). RU uses one pattern: «Перенести 52,75 € из «Продукты» в [Путешествия].»
- **Sentence period outside the chip (R2F-12).** `pn()` marks a period or any mark except a colon with `pn-out`; it starts after the chip edge. A colon keeps hanging into the chip padding (CC-09, CC-10). The only chip sentence with a hanging period was the AI preview; the Analytics "grew the most" sentence already ends with a plain period. Native: a `Text` run after the chip view, with no negative spacing.
- **Export result (R2F-10).** The records export, the Settings export page, and the PDF result say "File ready" (PDF: "PDF prepared" with "Ready to share." or "Saved to Files."). The records and Settings results offer Share (primary) and Done. The simulated closed share sheet phase and "Create file again" are gone: the system share sheet opens over the result and the result stays. Share does nothing in the prototype. Native: `ShareLink` on the result.
- **Bank file import (R2F-13 to R2F-16, R2F-25).** One command name, "Import a bank file", in the Transactions More menu, the Settings Data row, the Overview and Transactions capsule, the Add File import row, and the sheet title (RU «Импортировать файл банка»). Rows state no format; the Files step footer holds the one format list (CSV, TSV, TXT, XLS, XLSX, OFX, QFX, QIF), and PDF is not offered. Failure fixtures (Wrong-format.txt, Empty.csv, Protected.xlsx; Encrypted.pdf, Scan.png, Damaged.pdf) are not in the lists. The review panel (Records and entry, "Unreadable bank file" and "Unreadable file for AI") opens each error. The balance line reads "{Account} balance after import: €2,170.00 (now €2,180.00)"; the result reads "{Account} balance: €2,170.00 (was €2,180.00)". The RU Map step title is "Столбцы". Date format, Decimal notation, and Sign convention are three menu rows in one group (`select#rec-conv-date|dec|sign`); a workbook keeps only the sign row. The header row, the origin of the mapping, and the workbook notes are one caption line joined with " · ". Native: three `Picker` rows with the menu style.
- **Voice and receipt (R2F-19).** Standalone actions (Change route, Record again, Retake, Try an example) are capsule buttons, not underlined links. The crop frame is a group of four corner buttons (22 pt, 44 pt hit region, named "Top left corner" and so on) that move by drag or by the arrow keys (4 pt steps, 0 to 60 pt inside the frame); the frame insets live in the receipt state. The image of a single receipt shows beside its values and can be closed. Several totals ask once, above Save. A denied microphone offers "Open Settings" with the settings glyph. Native: `VNDocumentCameraViewController` crop, or a drag gesture on the corners.
- **Short sheets (R2F-27).** A sheet that opens on its own keeps its content height in these cases: the explanation of an unavailable method (`rec:why`), the import result, and the export result. A level of the Settings stack keeps the shared large detent. The AI change preview stays large by the owner decision of 2026-10-04. Buy now and Decide now are in the purchase lane (hand-off). Native: `presentationDetents([.medium])` or `.height`.
- **Unrun.** VoiceOver, real touch drag of the crop corners, and Increase Contrast. Render checks: headless Chrome, light and dark, EN and RU, default and large text, one iPad profile for the AI preview.

## Design audit round 2 repair: flows and spaces (2026-10-15)

Sources: `plans/design-audit-2026-10-15.md` (prefix R2F), DESIGN.md sections 2, 4, 8, and 13, owner decision 4 of 2026-10-14 (estimates carry "≈", the word Estimate once in the hero caption). Change: `openspec/changes/archive/2026-10-15-fix-design-audit-r2-flows-spaces/`. Tests: `tools/tests/test_root_mockup_audit_oct15_r2f.py`.

- **Read-only space (R2F-01, R2F-07).** An over envelope draws no Cover action when `isReadOnly()` (the lead action already had the guard). The space label of every root screen carries one status line (`.rostat`): "Read-only space. Your role is Viewer." for a Viewer, and "Read-only space" for the Read-only review option. The empty read-only space no longer repeats that sentence; it says "Ask the owner for edit access." Native: show the role once, under the space name, and hide every editing control; do not draw a disabled Add.
- **Join, Members, Sync conflict (R2F-20, R2F-21, R2F-26).** The join preview is one card (space name, "You join as Viewer", the rights, who invited and when it ends, the privacy note), then Join and Decline, then the link field, which is empty after a successful check. The "Link checked: host · ends tail" read-out is removed. The Members page names each role once (the rights sentence belongs to the role page) and shows the Invitations group only to a person who can invite (Owner or Administrator). A sync conflict row reads "Amount · was €1,150.00 · changed 23 Sep, 18:10" for You and "... 18:32" for Anna; hidden mode masks the earlier value.
- **Trip members (R2F-04).** The member row of a person who sent money back reads "Member · paid back €10.00 · share €24.02" (RU "возвращено"). The owner row keeps "paid €48.03", the whole trip. A repayment is never a payment.
- **Forms (R2F-08, R2F-09).** The Check a purchase, Decide now, plan option, cost, scenario, comparison, and job forms (pay terms, receipt, shift, work hours) are grouped rows through `r2fFields`: the label on the left, the value or a native menu on the right, a native date or date-and-time picker with no seconds, "Required" as the placeholder of an empty required field, and the optional fields (`· optional` labels and the ids note, overtime, multiplier, order) under "More options". Plain labels replace jargon: "Price part", "Price per unit", "Months ahead", "Months to compare", "If the options differ in length", "Resale value", and shift "Starts" and "Ends" (the UTC suffix is gone). Fields that cannot apply are not drawn: a shift asks for overtime only for hourly pay, Pieces only for a piece rate, Fixed periods only for a fixed period, the comparison hides the earnings fields its basis does not use, Compare plan options appears only with two options, and Decide now starts with "Choose" (Review stays off with "Choose a decision."), showing Extra wait days only for Wait longer. The other life forms (goals, debts, assets, business) keep the plain builder. Native: use a `Form` with `LabeledContent`, `Picker` with the menu style, `DatePicker`, and a `DisclosureGroup` or a section titled More options.
- **Purchase plan page and hub (R2F-11, R2F-22).** The plan page shows the price with the "≈" mark and one caption ("Estimate · Purchase price"), the state, its own wait and decision facts (dates read "Tue 22 Sep, 09:00"), and the goal moves of this plan only; the global outcome rows stay on the hub and show only after a decision produced a figure (the "Not spent · estimate" value carries "≈"). The hub leads with the state ("1 purchase waiting · next ends Tue 29 Sep", or "Nothing waiting"), counts under Waiting and Purchase reviews carry a noun, the review date uses the app format, "System handoffs" is now "Shortcuts and Wallet", "Wait tiers" is now "Wait by price", and the "Check basis" sheet and link are "Pay and saving" (F-267 and F-268 above use the old names). The patterns page says "0 of 5 answers · patterns show at 5 answers" and "1 purchase · €3.60", and the AI sentence reads "Patterns count your answers. There is no AI explanation for them."
- **Jobs (R2F-02, R2F-03, R2F-23).** The job detail lists Gross estimate, Deductions, Net estimate, Recorded receipts, and Still to receive (never received minus net). Each estimated figure carries "≈"; the hero has the mark and the caption "Net pay · 15–22 Sep · Estimate". Shift history reads "Tue 15 Sep, 09:00 to 17:00" with the net estimate trailing. The inline title of every life detail page is the record name; the back button names the list. The job list row reads "Studio shifts / Net pay · 15–22 Sep / ≈ €435.00".
- **Fixture rows added.** Job `lf-studio` ("Studio shifts", RU "Смены в студии"): EUR 25.00 an hour from 2026-09-01, 20 percent deductions, shifts 15 Sep 09:00 to 17:00 (30 min break), 16 Sep 10:00 to 16:30 (30), 22 Sep 09:00 to 18:00 (45), no receipt: gross 543.75, net 435.00. Plan `ps-1` (Laptop) gets two options, "Kalia Book 14" (buy now, 5 Oct, resale 600.00, an item of 1,600.00 and an optional monthly care cost of 9.00) and "Kalia Book 16" (buy later, 12 Oct, resale 700.00, an item of 1,900.00), and a started wait (22 Sep 09:00 to 29 Sep 09:00, Europe/Berlin, 7 days, desire 4). The option names are product names that read the same in EN and RU. No shared space with records was added: no finding of this lane needed it.
- **Not run.** Native `Form`, `Menu`, and `DatePicker` behavior and VoiceOver; the date picker format follows the browser locale in the mockup; Increase Contrast; iPad for these flows.
- **Hand-offs from the import lane (R2F-27, R2F-13).** Buy now and Decide now open at the medium detent, and Buy now says "Choose the record that paid for this purchase, or add a new one." The account opening balance preview reads "{Account} balance after saving: {to} (now {from})".

## Design audit round 2 follow-ups (2026-10-15)

Change: `openspec/changes/archive/2026-10-15-fix-design-audit-r2-followups/`. Tests: `test_root_mockup_audit_r2_followups`. Sources: DESIGN.md sections 2, 4, and 11.

- **Accessibility size overflow (AX3, AX5).** No root screen scrolls sideways at AX3 or AX5, EN or RU, on the large or the compact profile. `fitFigures()` (after `axScale()` and `fitHeroes()`) shrinks text that cannot wrap and is wider than its line, as one unit, down to the Body size: a figure in the summary sentence, a Cash flow fact, a ring tile figure, one long word (for example «Обязательства» or «Запланированные»). It keeps the size before the fit, so a second pass starts from it, and the Cash flow readout calls it after the scrub redraws the readout. At an accessibility size the Cash flow facts and the ring tile text take a line each, and the amount of a row (`.a` and `.b`) wraps between words. The period chevrons are 44 by 44 pt at every size (`flex:none`); the period label wraps between words instead of squeezing them.
- **Sheet titles (DESIGN.md section 11, Design default of 2026-10-15).** A sheet title (`.preview-sheet .nav h2`) wraps between words and never inside a word (`hyphens:none`, `overflow-wrap:normal`), so the Russian «Добавить» no longer hyphenates at AX5. One word that does not fit shrinks to 0.7 of its size through `fitTitles()`, the rule of the large title.
- **Life and capital forms use the grouped builder.** `lfFields()` always draws through `r2fFields()`: goal, debt, investment asset, valuation record, job, business, shopping list, habit, and owned item forms, and their action forms (contribute, terms, quote, trade, shift, add item, and the rest), plus the comparison inputs of the work-time insight (`wbFields()`, and the reference hours of each chosen job). One row per field: the label on the left, the value or a native menu or date picker on the right. Fields that accept an empty value sit under "More options" (`lfOptionalIds()` lists them by field list: goal date, linked account, image, recurring contribution, minimum reserve; debt fees, minimum payment, priority, linked account; asset include, same economic position, image; and so on), so only a required field says "Required". The old label-over-field builder (`lfSelect()`, `.rec-form` for these forms) is removed. A date and time field shows no seconds. Validation, the review step, and every field id (`lf-<id>`, `wb-<id>`) are unchanged.
- **Screen names.** The rows F-265, F-267, and F-268 of the routes table use the new names: "Shortcuts and Wallet" (was "System handoffs"), "Wait by price" (was "Wait tiers"), and "Pay and saving" (was "Check basis"). The three unused Russian copy keys of the old names are removed from the artifact. `docs/purchase-decisions/screen.md` names the editor "Wait by price". The rules keep the word "tier" for one threshold ("retained tier", "lowest wait tier"); it is not a screen name.

## Form labels and optional fields (2026-10-15)

Sources: `plans/design-audit-2026-10-14.md`, DESIGN.md sections 6 and 11, and `openspec/changes/archive/2026-10-16-fix-design-audit-form-labels/` (evidence per task).

- **Labels never break inside a word.** A label of a grouped row (`.grp .cell .k`: every `r2fFields` form, the settings cells, and the other grouped pages) wraps between words. The rule is `overflow-wrap:normal`, `hyphens:none`, and `min-width:min-content`, so the longest word of a label stays whole and the value yields. The automatic hyphenation of AS-7 and the `anywhere` override of the Automation pages are removed, so «Сумма основного долга» no longer breaks inside «основного» at xxL, AX3, or AX5. One word that is wider than its whole row shrinks by `fitLabels()` (the label zooms to 0.7; at an accessibility size on down to the Body size, as a figure does), so a label never overflows. A caption (`small`) keeps its own wrap rule. Native: a SwiftUI label wraps between words and scales with Dynamic Type; no hyphenation modifier is used.
- **Label and value share the row by content (R3B-20).** In a form row (`.fcell`) the label may use the whole row width, not half. At xxL the value takes the rest of the line (at least 8 em, right-aligned) and goes under a long label, so a short label such as «Начало» shares its row with the date and «Неоплачиваемый перерыв · минут» has the line to itself. At an accessibility size the value always goes under the label. Native: a grouped form row (`LabeledContent`) lays the label and the value out the same way.
- **More options follows what the save path accepts blank (DESIGN.md section 6).** `lfOptionalIds()` now lists the optional ids by form (`kind:action`, `LF_OPTIONAL`), not by field list, because several action forms build their list inline and never matched the old list lookup. A field sits under "More options" only if its plan function accepts it blank; every other field is required or filled by default. Changes: Repayment (`pay`), the price entry (`quote`), and the business invoice, allocation, and source-record link forms were drawn with optional fields as required (a repayment correction reason, a price correction reason, the invoice due date, the client, the user tax label, and the invoice request) and now show them under "More options"; a Waive debt form keeps the reason required. The job form and the pay-terms form move "Pay amount" and "Reference hours per pay period" under "More options" (the save path accepts a job without stated pay; the work-time comparison names the gap). A blank "Repayment priority" now saves as the default 1000, like the other defaulted optional fields (it was rejected while the field sat under "More options"). Native: the same grouping, with Required shown only on the fields of the first group.

## Design audit round 3: purchase decisions and jobs (2026-10-15)

Change: `openspec/changes/archive/2026-10-16-fix-design-audit-r3-purchase/`. Tests: `test_root_mockup_audit_r3_purchase`. Sources: DESIGN.md sections 2, 4, and 7; owner decisions 4 and 12. This section supersedes the labels of the R2F purchase and job entries above where they differ (Gross estimate, Net estimate, Not spent · estimate, Fixed tier).

- **Option page (R3B-03).** The hero is "≈ €1,000.00" and its one caption reads "Estimate · 12 months · After resale". The basis rows are signed so the hero is their sum: One-time consumption, Running cost over horizon, Expected resale (−€600.00). Refundable exposure is a cash item outside that sum and sits in its own group, shown only when it is above zero. "Optional costs are not counted." shows only when the option has an optional cost.
- **Comparison (R3B-04).** The hero is the absolute difference with "≈"; the caption sentence names the option that costs more ("Kalia Book 16 costs more than Kalia Book 14", or "The options cost the same"). Each option shows "Cost after resale" (or "Cost without resale" when the comparison excludes resale) and "Cash needed now", both with "≈". The equivalent row shows only the one that applies (Work-hour equivalent or Monthly-pay or saving equivalent, "≈ 50") and the "Shown in money terms" footer shows only then; an unavailable earnings basis is stated once, in the assumptions. The review states "Kalia Book 16 costs ≈ €200.00 more".
- **Plan page after a decision (R3B-08, R3B-18).** The state line has no clock glyph. The Wait group reads "Wait ended" with "Planned end". The actions are Move to goal and Buy now after Skip, plus Reopen when no funds moved to a goal; a Bought plan offers none. Reopen (`pd-reopen`) clears the decision and returns to Waiting. The hero caption reads "Estimate · Not spent" after Skip, and the duplicate "Not spent" row is gone from the plan page. The review row and the hub row read "Not spent ≈ €1,600.00". Wait facts say "Waiting period 7 days" and "Desire at start 4 of 5".
- **Hub (R3B-12).** Outcomes lists only decided plans; a waiting plan is counted by the Waiting row.
- **Titles and back buttons (R3B-10, R3B-11).** The option page and the comparison page title themselves with the option or comparison name and return to the plan by its name. The plan page returns to Purchase decisions. `backToolbar(title, back, right, sub, label)` takes `{raw: name}` for a typed name (never translated) and a `label` for the back button. `backTarget` resolves a target with an argument, so the job page returns to "Jobs and shifts". The purchase records page (`pdShowRecords`) carries the title of its source (Small purchases, a pattern group, Similar purchases, Matching records), returns to it, shows "date · category" under each row, and says "No records to show." when empty.
- **Jobs (R3B-05, R3B-06, R3B-07, R3B-19).** The pay receipt review shows Account, Balance after ("€2,580.00 (now €2,180.00)"), "Expected net pay ≈" and "Difference from expected ≈ −€35.00". Purchase work hours read "Work hours ≈ 80 hours" with the footer "€1,600.00 ÷ €20.00 net pay an hour. Shown in money terms." (a review plan may carry `foot`); the result page keeps the same line and "Based on current pay terms." (or "Pay terms changed since this estimate."), without the repeated group heading. The seeded job name is translated in the review. The job detail reads Gross pay, Deductions (signed, "≈ −€108.75"), Net pay, Recorded receipts, and Still to receive only once a receipt exists; each shift row says "7.5 h · net after deductions". The word Estimate stays in the hero caption only.
- **Voice (R3B-15).** On the device route the path sentence reads "Speech is turned into text and analyzed on this iPhone. Nothing is sent and audio is not kept."
- **Seeded records.** `deriveFixture` gives every seeded personal record its kind (income for a positive amount, expense otherwise), so the business allocation and the owned item purchase pickers list them.

Unrun: native acceptance, VoiceOver, and iPad renders of the purchase and job pages. Renders (EN and RU, default and xxL, light and dark) are in `.local-output/fix-r3-purchase/` and are listed in the change evidence.

## Design audit round 3: text sizes and contrast (2026-10-15)

Change: `openspec/changes/archive/2026-10-16-fix-design-audit-r3-sizes/`. Tests: `test_root_mockup_audit_r3a_sizes` (headless Chrome, AX3 and AX5, large and compact, EN and RU). Sources: `plans/design-audit-2026-10-15-round3.md` section R3A, DESIGN.md sections 4, 5, 9, and 11. No color changes, so the color gates have nothing new to check; Increase Contrast was clean in the audit.

- **Words never break inside a word (R3A-02).** At an accessibility size `.app.a11y :is(#scroll, .preview-sheet) *` sets `overflow-wrap: normal`, `word-break: normal`, and `hyphens: manual`, so the row names, the sheet rows, and the stepper keep each word whole. `fitFigures()` now also runs over sheets (`.preview-sheet *`) and shrinks the one word that does not fit, down to the Body size. It measures the own text of an element only (a child with its own text is fitted on its own, so one wide figure does not shrink the words around it), and it skips a `display: contents` wrapper (no box) and hanging punctuation (`.pn`). A docked primary button (`.st-dock .go`, `.rec-dock .go`) fits its own width.
- **Rows stack (R3A-02, R3A-14, R3A-15).** A row wraps: the text sits beside the mark, the trailing figure and the Cover action go under the text, and the chevron has a trailing slot (`position: absolute`, centered, right edge). A row that carries its own action (Cover) shows no disclosure chevron at any size: at 375 pt the chevron fell to the bottom left of that row. The mark column follows `--gk` (1.35 at AX3, 1.6 at AX5, `zoom` on `.g`); inline symbols follow `--ik` (1.45, 1.9): the card header symbols, the Settings row symbols, the quick tile symbols, and the row chevron. The specificity of the row text rule is `.app.xl.a11y`, because the xxL rule `.app.xl .row-main .tx` is later in the file.
- **Sentences (R3A-09, R3A-17).** A chip name follows its sentence (`.cx-nm` is skipped by `axScale()` and `fitFigures()`, so the 21 pt shrink of the earlier build is gone). `fitChipUnit()` (called by `fitChips()`) shrinks a chip as one unit, down to 0.7, when its mark and first word are wider than the sentence. After `fitFigures()` the words, the figures (`.v`), and the hanging punctuation of one sentence take the smallest size that a figure needed: one size per sentence.
- **Separators and signs (R3A-12, R3A-13).** The separator margin of a caption part (`.capsep`) is `.8` of the scaled caption size (`--cw`), so a part that starts a line keeps its dot outside the clip. `joinFigures()` puts a word joiner after a sign that touches a currency sign and a no-break space after "≈" in the text nodes (accessible names keep the plain text).
- **Share strip and ring (R3A-07, R3A-11).** The in-bar label of a share strip is hidden at an accessibility size (the rows below carry the value). The ring of the Emergency fund tile is 3 times the text size, so "60%" and the Russian "60 %" fit in the band.
- **Charts (R3A-08).** `axChartFs()` returns 20 pt (AX3) or 26 pt (AX5), about half of the Body size. The Cash flow Over time chart, the Planning pace chart, and the Capital history use it for their value callouts (the peak amount, the pace callout, the deltas), and the SVG callouts take `--ax-cb`. Axis ticks, date labels, and the average capsule are hidden (`.lbl`, `.cash-pill`); the readout, the sentence, and "Show days as a list" carry the values. The charts are taller (210 to 220 pt).
- **Trip cover (R3A-21).** The cover art and the sticker are hidden, and the text takes the full width.
- **Week strip and controls (R3A-10, R3A-18, R3A-20).** The weekday headings show the initial (the Overview runway rule) and keep the short name for VoiceOver (`.vh`). The seven day tiles of the week strip keep a 3 pt gap at every size, so each is at least 44 pt wide at 375 pt. A segmented control is a vertical list of full-width 44 pt options at an accessibility size. A badge after a heading (`.nmark`) is an atomic inline at an accessibility size, so it wraps to the next line instead of gluing to the last word.
- **Sheet navigation bar (R3A-03, R3A-16).** At an accessibility size the bar wraps: Cancel (or the close button) and Done on the first row, the title on its own row at full width, wrapping between words. The bar items keep their size, like the root toolbar (a native bar uses the Large Content Viewer; `axScale()` skips `.nav .tb`). The sheet title scales and wraps.
- **Import stepper (R3A-04).** The stepper shows the current step only: "Step 1 of 4 · Choose file" ("Шаг 1 из 4 · Файл"). The message key is `recStepOf`.
- **AI change preview and Settings tiles (R3A-05, R3A-06).** The preview rows (`.an-pv-bar`) stack the key above the value, and the Settings quick tiles use one column, so neither scrolls sideways.
- **Docked actions (R3A-19).** One rule for forms: the primary action is docked at the bottom, one line, with the status text above it. The Cover form uses the same dock as the other forms (its `review-cover` button keeps the `disabled` attribute and adds `aria-disabled`). At an accessibility size the dock is tighter (`gap: 4pt`), the label does not wrap, and the change preview stacks Cancel above Apply.
- **Ask AI page (R3A-01).** With no composer the page no longer cancels the scroller's bottom padding (`.ai-page:not(:has(.aicomp))`), so "Choose a route" clears the tab bar at the end of the page, AX3 and AX5, large and compact.

Render evidence (ignored by git): `.local-output/fix-r3a/` (screens, 40 states at AX3 and AX5; sheets, 24 states at AX5). Known render-audit false positives stay: the collapsed toolbar title (`truncated`), the Housing chip colon tuck (`text-overlap`), the hidden date input of the record edit sheet. Not run: AX3 for the sheets, iPad profiles, VoiceOver, Reduce Transparency, Bold Text, and native checks.

## Design audit round 3 repair: shared spaces and sheets (2026-10-15)

Sources: `plans/design-audit-2026-10-15-round3.md` (prefix R3B), DESIGN.md sections 3, 4, 6, 11, 12, and 13. Change: `openspec/changes/archive/2026-10-16-fix-design-audit-r3-shared/`. Tests: `tools/tests/test_root_mockup_audit_oct15_r3shared.py`.

- **A space that holds records has the screens of Personal (R3B-01, R3B-02).** Overview, Transactions, and Analytics of a shared space, or of Personal after setup, run the same builders as the demo Personal over the records of that space. `D` stays the derived model of Personal with the demo ledger. While a space with records is drawn, `recScoped()` (around `render()` and the screen of the space) swaps `D` for `recSpaceD(sp)`, which derives the model from the records of the space only (no upcoming payments, subscriptions, budget, debts, investments, or snapshots). Outside a render `D` is Personal again, which the cross-space code (AI scope, backup, restore) reads. Transactions therefore has the period control, the scope line "7 transactions · 1–24 Sep · all accounts", the search field and filters, the day header with its total, and rows without the repeated date. Overview keeps Cash flow, Week, Top spending, Accounts, and Categories; Upcoming, Context, Insight, Net worth, Liabilities, Assets, and Goal are absent because the space has no data for them (DESIGN.md section 4: a block has no version when it has nothing true to show), and Customize stays Personal only until a layout per space persists. Analytics keeps the expense hero, the week comparison, the category breakdown, and the Cash flow and Categories reports; the insight rows, the story, the places, and the trips are Personal reports. Native: build the same view models over a space-scoped record query; do not branch the views on the space.
- **Author of a record (R3B-22).** A record of a shared space has the member id in `by`. A row ends its line with the author ("Groceries · Family account · Anna", "You" for the person), and the record page has "Added by" (RU "Автор") in the Source and dates group. A private space shows no author. Native: the record keeps its creator for the edit scope of f-070.
- **Capital (R3B-16).** The Accounts total shows from two accounts (`recCapitalRight`, and the Overview Accounts block of a space). The toolbar holds the one Add account action; the list row is removed.
- **Members (R3B-17).** An invitation reads "Invitation 1" (RU "Приглашение 1") with "Viewer · expires 1 Oct"; the "#1" is gone from the line and from the revoke label, which now reads "Revoke invitation 1: Viewer, expires 1 Oct".
- **Sheets (R3B-09, R3B-13, R3B-14).** The help line that opens a sheet has no negative top margin (`.preview-sheet .body > .st-foot:first-child`), so the first line of Record shift, Record pay receipt, and Purchase work hours shows. Voice hides the path line and Change route while it listens; the route cannot change under a recording. Voice, the receipt picker and crop, and the analysis run keep their content height (`recFitted`); the review and the form stay large.
- **Fixture rows added.** Space `family` (EN "Family", RU "Семья"), shared, members You (Owner) and Anna (Editor, RU "Анна"), account "Family account" (RU "Семейный счёт", EUR, opening 2 200.00 on 2026-09-01, default). Records `fam-1` to `fam-7` join the session ledger when the space is first read: 5 Sep income "Shared top-up" 300.00 (You); expenses 12 Sep Kalia 36.80 groceries (Anna), 15 Sep Metro cards 12.00 transport (You), 18 Sep Pharmacy 18.90 health (Anna), 20 Sep City utilities 54.20 housing (You), 22 Sep Pomo 24.00 eating out (You), 24 Sep Vela 41.30 groceries (Anna). Income 300.00, expense 187.20, difference +112.80, balance 2 312.80. The space belongs to the review scenario "Persisted spaces with records (Family)" (address key `spaces=records`), not to "Persisted spaces", so the empty Home space and every flow that counts spaces stay as they were. Render it without a script with `#screen=overview&spaces=records&space=family`; the address key `space` opens one space of that scenario.
- **Not run.** Native space-scoped queries, VoiceOver, Increase Contrast, iPad for these screens, and hidden mode of the space screens beyond the template check.

## Native tab bar (design audit round 3, 2026-10-15)

Sources: `plans/design-audit-2026-10-15-round3.md` (section "Native check (R3N)"), DESIGN.md sections 9 and 11, and `openspec/changes/archive/2026-10-16-fix-design-audit-r3-tab/` (evidence with the Simulator measurements).

- **Selected tab item (R2S-10, decided by the iOS 27 check).** The iOS 27.0 check shows that the native selected item has the selection lens and the tint only; every symbol is filled and every label has the same weight. The heavier selected symbol (`.sf-heavy`) and the 600 weight of the selected label are removed, and the tab bar template passes no class to the selected symbol. This replaces the "Selected tab cue (R2S-10)" entry of the 2026-10-14 section above. With one label weight the Overview lens is 108.3 pt on the right edge, 1.3 pt narrower than native (the tab bar test allows 1.5 pt).
- **Graphite light tint (R3N-01).** The native tab bar draws the Graphite light tint lighter than its value, so the selected label of the iOS 27.0 build was 3.79:1 on its lens. The token source (`docs/design/color-tokens.json`) now holds `#4D4D4D` for Graphite light (was `#5B5B5B`); the generated regions of the six pages and `ShellGraphiteTint` come from `tools/color_tokens.py`. The Simulator measures the selected label at 4.82:1 (a `#626264` render on the `#E5E4EA` lens). The mockup `--tint` is the token value and meets the floor with margin (the web page has no tab bar tone shift). Graphite dark (6.53:1), Slate light (6.35:1), and Slate dark (9.95:1) did not change. Increase Contrast light stays `#3B3B3B`.

## Design audit: a space shows only its own data (2026-10-15)

Sources: DESIGN.md sections 8 and 12, the shared-space rule of R3B-01 (`D.spaceId ? '' : anInsightsSection()` in the visible Analytics). Change: `openspec/changes/archive/2026-10-16-fix-design-audit-space-privacy/`. Tests: `tools/tests/test_root_mockup_space_privacy.py`.

- **Analytics of a space.** The Analytics of Family (with records) and Home no longer shows the "Personal facts" row, "Reviews to answer", "Purchase patterns", or the "Laptop plan" card. The four late wrappers of `stSpaceScreen` and `recSpaceScreen` that add them (`saEmptyBase`, `wbSpaceScreenBase`, `pdEmptyAnalyticsBase`, `pdSpaceAnalyticsBase`) now add them only when `ST.space === 'personal'`. The gate is the space, not `stOwn()`: Personal after setup has no demo records but is still Personal, and it keeps these entries.
- **Hidden amounts.** The hidden page of a space calls `privateAnalytics()` (insights with the Personal subscriptions total and the Laptop plan, the September story, and the purchase report rows) only in the Personal space. Family with amounts hidden shows the hidden lead and the note only. Native: a space shows only the reports it can build from its own records.
- **Other root screens.** Overview, Transactions, Planning, and Capital of Family and Home were checked and held no Personal data; the test keeps them so.
- **Test.** The test reads the Personal ids and names from the fixture and scans the text and the `data-action` values of every root screen of Family and Home, in EN and RU, with amounts shown and hidden. It also checks that Family keeps its own records and reports, and that Personal, with demo records and after setup, keeps its entry points.
- **Not run.** Native space-scoped queries, VoiceOver, and iPad for these screens.

## Design audit: space-owned work-time comparison and purchase decisions (2026-10-16)

Sources: DESIGN.md section 7 (owner decisions 2026-10-16), `docs/product-decisions.md` (wait tiers per space), and the section above. Change: `openspec/changes/archive/2026-10-16-add-space-owned-decision-entries/`. Tests: `tools/tests/test_root_mockup_space_decisions.py`, and the updated lists of `tools/tests/test_root_mockup_space_privacy.py`.

- **Entries in Planning.** Every space other than Personal has a "Work-time comparison" row (`insight-page:worktime`) and a "Purchase decisions" row (`pd-hub`) in its Planning. A space with data shows the comparison as its own block after the purchase blocks. An empty space (Family without plans, Home) shows both rows in one group under its empty state, so the entries exist before the first plan. Personal is unchanged: the Laptop plan card is in Analytics, and Purchase decisions is in its Planning. The comparison row reads the hours as its sub line when it has a result, "Choose a cost" or the missing basis otherwise, and "Amounts are hidden" in hidden mode. The route key `worktime` is new; `laptop` stays the Personal route, and the privacy test still forbids `insight-page:laptop` outside Personal.
- **Default cost (`wbDefault`).** The fixture cost (the Laptop plan, `AN_LAPTOP`, 1,600) is Personal only. A shared space defaults to `plan:<id>` of its first purchase plan that has a price, in euros, or to `none`. An untouched default (`auto: true`) follows the plans of the space until the person saves inputs; a saved choice stays. The cost list of the inputs shows "Choose a cost", the own priced plans, and the own records; it never shows the Laptop plan. A saved `fixture` cost outside Personal reads as unavailable ("The selected purchase is unavailable.") and never as 1,600. The page of a space with no cost reads "Choose a cost" under the title "Work-time comparison" (the plan or purchase name once chosen).
- **Whose jobs and pay.** The page and the inputs sheet show one line, "Uses your own jobs and pay" (RU "Используются ваши работы и доход"), outside Personal. In this offline artifact the jobs come from the Life tools of the open space (`lfRows('job')`); the line states the rule of the owner decision. Native hand-off: the shared-space comparison reads the viewing person's own job and pay records, which do not belong to the shared space and are not shown to its members.
- **Viewer.** A Viewer sees the entry and the page, and the inputs sheet opens the existing read-only state ("Read-only space. Ask the owner for access to edit comparison inputs.").
- **Purchase decisions in Analytics.** "Reviews to answer" (the count of reviews due) and "Purchase patterns" show again in the Analytics of every space, with the same two wrappers (`pdSpaceAnalyticsBase`, `pdEmptyAnalyticsBase`) that the 2026-10-15 section gated on Personal. The data was already per space (`pdKey`, `pdRecords`, `pdPlans` read the key of the open space), so the counts, the Waiting list, the reviews, the patterns, and the wait tiers (`pdStore(key)`) come from that space only. In hidden mode the Analytics of a space still shows no Personal report rows; the two routes show without a count.
- **Comparison basis rows (page).** The basis rows of the insight page of a non-fixture comparison are a grouped list now; bare cells lost their label and value spacing (found on the new page, "Дата сравнения24 сент. 2026 г.").
- **Copy.** New EN and RU strings: Work-time comparison / Сравнение с рабочим временем, Choose a cost / Выберите стоимость, Not chosen / Не выбрана, Uses your own jobs and pay, The selected plan is unavailable.
- **Tests.** The decisions module checks, for Family and Home in EN and RU with amounts shown and hidden, both entries and the purchase routes; that the comparison and purchase pages (`insight:worktime`, `pd-hub`, `pd-waiting`, `pd-reviews`, `pd-patterns`, `pd-rules`, `pd-challenges`, `pd-system`) hold no Personal name, id, or Laptop plan figure; the cost default (none, then the own plan, with 250 / 160 per 8 hours giving 12.5 work hours); the one-line statement; the Viewer state; the Personal default (`fixture`, 1,600); and that review and waiting counts follow the space (Family 1, Home 0, Personal its own). The comparison matrix test of a Viewer opens the page from the Planning entry now.
- **Not run.** Native space-scoped queries and jobs, VoiceOver, and iPad for these screens.

## Native space header composition (2026-10-17)

Source: DESIGN.md §3, owner decision (2026-10-16) and exact visibility qualification (2026-10-17). This section replaces the
native `navigationSubtitle` / `.largeSubtitle` menu mapping in the earlier
Settings handoff. The dated mockup review and persisted-spaces scenarios above
remain historical design evidence; they do not establish native acceptance.

- Each root uses `NativeRootHeader` to put `SpaceMenu` in its first scrollable content header below the
  native large title. The native `Menu` keeps its action capsule and a minimum
  44 pt hit region. Its single-choice `Picker` lists the active space as selected,
  followed by Settings. The leading avatar also opens Settings. The one-space
  owner decision is unchanged: no New space, Join, switching, or placeholders.
- When the menu scrolls out of the viewport, the native inline `.subtitle` shows
  the plain space name. Returning to the header restores the menu. The inline
  name is not another menu, and the expanded header has no duplicate subtitle.
- Transactions keeps its native Search drawer before the content header. Active
  Search hides the menu and keeps an existing example-data banner, including its
  action to start with the person's own data.
- Native checks must cover ordinary menu activation on every root, selected-space
  and Settings content, collapse and return on Overview and Transactions, active
  Search, and the retained example-data action. Native acceptance remains open;
  this correction records the current composition, not a completed validation.

No HTML behavior or Add sheet detent changes are included in this correction.

## Planning: Russian monetary pace labels (2026-10-16)

The short chart labels describe a money difference from uniform spending pace. Russian now uses “{value} сверх темпа” and “{value} ниже темпа”. The over-limit spoken description also uses “{ahead} сверх равномерного темпа”. English, amounts, calculations, and other translations are unchanged.

The regression checks above, below, on-pace, and over-limit source records in English and Russian at normal and larger text sizes. It distinguishes the original €187.72 pace difference from the €107.72 limit overshoot. In the isolated candidate, the two-method test first failed eight Russian subcases, then passed after only these three messages changed. The same two tests passed on the composed Main HTML in 2.063 seconds. An earlier frozen-candidate source check passed 2,966 Python tests and its package tests. The original virtual-clock batch retains all 32 captures and its two settled-motion failures; the later diagnostic failures are also preserved. On 2026-10-17 the current combined HTML (32ea222f…) passed the corrected normal-clock pinned runtime 155.0.8059.79 matrix: 32/32 compact 375pt states in 153.955s, EN/RU, L/xxL, light/dark, and all four pace cases. The original 2400ms finite-settlement and 4000ms load-window bounds remain; no app animation is changed. All actual browser exits were 0, all private profiles were removed and all 19 input guards remained unchanged. The complete caption glyphs fit their annotation, chart and unobscured viewport. Exact figures, 30.00 above/120.00 below/on-pace and 187.72 pace lead versus 107.72 limit overshoot passed; the spoken over-limit relation also passed. Both raw audits retain zero findings for these 32 states. The render worker inspected all 32 screens; the parent independently reviewed all 32 through four montages and six full-size originals, finding no new affected-caption/chart clipping, monetary ambiguity or layout inconsistency. Artifacts are in managed `.local-output/render-realclock-matrices-corrected/pace/realclock-run-1/`. This is simulated mockup evidence, not native or full-app acceptance.

## Native root header composition (2026-10-16)

The owner approved a native scroll header below the system large title. The HTML places one space command after each root title. The native candidate uses NativeRootHeader to compose SpaceMenu with optional app-provided content. List roots use a Section header; Overview keeps its current ScrollView and financial blocks. The collapsed navigation bar must keep the plain space subtitle.

The native candidate keeps the existing nativeRootHeader value as optional app content, including the isolated example banner, and reads it below the root boundary. During Transactions Search only SpaceMenu must disappear; the example exit must remain available. Closing Search must restore the Menu. The complete English and largest-Russian native journeys passed on 2026-10-18 with an exact query, one real matching record, the selected root, disclosure, Close/reopen and actual exit/relaunch checks. Each orientation starts at a fixed lifecycle boundary using the same isolated store; this does not prove continuous Search across rotation. The separate Close check restores native field focus only after query, record and exit checks. The full composed native gates remain open.

The native menu still exposes one checked current space and Settings. It does not implement the mockup's later switching, New space, or Join commands. Required validation retains the four original Menu geometry and semantic-audit cases, including all eight symmetric probes, then checks all roots, demo/search preservation and regular width. The isolated structural checks do not prove native interaction, geometry, contrast, or visual acceptance. Current native renders and the composed gates remain pending.

The five-method DOM regression failed fifty-three missing-header assertions before the HTML change, then passed unchanged in 3.886 seconds. It covers all five roots in default, hidden, empty, long-name and shared states, Search close/restoration, the checked-space and Settings commands, and retained pushed-page context. On 2026-10-17 the same five methods passed against the current combined HTML in 7.677 seconds; all four guarded inputs stayed unchanged. The earlier scoped Header render completed 62 states and passed independent review. That frozen render is historical evidence, not a current native result. The later full source check failed on two browser-test workers before reaching Swift checks; the browser-budget assertion was fixed separately. Full source and native acceptance remain open in fix-native-root-header-composition/evidence.md.

The header trigger keeps a 44-point target. Menu command rows use native iOS sizing. The iOS 27 probe measured 42 points; the shared mockup Menu keeps that height, as required by DESIGN.md. Raw small-target findings for those native rows remain visible and are intended. This exception does not apply to the header trigger or the strict native geometry probes.


## Capital: separate snapshot targets (2026-10-17)

The history chart keeps each financial mark, date, amount, route and focus/selection paint at its original data coordinate. Only colliding transparent circular hit regions separate horizontally. Each circle keeps a44pt minimum diameter and contains its complete stroked mark. Decorative axis dates remain visible and accessible but do not intercept pointer input. The existing pointer, Enter, Space and hidden-value routes remain covered by public DOM regressions.

The current combined HTML passed the pinned real-clock48-state matrix: EN/RU, compact/large/iPad regular, L/xxL, light/dark and All/recent. All264 controls and2112 radial interior ownership samples passed, with actual browser exit0, profile cleanup and unchanged19-input guards. The render worker reviewed all48 screens and found no new affected-chart clipping, moved financial mark or label defect. The parent independently reviewed all48 captures as six montages and six full-resolution originals, with no new affected-chart finding. Raw32 bounding-box overlap findings remain in the original and final audits; no auditor check is filtered or waived.

The original six RU circle intersections,54 actual date-label intercepts, five virtual-clock settlement failures and later one graceful-close transport failure remain retained. The successful follow-up changes only diagnostic receipt visibility and owned-browser close handling in ignored capture tooling; it changes no app motion or financial state. Artifacts are in managed `.local-output/render-realclock-matrices-corrected/capital/realclock-run-1/`. This is a simulated HTML mockup; native interaction, VoiceOver and the final composed repository/full-app gates are separate obligations. See `openspec/changes/fix-mockup-capital-hit-regions/evidence.md` for exact commands, results and limits.

## One processing indicator for every AI run (2026-10-17)

Source: `plans/design-audit-2026-10-17-ai-voice.md` (AV-01, AV-03, AV-16, AV-20) and `openspec/changes/unify-ai-processing-indicator/`. DESIGN.md sections 7 and 10 apply: the indicator measures nothing, and Reduce Motion shows one representative frame.

- **One indicator.** The Text card run, the receipt and file runs, and Voice listening draw the Thinking Orb of the Ask AI progress row (`orbCanvas(state)`: the 64 preset shown at 36 pt in a run row, at 64 pt inside the Voice disc). The sliding progress bar of the runs and the static waveform glyph with the timed ring pulse of Voice are gone. States: `breathing` for the Text card ("Reading your text"), `searching` for a receipt or file, `listening` for Voice. The export sheet keeps its bar: writing a file is a measured progress, not an AI run.
- **Level input.** The adapter accepts `level: () => 0..1` and scales the frame about its center by up to 10 percent. The mockup's `recVoiceLevel()` follows the word cadence of the scripted transcript (1 when a word arrives, 0 after 600 ms). Native: drive the same scale from the input level of the speech capture session (the `ios-speech` skill's AVAudioEngine tap), through a level parameter of `ThinkingOrb` in its `.listening` state. Reduce Motion keeps the static frame and ignores the level.
- **Surface ink.** `.app canvas[data-thinking-orb]` draws in `--ink`; the Voice disc canvas draws in `--on-tint`. The adapter reads the canvas's computed color and composites it over the marks (`source-atop`), so the pinned engine and its hash are unchanged; the engine's grey depth ramp becomes alpha only. Ink against Paper and the row fill is 14:1 or more and on-tint against the tint is 6.7:1 or more in every palette and appearance (3:1 floor). Native: the orb already draws in `.primary` with `OrbContrast`; inside a tinted disc use the on-tint color.
- **One player.** `orbTarget()` picks the canvas of the open sheet first, else the page canvas, which waits while a sheet, menu, lock, or setup covers it. A run that ends, stops, or closes removes its canvas.
- **Tests.** `test_root_mockup_orb_unify.py` (4 tests: the run markup for the Text card and a file, the Voice disc with its level before, during, and after words, the sheet-first target, and the source rules), `orb_player_runtime.cjs` (tint compositing and restoration, no composite without a tint, the level scale at 1 and at rest), with `test_root_mockup_orbs.py` and the embed check unchanged and green.
- **Observed in the browser** (served `docs/design`, 520 by 1000, Slate): the Text card run in light L, dark L, and light xxL (ink orb next to "Reading your text", the field and Stop unchanged, no overflow); Voice listening in light L (white orb at 64 pt inside the tint disc, the timer and the transcript under it, the dots move between two frames one second apart). The ink colors read back as `rgb(27, 32, 37)` (light), `rgb(232, 240, 246)` (dark), and `rgb(255, 255, 255)` (disc).
- **Not run.** Reduce Motion in the browser for the new runs (the adapter path is unchanged and the lifecycle harness checks it), RU, iPad, VoiceOver, the receipt run render, and any native build. The audit's AV-15, AV-17, AV-18, and AV-19 (the Voice stage, heard highlights, captions) stay open.

## Shader effects (2026-10-17)

The review key `shaderfx=on` (default off, written only when on; panel block "Shader effects") turns on three web stand-ins for the Metal effects that [shader-motion-research.md](../shader-motion-research.md) selects. The [motion-effects catalog](motion-effects.html) shows each with a live board and three frozen beats; the native handoff table is in its notes panel. All three are proposals until the owner decides; the index records them as open items. OpenSpec change `add-mockup-shader-effects`.

- **Frost reveal (effect 1).** `moPrivacy` runs `moFrost` on the lead (`#scroll .lead`) on the `show` cause and on the whole page (`#scroll`) on the new `unlock` cause that `st-unlock` adds before its render. The element returns from a 6 pt blur under a monochrome grain (`.mo-grain`, an SVG noise mask in the label color at 0.55, no color of its own) to its plain state on the Short token; the lead's money marks are excluded from the plain fade while the frost runs. Hide stays immediate. Reduce Motion: nothing plays (the §10 table keeps hide, show, and the lock immediate). Native: the lead uses a `layerEffect` with a progress argument, removed at 0. The page on unlock uses the system blur under a grain mask (`veyrandiGrain`, a color effect), because a layer effect cannot draw UIKit views (lists, forms, bars) and shows a placeholder over the whole window (2026-11-03).
- **Ink bleed (effect 4).** `moFigureState` records the envelope rows whose bar has an over segment (`over`, the `data-detail-key` values). `moFigures` compares it with the previous render through `moFlippedEnvelopes` and plays `moInk` once for each envelope that flipped from within to over, on the Medium token: the over segment is clipped by a polygon whose leading edge is a fixed set of offsets (`moInkClip`), the stand-in for the noise mask. A first view, a hidden state, a render without a flip, and Reduce Motion play nothing. Native: `colorEffect` with a progress argument per flipped envelope id, removed at 1.
- **Scrub lens (effect 3).** `cashPreview` calls `cashLens`: while a pointer is down on the slider (`CASH_TAP.down`, set on pointerdown and cleared on pointerup and pointercancel), a 36 pt circle at the slot of the selected day magnifies a copy of the columns by 1.35 inside a clip with a hairline rim (`.cash-lens`); the marks outside do not move and the readout stays the source of truth. Release, the settle render, Reduce Motion, and the key off remove it. Native: `distortionEffect` centered on the touch, `maxSampleOffset` radius × (1 − 1/scale).
- **The scan sweep (effect 2)** was wired on 2026-10-18 after the owner decision: see "Document runs show the scan sweep (2026-10-18)" below.
- **Tests.** `test_root_mockup_shaderfx.py` (7 tests): the key default, round trip, and rejection of other values; `moFlippedEnvelopes`; the panel buttons, the app flag, and the index control; in headless Chrome the frost keyframes and grain on show and on unlock, nothing with the key off or Reduce Motion; one bleed animation of 350 ms per flipped envelope and none on a second render; the lens only while the pointer is down. `test_mockup_motion_effects.py` (6 tests) covers the catalog.
- **Observed in the browser.** Recorded in the OpenSpec evidence of `add-mockup-shader-effects`.
- **Not run.** Native timing and energy, VoiceOver, iPad pointer and keyboard paths for the lens, the receipt surface for the sweep, Increase Contrast with the grain.

## Ask AI provenance footer (2026-10-17)

Source: `plans/design-audit-2026-10-17-ai-voice.md` (AV-05) and `openspec/changes/add-ask-ai-provenance/`. DESIGN.md section 7 (evidence-linked results) and section 10 (the Confirmed save checkmark draws once).

- **The footer.** Every answer with a shown claim ends with one status line after the claims and the warnings and before Details: "Checked against 23 records · On this iPhone", or "Checked and corrected against 23 records · OpenAI" when a claim was corrected (RU «Сверено с вашими операциями (23 операции) · На этом iPhone», «Сверено и исправлено по вашим операциям (…) · OpenAI»). The route word is the device line or the recipient of the cloud route. Hidden mode keeps the count and the route. An empty scope or an answer with every claim withheld shows no footer. The source sentence, the identity, and the cutoff stay behind Details.
- **The check.** The footer's checkmark draws once when the answer first appears (the `rec-draw` motion of the Saved state, 0.35 s) and is static on every later render of the same answer (Details, hidden mode, review controls) and under Reduce Motion. The result object remembers that it drew.
- **Native candidate.** A `Label` in the footnote style under the claims of the answer view with `Image(systemName: "checkmark")` drawn once through a trimmed path animation on first appearance, `accessibilityAddTraits(.updatesFrequently)` off, `role: status` as an accessibility announcement of the completed check; the count comes from the validated result, the route word from the route of the run.
- **Tests.** `test_root_mockup_ai_provenance.py` (2 tests: text, role, order, draw once, hidden mode; a corrected claim, a cloud route, an empty scope, Russian). `test_root_mockup_audit_oct14_as.py` (AS-27 Details behavior) and `test_root_mockup_p1.py` unchanged.
- **Observed in the browser** (light L, Slate, EN): the footer under the two claims of the September answer with the check and "Checked against 23 records · On this iPhone"; Details below it.
- **Not run.** RU render, dark, xxL, VoiceOver, native.

### Decisions applied (2026-10-17)

The owner accepted the four effects the same day (DESIGN.md sections 5, 9, and 10; the decision log). The root now matches the decisions: the frost runs on the hero, the sentence values, and the tile figures (`.lead .hero, .lead .sent, .tile .hero`), not on the chart; the lens sits above the axis; the Planning lead has the new 14 pt spent-versus-limit bar (`plLeadBar`, a design default that shows without the key) and the ink bleed plays on its over part only, the envelope rows update at once. The key `shaderfx` stays off by default because the browser stand-ins are approximations, as `glassfx` is; the native build has no key. The document run moved from the orb to the scan sweep on 2026-10-18 (`adopt-document-scan-sweep`, the section below). OpenSpec change `add-mockup-shader-effects`, tasks 7.


## Ask AI questions computed from the scope (2026-10-17)

Source: `plans/design-audit-2026-10-17-ai-voice.md` (AV-04) and `openspec/changes/compute-ask-ai-suggestions/`. DESIGN.md section 4 (the summary sentence with one chip) and section 7 (an AI dialogue inherits an explicit data scope).

- **The questions.** The idle page offers three questions built from the facts of the scope: the spend question ("What did I spend in September?"), the largest category change of the Week over week comparison ("Why did Eating out rise €107.50 last week?", with the category as a sticker chip; "fall" when it fell; in the Week view, where no comparison exists, the largest category of the scope stands in: "Why is Groceries my largest category (€90.95)?"), and the monthly subscription cost ("What do my subscriptions cost a month (€62.87)?"). The figures come from the same snapshot the answer uses. The change request row ("Move the market record to Travel") stays as the fourth row and the entry to the change preview. A question starts a request with its plain sentence; the group shows on an empty conversation only. Hidden mode keeps the words and drops the figures. RU: «Почему расходы на Кафе и рестораны выросли на … за прошлую неделю?», «Почему … моя крупнейшая категория (…)?», «Сколько стоят мои подписки в месяц (…)?».
- **Placement.** The group takes the free space above it (`margin-top: auto` in the page's flex column) and sits 12 pt above the composer at every height, where the thumb is; nothing scrolls to reach it.
- **Native candidate.** A `VStack` of three `Button` rows in a grouped background pinned above the composer with `safeAreaInset(edge: .bottom)` or a `Spacer` in the page's `VStack`; each row is `Text` with an inline `Image` chip (the sentence style of the Overview lead); the sentences are `LocalizedStringResource` with the category name and the formatted amount as arguments; hidden mode selects the figure-free resource. The facts come from the same scope snapshot the answer validates against.
- **Tests.** `test_root_mockup_ai_suggestions.py` (3 tests: the four rows and their actions, the computed sentences against the comparison and the snapshot, the chip, a question starting a run and the group leaving, hidden mode, the Week fallback, Russian, the anchoring rule). `test_root_mockup_signature.py` changed on purpose: the empty page lists four suggestion actions.
- **Observed in the browser** (light L, Slate, EN, after a reload): the four rows above the composer with 199 pt of free space above the group and the group 32 pt above the composer's top edge; the Eating out chip in the sentence (`--chipc` `#8E7002`); hidden mode: "Why did Eating out rise last week?", "What do my subscriptions cost a month?". The pane was hidden for the screenshot, so the geometry was read through `getBoundingClientRect`.
- **Not run.** RU render, dark, xxL, VoiceOver, native.

## The Thinking Orb as the AI mark (2026-10-17)

Source: `plans/design-audit-2026-10-17-ai-voice.md` (AV-02), the owner decision of 2026-10-17 in DESIGN.md section 7, and `openspec/changes/adopt-orb-ai-mark/`.

- **The mark.** One static frame of the `working` orb at 20 pt, drawn by the engine through `drawThinkingOrbMark` after each render and composited with the surface ink, marks Ask AI in the Analytics toolbar (next to its label; the accessible name stays "Ask AI"), the AI analysis row of Settings, and the On-device model row. The mark canvases use their own attribute (`data-orb-mark`), so the one animated player (`orbTarget`) ignores them. Where the engine is absent, the canvas is an empty decorative box and the names carry the meaning.
- **Subject glyphs.** The data-path line of the Text card, Voice, receipt, and file sheets starts with the lock (`lock.fill`) on the device route and the outward arrow (`arrow.up.right`) on a cloud route (`recPathGlyph`). The Choose a route cell of an unavailable method uses the route-choice glyph (`slider.horizontal.3`). No sparkle glyph remains in the app layer.
- **Native candidate.** `ThinkingOrb(state: .working, size: .inline, isActive: false)` as the label image of the Ask AI toolbar button and as the `Label` icon of the two Settings rows (a paused frame, `accessibilityHidden`); `Image(systemName: "lock.fill")` and `"arrow.up.right"` on the data-path captions by route. The Norn companion is not used (DESIGN.md section 9).
- **Tests.** `test_root_mockup_ai_mark.py` (3 tests: the toolbar and the two rows, the route glyphs by route, the sparkle-free source), `orb_player_runtime.cjs` (the one-frame mark with its tint), `test_root_mockup_orbs.py`, `test_root_mockup_orb_unify.py`, `test_root_mockup_settings.py`, and `test_root_mockup_audit_oct14_as.py` green; `test_root_mockup_records.py` recorded in the evidence.
- **Observed in the browser** (light L, Slate, EN): the Ask AI capsule shows the small dotted orb before its label (212 inked pixels on the 40 by 40 device-pixel canvas, computed color `rgb(27, 32, 37)`), no sparkle; the AI analysis row of Settings carries the mark in its icon column.
- **Not run.** Dark, xxL, RU, VoiceOver, native.

## Review request: the data envelope (2026-10-17)

Source: `plans/design-audit-2026-10-17-ai-voice.md` (AV-11) and `openspec/changes/redesign-review-request-envelope/`. DESIGN.md signature move 1 (a quantity is an ink fill on a neutral track) and section 7 (consent and the data path).

- **The envelope.** The sheet opens with one sentence ("23 records with their amounts, dates, and categories go to OpenAI. Everything else stays on this iPhone."; RU «23 операции с суммами, датами и категориями отправляются OpenAI. Всё остальное остаётся на этом iPhone.»), a two-column ledger (Sent: the category totals, the records with their fields, the other spaces and domains of the scope, the question; Not sent: every excluded name with its count or None), and the fact bar with the share of data kinds that are sent (3 of 14 on the default scope, 21.4 percent, with the accessible label "3 of 14 kinds of data are sent"). The ledger and the groups read one list (`aieSentExtraLabels`, `aitExcluded`), so they cannot disagree. The detail groups, the route sentence, Choose another route, and the docked Send follow unchanged. Hidden mode keeps names and counts; the bar drops its fill and label as every fact bar does.
- **Native candidate.** A `VStack` header above the `Form` sections: `Text` in the headline style, an `HStack` of two `VStack` columns of `Text` rows in the footnote style, and the fact bar as a `Capsule` track with an ink `Capsule` fill and an `accessibilityLabel` with the share; the lists come from the same request-scope model the sections read.
- **Tests.** `test_root_mockup_review_envelope.py` (2 tests: position, sentence, columns, counts, fill, label, hidden mode; Russian). `test_root_mockup_p1.py` review tests (`-k Review -k review -k sent`) unchanged and green; the full module recorded in the evidence.
- **Observed in the browser** (light L, Slate, EN): the envelope at the top of the sheet, 423 pt high, the fill at 21.4 percent; the Where it goes group follows.
- **Not run.** RU render, dark, xxL, VoiceOver, native.

## Voice: the stage, the captions, and the heard marks (2026-10-17)

Source: `plans/design-audit-2026-10-17-ai-voice.md` (AV-15, AV-17, AV-18), the owner decision of 2026-10-17 in DESIGN.md section 6, and `openspec/changes/refine-voice-entry-stage/`.

- **One Start.** The disc is a decorative stage (`div`, `aria-hidden`): the microphone when idle, the listening orb while listening. Start and Stop stay in the dock, as Save and Analyze do; the idle caption reads "Say what you paid, when, and how much" (RU «Скажите, что вы оплатили, когда и сколько»). The timer is a 13 pt caption under the stage.
- **Heard marks.** On the device route, while words arrive, each candidate amount and each date word in the live transcript is a `mark.rec-heard` on the neutral fill (`recHeardMarkup`): "Coffee **4.00** **today**, lunch". The mark says heard, not understood: no card, no claim, the review decides. After Stop, the docked Analyze counts the heard amounts ("Analyze · 1 heard", RU «Анализировать · распознано: 1»). A cloud route shows plain text and the plain Analyze until the review; hidden mode shows the masked transcript without marks and keeps the count.
- **Native candidate.** The stage is a `ZStack` of a `Circle` and either `Image(systemName: "mic")` or `ThinkingOrb(state: .listening, size: .regular)` with the capture level; the live transcript is an `AttributedString` whose heard ranges carry a background run (`SpeechTranscriber` gives the volatile and the finalized ranges; the amount and date candidates come from the same detector the review uses); the count is the number of amount candidates in the final transcript. The owner decision gates the marks to the device route.
- **Tests.** `test_root_mockup_voice_stage.py` (2 tests: the stage, the captions, the marks, the count; the cloud route, hidden mode, Russian). `test_root_mockup_orb_unify.py` green; `test_root_mockup_records.py` recorded in the evidence.
- **Observed in the browser** (light L, Slate, EN): idle with the microphone stage and the caption; listening with the orb, the small timer, and the two heard marks; the transcript phase with "Analyze · 1 heard" in the dock.
- **Not run.** RU render, dark, xxL, VoiceOver, native.

## AI analysis route facts and the change preview's Apply (2026-10-17)

Source: `plans/design-audit-2026-10-17-ai-voice.md` (AV-13, AV-14) and `openspec/changes/refine-ai-settings-and-preview/`. DESIGN.md section 7 (the change preview) and section 10 (Amount update, AI package preview, Confirmed save).

- **Route facts.** Each cloud route row of the AI analysis page shows "Recipient: {recipient} · Paid by: {payer}" under its name (the short payer table `AIT_PAYER_SHORT`: your ChatGPT plan, your API account, your OpenRouter account; RU «ваш план ChatGPT», «ваш API-аккаунт», «ваш аккаунт OpenRouter»). The On this device row shows the inline breathing orb (the 20 preset at 20 pt) when the model is ready and keeps its reason sentence with no orb when it is downloading, unsupported, off, or in another language. The Off row is unchanged. The review sheet keeps the long payer sentences.
- **The preview's sentence and Apply.** The move sentence shows both categories as chips ("Move €52.75 from [Groceries] to [Travel]."; the Russian pattern drops the quotes around the source). On Apply, a saved row shows a checkmark that draws once (the `rec-draw` motion of the Saved state) before the word Saved; a later render of the same result shows it static, as does Reduce Motion. The changed digits of a recomputed total roll with the hero digit motion (`moRollText`, the Amount update rule); in the one-package example the preview already shows the projected totals, so Apply confirms the same figures and nothing rolls. Reduce Motion keeps every figure static.
- **Native candidate.** The route rows are `LabeledContent` with a two-fact caption; the device row's icon is `ThinkingOrb(state: .breathing, size: .inline, isActive: isReady)`. In the preview, the sentence uses the summary sentence builder with two chips, the Saved row draws `Image(systemName: "checkmark")` with a trimmed path on first appearance, and the totals use `contentTransition(.numericText())` with `animation(.default, value:)`, which is static under Reduce Motion.
- **Tests.** `test_root_mockup_ai_settings_preview.py` (2 tests: the four route captions, the device orb by readiness; the two chips, the saved row's once-drawn check, the roll helper marking changed digits and staying static under Reduce Motion, the unchanged totals of the package). `test_root_mockup_settings.py`, `test_mockup_design_audit_p1.py`, and `test_root_mockup_audit_oct14_as.py` green; `test_root_mockup_p1.py` recorded in the evidence.
- **Observed in the browser** (light L, Slate, EN): the AI analysis page with the breathing orb on the device row and the facts under the four cloud rows; the preview with two chips in its sentence; after Apply the Saved row with the check (`an-pv-res saved draw`).
- **Not run.** RU render, dark, xxL, VoiceOver, native.

### Apply replay correction (2026-10-17)

The result's `drawn` flag was read but never consumed. The bounded correction sets it after all saved rows are generated, so the first render draws every saved check and a later render keeps it static. The unchanged replay test reproduced the defect; the original two tests and 116 related tests then passed. Pinned Chrome 155.0.8059.79 on ignored original and patched copies confirmed the same behavior in light EN Slate at L and xxL: original `draw` stayed true on both renders; patched `draw` changed from true to false. Both chips, Saved, its check and totals (€190.35 and €52.75) stayed unchanged. Both patched screenshots were inspected; no runtime error or horizontal overflow was found. Full browser artifacts and source hashes are in `.local-output/overview/native87-browser-proof-corrected.1792265580605084000/`.

An earlier browser probe failed before the scenario because an unnecessary base tag changed the file URL used by History. That setup failure remains recorded separately and proves no product behavior. These checks prove browser DOM state and static preview rendering only. Native behavior, temporal animation quality, RU, dark and assistive-technology checks remain unverified by this correction.

## Ask AI progress line accumulates what was established (2026-10-17)

Source: `plans/design-audit-2026-10-17-ai-voice.md` (AV-06) and `openspec/changes/accumulate-ask-ai-phase-line/`. DESIGN.md section 7 (the validation is the differentiator of Ask AI) and section 10 (the indicator does not measure and does not animate text).

- **The line.** The second line of the progress row gathers what the run has established, joined with " · ". Preparing and sending: "Read 23 records". Generating on a cloud route: "Read 23 records · Sent to OpenAI". Validating: "Read 23 records · Sent to OpenAI · Checking 2 amounts"; on the device route there is no sent part ("Read 23 records · Checking 2 amounts"). The sent part shows from the generating phase, because the request is only sent when the sending phase ends. The number in "Checking" is the count of claims that carry an amount, taken from the answer the run will deliver (an extra budget claim gives 3); an empty scope has no claim and shows no checking part. Hidden mode keeps the counts. A retry still ends the line with "· Attempt 2". The first line (the phase text), the orb, and Cancel are unchanged.
- **Words.** EN "Read {count}" (was "Reading {count}"), "Sent to {recipient}", "Checking {count}" with "1 amount" and "2 amounts". RU «Прочитано: 23 операции», «Отправлено: OpenAI», «Проверяю: 2 суммы» («1 сумма», «5 сумм»). The key `anAiReading` keeps its name.
- **The Draft tag.** No change in behavior: the provisional card keeps its thin Draft, not checked tag from the generating phase through validating, and the delivered answer has no Draft tag; the provenance footer of AV-05 ("Checked against 23 records · …") stands in its place and the answer shows its validated amounts. Tests now pin the handover. No typing, reveal, or stagger.
- **Native candidate.** `ThinkingOrbStatusRow` takes a `[String]` of established facts instead of one count and draws them in the secondary `Text` joined with a middle dot (one `Text` built from the localized parts so VoiceOver reads the line as the status). The run model exposes `readCount`, `sentRecipient?`, and `checkingAmountCount?` as phase facts; the amount count is the number of claims in the pending answer. Strings are `LocalizedStringResource` with plural variations in the String Catalog (EN one/other, RU one/few/many/other).
- **Tests.** `test_root_mockup_ai_phase_line.py` (6 tests: the cloud ladder with the first line and Cancel at each phase; the device route without a sent part; an extra claim, hidden mode, and the plural helper; an empty scope; Russian with the plural forms; the Draft tag, the footer, no Draft tag in the final answer, and the answer id after delivery). Changed on purpose: `test_root_mockup_p1.py` (`test_hold_pace_advances_one_phase_per_step_with_orb_state_and_status_text`, "Read 23 records") and `test_root_mockup_signature.py` (the progress row text "Preparing the requestRead 23 recordsCancel").
- **Observed.** Rendered markup through the Node harness only (hold pace, each phase, EN and RU).
- **Not run.** Browser rendering (width of the longest cloud line at xxL and in RU, wrapping), dark, Reduce Motion, VoiceOver, native.

## Ask AI citations as chips with inline evidence (2026-10-18)

Source: `plans/design-audit-2026-10-17-ai-voice.md` (AV-07 and AV-08) and `openspec/changes/refine-ask-ai-citations/`. DESIGN.md section 7 (evidence-linked results) and section 9 (the restrained sticker chip).

- **No strip in the card.** The answer card no longer opens with the "Housing 54.60%" share strip and its caption "Share of recorded expense", which the Analytics screen behind the page already shows. The card now opens with its first claim. The strip leads the Evidence sheet of the category claim ("Housing is the largest category"), above its "Checked against your records" line and its source rows; the Evidence sheet of the total claim and of the budget, subscription, and planned claims has no strip. Hidden mode shows no strip in the card, and not the empty track it showed before.
- **The citation chip.** Each shown claim ends with a sticker chip built by `chip(id, text)`: the category claim takes the identity color and glyph of its category (the Housing chip for the Housing claim), and every other claim takes the neutral tone (`--c-uncat`, the dashed circle glyph). The visible text is the citation number (1, 2, ...), printed in the chip; the CSS counter is gone. The button around the chip keeps the 44 pt target and its accessible name "Evidence: <claim text>" (RU «Основание: …»). It carries `aria-expanded` and, while open, `aria-controls` for the rows.
- **Inline rows.** A tap on the chip (`aie-cite:<claim>`) opens the top three source rows of that claim under the claim and under its correction note (`aie-cite-rows`), then a "Show all {count}" button (`aie-evidence:<claim>`, RU «Показать все ({count})») that opens the existing Evidence sheet; closing the sheet returns focus to Show all. A second tap closes the rows and the chip keeps focus. Each claim opens on its own. A record claim (total, category) shows record rows through `aieRecordRow`, so a row opens the record page like a row of the sheet; the budget, subscription, and planned claims show the first three cells of their sheet. `aieSources(claim, result, limit)` returns the rows and the full count for the sheet and for the inline rows.
- **State.** The open claims live in `AIE.cites` (a set of claim ids), not in the result. A render, the Details toggle, hidden mode, and a language change keep or hide them without changing the result; a new run and a delivered answer clear them. Hidden mode shows no chip and no rows. No animation was added, so Reduce Motion needs nothing.
- **Native candidate.** In the answer view each claim ends with a `Button` whose label is a `ChipView` (the sticker chip of the summary sentence) with the citation number and `.accessibilityLabel("Evidence: \(claim)")` and `.accessibilityAddTraits(.isButton)`; the open state is a `Set<Claim.ID>` in the view model, cleared when a new result arrives, with `.accessibilityValue` expanded or collapsed. The rows are `ForEach(claim.sources.prefix(3))` with the same row view as the Evidence sheet, and "Show all N" presents the sheet. The chip keeps a 44 pt tap area through `.contentShape` or a minimum frame.
- **Tests.** New `test_root_mockup_ai_citations.py` (7 tests: no strip in the card and the strip in the category Evidence only; chip classes, number, tone, and accessible name; three rows, Show all, the sheet, focus return, collapse, and the retained result; a budget claim; reset on a new answer and on Ask again; hidden mode; Russian). Changed on purpose: `test_root_mockup_audit_oct14_as.py` (AS-27: the citation action is `aie-cite:`, the chip prints its number, the 44 pt rule replaces the CSS counter rule), `test_root_mockup_p1.py` and `test_mockup_readiness_ai.py` (open the rows before the sheet; the citation text is its number; hidden mode has no strip), `test_root_mockup_signature.py` (the card has no strip; hidden mode has no empty track).
- **Observed.** Rendered markup through the Node harness only (EN, RU, hidden mode, the review resets).
- **Not run.** Browser rendering (the chip inside the 44 pt target, the rows on the card fill, wrapping at xxL and in RU, light and dark), Reduce Motion, VoiceOver, native. The total claim chip uses the neutral dashed circle glyph; a dedicated neutral glyph is open.

## Document runs show the scan sweep (2026-10-18)

Owner decision of 2026-10-17 (DESIGN.md section 10, the processing indicator): the indicator follows the input kind. The Text card and Voice keep the Thinking Orb (`recRunBody`, the Voice disc); a document run (a receipt, a photo, a bank file) shows the scan sweep on the document. OpenSpec change `adopt-document-scan-sweep`.

- **Markup.** `recRxRunBody` draws the document inside `.rec-scan` (`aria-hidden`): the receipt sketch of the sample (`recRxSketch`) for a receipt, a document card (`.rec-doc`, text lines, the file name below) for a file; the band `.rec-sweep` is 24 pt tall in the label color at 12 % with hard edges (DESIGN.md section 9). The status row (`.rec-run`, `role="status"`, "Reading the receipt" or "Reading the file", RU "Читаю чек" and "Читаю файл") and the Stop button are unchanged; no orb canvas is in the sheet, so `orbTarget` keeps the page orb waiting while the sheet is open (AV-01).
- **Motion.** `recSweepMount`, called in `render` next to the orb player, starts one WAAPI animation: the band travels the height of the box plus its own height in 1.2 s, linear, and repeats; it is registered in `MO.running`, so the next render (the result, a failure, Stop, a review change) cancels it with `moCancel`. With Reduce Motion (`prefersReducedMotion`, the review key `motion` or the system setting) the markup carries `.still` and the band stands at 40 % of the height; nothing starts. Native: `colorEffect` on the preview with a `time` argument from `TimelineView(.animation(paused: !isRunning))`, as the motion-effects catalog states.
- **Processing tokens (2026-10-18).** `--mo-scan-cycle:1.2s` and `--mo-ease-scan:linear` on `:root` supply the cycle and curve through `moMs` and `moVar`. The five transition duration tokens stay unchanged. The mount has no duplicate time or curve literal.
- **Tests.** `test_root_mockup_document_sweep.py` (7): a file run and a receipt run draw the band and no orb, Stop removes the band, Reduce Motion keeps it still, the Text card keeps the orb, the Russian status, and the mount through the motion module. The real-browser regression checks default and changed CSS token values, Stop cancellation, and no animation with Reduce Motion. `test_root_mockup_orb_unify.py` expects the orb for the Text card only.
- **Token correction review.** The document module and three motion-token guards passed (10 tests). Four run-state renders cover normal and xxL text with full and reduced motion; their render audits found no issues or script errors. Full-motion capture pauses the actual band at 400 ms before the example's 900 ms result, so it is a representative frame, not a performance measurement. Independent Preserve critique completed two rounds without an actionable finding. The isolated correction source passed the full repository check: 3131 Python tests, 2760 Swift tests and 94.05 percent production coverage against the 94.02 floor. This does not claim a native UI pass.
- **Earlier Overview-branch token regression check (2026-10-18).** The original no-literal motion test failed on the scan loop’s `duration: 1200`. The earlier candidate token inventory, no-literal guard, and resolved sweep timing passed (3 tests); the document, orb-unify, orb, and AI settings preview modules pass (16 tests). The loop still resolves to 1,200 ms, linear, with infinite iterations. The one-shot Saved check state is preserved. A subsequent single-launch pinned-Chrome check passes four L/xxL full/reduced-motion cases; parent inspects the complete contact sheet and confirms the document, status, and Stop remain visible. The duration, curve, loop, static 40 percent position, and containment checks pass with the original completion timer. This is mockup frame and DOM evidence, not native or temporal-motion acceptance. The earlier candidate used `--mo-dur-scan`; the merged source uses only `--mo-scan-cycle` for this processing period.
- **Observed in the browser.** Recorded in the change evidence.
- **Not run.** VoiceOver, the native run, Increase Contrast over the receipt sketch, a photo taken with the camera (the library path is the fixture).


## Ask AI: a spoken question from the composer (2026-10-18)

Source: `plans/design-audit-2026-10-17-ai-voice.md` (AV-09), the owner approval of 2026-10-17, the owner decision paragraph in DESIGN.md section 7, and `openspec/changes/add-ask-ai-voice-question/`.

- **The microphone.** The composer of the Ask AI page has a `button.aimic` (`data-action="ai-voice"`) before the send arrow: a 44 by 44 pt target with the `microphone` glyph in the secondary label color, accessible name "Ask by voice" (RU «Спросить голосом»). The Off route draws no composer, so it draws no microphone.
- **Question mode of the Voice sheet.** The button opens the same sheet object as Add > Voice (`REC.ai`, `source: 'voice'`, `recVoiceBody`, `recTextBody`) with `REC.ai.ask = true`. The title reads "Ask by voice" (RU «Спросить голосом»). The stage, Start and Stop, the heard marks of the device route (not on a cloud route, not in hidden mode), the timer, and the transcript field with Record again are those of Voice. Different in question mode: no "Saves to" line, no heard count in the dock, a docked action "Ask" (RU «Спросить») instead of "Analyze", the field labelled "Question" with the placeholder "Ask about this scope", and a 200 character limit, the limit of the composer.
- **Ask.** `rec-ask` checks the transcript like Analyze (an empty field keeps the sheet and marks the field invalid), drops the sheet object, closes the sheet, and calls `aitStart(text, el, true)`, the one entry of a typed question. The cloud route opens the Review request with the spoken text and sends nothing before Send; the device route runs to the answer. No AI draft review opens, and no draft or record is created. As after a typed question, the composer is empty and the bubble holds the question.
- **Discard.** Close or Back with a transcript asks the existing question "Discard this text?" (Keep editing, Discard); with no transcript the sheet closes at once. No new copy: the smaller change.
- **Availability.** `ai-voice` uses `recMethodState('voice')`. A denied microphone, unavailable speech, a device route that is not ready, or an offline cloud route opens the existing explanation (`recWhyBody`) with the title "Ask by voice". In that explanation the group "Other ways to add" is dropped (those ways add records), and the fix "Type instead" is `rec-ask-type`: it closes the sheet and focuses the composer. The permission prompt of the first Start and its Don't allow answer keep the question explanation too.
- **Hidden mode.** The live transcript is masked and has no marks, as in Voice. The question is run, and the existing rule `aitKeep` does not keep a question with digits while amounts are hidden, so the bubble shows no spoken amount (it falls back to the default question text of the answer state, as it does for a typed question). Turning hiding on after the answer clears the digits from the bubble. The existing bubble rule "Amounts are hidden" is unchanged.
- **Native candidate.** A trailing `Button` in the composer (`Image(systemName: "mic")`, `.accessibilityLabel("Ask by voice")`, 44 pt frame) presents the Voice sheet with a `VoiceSheetMode.question` value. The sheet reuses the capture and transcription of the Voice entry method (iOS 26 `SpeechAnalyzer` with `SpeechTranscriber`, `AssetInventory` for the model, `AVAudioEngine` input; see `.agents/skills/ios-speech/SKILL.md` for the names). The docked action calls the same ask function as the composer's send action with the transcript, so the Review request, readiness, and the run have one entry. Question mode skips the draft extraction step and the destination line. The microphone and speech permission rules are those of Voice.
- **Tests.** New `test_root_mockup_ai_voice_question.py` (11 tests: the button, its name and order; the question stage, the title, the dock, the absent Saves to line, the 200 limit, Ask on the device route to the answer with no draft or record; an empty transcript keeps the sheet; Ask on a cloud route to the Review request and Send; no marks on a cloud route; the discard question; the denied and unavailable explanations with their fixes; the denied permission prompt; the Off route; hidden mode; Russian). Unchanged: `test_root_mockup_voice_stage.py`, `test_root_mockup_signature.py` (one failure from another session's uncommitted scan band, see the evidence), `test_root_mockup_audit_oct14_as.py`, `test_root_mockup_p1.py` (AiTrust, P1Hygiene), `test_root_mockup_records.py` (voice tests), `test_root_mockup_localization.py`, `test_root_mockup_actions.py`, `test_root_mockup_settings.py`. No expectation was changed.
- **Observed.** Rendered markup and events through the Node harness only (EN, RU, hidden mode, the cloud review).
- **Not run.** Browser rendering (the microphone inside the composer pill, the 44 pt target, the title in RU, wrapping at xxL, light and dark), VoiceOver, Reduce Motion, the full `test_root_mockup_records.py` module, native.

## Ask AI: the Analysis runs link in the lead (2026-10-18)

Source: `plans/design-audit-2026-10-17-ai-voice.md`, AV-10 ("Analysis runs" sits inside the conversation). OpenSpec change `move-ask-ai-runs-link`. This supersedes the end of the 2026-10-14 AS-3 bullet ("After a run, one Analysis runs row sits between the conversation and the composer"); the Settings AI page keeps its row.

- **What changed.** After a run, the lead of the Ask AI page shows a tertiary text link under the route line: "Analysis runs · N" (RU «Запуски анализа · N»), N is the number of runs the person can see. It is a `button.ai-runs` with the action `ax-history`, the same action as the old row, so the runs sheet, a run's detail, and the follow-up flow are unchanged. The link has no fill and no chevron, the type of the route line (13 pt, the lead caption color; 16 pt at xxL), and a 44 pt minimum height. It shows only when at least one run exists and stays when the route is Off (the runs are stored on this iPhone). The grouped row between the conversation and the composer is removed. The message is one string with a `{count}` value (`aiRunsLink`, EN and RU).
- **Where it lives.** The AI session lane that wrapped `aiPage` to insert the row now inserts the link at the end of the lead (before the page body). `aiPage` itself has no run knowledge.
- **Settings.** The Settings AI page keeps its History group with the Analysis runs row (`st-runs`). It is not changed.
- **Native candidate.** In the lead of the Ask AI screen, below the route `Button`, a `Button` styled as plain text (`.buttonStyle(.plain)`, `Text("Analysis runs · \(count)")` as a localized format with a count argument, caption type, `frame(minHeight: 44)`) that pushes the same runs destination as the Settings row. Hide it with `if runs.isEmpty == false`. The accessible name is the visible text. No new destination or model.
- **Tests.** New `test_root_mockup_ai_runs_link.py` (6): no link before a run; the link in the lead after the route line with its text, one `ax-history` entry on the page, none in the page body; the link opens the runs page and the count reads 2 after a second run; the Off route keeps the link; Russian; the 44 pt, no-fill rule in the stylesheet and the Settings row source. One expectation changed on purpose: `test_root_mockup_audit_oct14_as.py` (AS-3) asserted the row between the answer and the composer; it now asserts the link in the lead and no `ax-history` in the page body. Unchanged and green: `test_ai_session_workflows.py`, `test_root_mockup_ai_suggestions.py`, `test_root_mockup_ai_provenance.py`, and the P1 AiTrust, AiEvidence, and P1Hygiene classes. `test_root_mockup_signature.py` has one failure, `SoftContinuityMotionTests.test_no_literal_curve_or_time_is_left_in_any_motion_of_the_file`, from another session's uncommitted scan-band code, not from this change.
- **Observed.** Rendered markup and events through the Node harness only (EN, RU, the Off route, a second run).
- **Not run.** Browser rendering (the link under the route line, the 44 pt target, wrapping of the RU text, xxL, dark), VoiceOver, native.

## The route promise once per surface (2026-10-18)

Source: `plans/design-audit-2026-10-17-ai-voice.md` (AV-12) and `openspec/changes/state-route-promise-once/`. DESIGN.md section 7 (consent and the data path).

- **What changed.** "Veyrandi never switches to another route or provider by itself." (RU «Veyrandi никогда не переключается на другой способ или провайдера сам.») and the short "Veyrandi did not switch routes." (RU «Veyrandi не менял маршрут.») each appear at most once on a surface. The Review request sheet lost its standalone foot sentence; its intro, the envelope, and the Choose another route cell carry the meaning. The rejected-key failure banner lost the short sentence. No string was added or removed from the catalogs.
- **Surfaces that keep the sentence.** The AI analysis page of Settings keeps the long promise as the foot of the route group, the place where a route is chosen (once). On the Ask AI page, the banner of a cloud failure that offers a route action or a retry keeps the short sentence once: rate limit (Try again, then Choose another route), credit used up (Choose another route), no answer yet and offline (Review and try again), and the unavailable cloud route (Choose another route). The prior-attempt lines ("Attempt 1 · Too many requests") and the canceled block never carry it, so a second attempt page still shows it once.
- **Surfaces that lost it.** The Review request sheet (all four cloud routes) and the Key rejected banner, whose only action is Replace the key (it opens the AI analysis page, which shows the long promise). A device-route failure never showed it.
- **Native candidate.** The route `Picker` section footer on the AI analysis screen keeps the long sentence; the failure banner view appends the short sentence only for the failure kinds whose recovery is a retry or a route choice, and the request review `Form` has no footer text for it.
- **Tests.** `test_root_mockup_route_promise.py` (6 tests: Settings page 1; the review sheet 0 on openai, anthropic, openrouter, and chatgpt; rate, credit, timeout, offline 1 and key 0, page-wide and in the banner; the second attempt page 1 with one prior line; unavailable 1 and canceled 0; Russian for the Settings page, the review sheet, and a credit failure). Two expectations in `test_root_mockup_p1.py` changed on purpose: the review test no longer expects the long sentence, and the failure-kinds test expects no short sentence for the key. `test_root_mockup_review_envelope.py`, `test_root_mockup_settings.py`, `test_root_mockup_audit_oct14_as.py`, and the P1 AiTrust, AiEvidence, and P1Hygiene classes are green.
- **Observed.** Rendered markup and events through the Node harness only (EN and RU).
- **Not run.** Browser rendering (the shorter sheet, banner wrapping, dark, xxL), VoiceOver, native.

## Voice: the transcript phase layout (2026-10-18)

Source: `plans/design-audit-2026-10-17-ai-voice.md` (AV-19), DESIGN.md section 6, and `openspec/changes/refine-voice-transcript-layout/`.

- **What changed.** After Stop, the Voice sheet (the entry mode, and the question mode of the Ask AI composer) has a header row above the field: the label "Transcript" (RU «Расшифровка») at the left and the Record again button (RU «Записать снова») at the right. The button keeps its action `rec-voice-again`; it is a text button in the tint color with no capsule fill and a 44 pt target (`.rec-fhead`, `.rec-fhead-label`). Under the field there is one caption, the data-path line with its subject glyph (`recPathCaption`: the lock on the device route, the arrow to a recipient). The Change route button no longer follows the caption in this phase. The Saves to line stays last in the entry mode; the question mode has none. Hidden mode and the Analyze count ("Analyze · 1 heard") are unchanged.
- **Where Change route stays.** The Text card (with Try an example), the idle Voice stage, the receipt and file methods (`recPathMarkup` keeps the button), the explanation of an unavailable method (`recWhyBody`, the cell "Choose a route"), and Settings. The route is chosen before recording; after Stop the sentence only states where the text goes.
- **Native candidate.** A `HStack` header above the transcript `TextEditor` with a `Text("Transcript")` in the secondary label color and a trailing `Button("Record again")` using `.buttonStyle(.borderless)` with a 44 pt minimum height. One footnote `Label` under the field with `Image(systemName: "lock.fill")` or `Image(systemName: "arrow.up.right")` and the route sentence; no Change route control in this phase. Strings are `LocalizedStringResource` in the String Catalog (EN, RU).
- **Tests.** New `test_root_mockup_voice_transcript.py` (8 tests: the entry mode order of header, field, one caption, Saves to line, and dock; Record again returning to the idle stage that keeps Change route; the cloud route caption with the arrow glyph; the question mode with no Saves to line; the Text card unchanged; hidden mode; Russian; the stylesheet rules for the row and the 44 pt button). No existing expectation changed: the Text card, the idle stage, and the unavailable-method explanation keep `rec-fix:route`, and no existing test expected it in the transcript phase. `test_root_mockup_voice_stage.py`, `test_root_mockup_ai_voice_question.py`, `test_root_mockup_ai_mark.py`, `test_root_mockup_orb_unify.py`, `test_root_mockup_audit_oct15_r3sheets.py`, `test_root_mockup_audit_r2_flows_entry.py`, and the Voice and Text card tests of `test_root_mockup_records.py` are green (results in the evidence).
- **Observed.** Rendered markup, events, and the stylesheet text through the Node harness only (EN, RU, the cloud route, hidden mode).
- **Not run.** Browser rendering (the row and its alignment with the field text, the 44 pt target, wrapping of the RU label and button at the iPhone width, xxL, dark), VoiceOver reading order, native.

## Review drafts: the summary sentence (2026-10-18)

Source: `plans/design-audit-2026-10-17-ai-voice.md` (AV-21), DESIGN.md section 4 (summary sentence), section 6 (review state), section 10 (no reveal), and `openspec/changes/sentence-review-drafts-summary/`.

- **What changed.** The Review drafts sheet of the Text card and Voice no longer opens with the bold header "Found 2 items in your text" (RU «В тексте найдено: 2 элемента»). It opens with one summary sentence: names and amounts in the label color, connective words in the secondary color, and one category chip when every item shares the category. Two expenses in one category: "Two expenses: coffee €4.50 and lunch €12.00, both Eating out." (RU «Два расхода: coffee 4,50 € и lunch 12,00 €, оба в Кафе и рестораны.»). One item: "One expense: coffee €4.50 in Eating out." (RU «Один расход: coffee 4,50 € в Кафе и рестораны.»). Three items in one category end with "all Eating out" (RU «все в»). Income only: "One income: salary €2,400.00." (RU «Один доход: salary 2 400,00 €.») with no chip, because the noun already says it. Mixed kinds say "item(s)" (RU «элемент»), and a planned payment, a refund, or a transfer is never called an expense.
- **The default voice sample.** It parses to three cards, not two: Coffee and lunch (Expense, Eating out) and internet (Planned payment, Subscriptions). The sentence is "Three items: Coffee €4.00, lunch €12.00, and internet €30.00." (RU «Три элемента: Coffee 4,00 €, lunch 12,00 € и internet 30,00 €.») with no chip, because the categories differ.
- **More than three items.** "5 items: coffee, taxi, and 3 more." (RU «5 элементов: coffee, taxi и ещё 3.»), with ", all {chip}" (RU «, все в {chip}») when the category is shared. The long form drops the amounts so that a sentence holds at most three figures (DESIGN.md section 4). Up to three items, the count is a spelled-out word in the secondary color, so the three figures are the amounts.
- **Decisions and hidden mode.** A card that is unchecked, has no amount, or is a possible duplicate is counted and named without its amount ("Two expenses: coffee €4.50 and dinner, both Eating out."); an unchecked card loses its amount from the sentence and gets it back when it is checked. Hidden mode shows no amounts ("Two expenses: coffee and lunch, both Eating out."); the Selected row and the Save selected label keep their counts. A span that was not understood follows as a second sentence, "1 not understood." (RU «Не распознано: 1.»), which replaces "2 items found, 1 not understood". When every card is removed, the sentence reads "No drafts left." (RU «Черновиков не осталось.»), with Undo below.
- **Kept.** The legend line, the Selected row, the "Not understood" group, the cards, the dock, and the focus target `#rec-sum`. The receipt and file reviews keep their own summary lines (`recFoundIn`, `recFoundSome`).
- **The From quote.** The highlight (`mark.rec-span` in `.rec-src`) keeps its place under each text card. Its fill is `color-mix(in srgb, var(--tint) 14%, transparent)`, the tint of the selected card ring, and the text keeps the label color. The worst contrast of the label color over the fill, across every palette and the surfaces in `color-tokens.json`, is 15.2:1 in light, 10.5:1 in dark, 14.8:1 in Increase Contrast light, and 8.2:1 in Increase Contrast dark (floors 4.5:1 and 7:1). No token changed. The cards have no stagger and no reveal.
- **Native candidate.** One `Text` built from an `AttributedString` or a localized `Text` interpolation in the summary sentence style (Geist semibold at the Title 2 size, `.primary` for the names and amounts, `.secondary` for the connectives), with the category chip as the existing inline sticker view. The nouns and the "both", "all", and "in" joins are String Catalog plural variations (EN, RU) with the three-item and long forms as separate keys. The quote highlight is `Text` with a `.background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 4))` on the quoted run and `.primary` for the text. Tint at 14 percent follows the token, not a literal.
- **Tests.** New `test_root_mockup_review_summary.py` (15 tests: two expenses with one chip, the legend and the Selected row, three expenses with "all", the three-item voice sample without a chip, the long form with and without a shared chip, mixed categories, income and one item, a missing amount and an unchecked card, the not-understood sentence, no drafts left, hidden mode, Russian, the quote fill rule, no animation on the cards, and the quote under each card). Expectations changed on purpose in `test_root_mockup_records.py`: the four summary strings that read "Found 3 items in your text", "2 items found, 1 not understood", and "Found 2 items in your text" (twice) now read the sentence; the order check of the not-understood group compares against the first card, because the sentence now names the first item; and the Russian ellipsis test reads `recFoundSome` because `recFound` is removed with the header. Results are in the evidence.
- **Observed.** Rendered markup, events, and the stylesheet text through the Node harness only (EN, RU, hidden mode).
- **Not run.** Browser rendering (the sentence at 22 pt in the sheet width with the sticker chip and its hanging period, wrapping of long names and of the RU sentence, the quote fill on each palette, dark, xxL, AX sizes), the token matrix gate (no token changed), VoiceOver reading of the status sentence, native.

## Native charts (2026-10-19)

Sources: the owner request to implement every mockup chart natively with its interactions and motion, DESIGN.md sections 4, 5, 9, 10, 11, and 12, `docs/design/chart-recipes.md`, the chart functions of this artifact, `upcoming-calendar.html`, and the OpenSpec change `openspec/changes/implement-native-charts/` (its `design.md` holds the deviation table and `evidence.md` the checks). Mockup revision read: `dbf3c51f`.

- Kit: `Sources/VeyrandiUI/Charts/` holds the shared geometry (1-2-2.5-5 axis steps, line runs at missing values), the style constants (track alpha 8 and 14 percent, stroke widths, gaps, opacities), `NativeShareTrack`, `NativePlannedStripes` (135 degree, 5 pt period), `NativeChartReadout` (the Health header idiom of `cashReadout` and `scRead`), and `NativeTrendLineChart` (the trend-line rule of section 5: neutral earlier periods, tinted heavier current period with an end dot, breaks at a missing value, tap selection with a second-tap clear, an audio graph).
- Planning: `paceChart` and `budPace` are `NativeBudgetPaceChart` in the budget detail (cumulative daily step line from a new public `BudgetEngine.dailySpending`, the effective capacity as the limit rule, a today marker, a readout with Spent and Left or Over, a period stepper bounded at the data bounds, Show days as a list); `mini` is `NativeBudgetBar` on every expense-limit budget row of Planning and the Overview Budgets block. The even-pace line, tick, and Ahead status stay out until the domain defines the basis (section 5).
- Capital: `netWorthChart`, `capitalHistory`, `capitalRanges`, and `capitalSnapshotList` are `NativeNetWorthHistoryChart` in the Net worth detail (six month ends and today, the recent range only when covered, selection with the readout, the inline Snapshots list); `balanceBar` is `NativeCapitalBalanceBar` (no hatched converted part: the projection carries no converted share); `capShareTrack` is a `NativeShareTrack` under each asset row; `ovLiabilitiesTile` and `ovGrowthTile` now follow the trend-line, zero-line, and dashed-missing-track rules.
- Records: `recAcctHistoryBlock` is `NativeBalanceHistorySection` on the account page in a window about 1100 pt wide or wider (section 11), with the Opening, Lowest, and Latest rows; the current month is the tinted period. `anFactBar` is `NativeOverviewHoursBar`.
- Subscriptions: `scChart` and `scRadar` are `NativeRadialPlanChart` on the new Subscription costs page (By month and By subscription, readout, spoke buttons, rows with share tracks, other-currency rows outside the plot, the 12 months after the current month); `swPriceChart` is `NativeSubscriptionPriceHistory` in the subscription detail; `svCalendar`, `svStream`, `svShare`, `svPerSeg`, and `svWhatIf` are the cost views of the page. `svByType` needs a stored subscription type and `svCompare` needs persisted actual links; both are deferred. The Transactions day-total bar of the 2026-10-08 row above no longer exists in this artifact and was not built.
- Checked and unrun: `evidence.md` of the change lists the host suites, the Simulator typecheck, the lint gates, the composed checks, and the renders and Simulator lanes that did not run.

## Decorative space avatar at large text (2026-10-29)

Sources: DESIGN.md sections 3 and 9, the existing fixed `.av` disc and glyph styles, and the `stAv` decorative mark.

The body-text scaler now excludes `.av`, as it already excludes other chrome and symbol artwork. The aria-hidden mark stays inside its fixed disc. The complete space name, grapheme selection, command target and colors stay unchanged.

Pinned Chrome 155.0.8059.79 renders at AX5 confirmed the original 54 pt text box exceeded the 36 pt disc. The corrected 21 pt text box fits on phone and iPad in English and Russian. Six existing Settings, grapheme and adaptive tests passed; token checks and the token matrix passed. Original and corrected captures are retained in `.local-output/settings-avatar-held-20261029/`.

This is browser evidence. Native avatar layout and spoken output were not checked by this correction. The original ResizeObserver warning is addressed by the separate delivery-phase correction below.

## Summary chip resize delivery (2026-10-29)

The chip ResizeObserver now schedules `fitChips` in the next animation frame. It does not change the observed sentence while ResizeObserver delivers its notification. Initial rendering, font readiness, chip fitting and error reporting keep their existing paths.

An original browser trace identified a finite self-resize: the Housing chip changed sentence height inside the callback and caused the delivery warning. The normal, uninstrumented reproducer fails the new browser regression before the correction and passes after it. Eight phone/iPad, English/Russian and normal/AX5 comparisons retain exactly the same sentence, values, chip choice and settled geometry; corrected runs report no errors. Scoped summary/adaptive and token checks pass. Evidence is in `.local-output/settings-resizeobserver-held-20261029/`.

The chip/colon box intersection remains intentional padding overlap under DESIGN.md section 4; the exposed original and corrected text have distinct glyphs. These browser results do not establish native SwiftUI behavior.

## Simplicity standard caption sweep (2026-11-03)

Source: the simplicity standard of DESIGN.md section 1 (owner decision, 2026-11-03), with the section 5 direct-label rule and the section 12 balance-label rule of the same date. The app layer drops each label that only explains the layout, each tagline, and each helper line that restates a rule. The Russian copy of each removed string goes with it.

- Layout captions removed: the sentence keys under the renewal calendar, the charge stream, and the share of the month; "Solid: recorded. Dashed: planned." under the comparison with the last 12 months, which keeps its series labels with their values and the partial-September note; the radial plot note when fewer than three subscriptions exist (the rows carry the values); "Choose a record from the list…" and "Show amounts with the eye button…" in the iPad detail pane, which keeps its title; the eye-button sentence in the hidden-amounts note and sheet, which now read "Amounts are hidden"; "Select rows to see the new balance."; "Change books with the space picker."; the "Still using this?" helper; the default-order note of the entry defaults; "This method is ready. Open it to continue."; the "This guide shows how…" openings of the unavailable guide sheets.
- Helper text removed: the setup intros of the currency and account steps; the date part of the opening-balance help line in setup and in Settings, where the field label now reads "Balance on 24 Sep 2026, EUR" and the help line keeps only "A card debt is a negative number."; the rename notes of accounts and default categories; the service-picker note; the Possible matches rule; the Could save, Overlaps, and Paid from footers (the Could save header keeps the yearly amount); "Review before saving." (the scope line keeps the space); "Amounts are hidden" no longer adds the hidden-marks sentence on Planning, Capital, and the record lists; the empty what-if headline.
- The Hide amounts row in Settings drops "Same as the eye button and More." and keeps "Also hides signs and values that show an amount."; an unused "Tap to start" Russian entry goes. `tools/screen_text_lint.py` found both.
- Placeholders replace two helper lines: the positive carry cap field shows "No cap", and the price-each field of a planned event shows "Unknown". `recField` gains an optional `ph` placeholder.
- Life tools and automation drop nine notes that state an internal rule or an instruction: checkpoints, fee inputs, optional costs, StoreKit configuration, the action graph, saved references, the opaque shortcut, and the purchase-match helper. The Buy now list header now reads "Paid with" and stays when no candidate exists; an optional cost row reads "Optional · not counted". Consequences, privacy disclosures, read-only limits, errors, and states stay: "A trigger is not proof of payment…", "Estimates do not guarantee affordability.", and "Turn off overlapping triggers in Shortcuts." remain, the last as the only route to stop duplicate captures.
- Empty states keep the state and the action: each life-tool list says only "No records yet." above its New button, "No shifts or receipts yet.", and "No repayment plan is saved for this debt." The buttons name the next step.

Simulated outcomes are unchanged: no write, calculation, or route changes. Unrun: native rendering, VoiceOver output, and Dynamic Type on device.

## Subscription cost views after the calibrated design review (2026-11-03)

Source: the `design-reviewer` calibration run of 2026-11-03 (`docs/design/review-evals/results.md`), DESIGN.md section 1 (Simplicity standard, neutral-first color), and `docs/design/chart-recipes.md` (subscription review and cost views).

- What if: "Leave out of the plan" is the visible header of the toggle group; the reassurance footer "A what-if only…" is removed. The headline stays empty until a subscription is left out.
- The readout at rest shows no second "Next 12 months" line; the hero keeps the scope once.
- The planned series of the 12-month comparison, its legend sample, and its end dot use chart ink (`--ink`); the dash stays the planned cue.
- One rule each: a large charge is EUR 20.00 or more (`SV_LARGE`) in the renewal calendar and the charge stream; a bold month is above the average at the whole-euro precision that the tile shows (`svUnits`).
- No month name is fixed in copy: the share rows read "Of {month} spending/income" from the ledger month (`svShareSpend`, `svShareIncome`); the partial month is the state "Last 12 months, recorded so far" on the legend row, and its note is removed.

Evidence: `python3 tools/mockup_shots.py` renders of the cost page top, renewal calendar, comparison, and What if at L and xxL, light and dark, EN and RU. Unrun: native rendering and VoiceOver output.

### One label for Retry (2026-11-03)

- The retry commands of first-account setup, the failed text analysis, the offline receipt, and the Ask AI rate limit read Retry (Повторить), as the other retry commands do. The `label-synonym` rule of `tools/screen_text_lint.py` reports Try again as a whole label.
- Navigation: the actions and their return paths do not change.

Evidence: `python3 tools/screen_text_lint.py --check` exits 0; the Ask AI failure test reads Retry. Unrun: a render of the four states.
