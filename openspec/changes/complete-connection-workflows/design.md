# Context

Owners: F-090–F-095, F-240–F-252; docs/connectors/{architecture,source-contracts}.md; docs/architecture/{integrations,security-and-recovery}.md; product decisions; domain/data models; DESIGN.md. Discovery declares exact region, dataset and account-type eligibility, recipients, fees and backend gates.

# Decisions

One current-book session store owns connections, selected external identities, source revisions, review batches, grants and deliveries. A bundled synthetic read-only source supplies exact EUR evidence for positive reviews. Other declared capability states stay independently unavailable. Source permission grants no execution authority. Each mutation validates current role, book, generation and reviewed snapshot. Source IDs are scoped and revisions are retained; equal amounts do not establish identity. Pending records are evidence only. Explicit supersession proposes a correction and preserves user labels unless the user accepts a changed label. No absence alone deletes an actual.

Ledger acceptance uses existing entry/edit/transfer/refund boundaries. Opening balances need explicit review at the selected history start; reported balance is not an authoritative ledger overwrite. Pause/unlink/disconnect/retirement invalidate in-flight acceptance and preserve accepted history. Local credential removal does not claim remote revocation. Personal grants target a foreground/local interface, with expiry, rights, scope and replay/version checks. Spreadsheet jobs retain immutable reviewed source rows and one delivery identity; unknown results resolve before retry and partial delivery extends the same copy.

# Public boundaries and checks

Use HTML labels, fields, dispatch and resulting ledger state through mockup_runtime.cjs. Synthetic source callbacks and failure selectors stay outside the app. TDD applies to template behavior, with observed red/green per slice. Native transport, Keychain, OAuth/PKCE, durable cursor/replay and provider receipts remain unrun; no native production behavior changes. Run focused tests, affected Settings/root/index checks, strict OpenSpec and the relevant repository gate. Render normal EN and larger RU, hidden/access and failure states. The handoff maps these to future native unit/UI/e2e/snapshot checks.
