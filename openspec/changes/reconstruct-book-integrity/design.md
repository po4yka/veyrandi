## Context

Multiple native clients read the same book. A draft, a reviewed command and a report have different lifetimes. A successful local save can precede replication.

## Goals / Non-Goals

Make the ledger responsible for operation identity, accepted effects, authorization and review freshness. Keep financial rules deterministic and exact. The app stays local first. No automatic cloud replication of plaintext or backward compatibility.

## Decisions

- Keep one write path. Index commands and entity IDs and make receipt lookup independent of view logic. Retain full validation for restore and replay. Use current-format stores.
- Bind entry values to unit currencies. Capture every accepted effect before displaying success. Use the reviewed basis for conflict decisions and a repeatable request identity for recovery.
- Deliver through book-scoped permission checks. Keep transfer and split semantics. Build separate bytes for each request. Hand them to the system without a shared temporary file.
- Publish an answer with its selection and source revision. Isolate independent report failures. Pass explicit periods and forecast facts to the consented analysis path.

## Risks / Trade-offs

Indexes use memory and must agree with replay. A stale comparison requires a new review. Test through the public session, real local stores, simulated sync devices and selected native interactions. Monitor cold and warm behavior separately. A simulated transport cannot establish live cloud acceptance.
