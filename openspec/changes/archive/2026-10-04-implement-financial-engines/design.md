# Design

## Context

See proposal.md. Core already owns immutable records, checked exact values and calculation read identities. Feature records currently validate local invariants only.

## Decisions

Use public Core value boundaries: LedgerBook and its atomic command reducer; ObligationCalendar expansion and preparation; ForecastRun evaluation; FundingEngine backing and proposals. Tests use synthetic records at these boundaries. The user's implementation request authorizes these seams under the existing Core architecture.

Store no mutable global state. A ledger command returns a new complete read and outcome, so an adapter can commit it atomically. Replay binds both typed content and expected revisions. Reconstructing a value tests replay continuity but does not establish durable storage or authorization.

Use FinancialDate for accounting and day ordering. Retain schedule anchors and zones. Seek to bounded windows, reject invalid or overlapping terms, and expose clock adjustments. Calendar preparation cannot grant posting authority.

Use exact money/rational operations, explicit conversion and disclosed quantization. Preserve financial openings separately from report date reductions. Forecast source links replace earlier representations rather than subtracting them twice. Missing basis is explicit and prevents a complete claim.

Funding proposals are read-only. Net eligible signed cash, then subtract outstanding assignments once. Validate account backing and pooled backing together. Expected receipts do not enter funding. Return shortages as evidence; do not fabricate credit.

Workers own separate source/test groups and evidence files. Parent owns specs, integration tests, documentation, final validation and Git. All work uses the shared checkout without reverting other contributors.

## Risks / Trade-offs

- Adapter authority and durability are separate: public outputs do not claim persistent commits or external payments.
- Finite exact representation and bounded calendar horizons can reject requests: return an explicit error without partial accepted writes.
- DST behavior depends on Foundation timezone data: verify gap and fold fixtures on host and Simulator.
- Existing calculation snapshots remain historical. Feature outputs must retain input identities and avoid asserting adapter-level read isolation.

## Data policy

Change current records directly when required. No migrations or compatibility paths before confirmed App Store publication.
