# Product decision baseline

Status: approved planning scope and selected design defaults, 2026-10-03.
The owner approved documentation of the full catalog and delegated the remaining
product choices. This document does not claim implemented behavior, production
access, provider approval, or publication. All 200 features and 149 journeys
stay in the target scope; the status line of each [feature](features/README.md) gives its
state. Implementation proceeds by updating the spec in `docs/specs/` with the code.

## Authority and document ownership

**Owner decision** means an explicit answer in the product interview.
**Selected default** means a reversible choice made under the owner's delegation
for the most complete and flexible model. A **feasibility gate** requires observed
technical, rights, security, or provider evidence before a conditional route can
be enabled. A gate is not an unanswered general product preference.

| Source | Owns |
| --- | --- |
| This baseline | Owner answers, selected product defaults, questionnaire coverage |
| [Domain model](domain-model.md) | Business objects, financial invariants and calculation defaults |
| [Data model](data-model.md) | Logical records, relations, constraints and commit boundaries |
| [Security and recovery](architecture/security-and-recovery.md) | Keys, protection, deletion, backup, access and recovery |
| [Financial model](architecture/financial-model.md) | Financial architecture and worked invariants |
| [Storage and sync](architecture/storage-and-sync.md) | Persistence and sync contracts |
| [Integrations](architecture/integrations.md) | Direct service access, source identity and conditional routes |
| [AI and insights](architecture/ai-and-insights.md) | Model route eligibility, consent and evidence |
| [DESIGN.md](../DESIGN.md) | Native presentation, navigation, appearance and accessibility |

Use these sources together. Individual catalog descriptions retain their stable
IDs and observable acceptance checks. Do not create a second definition of money,
funding, authority, or retention in a screen or adapter.

## Explicit owner decisions

| Area | Decision |
| --- | --- |
| Target scope | Support the complete catalog; implement it in stages |
| First path | Account, opening balance, operation, correction, relaunch |
| First local stage | Transfers, optional categories, multiple currencies, attachments and file import included |
| Later stages | Device sync and shared work are separate stages |
| Initial currencies | Fiat currencies |
| Initial accounts | Bank, cash, savings and deposit |
| Account composition | One account may contain several currency balance units |
| Reporting currency | One application reporting currency |
| Entry | Category optional; a transaction amount cannot be zero; no artificial product amount cap |
| Dates | Keep financial, local event and bank dates; default timezone is the device timezone |
| Future actuals | Accepted actual operations may have future financial dates |
| Opening balance | Editable after operations exist |
| Deficits | Negative balances allowed; handle and explain them separately |
| Corrections | Detailed history and correction reasons are optional |
| Deletion | Recoverable trash for 30 days |
| Languages and devices | The 25 interface languages of [F-083](features/experience/f-083-locale-calendar-currency.md); iPhone and iPad in the first release |
| Markets | EU, US, Russia and Georgia |
| Infrastructure | Device, iCloud and direct user connections only; no application backend |
| Sync protection | End-to-end encryption of financial contents is mandatory |
| Tax scope | Recordkeeping, user rates, scenarios and export; no statutory tax engine |
| External costs | Model both user-funded and application-funded service routes. For AI, only the user pays (No app-funded AI route, 2026-12-21) |
| Noncash archive (2026-11-08) | Net worth stops counting an archived noncash position from its archive date; its valuations and history stay |
| Capital growth (2026-11-08) | First release includes growth assumptions (return, contributions, fees, tax, inflation, horizon) and the capital growth scenario |
| Holding and goal images (2026-11-08) | An investment holding and a goal may have one optional image, kept in the encrypted attachment store and included in backups |
| Manual price freshness (2026-11-08) | A manual price older than the asset's freshness limit is marked stale and still values the holding; the rule and default limit match noncash valuations |
| Retained Capital snapshots (2026-11-08) | Veyrandi saves a Capital snapshot automatically at the end of each month, and the person can save one at any time; saved snapshots stay as recorded |
| Personal facts entry (2026-11-08) | The Personal facts row is only in Settings › Privacy, not in Analytics. The hub shows only parts that work today, first Earning and saving equivalents; parts that need a statistical series wait until the owner approves one |
| Ask AI proposal types (2026-11-08) | Besides a category, the model can propose to add tags to a record and to move a record to another account. Each change applies only through the reviewed Apply. The preview shows the balance effect of a move on both accounts. The cloud request review lists the tag and account names that are sent. The model still cannot propose an amount, a date or a note |
| Ask AI periodic reviews (2026-11-08) | Manual only. A periodic review is a saved review with a name and a weekly or monthly cadence. Generate current review sends through the normal Ask AI request: on a cloud route, the switch "Review the data to send" controls the review of the data, and on the device it runs at once. One run per period: a second Generate opens that run. Pause, resume and delete. No standing consent, no allowance, no notifications, no background runs |
| Ask AI usage and limit (2026-11-08) | Each run shows its usage: the app estimate from the dated price, and the tokens and charge that the provider reports, kept apart; Unknown when nothing is reported. The person can set a spending limit per period. The app checks the estimate against the limit before each send and refuses a send over the limit with a clear message |
| Ask AI entry from cards (2026-11-08, changed 2026-12-22) | The insight card in Overview has "Ask about this". In Analytics the root has one Ask action, the AI item in the toolbar, and the pages behind the week, work, and yearly subscription cards have "Ask about this". It opens Ask AI with the period and accounts of the card or page as the scope and an empty composer, and sends nothing until the person asks |
| Budget even pace (2026-11-09) | Planned-aware line. Each known planned payment of the budget counts in full on its due day, and the rest of the limit spreads evenly by calendar day over the period. Ahead means any amount above the even-pace amount while the limit is not reached; Over keeps its own state. Core calculates it with exact Money |
| Exchange-rate feeds (2026-11-09) | Opt-in central banks. The person chooses the National Bank of Georgia for GEL, the European Central Bank for EUR or the Bank of Russia for RUB. Requests go only to that bank, with no key, over the ephemeral HTTPS route, after an on-screen disclosure. The ECB attribution shows with its rates. Manual rates stay. Open release item: each feed needs a rights check for a paid app before release; this decision does not settle it. Findings: [data feed rights](research/data-feed-rights.md) |
| Ask AI spaces in the Data scope (2026-11-09) | Open space only. Ask AI reads only the space that is open. The Data scope sheet shows that space as locked on and says that other spaces are not read; Ask AI does not open other local books |
| Ask AI lost charge (2026-11-08) | When a cloud request ends with an unknown charge, OpenRouter only: the app compares the key's usage before and after the request and shows the result as approximate, because other apps can use the same key. OpenAI and Anthropic keep the no-lookup state: the provider may still charge, the run points to the provider account, and the estimate stays held under the limit |
| Foreign purchase refund (2026-11-08) | A refund of a foreign-currency purchase uses the amount that the bank actually credited to the account. A rate difference stays on the purchase as a gain or loss |
| Split purchase refund category (2026-11-08) | A refund of a split purchase has the same category shares as the purchase by default. The person can change them |
| Transfer as a split part (2026-11-08) | A split part can be a transfer to another account of the same person. That part is not spending, and it moves money between the two accounts |
| Subscription category (2026-11-08) | A subscription can store one expense category. Its mark, ring and title chip use the stored color of that category with the item glyph, and its page shows the category in Details. A subscription without a category keeps the neutral mark |
| Merchant logos (2026-11-08, changed 2026-12-25) | No merchant logos in the first release. Each merchant uses its category glyph. A subscription of a known service shows the Veyrandi drawing of the logo of that service. The app loads no logo from the network and shows no brand color |
| Statistical sources (2026-11-11) | Several countries, each opt-in. The first release has Geostat for Georgia, Eurostat for the EU and the World Bank for Russia. The person turns each source on separately, as with the exchange-rate feeds. Each source needs a rights check before release |
| Russia income source (2026-12-21) | The World Bank Poverty and Inequality Platform replaces Rosstat as the source for Russia, because Rosstat has no channel that the app can read. The app shows the World Bank as the source. Contract: [data sources](insights/data-sources.md) |
| Average pay by country (2026-12-25) | The app shows the average pay of the selected country from a bundled table: the OECD for 41 countries and Geostat for Georgia. It sends no request, and each other country has no value. Contract: [data sources](insights/data-sources.md#average-earnings-by-country) |
| No app-funded AI route (2026-12-21) | Veyrandi does not pay for AI requests. A person pays the provider with an own API key or an own plan. This decision replaces each earlier statement that app-funded routes come later. Settings show no route that Veyrandi pays for |
| Feed rights check (2026-11-11) | A research pass reads the terms of use of each exchange-rate and statistical feed and records the links and findings. The owner makes the final decision for each feed. Findings: [data feed rights](research/data-feed-rights.md) |
| Shared records without a live check (2026-11-11) | Shared records, members, roles and invitations go behind an Application boundary and are checked against a test double of the CloudKit share. The live check with two iCloud accounts and a CloudKit container happens before release |
| Siri check (2026-11-11) | App Intents are checked through Shortcuts in the Simulator. Real Siri is checked on a device before release |
| Mockup gaps in the first release (2026-11-11) | All open rows of the mockup gap audit go into the first release, with these exceptions. Ask AI: Apple Private Cloud Compute stays later, and there is no app-funded route (2026-12-21). The ChatGPT plan route is in the first release (owner decision 2026-12-21, [ChatGPT plan access](ai/chatgpt-plan.md)). Rows that exist only as mockup proposals go into DESIGN.md first |
| No business tools (2026-11-11) | The app has no business tools: no business page, clients, income allocation, business tax or invoices. Remove them from the app and from the mockups |
| Agent access (2026-11-27) | A local agent that the person connects on the Mac works under a grant with one book and one level. Read: the agent reads. Propose (the default): each change waits for review in the Mac app. Edit: the agent commits a change of at most 20 entities without that review, up to 100 entities in one hour (owner decision 2026-12-04), and each other change waits for review. This is a new path beside three earlier decisions, which keep their scope: Ask AI inside the app still applies each change only through the reviewed Apply and never writes by itself. A record that an agent created holds a mark. History import by an agent always goes through review, and accepts only dates before the opening of the account, so it changes no balance. The grant states that the agent sends what it reads to its model provider |
| Hidden names and restart (2026-12-17) | In hidden mode a name stays, and each digit in it shows as "•" ("Rent ••••", "iPhone ••"). The name of an investment asset follows this rule too (2026-12-24). Analysis, Places, export, and the send to an AI provider keep their stricter rules. Hidden amounts stay hidden after a relaunch until the person shows them; this replaces the reset at relaunch of 2026-10-08 |
| Amounts in widgets (2026-11-22) | Widgets show real amounts and names. On a locked device and in hidden mode the system mask covers the values. This replaces generic widget content. Hidden mode and the app lock reach a widget at its next render (accepted 2026-11-24). Design: [DESIGN.md section 16](design/spec/16-widgets.md) |
| Undo of an approval (2026-11-22) | After Approve of a planned occurrence, the same glass undo banner as for records and budgets shows. Undo deletes the created record and returns the occurrence to pending |
| Life-time positioning (2026-11-27) | The app speaks about spent life, for fatalism and self-reflection. The work time of a cost is "hours of your life"; one day of life is a work day of 8 hours of work time (2026-12-16; it was 24 hours). The tone is a direct challenge. The question "was it worth this time?" appears only after the fact, never in the purchase check. One switch changes the unit of each amount in the reporting currency between money and life time; money widgets stay in money. No text says or implies that a purchase shortens life, changes the time of death, or that saving extends life. This replaces the rule that a work-time equivalent is only a monetary equivalent |
| Life-time estimate (2026-11-27) | For a person who opts in, the app estimates remaining life time as a group average with a 10th to 90th percentile range, from a bundled UN World Population Prospects 2024 life table. The estimate is not a personal forecast and not medical advice. The profile stays on the device of entry: no sync, sharing, export, AI request, log, or diagnostic contains it. A risk factor needs a model calibrated to the bundled table; with no such model the app uses the population table. The counter shows "≈" and whole days, with no date of death and no timer to the second. The app needs no legal review, because it is open and gives no medical recommendation. This replaces the rule that the app does not estimate a remaining lifespan; the rule that no text says a purchase shortens life stays |
| Default life table (2026-12-05) | A new life-time profile uses the UN World Population Prospects period table. The cohort basis and the national sources stay choices in the profile and do not become the default. |
| Entry and account (2026-12-16) | Add opens the amount at once, and each other way of entry is in the same form. The default account is the only account, or the account that the person used last, and it is visible before Save; an account set in Settings comes before these two. The Entry mode setting ends. There is no "Saved" screen: the new record shows in its place in the list, with Undo. Design: [DESIGN.md section 6](design/spec/06-entry-editing-and-review.md) |
| Left with no budget (2026-12-16) | With no budget, the app offers to set one in the place of "Left". It does not calculate "Left" from a balance. Design: [DESIGN.md section 4](design/spec/04-modular-dashboard.md#no-budget) |
| Planning order (2026-12-16) | An overspent budget is first, then the next payment. Design: [DESIGN.md section 3](design/spec/03-information-architecture.md) |
| Life tools (2026-12-21) | The first version has the Life tools: shopping lists, weekends, jobs, habits, and owned items. Their screens are completed, not removed. This replaces the decision of 2026-12-16. The split of a bill between people stays. The work-time comparison uses the pay that the person enters or a job ([design](design/spec/07-reports-facts-and-ai-dialogue.md)). Life tools open only from Planning; Capital has no entry (2026-12-22) |
| Money owed (2026-12-21) | A debt is the only record of money that the person owes. A noncash position is an asset only |
| Trip and event (2026-12-21) | A trip and an event are one object: dates, budget, linked records, and shared balance. A relocation, a repair, and other plans are spending plans only |
| Names in system search (2026-12-16) | The system search of iPhone and iPad can find the names of accounts and goals. The switch is off by default, and no amount goes into the system index. Design: [DESIGN.md section 3](design/spec/03-information-architecture.md#system-surfaces) |
| Mac book stays open (2026-12-16) | The Mac app does not close the book when another app is active. The book closes by a command, at a screen lock, and after 15 minutes of idle time. Design: [DESIGN.md section 17](design/spec/17-mac.md#settings) |
| Reflection question (2026-12-16) | The detail of a cost asks "Was it worth the time?" when the cost is more than one work day of 8 hours. Design: [DESIGN.md section 7](design/spec/07-reports-facts-and-ai-dialogue.md) |
| Mac inspector (2026-12-16) | The inspector closes when nothing is selected, and the window keeps its width. Design: [DESIGN.md section 17](design/spec/17-mac.md#window) |
| Mac Planning page (2026-12-16) | The three planning menus of the Mac app become sections of one Planning page. Design: [DESIGN.md section 17](design/spec/17-mac.md#window) |
| Category order for the form chips (2026-11-22) | By frequency. The categories that the person chose most often recently come first. The app computes the order from the records; the data needs no new field. The period is the last 90 days, and a tie is in order of the names (2026-11-23) |

EU names a target region, not identical banking, tax or statistical coverage in
all member states. Country/territory identity, display language and display locale
are independent. Initial fiat scope does not prevent later asset quantity models.

## Selected defaults by questionnaire domain

| Interview questions | Selected baseline and controlling contract |
| --- | --- |
| 1–20: ledger | Financial date is the default as-of basis. Future actuals are excluded from today's balance. Opening balances anchor start of day; older history is not counted twice. Linked refunds affect the refund period and the lifetime net purchase view. Manual batches are atomic; import can apply an explicitly selected valid subset. Use exact checked amounts, explicit rounding, mandatory technical revisions and grouped 30-day restore. Details: [domain](domain-model.md), [data](data-model.md). |
| 21–27: ownership | Each space owns its accounts, categories, tags, counterparties, plans and defaults. Personal settings stay person-specific. Moving records requires an explicit reviewed command and complete relation handling. Cross-space transfers need authority over both sides. Local and cloud books remain separate by default; merging is previewed and deduplicated. Details: [domain](domain-model.md), [security](architecture/security-and-recovery.md). |
| 28–33: classification | Support nested categories, separate income/expense applicability, counterparties with roles and aliases, mixed splits, and tags/notes/attachments at event and component level. Archive used classifications instead of breaking references. Explicit rule priority resolves overlaps; equally ranked conflicting rules require review. Details: [domain](domain-model.md). |
| 34–40: recurrence | Support daily/weekly/monthly/yearly/custom intervals and effective-dated conditions. Default missing monthly day is the month's last day. Pause skips occurrences without shifting the schedule. Due events create obligations/drafts by default, never proof of payment. Deterministic automatic recording requires a separate user policy. Partial, early and combined payments use explicit links. Details: [domain](domain-model.md). |
| 41–48: budgets | Support expense limits and allocation of available money, custom periods, rollover choices, goals, protected reserves and forecasts. Assignments do not move cash. One funding identity prevents goal/plan double counting. Overlapping budget views remain views of the same activity. Details: [domain](domain-model.md). |
| 49–55: plans | Support purchase/event types, alternatives, nested components, quantity/price/tax/fee/reserve estimates, ranges and revisions. A component can have multiple obligations and payments; one payment can fund several components. Deposits, retained obligations and refunds survive cancellation with their financial meaning intact. Details: [domain](domain-model.md). |
| 56–61: liabilities | Support borrowing/lending, credit cards and installments, separate principal/interest/fees, partial/early/foreign-currency settlement, overpayment and forgiveness. Credit-card purchases incur expense once; principal repayment is a transfer. Old debt and reserves have distinct identities. Details: [domain](domain-model.md). |
| 62–68: capital | Model assets, trades, holdings, corporate actions and price observations independently from cash. Initial positions may have unknown cost. Average/FIFO/specific-lot methods and return measures are explicit calculation policies. Deposits support effective-dated rates and user tax assumptions. Statutory reporting is excluded. Details: [domain](domain-model.md). |
| 69–75: contexts and tools | A record can link to multiple contexts through attributed amounts without duplication. Sharing requires a space or scoped authorized output. Place data is optional. Work/pay, business classifications, settlements, shopping quantities, habit baselines and warranty documents have typed records. Details: [domain](domain-model.md), [data](data-model.md). |
| 76–82: input and automation | First imports use user files with preview and mapping. Providers remain individually gated. Pending observations are separate from accepted actuals. User corrections are preserved over refreshed evidence. Explicit match/different decisions survive refresh. Locked capture preserves a protected draft; financial application needs an approved complete command. An external agent under an edit grant is the one other path (Agent access, 2026-11-27). Details: [integrations](architecture/integrations.md), [security](architecture/security-and-recovery.md). |
| 83–89: reports and facts | Derived reports label their scope, date/currency basis and incomplete inputs. History recalculates after corrections; retained reports/facts are immutable dated snapshots with stale notices. Personal facts use only compatible approved distributions; work/saving equivalents run locally. Details: [domain](domain-model.md), [insights](insights/README.md). |
| 90–95: AI | Local Apple and user API routes plus conditional native/provider routes are modeled separately. The user pays each provider. Consent is scoped per conversation/run; exclusion is default for attachments and identity data. AI proposes selected changes for review, never writes by itself. This rule is for AI inside the app; an external agent has its own grant (Agent access, 2026-11-27). Runs retain minimal reproducible inputs and user-controlled history. Details: [AI](architecture/ai-and-insights.md), [security](architecture/security-and-recovery.md). |
| 96–103: durability | Persist manual/edit/import/AI drafts, exact accepted effects and replay results. Protect attachments and archives. Full backup/export, restore preview, 30-day trash, conflict handling and key recovery are explicit contracts. No unreleased-format compatibility is required. Details: [data](data-model.md), [security](architecture/security-and-recovery.md). |
| 104–108: external services | Keep entitlement, payer and data authority separate. Expiry must not remove records or block local read/export. API, spreadsheet delivery, scheduled reports, execution, monitoring and browser access require a backend-free mechanism and verified provider rights. Details: [integrations](architecture/integrations.md), [delivery](architecture/delivery-plan.md). |
| Purchase decisions (F-260–F-269) | Wait tiers in the reporting currency: below 25 none, 25 to below 100 one day, 100 to below 500 seven days, 500 and above thirty days; the user can edit tiers per space. Purchase review at day 14. A less strict commitment change takes effect after a fixed 48 hours, the same for every commitment, with no user choice. Commitment kinds: a wait at or above an amount and a weekly or monthly cap for a category; a no-spend period is a challenge with allowance 0. A personal pattern needs 5 answers. No badges, levels, or scores. Copy is neutral. The purchase check offers Buy now, Wait, and Skip with equal weight. A not-spent amount is an estimate; only a confirmed transfer or funding allocation counts toward a goal. Nothing blocks a payment. Details: [purchase decisions](purchase-decisions/calculation-rules.md), [domain](domain-model.md). |

These choices establish a complete target model. They do not require every entity
or adapter to exist in the first implementation slice.

## Experience defaults

Use the five destinations and personal per-space dashboard in DESIGN.md. Preserve
native accessible controls and user names across language changes. Support each
language completely before a language-support claim. Use locale-aware entry with
unambiguous currency codes; never infer currency from language or country alone.
The device timezone is captured at creation. Travel or a locale change does not
rewrite financial dates or recurrence ownership. Calendars expose a week-start
preference; stored financial days use the explicit date contract.

Use local notifications and user-approved calendar exports; do not add server
scheduling. Default reminders use generic lock-safe text and are opt-in by topic.
Use contextual offline help rather than a mandatory remote setup flow. Source
status, delivery uncertainty and permissions are visible. Unavailable capture,
map, model or provider routes preserve manual entry and local views.

Use device authentication for optional app lock and protect background snapshots.
Avoid a separate service identity for local tracking. iCloud access and external
provider sessions are separate identities with separate revocation. Diagnostics
stay off by default and never include the ledger, documents, keys or raw AI
context. User-selected diagnostic export is previewed and redacted.

Subscription discovery runs locally on accepted observations. Default candidates
need at least three similar merchant/currency charges with a recognizable interval;
variable-price candidates show an uncertainty range. Keep dismissals keyed to the
source pattern until changed evidence merits a new review. A charge issue compares
against effective contract terms, not a guessed constant price. Alerts are opt-in;
closed issues remain inspectable until the user deletes them.

Subscription tracking (2026-10-11) uses these defaults. Decision points cover the
next 60 days: a trial that converts, a price change, a renewal with four or fewer
charges a year, a fixed term that ends, and an expiring paying account. The charge
check compares expected slots of the month to date with unlinked accepted expenses
of the same space, currency and counterparty (or payee name without one) within 3
days; it never creates a link or counts a candidate as paid. A usage answer stays
with the subscription and is asked again after 90 days; a no only adds its yearly
cost to Could save. A subscription stores one type from a fixed list; two or more
live subscriptions of one type overlap, except other and insurance. A what-if that
leaves subscriptions out changes no record.

With no account set, entry uses the only account of the space or the account that the
person used last (Entry and account, 2026-12-16). The person's default account maps
each space to one scoped account unit, including its currency. It is a local
personal preference, separate from shared space defaults. Selection requires an
active unit and parent account. An unavailable saved choice requires a new choice;
it never selects another account silently. The account page updates
only its own space, preserve unrelated fields, and use the accepted
preference revision. Explicit personal preferences precede template defaults.

## Statistical fact defaults

Keep income, consumption and net wealth distinct. Collect only inputs required by
the selected metric; use explicit person/household allocation and ownership shares.
Support negative wealth; exclude unknown components from a total only with a
visible completeness warning. A rank needs a compatible distribution and matching
population denominator. Use a band when the source cannot support a point value;
show ties and precision from the source's allowed method.

Use entered pay or a job, with its paid or actual hours, as the explicit basis
for work equivalents (Life tools, 2026-12-21). Savings time requires positive capacity after selected obligations.
Recurring projections use their actual calendar occurrences and effective prices.
No percentile is derived from a mean/median/GDP, or extrapolated beyond source tails.
Year, purchasing-power and currency alignment must be allowed by the metric
contract; otherwise show unavailable. Saved facts preserve their evidence snapshot
and show a notice after source/input revision. Private profiles and facts remain
local; fact reminders and sharing require separate opt-in and preview.

For each production statistical series, repository review must approve terms,
coverage, transformations, cadence, retention and revision rules. No generic
freshness duration can replace a source's publication schedule. A source-specific
maximum payload and retry limit must be fixed before enabling retrieval. Candidate
research remains research until this evidence exists. Public requests contain no
private income, wealth, identity or transaction parameters.

## Key recovery default

Provide a user-held recovery kit and an already-authorized-device transfer route.
There is no operator escrow or recovery bypass. Explain before sync enrollment
that losing every authorized device and recovery secret makes encrypted cloud
contents inaccessible. Credentials do not travel in financial sync/backups; a new
device reconnects its providers. The protocol and recovery ceremony require
security acceptance under the [security contract](architecture/security-and-recovery.md).

## Conditional routes and remaining gates

No application backend may be introduced to satisfy a catalog item. External
routes are eligible only when the device can use the user's supported connection
or an approved native provider flow without embedding server secrets. iCloud
transports encrypted content; E2EE must be demonstrated for keys, attachments,
sharing and recovery, not assumed from cloud availability.

Application-funded services other than AI require provider-supported secure native attribution
and enforceable costs without an application backend. A shared long-lived API
secret in the app is prohibited. If a provider cannot meet these conditions, that
route stays unavailable; user-funded or local routes may still work. Product IDs,
prices, quotas and offer terms need actual StoreKit/provider configuration before
purchase or funding acceptance. Data remains readable/exportable on expiry.

Credit/breach monitoring, cancellation, negotiation and payment/exchange actions
need provider coverage in the target market, permitted native access, explicit
identity disclosure and action-specific approval. No financial execution is
inferred from read access. Reports can be created locally; unattended delivery
requires a supported user connection, recipient consent and verified scheduling
limits. Browser/API features stay conditional on a backend-free, protected,
authorized mechanism; there is no server implementation commitment.

The native Mac development app has the five destinations and Review
([F-087](features/experience/f-087-mac-companion.md)). It can join a personal iPhone book
through opt-in encrypted iCloud sync. The first
release still targets iPhone and iPad. The Mac app gets its own interface with the same scope and
look and feel (owner decision 2026-12-14, [DESIGN.md section 17](design/spec/17-mac.md)); the
part that is not built is planned work. Mac distribution and watchOS are future work. See [delivery plan](architecture/delivery-plan.md)
for the local-first sequence and observed acceptance gates.

## Checks

[Rules and their checks](rules.md) maps the rules of this document to these checks:
[`catalog-count`](rules.md#repository-rules).
