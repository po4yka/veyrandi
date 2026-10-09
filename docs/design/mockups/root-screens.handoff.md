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
| Review overlays and the Add chooser | Native sheet, Form, Picker, and TextField | Keyboard, validation, dismissal, and draft ownership; the Records and entry section lists the entry surfaces |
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
tracks respect the visible Cash flow block and the selected mode, Over time or Flow.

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
On the Ink lead in light appearance, everything that renders inside the lead (the Analytics category rows, section headers, tiles, tracks, hairlines, and chevrons) reads the lead ink tokens, so the page label tokens never draw dark text on the near-black sheet. In native code the Ink lead is one surface with a dark `ColorScheme` environment for its subtree (`.environment(\.colorScheme, .dark)`), so rows keep semantic label colors and no row needs a custom ink. The Paper lead is unchanged. Ink remains a proposal.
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
| Planning | Month calendar, Edit budget | Month calendar is the agenda month sheet |
| Capital | Snapshots, Valuation basis; Add account, Reorder accounts | The same routes as Show as list and the Info button; Add account opens the account level of the Records and entry section |
| Analytics | Compare periods, Categories report, Export report | The comparison and the categories report of the Analytics lane; Export report opens the export level with the scope This report |
| Record page | Change category, Duplicate, Record a refund, Save as template, Split (or Undo split), Create PDF; Move to Trash (destructive) | Move to Trash keeps its confirmation; Record a refund and Split need an expense, and a read-only space keeps none of the changing commands |
| Subscription page | Open merchant; Pause, Cancel subscription (destructive) | A read-only space keeps Open merchant only |
| Trip page | Hide amounts; Link existing records, Close trip | A read-only space keeps the privacy action only |

A read-only space removes Select, Import statement, Trash, Edit budget, and Add
account from the root menu. Edit budget is the only root menu command that is
still a product command outside this preview: it stays reachable and opens a
one-line "Not available in this preview" sheet. Select, Import statement,
Export records, Export report, and Add account work (see Records and entry). Settings, appearance, and
membership stay with the space menu (DESIGN.md §3), not with More.
`tools/tests/test_root_mockup_more_menu.py` checks the items per screen and
locale, the keyboard, focus return, the Trash route, and the read-only set.
Native menu geometry, VoiceOver menu announcement, and the pointer hover state
on iPad remain unrun.

## Settings, spaces, setup, and app lock (2026-10-08)

Every root screen now has a glass avatar with the space monogram at the leading
toolbar edge. It opens one Settings sheet, the "consistent account or space menu"
of DESIGN.md §3. The space subtitle under the large title keeps a quick switcher
menu (spaces, New space, Join with an invitation, Settings) that aligns with its
leading edge. The avatar placement is a proposal in the notes panel and in the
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
| Space avatar on every root toolbar | Leading ToolbarItem Button with the space monogram; accessibility label "Settings and spaces · Personal" | The label names the current space; Close returns focus to the avatar |
| Space subtitle menu | navigationSubtitle with a Menu: spaces with a checkmark, New space, Join, Settings | Selecting a space closes Settings, empties the old content at once, and resets every scroll position (§4) |
| Settings sheet | Large sheet with a NavigationStack and a Form | Sections in order: spaces; Hide amounts and the lock; This space · name; You in name; You · all spaces (Sync and backup is its first row, because backup, sync, and connections belong to the person on all spaces, DESIGN.md §12; its second line shows the sync status); Help |
| Scope pages | NavigationLink destinations with Toggle, Picker (inline), and LabeledContent | A switch row is one control with role switch; a choice row is a radio in a radiogroup |
| Appearance, Language and region | Picker rows that write the person-wide settings | Theme and palette change the app at once; System follows the iPhone appearance (the preview reads `prefers-color-scheme`, and the review panel Appearance keys set the theme radio); Harbor is the accepted default and the first palette row; language and week start follow the review keys |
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
reachable and open a "Not available in this preview" level with Back. Import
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
for budgets, subscriptions, and valuations. Statement import, account entry, and
Select were deferred then and are now in the Records and entry section. Still open: the RU xxL compact tab bar
labels collide, and one RU xxL compact Overview amount overflows; both are the
same on the base commit and lie outside the settings lane.

## Thinking Orbs processing example (2026-10-08)

In Analytics, open **Ask AI → Try processing example**. The review panel's
**Processing example → Start example** opens the same flow. Select any of nine
states, Inline 20 or Regular 64, Pause motion, or Reduce Motion. Complete example
replaces the row with the existing fixture answer; Fail example replaces it with
an error and retry; Cancel shows “Canceled. Nothing changed.” No timer advances
workflow stages. No microphone, provider, account, or financial write is used.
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
| Cover (also the trip page lead) | A `ZStack(alignment: .topLeading)` with a solid `Color`, a decorative `Image` for the artwork, and text | Solid palette middle color (Lagoon `#087F8C`, Verdant `#76B798`, Twilight `#526CCB`, Copper `#BD7E60`; Harbor `#26808F` is a proposal). Artwork: Lucide luggage drawn about 112 pt (128 pt at the larger text size) in the pale color (`#78DEC7`, `#C1E3B8`, `#BDA9E8`, `#E5BA96`, Harbor `#8FD3DD`), cropped 20 pt at the trailing edge and 24 pt at the bottom, never under text because the text column stops 104 pt before the trailing edge of the cover. Cover ink: white on Lagoon, Twilight, and Harbor (4.75, 4.81, and 4.60 to 1); near black `#1C1C1E` on Verdant and Copper (7.29 and 5.12 to 1). Name 20 pt semibold (24 pt at the larger text size), dates 15 pt, days hero Geist Bold 34 pt (40 pt) with the unit at 20 pt (24 pt). No gradient, no photo, no opacity ramp. The cover keeps its colors in both appearances | The cover is the trip page title: the name is the heading. The days hero is "9 days to start" for VoiceOver. A cover photo or map can replace the artwork later without changing the text layer |
| Sticker tile on the cover (proposal, existing) | An `Image` in a rotated rounded square with a white 2.5 pt keyline | 36 pt, 34% radius, deep palette color, -6 degree tilt, shadow 0 3 6 at 28% black, trailing top corner of the cover, only in the sticker chip style. The flat style (the default) draws the cover alone | `accessibilityHidden`; the name carries the meaning |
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
| Subscription mark (Planning block, Overview block, section sheet, Analytics source rows, subscription page title) | The tile of the Subscriptions category color with the item Lucide symbol (music, zap, smartphone), or the sticker below | Flat style: the 40 pt tile of the category color with the item glyph. No brand color is invented: the fixtures name no known merchant, so the rule "a known merchant shows its logo on a disc in the brand color" (section 5) is not exercised; a real merchant logo needs a logo source and a brand color that keeps its distance from the category and status colors | The row title names the item. Upcoming shows the ring in the same color, so the hue links both lists |
| Die-cut sticker (proposal): record detail lead, subscription marks, trip mark on the Analytics report list; sticker chip style only | An `Image` in a `RoundedRectangle` rotated -6 degrees with a 2.5 pt keyline in the surface color and a soft shadow | Tile 34 pt in the 40 pt column (48 pt in the 56 pt lead), 34 % corner, solid identity color, on-identity glyph 20 pt (26 pt), stroke 2.2. Keyline fill is the surface color (white on the Paper lead). Shadow 0 2 5 at 24 % black on the page, 0 3 6 at 28 % on the Paper lead, none in dark and on the Ink lead. The trip mark uses the deep palette color like the cover sticker; in the flat style it is a neutral tile. Category rows stay flat | `accessibilityHidden`; the name carries the meaning. The flat style draws the flat tile at the same footprint, so the layout does not change between styles |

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
| Ask AI page | A pushed `NavigationStack` page with a native back button; a scope capsule `Button`; a message list; a bottom composer | Scope capsule 44 pt high with the period, space, currency, and account scope and a chevron; it opens the data scope sheet. Question bubble: 20 pt corner, fill 3, at most 80 % of the width, 17 pt system font, trailing. Answer: a 26 pt card on fill 2, 16 pt inset, evidence strip first (16 pt, the real category strip), then the sentence 17 pt, then a 13 pt secondary source line that names the response as a fixture and a 44 pt "Show records" button. Progress row: 26 pt corner, "Reading 23 records" and a 44 pt Cancel. Composer: 52 pt field on fill 2, one 36 pt tint circle with `arrow.up` in a 44 pt hit area, the one prominent control. Suggestions in the empty state: a grouped inset list with a 56 pt row and an answer-type glyph | The progress row is a `status` element. Hidden mode keeps the neutral strip track and the sentence "Amounts are hidden. Financial details and derived facts are hidden too." and drops the source route. The change request shows its category move and one capsule that opens the preview sheet; nothing applies before Apply. The review panel holds the shortcuts to the empty, reading, answer, unavailable-provider, and recategorize states |

Open items for the native slice. The layout was checked in a browser render at 440 and 375 pt, light and dark, L and xxL, English and Russian, and hidden mode; native Dynamic Type, VoiceOver, and the sticky composer is checked in a browser render only (pinned directly above the tab bar, also for a short answer) and is unrun natively. The fixture answer is derived from the local ledger, so it shows no "Provisional" word; the streamed provisional state of section 7 needs the provider contract. The "new" state is local to the preview. The suggestion list offers two questions because the fixture supports two responses. Hidden Analytics keeps the Insights section and the September story row, so their hidden variants are reachable: the fact card keeps its track and drops the figures, and the share row is left out because it names a category chosen by rank. The story source rows carry the exact share of the largest category and the days left. The Ask AI scope capsule uses the lead ink on the lead fill, and an empty question is not sent.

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

## Soft continuity motion (signature move 7, 2026-10-08)

The root mockup shows the motion that DESIGN.md section 10 asks for, as a review aid with one set of tokens: the `--mo-*` custom properties on the page root. The browser timing does not establish native timing. The real values come from an `ios-motion-design` plan and a check on a real screen. The Motion control in the review panel (Full and Reduced, address key `motion`, read by the root mockup only) and the system Reduce Motion setting both replace each change at once, with a 0.1 s crossfade for the tab lens and the chart. The motions apply DESIGN.md section 10, section 5 (scrub), and section 6 (Add zoom). The only proposal is the set of timing constants, which section 10 does not approve. The design hub sets the same `motion` key from its review bar and replays the same `--mo-*` tokens in its motion board, which also shows a goal-reached specimen that this mockup does not have yet.

| HTML surface | Native candidate | Sizes, curves, and color roles | Accessibility, Reduce Motion, and hidden mode |
| --- | --- | --- | --- |
| Motion tokens | One `enum Motion` with static `Animation` values: `Motion.fast`, `.short`, `.medium`, `.long` as `.smooth(duration:)`, and `Motion.select` as `.spring(duration: 0.35, bounce: 0.1)` | Durations 0.12, 0.2, 0.35, and 0.45 s. The settle curve never passes its end value. Only the selection curve bounces, by about 0.1. The browser curves are cubic-bezier stand-ins for the springs. No motion adds a color | Every custom animation reads `@Environment(\.accessibilityReduceMotion)` and uses `nil` or a 0.1 s `.opacity` transition. A new animation is a local, interruptible `withAnimation` tied to one state change, never a loop |
| Tab lens | The system `TabView` draws and moves its own selection; do not rebuild it. A custom bar would use a `matchedGeometryEffect` lens with `Motion.select` and `.symbolEffect(.bounce, value: selection)` on the new symbol | Lens 54 pt high with a 27 pt corner inside the 31 pt bar corner (31 minus a 4 pt inset), fill 2, tint symbol. The screen body swaps at once, as `TabView` does: no crossfade and no slide | The selected trait comes from `TabView`. Reduced: the lens appears with a 0.1 s opacity change. No haptic beyond the native tab feedback |
| Segment thumb | `Picker` with `.pickerStyle(.segmented)` moves its own thumb; the HTML thumb is the stand-in | 28 pt high with a 14 pt corner inside the 16 pt track. Travels from the old segment to the new one on `Motion.select`. The labels and the control keep their place | The selected trait and the group label are unchanged. Reduced: the thumb is already in place |
| Hero figure after a period step, a save, or a data change | `Text(value, format:)` with `.monospacedDigit()` and `.contentTransition(.numericText(value: amount))` inside `withAnimation(Motion.medium)`; a sign, currency, unit, or Incomplete change uses `.contentTransition(.opacity)` | Only the changed digits move, 0.9 em up over 0.35 s on equal tabular widths. The currency and the sign never roll. A save plays once, when its sheet closes. No motion on a first view, a tab return, a space change, or a show after hidden mode. Sentence values crossfade over 0.2 s | The `accessibilityLabel` holds the final value at once; the roll is not spoken. Reduced: the final value at once. Hidden: the hidden figure never rolls |
| Over time columns after a period step or a data change | Swift Charts `BarMark` with a stable identity per week and series inside `withAnimation(Motion.medium)` | Each mark changes from its old to its new height in 0.35 s and never passes through zero. A mark with no old value appears without growth. Income and Expense keep their colors | The week list and the readout stay the exact equivalent. Reduced: immediate values. Hidden: the tracks stay and the marks stay hidden |
| Chart frame on a mode or range change | A fixed-size container, with both charts in a `ZStack` and `.transition(.opacity)`, and the container height changed inside `withAnimation(Motion.medium)` | The old chart fades out in 0.12 s and the new one fades in over 0.2 s after a 0.12 s delay. The frame height moves in 0.35 s with no overshoot, no growth from zero, and no stagger. The hero, the sentence, and the scope caption do not move | Show as list stays the accessible equivalent. Reduced: one 0.1 s opacity change with no height change |
| Over time scrub | `chartXSelection(value:)` with a `LongPressGesture(minimumDuration: 0.25)` sequenced before a `DragGesture`, a `RectangleMark` band in fill 2, and `.sensoryFeedback(.selection, trigger: selectedWeek)` | A touch and a hold of 0.25 s, then a drag. The band (10 pt corner, the height of the column) snaps to a covered week in 0.2 s and the reserved readout crossfades in 0.12 s with `.contentTransition(.opacity)`. The marks keep their colors. A drag over an unavailable week keeps the last selection. Release keeps the selection and shows the Selected card actions | The week buttons and chips stay as the non-gesture path, with `accessibilityChartDescriptor` for the chart. The readout stops announcing during a drag and announces the final week. Reduced: the band jumps and the readout changes without a crossfade. Hidden: no scrub and no band |
| Add sheet | `.matchedTransitionSource(id: "add", in: namespace)` on the toolbar Add item and `.navigationTransition(.zoom(sourceID: "add", in: namespace))` on the sheet content, with `.presentationDetents` for the detent change | The panel opens from the 44 pt capsule (22 pt corner) to the sheet frame (inset 12, 50 pt corner) in 0.45 s with no overshoot, the backdrop fades to 32 % in 0.2 s, and the content fades in after 0.12 s. Closing plays it backward. Other sheets slide up from the bottom edge. A height change inside an open sheet animates in 0.35 s | Focus moves into the sheet and returns to Add. Reduced: the native reduced transition, shown here as an immediate change |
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
| Import a bank file | Picks a CSV or OFX sample, maps columns, and reviews rows | Import {k} records, then Undo import |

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
effects from its date up to today (24 Sep 2026 for the fixture, 23 Sep 2026 as
the opening date of an account added in the prototype). Totals, budgets, charts,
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
| Add chooser, method tiles, Drafts, Templates, Repeat recent | Sheet with a grid and Lists | Detent (the prototype fills the large one and scrolls); a design decision may move Templates and Repeat recent behind More |
| Entry form shell: type control, Amount block, Where group, optional fields, docked Save with reason line | Form, TextField, Picker, safeAreaInset button | Keyboard insets, grouping on blur, a blocked Save that focuses the field |
| Currency, Rate, Account, Category, Tags, Type, Unit levels | NavigationStack pushes inside the sheet | Back and focus return in a pushed level |
| Saved level, failure alertdialog, discard questions | Result sheet, alert, confirmationDialog | Stacked answer order; live-region announcement |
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
- Import (rows 16 and 17): a mapped Account column that matches no account falls
  back to the target account and creates none; XLS, XLSX, TSV, QFX, and QIF are
  listed but have no sample; adapters and field coverage need evidence (F-023,
  F-024).
- Other spaces (rows 15, 30, 31, 32): the record page, Edit, swipe, row menu,
  Select, attachments, location, and Split do not exist for records of another
  space or a fresh Personal space.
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
- Try again after a failed cloud run goes through the same Review the data to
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
