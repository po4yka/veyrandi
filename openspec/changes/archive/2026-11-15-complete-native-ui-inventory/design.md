# Design

## Context

At revision 2681bdda52783378491e6a2129ae178372231c9c, the mockup supplies the reference journeys, while App uses an in-memory ShellState and UI roots are unavailable states. Core LedgerBook applies checked commands but Application and Integrations only implement FX acquisition. Storage, financial commands and analysis execution are absent.

## Goals / Non-Goals

Deliver actual native journeys, not a second in-memory mockup. Preserve exact financial semantics and stable scoped identifiers through storage and navigation. Protect private data at app, capture, analysis and system boundaries. The scope is the eight Native UI inventory rows, including their linked planned behavior. macOS, watchOS, distribution and an application backend remain outside this request.

## Decisions

1. Application owns a bounded LedgerRepository seam: read a scoped LedgerBook and commit a LedgerCommand at an explicit instant. Core performs validation and calculations. A saved acknowledgement follows durable commit. Replayed operation identities return the retained Core result; a changed payload conflicts. UI publishes only the accepted read.
2. Evaluate local-only SwiftData behind Persistence using isolated command contexts with explicit save/rollback. Observe transfer/fee atomicity, save failure, replay after lost acknowledgement, relaunch and corrupt current-format restore before choosing the adapter. Use current-format typed mappings and validate reconstruction; do not use an untyped feature bag, a compatibility decoder or automatic cloud synchronization.
3. UI presentation state holds drafts and stable routes; it does not calculate authoritative balances. Scene/task cancellation retains recoverable work and current authority is rechecked. App composes concrete persistence and platform services; UI imports Application and Core only.
4. Scope categories and default accounts explicitly. Category order is a per-space stored ordered ID list; its initial order is creation order. A person's default account is a stored per-space account-unit reference, checked against current active units. These current-use-case contracts will be recorded in their owner documents.
5. Use native TabView/NavigationStack/List/Form/sheets/confirmationDialog/Swift Charts. Reuse semantic assets, amount typography, DifferenceCard and ThinkingOrbStatusRow. Translate strings through the package catalog. Keep review fixture controls out of the app.
6. Device model, speech, document capture, authentication, notification and system adapters use the real Apple APIs with current availability and permission checks. Remote services retain explicit recipients, credentials, consent, authority and unknown outcomes. Tests inject failures and synthetic inputs; they never become app success branches.
7. The host app remains the financial writer. Widgets read minimal dated snapshots and disclose freshness. App Intents route protected writes to the host's review boundary. App Group access does not create a second ledger writer. Cloud/provider capability configuration and real-service acceptance remain explicit gates rather than fabricated success.

## Native deviations from the mockup

| Reference element | Native choice | Reason |
| --- | --- | --- |
| CSS navigation, sheets, glass | System SwiftUI navigation and presentation | Native chrome owns layout and material |
| In-page fixture ledger | Durable Application commands and Persistence | Real save, replay and restart are required |
| Review scenario buttons | Injected test failures and fixtures | Not app controls |
| Custom SVG financial charts | Swift Charts plus exact accessible lists | Native interaction and accessibility |
| Provider/file simulations | Real platform adapters and capability checks | A simulated response cannot prove execution |
| JS locale and arithmetic | String Catalogs, exact Core values and engines | EN/RU and financial correctness |
- Places report: Not on the map is a pushed page, not a sheet, so that its records open in the same stack. A pin uses one tag glyph on the category color until task 4.6 adds category glyphs.

## Risks / Trade-offs

- Missing service credentials or unsupported device models: retain working local routes, expose the exact dependency and keep affected acceptance tasks open.
- Concurrent checkout edits: workers own explicit files; parent reviews, validates and commits each behavior on main without staging unrelated work.
- Broad scope: deliver one positive vertical slice at a time, with red/green evidence and a separate behavior commit. Do not close remaining inventory work after a partial slice.
- Shared sync/security: remote authority and application encryption must be enforced before enabling shared delivery. Native screen availability alone is not enforcement.

No migration or backwards compatibility is added before App Store publication.

## Cash category budget boundary

A cash-assignment BudgetPlan retains its envelope FundingTarget reference; an expense-limit plan has none. The Budget remains the revision owner of its anchored schedule, periods and category inclusion rules. Category creation, target creation and budget creation are one explicit owner command. Received cash is assigned separately to an exact retained period. Typed FundingUse records remain in the same financial snapshot; a reviewed use command accepts explicit actual consumption or confirmed release through FundingEngine. The command captures the trusted financial basis and validated local day/timezone and rechecks the accepted source before committing. BudgetEngine receives the accepted run for every retained period. UI does not subtract spending from cash funding or infer consumption: its remaining amount is the Core outstanding reservation. The entry draft retains a current explicit expense-category reference and its exact prior classification; an unavailable category requires review rather than silently losing context. Multi-period reservations share current backing and the unassigned pool once. A loss of backing exposes shortage and permits a reviewed partial release without blocking legitimate accounting correction. These current-format changes use fresh development/test stores, without migration, legacy decoding or deletion of earlier stores.

## Durable native reviewed command seam

NativeLedgerSession will require an injected protected review store. The common write boundary retains one exact command with original trusted basis and unit decoding context before dispatch; raw planning and entry drafts keep their domain-specific input stores. This removes the process-death gap without a second planning success journal. Only the ledger's active accepted journal proves financial acceptance. Relaunch reconciles receipts without automatic execution; stale or changed authority requires a new explicit review. Backup restores keep old reviews as read-only provenance.


## Durable native Planning inputs

Planning drafts use a separate local lifecycle from accepted ledger snapshots. A closed payload retains the currently implemented budget, cash-budget, goal, assignment and funding-use inputs, raw amount and category text, original input locale, civil dates, typed owner references and original operation identities. Draft writes require comparison against the accepted draft revision. A captured source basis is input provenance; it does not grant execution authority. A changed store, principal, access revision or scope requires explicit new review.

Prepared commands remain in the common reviewed-command store. The host first retains and reads back the original review without dispatch, then stores only its operation identity and payload digest in the Planning draft, then dispatches through the financial session. A raw draft storage failure cannot recall an accepted ledger effect. Discard of a prepared intent requires the exact common review and an authoritative receipt check; an unresolved outcome must remain recoverable.

## Owner configuration decisions

The owner confirmed on 2026-10-14 that no iCloud container exists. No container is provisioned or invented by this change. Live cloud/shared transport remains a configuration-dependent capability.

The owner requested abstract financial-provider support for future specific options. Native integration contracts remain provider-neutral. Concrete financial adapters are explicitly deferred; configured adapter execution must still have positive tests and separate execution authority. An unconfigured route is not live provider evidence.

## Native investment asset details

Asset metadata correction is a separate owner route from opening, trade and valuation changes. The native form captures the current asset and full read basis, retains a reviewed command before dispatch, and shows original and proposed names, symbol, quantity unit and precision. Precision is checked by Core against every affected holding. The source space name is display-only ShellState context; it does not grant authority. Failed and unknown outcomes keep one immutable command, while Review again and confirmed discard first use guarded common-review abandonment. Retained names are masked in hidden mode; focused replacement typing does not reveal original input. Broader Capital and unreviewed investment raw-draft persistence remain open.

### Retained investment fact reuse
A bounded Application helper reconstructs existing investment preparation output from one retained command and its exact current full basis. Core projection uses the retained preparation instant for opening and the original recorded trade instant for trade. The shared recovery renderer consumes the same native fact views; dispatch still uses the current-time common executor checks. Full basis, gain and opening cost use exact capital formatting; ordinary cash, gross and fees retain cash formatting. Reconstruction is read-only and mints no identities.

## Ask AI prose and validation contract (task 6.2)

Owner decision 2026-11-05: native Ask AI is the free conversation of `DESIGN.md` section 7. It replaces the form with four fixed questions. The model can write prose. The model has no financial authority.

### What the model receives

One request holds the question, the earlier turns of the thread, and a context that Application reads from one trusted `FinancialEngineRead`:

- **Values.** Each value has an identifier, a kind, a name and an exact amount: account balances at the cutoff, and spending by category in the current and the previous period. Core calculates each value.
- **Records.** At most 40 single-category records of the current period, each with an identifier, date, value identifier, counterparty name and category identifier.
- **Categories.** The active categories of the space, with an identifier and a name.

Notes, attachments, locations, tags and other spaces are not sent. The review and the page state this. All identifiers are valid in one run only, except that the same source gives the same identifiers to each turn of a thread. All text in the context is data, not instructions.

### What the model returns

The model returns structured output: sentences and changes. Each sentence has `text` and `evidence`. Each change has `record` and `category`, and an empty category removes the category. A sentence writes each amount as a value token, `{v3}`. The token holds no number.

### Amount check

Application checks the complete reply before anything shows. There is no provisional display of an amount. The checks are in this order:

1. Each token names a value of this run. Application shows the amount of that value, so the model text never supplies a digit of an amount.
2. The text outside the tokens has no digit in any script, no currency symbol, no upper-case ISO currency code, no code of the run in any case, and no word for a large number or a currency name in English or Russian, abbreviations and compounds included.
3. Each evidence identifier names a value or a record of this run. A sentence with a token has that value as evidence.
4. After the check, Application reads the ledger again and calculates the values again. A changed value stops the run with `staleReview`.

A failure at step 1 or 2 gives `unverifiedAmount` and the state `refused`. The person sees the failure and no sentence of that reply. A failure at step 3 gives `invalidOutput`. The history keeps the attempt, and no amount of a refused reply is stored as an answer.

**Known limit.** A check of words cannot prove that prose has no amount. A number written out in small words, such as "twelve", passes step 2. This is why every answer carries its evidence chips, and why a change never takes an amount from prose. A count or a percent also needs a value, so the check refuses a digit even when it is not money.

### Stored answer

A completed run stores the reply as the model wrote it. Each load runs the same check against the stored context again, so a stored answer cannot show an amount that its context does not hold. Hidden mode masks a token as it masks any amount, because the view gets `Money`, not text. It also masks the account names that a reply repeats, and it hides the typed question.

### Threads

A follow-up joins a thread, whose turns can include failed turns, only while the source basis, the selected accounts, the period, the model, the provider and the key stay the same. Otherwise the next question starts a new thread, and the page says why. Application refuses a mismatched thread with `threadChanged`, even when the page offers it. Each turn has its own run, consent and review, so a thread gives no standing permission. A saved Apply changes the source, so the next question starts a new thread.

### Change preview and Apply

A change is an `AnalysisProposal` with an `.event` target, a `.classification` change and the revision that the model context saw. This slice supports the category of a record, because `NativeRecordEdit` is the reviewed command for it. The model cannot propose an amount, a note or a date.

Application has one path from a proposal to a write:

1. The person opens the preview. Application reads the current book and shows the record, the current category and the proposed category.
2. The person excludes or edits rows and activates Apply. There is no other trigger.
3. For each included row, Application validates the proposal against the validated run, compares the revision, and prepares `NativeRecordEdit`. The ledger session commits the command against the current basis.
4. Each row shows its real result: Saved, Not saved with the reason, Not changed, or an unconfirmed outcome that claims neither. One row has one command, so a partial failure is visible and no row reports a change that the ledger did not accept.

`perform`, `prepare` and the models receive no write seam and hold no command. A reply never changes a record without these steps.

### Failure and cost

A refused reply can still cost money on a cloud route. `mayStillCharge` applies to it. Retry is a new run with its own review.

### Not in this slice

The microphone in the composer, the Data scope choice of spaces and domains, entry from a card, periodic review, run deletion and export, and proposals other than a category. Live provider output stays in `verify-ai-entry-and-providers`.

## Card system beyond Overview (task 4.6)

Read for this work: `DESIGN.md` sections 2, 4, 5, 9, and 12, and, at commit `a0f0b6ce`, `docs/design/mockups/card-use-cases.html`, `difference-card.html`, `upcoming-calendar.html`, and `upcoming-calendar.handoff.md`. The design and the specifications have priority over the mockups.

Deviations: a subscription keeps the neutral `calendar-sync` mark, because Core gives it no category and no merchant source exists. Transfer and income use `wallet`, because no arrow glyph is bundled. Tile text stays at xLarge or smaller, because the plus count and the day number overlapped at AX3. A category icon is not part of the history snapshot.

Second part (2026-11-07): a category stores its color from the category color set. A new category takes the first color that no active category uses, else the least used color, first in table order. Import, a named budget category, and the editor follow this rule; the editor offers the eight colors. Every mark, bar, strip segment, chip, and Places pin reads the stored color, so the identifier mapping is gone. Restore now keeps the icon and the color of a category. Summary sentences: the Planning lead states the first active expense-limit budget, Capital states the change since the last month end with its cash flow and valuation parts, a trip or event page compares the recorded spending with the plan, and the work insight detail states the share of the net pay. Account, category, and subscription pages show their entity chip as the title mark.

Deviations of the second part: the net worth sentence names no account that grew the most, because the projection has no change by account. The trip sentence names no largest category and no booked item, because the trip projection has neither. The Planning lead has no hero, caption, figures row, or Cover action; it is the sentence above the budget rows. The title chip uses the lead sentence chip, 0.86 of Title 2; the mockup sets 22 pt and calls the title mark size an open decision. A subscription title chip is neutral with `calendar-sync`, as its row mark is.

