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
