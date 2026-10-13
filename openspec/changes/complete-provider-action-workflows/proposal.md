# Why

F-130–F-133 have no reviewable execution authority, confirmation or unknown-result recovery route in the mockup. Read-only connections must not authorize provider mutations.

# What Changes

- Add provider action discovery, separate scoped execution authorization and explicit immutable confirmation for payments, transfers and exchanges.
- Track handed-off, pending, confirmed, failed/cancelled and unknown results by stable request/provider reference. Resolve uncertainty before retry and link financial evidence to the ledger once.
- Add provider-native mandate lifecycle, card/merchant/virtual-card controls and charge-linked dispute/refund handoffs with separate confirmed state and evidence selection.
- Update handoffs, catalog/coverage and event regressions. No native UI, live provider, network call, card issuance, payment or external submission is implemented.

# Capabilities

## Modified Capabilities

- `service-models`: executable provider execution and recovery mockup journeys.

# Impact

Root HTML, its registration/handoff, audit follow-up, tests and this bounded change. Connection read access, local-interface grants and spreadsheet grants remain separate. Preserve concurrent color work.
