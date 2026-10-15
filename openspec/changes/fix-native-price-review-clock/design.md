# Design

The price-only boundary uses existing NativeLedgerSession APIs. Exact active command receipt may reconcile through commit, which refreshes authority. Exact pending review must reconstruct to the same prepared request before commit. Otherwise retainReviewedCommand uses original quote.basis.observedAt; reconstructed retained preparation must equal original prepared request before actual-time commit. Retention failure stops dispatch. Foreign/stale basis, wrong units, changed payload and wrong observation clock do not become new authority.

Native168.013s failure after retained correction is the route red. Public tests invoke this production boundary with preparation and dispatch instants separated by at least3seconds, real ledger/review stores and actual save/ack failure observers.
