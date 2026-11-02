## ADDED Requirements

### Requirement: Executable provider authorization and action confirmation mockup
F-130 routes SHALL disclose eligibility, source account, recipient, exact amount/currency, fees, both exchange amounts/rate and quote expiry. Every provider mutation SHALL require separate action-specific execution authorization and explicit current review. Read-only source permission, local ledger grant, callback, reminder and AI suggestion SHALL grant no execution authority. Unsupported/backend-bound routes SHALL remain unavailable with alternatives.

#### Scenario: Read access is not execution
- **WHEN** a source connection has read permission and a user prepares a payment
- **THEN** the payment requires separate provider authorization and no confirmed ledger record is created by preparation or handoff

#### Scenario: Changed or expired terms
- **WHEN** amount, recipient, account, rights or quote expiry changes after review
- **THEN** confirmation refuses the stale review and preserves input without submitting

### Requirement: Executable provider outcome recovery and ledger reconciliation
Action results SHALL use stable request identity and source-scoped provider references. Pending/confirmed results SHALL have a provider reference; confirmed financial results SHALL retain source evidence before ledger linking. Unknown or pending outcomes SHALL resolve the original identity before retry. Repeated callbacks, status checks and proved feed matches SHALL not duplicate an economic effect. Failed/cancelled/handoff states SHALL not mark paid. Exchange linking SHALL preserve both actual amounts and fees.

#### Scenario: Unknown after provider accepted
- **WHEN** the provider accepted a request but its response is unknown
- **THEN** no paid actual or blind retry is offered
- **AND** resolving the original receipt reveals one outcome that can be matched to one accepted event

### Requirement: Executable provider mandate and card control mockup
Mandates SHALL retain fixed-date/bill/threshold scope, funding/payee, limits, dates, next execution and confirmed effective state. Create/edit/pause/resume/skip/revoke requests SHALL change confirmed state only after provider confirmation and preserve failed/unknown state with original-reference recovery. Local reminders SHALL remain independent. Card/merchant controls SHALL retain exact affected scope, confirmed state and reusable/single-use virtual-card restrictions without card numbers/security codes. Blocking a merchant SHALL not cancel a service or promise universal charge blocking.

#### Scenario: Local reminder and uncertain provider pause
- **WHEN** a local reminder is disabled or a provider pause result is unknown
- **THEN** the external mandate remains active until a confirmed provider outcome changes it

#### Scenario: Unknown card freeze
- **WHEN** the freeze response is unknown
- **THEN** the confirmed card state stays unchanged and status lookup/provider reopening resolves the original request

### Requirement: Executable charge dispute and refund mockup
Disputes SHALL start from an accessible actual and disclose source, duplicates, linked refunds/disputes, eligibility, selected evidence and destination. Submission SHALL require separate authority and explicit review. Submitted/needs-information/in-review/resolved/rejected/unknown states SHALL preserve history. Only a confirmed refund receipt and reviewed ledger acceptance SHALL reduce the linked charge once; expected refunds and provider opening SHALL create no cash.

#### Scenario: Confirmed partial refund
- **WHEN** a 100.00 charge has a confirmed 30.00 refund receipt and the user accepts its ledger link twice
- **THEN** one refund links to the original charge and remaining net spending is 70.00

### Requirement: Provider mockup privacy and failures
Every action SHALL recheck current book, role, authority scope and generation. Hidden amounts and locked previews SHALL disclose no financial terms. Failed or stale saves SHALL preserve input and prior state. Provider/card secrets and selected protected evidence SHALL not appear in logs or ordinary reports. Synthetic outcomes SHALL not establish native/provider acceptance.

#### Scenario: Authority revoked before confirmation
- **WHEN** execution authority or space access is revoked after review
- **THEN** no submission or ledger effect is accepted and the draft remains recoverable
