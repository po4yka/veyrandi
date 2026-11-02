## ADDED Requirements

### Requirement: Executable purchase check and financing mockup
The root mockup SHALL route Add and Plans to a read-only purchase check with exact price, category, optional link, note, repeats and stated installment terms. Effects SHALL retain their basis and unavailable reasons. Buy now, Wait and Skip SHALL have equal weight. A price below the first wait tier SHALL offer no Wait. Financing SHALL require explicit fees and interest including zero, retain final-rounding adjustment, and add obligations only after a separate save, without another purchase expense.

#### Scenario: Check and dismiss
- **WHEN** a check of 90.00 uses an envelope of 50.00 and pay basis of 18.00 an hour
- **THEN** it shows Over by 40.00 and 5 hours
- **AND** closing the check changes no plan, actual, funding, or balance

#### Scenario: Installment terms
- **WHEN** 600.00 is split into four monthly payments from 5 Nov with fees 24.00 and interest 0.00
- **THEN** the preview shows total 624.00 and four 156.00 payments with principal and fee separately
- **AND** a 100.00 three-payment principal splits 33.33, 33.33 and 33.34

### Requirement: Executable waits and decisions
Waits SHALL attach to purchase plans, retain local start and end, fixed tier, optional ratings, reasons and extensions. Outcomes SHALL retain early decisions and last price. Buy SHALL present eligible candidates without selecting one and create an expense only through Add new and Save. Confirmed skips SHALL create not-spent estimates separate from confirmed goal funding. A later bought link SHALL cancel its skip estimate.

#### Scenario: Wait across clock change
- **WHEN** a 240.00 wait starts 22 Oct at 19:30 in Europe/Berlin
- **THEN** it ends 29 Oct at 19:30 and a price edit to 80.00 cannot shorten it

#### Scenario: Confirm actual
- **WHEN** a 240.00 plan started 22 Oct has an eligible 228.00 expense on 30 Oct and an ineligible 270.00 expense
- **THEN** only the eligible candidate is offered and variance -12.00 appears only after confirmation

### Requirement: Executable purchase reviews and patterns
Linked actuals SHALL be reviewable at every amount. Selected-category actuals SHALL use the 50.00 threshold and day-14 review. Return dates SHALL reject a date before purchase, retain a two-day reminder and route to the existing refund form while open. Edits SHALL preserve answers; refunds SHALL mark them refunded and remove pending return reminders; deletion SHALL remove answers from rates. Patterns SHALL group by category, payee, weekday, time band and days since confirmed income, require five answers for a rate, and link each figure to its records. Small purchases SHALL show count and net total without a savings projection.

#### Scenario: Threshold and correction
- **WHEN** a linked 30.00 actual and selected-category 49.99 and 50.00 actuals are reviewed
- **THEN** the linked 30.00 and the 50.00 qualify
- **AND** deleting one of five answered actuals changes its group to 4 of 5 answers without a rate

### Requirement: Executable commitments and challenges
Commitments SHALL support scoped wait thresholds and weekly/monthly category caps. Stricter changes SHALL take effect immediately; every loosening, pause or deletion SHALL take effect after 48 elapsed hours and allow cancellation. Challenges SHALL evaluate actuals and unreviewed captures with Over before Unknown before On track, expose source records and day states, and never create money or block entry.

#### Scenario: Delayed cap change
- **WHEN** a cap of 100.00 is raised to 150.00 on 13 Oct at 14:00
- **THEN** 100.00 remains effective until 15 Oct at 14:00 unless cancelled
- **AND** a lower cap of 80.00 applies immediately

### Requirement: Executable system purchase handoffs and recovery
Offline system surfaces SHALL request missing intent fields, render without writes, and require confirmation for decisions. Wallet feedback SHALL say Not confirmed, deduplicate event identity, keep declined drafts out of totals and create nothing on timeout. Reminder topics SHALL have generic private text and actionable denied delivery. Every family surface SHALL honor hidden amounts and current-space roles. Failed or stale writes SHALL preserve input and prior state; a retry SHALL have one effect.

#### Scenario: Cancel and declined tap
- **WHEN** an intent confirmation is cancelled or a declined Wallet draft is rejected
- **THEN** plans, actuals and balances stay unchanged
- **AND** a repeated Wallet event creates only one draft
