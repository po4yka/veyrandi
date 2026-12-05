# Open gap requirements (2026-11-15)

This file keeps the requirements of the 64 open rows of
[mockup-gap-audit-2026-11-05.md](../archive/2026-11-15-complete-native-ui-inventory/mockup-gap-audit-2026-11-05.md) (refresh of
2026-11-10). Before this file, most of those rows had only one source: a line in
a file under `docs/design/mockups/`. Those files were removed on 2026-11-15
(`retire-html-mockups`), so this file states each requirement without the mockup.
The file moved here from `complete-native-ui-inventory` when that change was archived.

Rules for this file:

- It copies the requirements. It does not accept new scope. A row that the
  audit marks as a proposal stays a proposal; `DESIGN.md`, `docs/design/spec/`,
  and the OpenSpec specs keep their authority over this file.
- Quoted strings are the English screen text of the mockup. A Russian form is
  given only where the mockup recorded one as a rule.
- "Source" names the cited line at commit `7506a713`. To read it after the
  removal, use `git show 7506a713:<path>`. Paths: `H` is
  `docs/design/mockups/root-screens.handoff.md`, `html` is
  `docs/design/mockups/root-screens.html`, `W` is
  `docs/design/mockups/widgets.handoff.md`, `CUC` is
  `docs/design/mockups/card-use-cases.html`, `ME` is
  `docs/design/mockups/motion-effects.html`.
- "Source stays" names a file that is not removed. Read the requirement there.
- The native state of each row is the audit state of 2026-11-10. This file does
  not check the code again. A later task can find a row already done.

Row keys are `<section>-<row>`, with the row numbers of the audit tables:
`OV` Overview, records, entry, capture and import; `CA` Capital and life tools;
`AN` Analytics and purchase decisions; `SE` Settings, connections and
services; `SY` System surfaces, visuals and iPad.

## Overview, records, entry, capture and import

### OV-8 Add chooser groups

- The Add chooser has these groups beside Manual, With AI, Drafts, and Repeat
  recent: Templates, Plan ahead, Import a bank file, and All drafts.
- Templates: a template is usable from the chooser, from Settings > Templates >
  Use now, and Duplicate is on the record menu, the row menu, and a swipe.
- Plan ahead holds the budget entry, named by state: "Edit budget" when the
  space has a budget, "Set a budget" (RU «Задать бюджет») when it has none. It
  opens the existing edit or create sheet. A read-only space does not show it.
  The budget entry is first in the group. (Planning row 22 implemented the
  Plan ahead group on 2026-11-11; check the budget entry.)
- Import a bank file: one command name, "Import a bank file" (RU
  «Импортировать файл банка»), in the Transactions More menu, the Settings
  data row, the Overview and Transactions capsule, the Add chooser file row, and
  the sheet title. Rows state no file format. Only the Files step footer lists
  the formats: CSV, TSV, TXT, XLS, XLSX, OFX, QFX, QIF. PDF is not offered. The
  run reads the file, maps columns, plans new accounts, reviews rows, then
  shows "Import {k} records (and create {a} accounts)" and Undo import.
- Source: H 656, 737, 743, 3167, 3236.

### OV-18 Export entry points

- Export records is in Transactions More, and it exports the filtered records.
- Export report is in Analytics More, and it opens the export level with the
  scope "This report".
- The Settings export stays.
- Source: H 756, H 303, H 306.

### OV-34 Goal tile foot and Reached state

- The goal tile shows the saved amount as the figure ("EUR 3,000.00"), "of EUR
  5,000.00" under it, the ring, and "EUR 2,000.00 to go" right under the
  figure. The foot reads "Next EUR 250.00 on 1 Oct", at the bottom like the
  feet of the Week and Liabilities tiles.
  No separate Target figure.
- Reached: the ring closes, the percent stays exact (104% at EUR 5,200.00),
  "to go" becomes "Reached" with a check symbol, and the foot is absent.
- Source: H 1675, 1677.

## Capital and life tools

### CA-7 Noncash assets and liabilities editor

- One editor for a noncash item with these fields: Asset name; Value type
  (Asset or Liability); Manual value; Currency; Valuation date; Valuation
  source; Ownership · %; Price freshness · days; Include in net worth (Yes or
  No); Same economic position; Image filename; Note.
- Valuations are dated records with a source, not one current number.
- Ownership, inclusion, allocation targets, and economic identity are separate
  from cash. "Same economic position" links items that are one position, so
  net worth counts it once.
- A liability uses the same editor. Native has no liability path today.
- Source: H 2447-2449; html 21278-21279.

## Analytics and purchase decisions

Source stays for this whole section: `docs/purchase-decisions/README.md`,
`screen.md`, and `calculation-rules.md`; `docs/insights/README.md`;
`docs/design/spec/07-reports-facts-and-ai-dialogue.md`. The handoff lines below
are the F-260 to F-268 table; the text keeps them.

### AN-10 Purchase and plan integration

- Skip or Buy now on a check creates a purchase plan that carries the
  decision.
- The Plans view has a Waiting group. A plan page with a wait shows a "Wait"
  group ("Wait ended" after a decision) with Started, "Wait until" ("Planned
  end" after a decision), Timezone, Waiting period (in days), and "Desire at
  start" ("{n} of 5" or "No rating").
- The plan page has a "Purchase decision" row, and Check, Decide, Extend, and
  Buy actions. A decided plan offers Move to goal and Buy now after Skip, and
  Reopen while the outcome is not Buy and no goal move exists.
- A record that matches a decision shows a "Purchase decision" row; a pending
  match shows "Review match".
- F-262: "Not spent" and moved figures stay separate. A later bought link
  removes only the skip estimate.
- Source: H 2643-2645; html 21595-21597, 21605-21607.

### AN-12 Buy now path

- Buy now and Decide now first show match candidates, then an explicit match
  review. Add new opens the existing Expense form, filled from the check.
- A saved new expense has a separate match card on its record page. A match
  creates one plan-actual link and shows the variance of the actual against the
  last price.
- From the decide sheet: candidates, or "Bought, no record yet", and Add new.
- Source: H 2645; source stays: `docs/purchase-decisions/screen.md` (Decide).

### AN-13 Check a purchase entry points

- "Check a purchase" opens from: Add > Plan ahead; the Plans empty state and
  the Plans menu; the plan page ("Purchase decision"); the Share sheet with the
  item name and link; and the Purchase decisions hub.
- The check holds a transient item, exact price and currency, category,
  link or note, repeat, and financing fields. Buy now, Wait, and Skip are equal
  actions. No Wait below the first tier. A check or a dismissal writes no plan
  and no actual.
- Source: H 2643; source stays: `screen.md` (Entry points).

### AN-15 Work-time comparison inputs

- The comparison uses explicit dated jobs of the current book, one or more net
  or gross earnings bases, reference hours or observed shifts, and the cost of
  a fixture or an accepted purchase or plan, with linked refunds.
- A missing input (hours, terms, rate, cost) names the gap and opens optional
  setup. A correction updates the card, the detail, the bar, and the
  accessibility values.
- Outside Personal, the page and the inputs sheet show one line: "Uses your
  own jobs and pay" (RU «Используются ваши работы и доход»). A shared-space
  comparison reads the viewer's own job and pay records. Those records do not
  belong to the shared space, and its members do not see them.
- Work equivalents are estimates.
- Source: H 3059-3065, 3341-3342; source stays: spec/07 owner decisions.

### AN-16 Work-time comparison in each space

- Every space other than Personal has a "Work-time comparison" row and a
  "Purchase decisions" row in its Planning. A space with data shows the
  comparison as its own block after the purchase blocks. An empty space shows
  both rows in one group under its empty state.
- The row sub line shows the hours when there is a result, "Choose a cost" or
  the missing basis otherwise, and "Amounts are hidden" in hidden mode.
- Default cost: a shared space uses its first purchase plan with a price; else
  no cost. An untouched default follows the plans of the space until the person
  saves inputs; a saved choice stays. The cost list shows "Choose a cost", the
  space's priced plans, and its records. A saved cost that is not available
  reads "The selected purchase is unavailable."
- A Viewer sees the entry and the page. The inputs sheet shows "Read-only
  space. Ask the owner for access to edit comparison inputs."
- Source: H 3340-3343.

### AN-17 Check a purchase App Intent

- Purchase decisions > "Shortcuts and Wallet" > Check a purchase, through
  Shortcuts and Siri, plus an "App is opened" setup guide.
- Missing fields stay missing. The snippet is read-only. Every choice opens a
  confirmation step; Cancel writes nothing. The person builds the automation.
  A locked or hidden snippet shows generic text.
- Source: H 2650; html 21598; source stays: `screen.md` (System surfaces).

### AN-18 Goal delay line

- Source stays: `docs/purchase-decisions/calculation-rules.md` lines 34-37 and
  `screen.md` (Effect). No mockup-only content.

### AN-19 Pay basis and fix actions

- Source stays: `calculation-rules.md` lines 40-44, `screen.md` (Unavailable
  line), and spec/07 (2026-10-15). No mockup-only content.

### AN-20 Wait by price editor

- Settings > This space > Spending commitments holds wait thresholds, weekly
  and monthly category caps, a fixed 48-hour delay before a looser rule takes
  effect, cancellation, stricter edits that apply at once, and the Wait by price
  rules of each space (owner decision 2026-10-16).
- Effective rules show in checks. Rules never block entry.
- The counts, the Waiting list, the reviews, the patterns, and the wait tiers
  come from the open space only.
- Source: H 2648, 3344; source stays: spec/07 lines 39-42.

### AN-21 Planning Waiting block and outcomes

- Planning has a Waiting block after the goal block with the rows "Waiting"
  and "Purchase decisions", then the outcomes ("Not spent", "Moved to goals").
  A shared space shows "Purchase decisions" and the outcomes.
- The Waiting page lists each waiting plan with its price and "{state} · {end}".
  Empty: "Nothing is waiting. Check a purchase before you buy."
- The hub has a state line, the outcomes, "Check a purchase" (writers only),
  and "Waiting" with its count.
- Source: html 21598-21599, 21607; source stays: `screen.md` (Waiting,
  Outcomes).

### AN-22 Notification routing

- Source stays: `screen.md` (Entry points). No mockup-only content.

### AN-23 Patterns links and Insight card

- Purchase patterns groups by category, payee, weekday, local time band, and
  days after income. Each group links to its records. Below five answers there
  is no rate. Small purchases show the count and the net total of the month,
  with no savings projection. Local grouping works without AI.
- Source: H 2647; source stays: `screen.md` (Patterns).

### AN-24 Similar purchases and cap crossing

- A cap crossing names actual or forecast and links its records.
- Source: H 2648; source stays: `screen.md` (Effect).

### AN-25 Allowance line

- Source stays: `calculation-rules.md` lines 28-31. No mockup-only content.

### AN-27 Check form link and reasons

- A wait has a start and an extend, a local start and end, the retained tier
  and time zone, an optional 1 to 5 desire rating ("Desire rating · optional"),
  "Reasons · optional", and "Reflection · optional". Ready stays ready until a
  decision.
- Example: a 240.00 wait that starts on 22 Oct 19:30 ends on 29 Oct 19:30 in
  Europe/Berlin.
- Source: H 2644; html 21608; source stays: `screen.md` (Check, Decide).

### AN-28 Commitments and challenge page

- Spending commitments sit under Settings > This space (see AN-20).
- Planning > Spending challenges: an editable period, a category, payee, or
  tag scope, and a zero or stated allowance. Confirmed actuals and refunds set
  the spending. State order: Over, then Unknown, then On track. Day states and
  source records are visible. Wallet and capture drafts stay unknown until
  review. No badge, no check-in savings, no celebration.
- Source: H 2648-2649; source stays: `screen.md` (Challenge).

### AN-29 Wallet tap feedback

- Shortcuts and Wallet > Wallet tap feedback > Capture review. A synthetic
  event identity deduplicates repeated triggers. Declined stays an unconfirmed
  draft; a rejection changes no total. A timeout creates no draft and no
  feedback. Confirm opens the existing Expense review and posts only on Save.
- Source: H 2651; source stays: `screen.md` (System surfaces).

### AN-30 Month story

- The story shows a coverage proof: a fact bar of the days the records cover,
  labeled with the days and the month length, with the first and last day of
  the month at its ends.
- "Source records" group: Income, Expense, and Difference for the month; the
  largest category with "{share} · Share of expense · largest category"
  (opens that category's records); "Week with the most expense" with its dates
  and amount; "Days covered" with the record count and days left; and "Cash
  flow" for the covered days (opens the Cash flow report).
- A rate gap replaces the whole story with one line.
- Source: H 527-528; html 7831-7832, 7846-7855.

### AN-32 Saving-time and repeated-cost equivalents

- Source stays: `docs/insights/README.md` (fact table, F-145 and F-146). No
  mockup-only content.

## Settings, connections and services

### SE-7 Automation features F-223 to F-237

Each line is one feature of the Shortcuts and Siri hub.

- F-223: selected capture JSON rows carry distinct source row IDs. A manual
  batch is atomic. A selected import subset is atomic and keeps the unresolved
  rows. The same app operation replays its result; distinct identical purchases
  stay separate.
- F-224: guided action graph; review of source, trigger, processing,
  recipient, time zone, and recording policy; a validator that writes nothing;
  local active, paused, archive, Trash, and restore states; system setup that
  the person reports; observed invocation health.
- F-225: message and email source setup; review of supplied rows and their
  classification. A balance is not an expense; an invoice is an unpaid draft;
  ambiguous or model input goes to review. No inbox or bank feed is read.
- F-226: selected text, image, or screenshot trigger setup with editable
  supplied capture rows. Non-financial content is ignored. The existing capture
  stays the manual alternative. No OCR, screenshot trigger, or source-app
  identification is claimed.
- F-227: an opaque checkpoint reference; a reset keeps app-owned command
  receipts. Templates omit personal names, books, accounts, private input,
  checkpoints, and credentials.
- F-228: an imported profile is inactive and unbound. An explicit local rebind
  and a new test come before activation. Overlapping current profiles are
  candidates, with the steps to turn off system triggers.
- F-229: a shortcut name that the person selects; launcher request and
  completion stay unknown apart; a review state for iOS 27; the app-owned
  quick entry as the alternative. No inspection of the shortcut graph.
- F-230: review controls for foreground or background, authentication,
  protected data, and the approved target. Reviewed writes wait for the
  foreground. Unattended writes need an active reviewed policy. An unlock
  denial or an access change gives no private output and no write.
- F-231: cancel before commit; a failed save keeps the input; an unknown
  response resolves against the original receipt; replay; a version-checked
  local inverse to Trash. Later edits block undo. No outside payment is
  reversed.
- F-232: a repeated result has no ledger effect. Confirmation checks the
  payload, profile, entity, access, and source revisions again. Hidden review
  masks amounts.
- F-233: intelligent workflow with processing and recipient selection, a
  separate model disclosure, and review of a supplied generated draft.
  "Prepare AI review" enters the existing AI flow. App rules do not approve an
  external model or its transcript.
- F-234: time, NFC, location, app, and keyboard templates carry the captured
  time zone and a manual equivalent. Context creates no payment.
- F-235: new, find, and edit plan; category, goal, and plan funding;
  contributions; due and payment matching; and purchase check use the existing
  commands. Navigation does not pay, reserve cash, or create an expense.
- F-236: report text or CSV, or a retained statistical fact, with an explicit
  book, period, and fields, the original-currency basis, coverage and
  provenance, and an exact disclosure preview. Output creation and delivery have
  different identities. An unknown delivery resolves before a retry. Cancel or
  expiry clears temporary content; external copies stay.
- F-237: a reviewed named Run or Edit URL with encoded components, a default
  with no input, and a separate bounded text disclosure. Success is unverified
  workflow output; cancel, error, missing, and unknown stay recoverable.
  Returned text cannot choose accounts or claim a ledger save.
- Source: H 2750-2764.

### SE-10 Sync delivery and recovery detail (F-073)

- Sync and backup > "Delivery and recovery": the book, the sync state ("Opted
  in" or "Local only"), the key state ("Current key available" or "Waiting for a
  valid key"), and one row for each queued operation.
- Upload acknowledgement and device acknowledgement are separate states.
  Before a retry of an unknown result, the app checks the original upload:
  "Original upload acknowledged. No new write." or "No acknowledgement found.
  Retry the same operation."
- States: storage full; deferred in background or Low Power Mode; account,
  protected data, or key not available ("Protected data unavailable"); stale
  access; competing revisions; a device that is not authorized ("Authorize this
  device before delivery.").
- "Review sync enrollment" states the book, the cloud contents ("Encrypted
  financial contents and attachments; minimal transport metadata"), the
  recipients ("Authorized devices and current book members"), and recovery.
- A transfer, a split group, and a deletion marker travel as one complete
  operation. A repeated receipt cannot create a second financial effect.
- Source: H 2787; html 22420-22423.

### SE-11 Sync conflict choice

- Status "1 change needs review", with each version as a row: "You" and the
  other member, each with its value and the value and time it changed from.
- Actions under "Choose a version": "Keep my change" and "Keep {name}'s
  change". The result names what was kept ("You kept {name}'s change.
  {record} updated.").
- Footer: "Financial data syncs end-to-end encrypted. Local records stay
  usable offline."
- Source: H 356; html 8329-8340.

### SE-12 Device list and Remove device

- A "Devices" group: "This iPhone" with "Current", and each other device with
  its last sync date.
- "Remove {device}" is a destructive row. It asks first and states the
  revocation. After removal the footer reads "The iPad was removed. It can no
  longer open the synced data."
- Devices, recovery, and backup stay reachable when sync is off.
- Source: H 356; html 8343-8345.

### SE-13 Sync state on each root

- When sync is offline or has a conflict, each root shows one status line at
  the top of the lead with one button to the sync page:
  "1 change needs review" with "Review", or "Offline · 1 change waits on this
  iPhone" (count form for more), or "Offline · Changes sync when the connection
  returns", with "Details".
- The line has no amounts, so hidden mode needs no change. The setup and lock
  covers hide it. A queue counts the changes of its own space.
- Source: html 8234-8241.

### SE-14 Background sync

- Sync runs from a push or subscription trigger in the background, and defers
  in background or Low Power Mode (F-073).
- Source: H 2787.

### SE-15 Automatic backup

- A "Backup" group: "Encrypted backup" with the last backup date ("Backed up
  just now" after a run), and "Automatic backup", off by default, with "Off ·
  would run every night at 03:00" or "Every night at 03:00".
- Source: H 356; html 8347.

### SE-16 Replace-current restore

- F-074: a backup holds the selected authorized books, all current record
  families, drafts, settings, and attachments, with explicit runtime
  exclusions. A local snapshot and external delivery are separate.
- Restore to a new private book is the default. Replace is owner-only, behind
  an ask, and keeps the current data in a recovery copy.
- Format, shape, key, coverage, and attachment errors fail before any change.
  An interrupted commit rolls back. An unknown committed restore resolves its
  original operation.
- Source: H 356, 2788.

### SE-19 User-owned file sync (F-115, Planned)

- A named storage account and file; the contents, recipient, and key
  consequences; separate device authorization; upload and a deduplicated,
  validated device receipt.
- A missing, damaged, or conflicting file, key loss, expired or revoked access,
  and disconnect keep the local data. A conflict selects a reviewed current
  file or restores the remote snapshot into a separate private book. No routine
  retry deletes a remote file.
- Source: H 2790.

### SE-20 Personal data API (F-094)

- Connections > Personal data API: a scoped named grant with rights, expiry,
  limit, and a foreground request. The grant handle shows once.
- Read records uses current-book pagination and opaque versions. Expense,
  Income, Transfer, and Refund creation, simple updates, paired transfer
  correction, and reviewed deletion use the existing commands.
- Replay returns the accepted result. A reused identity with different values,
  a stale version, expiry, revocation, role loss, or a limit changes no record.
- Needs a local interface decision before work starts.
- Source: H 2672.

### SE-21 Spreadsheet destinations

- Connections > Spreadsheet destinations: authorize export separately, choose
  the destination, period, category, fields, and optional transaction, income,
  expense, and chart sheets, review, then deliver.
- The selected snapshot gives the exact rows and totals. A partial copy holds
  only delivered rows; a retry extends one stable copy. An unknown result
  checks the original identity first; no blind retry. Revocation stops new
  delivery and keeps external copies. Export publishes no link and invites no
  one.
- Source: H 2673.

### SE-23 Capture rows under Connections

- Connections has the groups Accounts ("No connected accounts", "Add a
  connection", footer "A connection is read-only. It needs a supported provider
  in your country."), Capture ("Apple Pay", "Bank notifications", "Share sheet",
  each On or Off), and Automation ("Shortcuts and Siri", "Personal data API"
  with "No tokens").
- Footer of the page: "Records come from entry, import, and capture."
- Source: H 363; html 8389-8396.

### SE-27 Setup flow

- First-launch setup is three full-screen steps, each with a docked Button and
  its reason.
- Common currencies EUR, GEL, RUB, and USD, with nothing selected. Create turns
  off at the first tap. A failed save keeps the entries.
- Open question in the audit: confirm that the first run starts in example
  data with "Start with my data".
- Source: H 355; source stays: `DESIGN.md` section 12.

### SE-28 Space menu with every space

- The space menu lists every stored space, with a check on the current one,
  then New space and Join with an invitation, then Settings. The change that
  makes spaces persist owns the switcher and its reset policy.
- New space: a sheet with Cancel and Create. Create turns off at the first tap.
  An empty name shows an error.
- Join: a link field with a preview. A link that is empty, not a Veyrandi
  link, expired, revoked, or already joined shows an alert above the field and
  changes nothing.
- Source: H 346, 353, 1879-1892; html 8195-8196.

### SE-29 Rename space

- The audit found no separate mockup row. The requirement is: a space can be
  renamed.
- Source: html 8449 (the New space page) only.

### SE-30 More menu commands per root

- Every root: Hide amounts or Show amounts first. Outside Personal, More also
  holds Members and Space settings.
- Overview: Customize Overview.
- Transactions: Select, Import statement, Export records, Calendar; Trash.
- Planning: Month calendar; Edit budget ("Set a budget" when there is none);
  Add subscription; Plans; New purchase; New expense or event (writers).
- Capital: Snapshots, Valuation basis; Add account, Reorder accounts.
- Analytics: Compare periods, Categories report, Export report (scope "This
  report").
- Source: H 298-306.

### SE-31 About, Diagnostics, Setup guides, Help

- Help group, in this order: What's new (exists), Setup guides, Diagnostics
  (value On or Off), About Veyrandi.
  - Setup guides: Home Screen widgets, Shortcuts and Siri, Apple Pay capture,
    Shared spaces.
  - Diagnostics: "Share diagnostics", off by default. Footer: "Off by default.
    A report has no amounts, names, or notes, and you see it before it is
    sent."
  - About: Version, Privacy policy, and the licenses (Geist © Vercel, OFL 1.1;
    Lucide icons, ISC), and "Exchange rates from the selected public sources."
- The privacy policy and the font license matter for the App Store.
- Source: H 363; html 8505-8510.

### SE-32 Appearance: Haptics and App icon

- A "Feedback" group with a "Haptics" switch. Footer: "Native control feedback
  follows the iPhone setting."
- An "App icon" group: a choice between the primary icon "Dollar sign" and the
  alternate icon "No sign", each with a preview; the current icon has a mark
  (owner decision 2026-12-05, OpenSpec change `add-app-icon-choice`). Footer:
  "Text size, bold text, contrast, and motion follow the iPhone settings."
- Source: html 8244-8249; source stays: `DESIGN.md` section 12 (haptics),
  spec/03 (alternate icons).

### SE-36 Settings rows under This space and You here

- This space: Members and sharing; Categories and tags; Payees and rules;
  Spending commitments; Templates; Trash; Import and export.
- You in this space: Customize Overview (only when the space has records);
  Default account.
- Source: html 8199-8209.

### SE-37 Author of a shared record

- In a shared space a row ends its line with the author ("Groceries · Family
  account · Anna"; "You" for the person). The record page has "Added by" (RU
  «Автор») in the Source and dates group. A private space shows no author.
- Source: H 3312.

### SE-38 Local storage full

- F-072: a save failure for full local storage keeps the entered values,
  changes no balance, and offers the existing Retry. Temporary edit
  calculations do not queue uploads.
- Source: H 2786.

## System surfaces, visuals and iPad

### SY-6 Category glyph

- Each category has a glyph. The category tile on every row that shows a
  recorded category is a 40 x 40 pt rounded rectangle (13 pt corner) filled
  with the category color mixed into the actual surface at 14% (22% in dark),
  with the glyph at 22 pt in the category color. The mark scales with Dynamic
  Type.
- Income: the positive color on a 14% (22% dark) tile. Transfer,
  Uncategorized, and Other: a fill 3 tile with a label-color glyph.
- A planned row uses a 40 pt circle with a 1.5 pt category-color ring, no
  fill, and the glyph. The record page uses a 56 pt tile with an 18 pt corner.
- Widget rows show the category glyph, not a generic symbol.
- Source: H 511-522; W WC-27; source stays: spec/16.

### SY-15 iPad sheet kinds

- A popover (340 pt wide, at most 420 pt tall, no scrim, no grabber) opens
  under its control and flips above it near the lower edge. It closes on
  Escape or an outside tap and returns focus. Popover sheets: the valuation
  basis, the budget scope, the evidence sheet, why-this-method, the filter
  picker, and Summary actions.
- A sheet opened from a sheet takes the kind of the first sheet of the chain.
- A large form sheet is 720 pt wide. Full-window Add and Settings hosts take
  precedence (owner decisions of 2026-10-22 and 2026-10-29).
- Source: H 1441-1443; source stays: spec/11 (Sheets).

### SY-16 Transactions day header with day-total track (proposal)

- A section header with the date (15 pt semibold) and the day total (15 pt
  medium, monospaced digits) over a 3 pt capsule track with an ink fill. The
  fill width is the day expense divided by the largest day expense of the
  month, at least 6 pt. Income stays a separate positive-color amount before
  the expense. Header row 32 pt.
- The bar is hidden from accessibility; the header label keeps the full date
  and the total. Hidden mode lists names without day headers.
- Source: H 482.

### SY-17 Budget warning notification

- Title names one envelope ("Transport envelope", RU «Конверт «Транспорт»»).
  Body gives one status and one amount ("Over by €66.22 this month.", RU
  «Перерасход 66,22 € в этом месяце.»). No symbol in the body.
- Amounts only with the Settings permission; hidden mode replaces the amount
  before delivery.
- Source: CUC 2600, 2654; W 112; source stays:
  `docs/features/planning/f-035*`.

### SY-18 Context card on Planning

- The trip context card shows on Overview (Trips and events) and on Planning,
  below Upcoming.
- Card: 26 pt radius, 8 pt inset, fill 2 (the lead fill in the lead sheet).
  Cover at least 132 pt high, 18 pt radius, 14 pt top and 16 pt side padding,
  grows with Dynamic Type. Plan line 15 pt; sub line 13 pt secondary.
- The card is one accessibility element: name, dates, "9 days to start", the
  plan line, the trip length, and the linked count; it is a button.
- Source: H 492-499.

### SY-19 Siri "When is rent due?"

- Answer: one sentence with a date chip and one amount: "Rent of {amount} is
  due on {date chip} from {account}." (RU «Аренда: срок оплаты — {chip},
  {amount} со счёта {acct}.»). The date keeps day and month together. The
  account is a plain word, because one chip per sentence is the rule.
- Source: CUC 2530, 2634.

### SY-20 In-app notification inbox

- The inbox lists the same messages as the notifications, as rows. The body
  shows the account chip and the category chip. A glyph on a neutral circle
  names the message kind. Each chip route is a custom accessibility action.
- Source: CUC 2603, 2657.

### SY-21 Shared-space event notification

- Title names the space or trip; body names the member and the amount ("Anna
  added €42.00.", RU «Анна добавила 42,00 €.»). The Russian form infers no
  gender from the name. Action: "Open the trip".
- May need a remote path; no local boundary exists.
- Source: CUC 2601, 2655.

### SY-22 Card to trip zoom transition (proposal)

- The context card opens the trip page with a zoom transition from the card.
  The cover leads the trip page: a solid deep cover color of the palette, the
  luggage artwork in the pale cover color, white text at 7:1 or more.
- No `DESIGN.md` rule accepts it yet.
- Source: H 499, H 124.

### SY-23 Trip cover during the trip

- During the trip the cover hero is the day count ("Day 3 of 7"), as the
  widget and the Live Activity show it.
- Source: H 124, 496-498; W 111, 232.

### SY-24 Planning lead budget bar and ink bleed

- The main budget block on the Planning lead uses a 14 pt bar. Ink bleed plays
  on that bar only (owner decision 2026-10-17). Envelope rows (8 pt) update at
  once, also on Overview.
- Source: ME 482; source stays: spec/05 line 203, spec/10 line 40.

### SY-25 Scan sweep on bank file runs

- The scan sweep is accepted for document runs: receipt, photo, and bank file
  (owner decision 2026-10-17). Text and voice keep the Thinking Orb.
- Source: ME 480.

### SY-27 Digit roll and eye symbol transition

- Headlines other than the Difference card roll their digits on an amount
  change (spec/10, Amount update).
- Hide and show amounts: hide replaces values and marks at once; show fades the
  money in over 0.2 s; a hide stops a running show. The toolbar symbol and the
  More item use `eye` or `eye.slash` with a symbol replace transition over
  0.2 s. Reduce Motion: immediate both ways. The toolbar label stays the action
  ("Hide amounts" or "Show amounts").
- Source: H 596; source stays: spec/10.

### SY-28 Category strip label

- The Overview category strip (16 pt high, 8 pt radius on the whole strip, 2 pt
  gaps) shows a label on the leading segment, 12 pt semibold in the
  on-identity color (at least 4.5:1 on each category color). The label shows
  only when the segment is at least 90 pt wide and the text fits. The strip is
  hidden from accessibility; the ranked rows are the equivalent.
- Source: H 480-481.

### SY-29 Hidden Flow (proposal)

- In hidden mode the Flow chart shows the same canvas with neutral capsule
  tracks only: one Income track of the full plot height, equal neutral tracks
  on the right, and one Difference track whatever its sign. No category names,
  colors, bands, amounts, or Show as list.
- Source: H 547.

### SY-30 iPad sidebar space button and Settings

- The sidebar holds the space button (avatar, space name, and its line; it
  opens the space menu), the five destinations in tab bar order, a separator,
  and Settings at the bottom. Tab order: sidebar, toolbar, list, detail.
- System sidebar placement was accepted on 2026-10-18; both items also stay
  reachable through the toolbar avatar.
- Source: H 1429-1433.

### SY-33 Live Activity at larger text

- The banner and the expanded Dynamic Island stay within 160 pt at the default
  size and drop the track at larger text sizes. Without the permission the
  figure is masked and "Day 3 of 7" stays.
- Source: W 111.

### SY-34 Hide updates the snapshot first

- Source stays: spec/12 (Design default). No mockup-only content.

### SY-35 Overview Upcoming runway (proposal)

- Fourteen non-interactive day tiles under weekday initials, starting today,
  with 2 pt gaps (26 x 52 pt at a 400 pt content width, 22 pt wide at 375 pt),
  9 pt corners, a disc at 72% of the tile width with the glyph at 62%, `+N`
  under the disc in 9 pt, and the day number at the bottom in 10 pt.
- One accessibility label: "Next 14 days, 24 Sep to 7 Oct", then each day with
  an item, its count, and its total. The rows below stay the equivalent.
- Not in `DESIGN.md`.
- Source: H 562.

### SY-36 Request status row

- A row with a neutral 4 pt track and a label-color fill;
  accessibility value "41 percent received". Hidden mode removes the fill and
  the amounts.
- The audit found no money-request domain; the row may not apply.
- Source: H 127.
