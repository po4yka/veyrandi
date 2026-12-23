# Product brief

Source: owner's clarification on 2026-10-03.

Veyrandi will log and track personal finances, expenses, investments, and
service subscriptions. It will also provide AI analysis. The
[feature registry](features/README.md) defines the planned functional scope.
The [user journey registry](journeys/README.md) connects features into complete
paths with recovery. The [gap review](features/gap-review.md) records catalog
additions. Each feature has its own description. The catalog does not define a
release order or claim that application behavior is implemented.

The [personal financial fact family](insights/README.md) plans country and world
comparisons, purchase equivalents in working or saving time, and purchasing-power
context. Facts require compatible open statistics, visible source dates and
formulas, uncertainty, and privacy controls. They are planned, not live estimates.

The [AI analysis plan](ai/README.md) covers all authorized financial domains,
evidence-backed explanations, and read-only tools. It separates Apple local
models, conditional Apple cloud and ChatGPT plan access, and user-owned API
connections. Each route needs its own eligibility, privacy, and funding checks.

The [planned spending family](planned-spending/README.md) defines a dedicated
screen for intended purchases and future expenses. It connects estimates,
payment stages, dates, funding, budget impact, reminders, and actual-payment
review while keeping intentions separate from confirmed spending.

The [Shortcuts automation family](automation/README.md) plans typed finance
actions and user-configured workflows, including conditional iOS 27 triggers,
storage, entity context, protected execution, and system-model composition.
Forwarded events retain review and source limits; they are not a bank-history feed.

The [purchase decisions family](purchase-decisions/README.md) plans a purchase
check before payment, price-based waits, decision outcomes, reviews, return
reminders, spending commitments, and no-spend challenges. It uses the existing
ledger, budgets, goals, and plans. A decision never moves money or blocks a
payment, and an amount that was not spent is an estimate.

## Boundaries for implementation

- Represent amounts with decimal values or explicit minor units and an ISO
  currency code. Define rounding at calculation boundaries. Use locale-aware
  display. Avoid binary floating point for account totals and transaction values.
- Keep recorded transactions distinct from investment valuations and derived
  reports. Record dates, currencies, and source provenance. Define exchange-rate
  sources and timestamps before adding conversions or portfolio totals.
- Model subscription recurrence and reminders separately from a confirmed
  payment. A scheduled charge is not an observed transaction.
- Keep personal financial data private by default. Define local storage,
  deletion, export, user-file import, and backup before the first persistent feature.
  Before confirmed App Store publication, change the current schema directly;
  do not add database migrations or backward compatibility layers.
- Put an AI provider behind a service boundary. Define user consent, data
  minimization, cancellation, timeout, and failure behavior before sending any
  financial data to an external model. Present analysis as a derived result with
  its input period and source. AI output must not alter the transaction ledger
  or initiate a financial action without an explicit user action.

These boundaries guide future design. The setup does not add a ledger schema,
market-data dependency, bank connection, AI SDK, credentials, or cloud service.

## Approved scope and first local stage

The [product decision baseline](product-decisions.md) records the owner answers
and selected defaults for the complete catalog. The first release targets iPhone
and iPad, with the interface languages of F-083 and EU, US, Russia and Georgia as target
markets. Markets do not establish live provider or statistical coverage.

The first local stage covers accounts, editable opening balances, manual
operations, correction, relaunch, transfers, optional categories, multiple fiat
currencies per account, attachments and reviewed user-file import. The
[domain model](domain-model.md) and [data model](data-model.md) prepare business
objects, relationships, invariants and durable command boundaries.

Device sync and shared spaces follow in separate stages. The allowed
infrastructure is the device, iCloud and direct user connections; no application
backend is allowed. Financial synchronization requires end-to-end encryption.
Tax support uses user rates, scenarios and export, without a statutory tax engine.
Both user-funded and application-funded external service routes are represented;
each application-funded route needs a secure provider-supported native mechanism.

Follow the [development workflow](development-workflow.md): update the spec in
`docs/specs/` in the same commit as the behavior. The full target model
does not mean all catalog features are selected for the first release or live.
