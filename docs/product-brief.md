# Product brief

Source: owner's clarification on 2026-10-03.

Cost Of Live will log and track personal finances, expenses, investments, and
service subscriptions. It will also provide AI analysis. This is the initial
scope, not a complete feature specification.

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
  deletion, export, migration, and backup before the first persistent feature.
- Put an AI provider behind a service boundary. Define user consent, data
  minimization, cancellation, timeout, and failure behavior before sending any
  financial data to an external model. Present analysis as a derived result with
  its input period and source. AI output must not alter the transaction ledger
  or initiate a financial action without an explicit user action.

These boundaries guide future design. The setup does not add a ledger schema,
market-data dependency, bank connection, AI SDK, credentials, or cloud service.

## Decisions for the first feature

Choose the first complete flow and its acceptance criteria: manual expense
entry, subscription entry, investment entry, or a dashboard. Confirm currency,
account model, transaction edits, and time-zone behavior. Choose local-only or
synchronized storage, import sources, and the AI provider when those features
enter scope. Then design a small domain model and test calculation boundaries,
invalid input, storage failure, and migrations for that flow.
