# Tasks

## 1. Federal Reserve source

- [x] 1.1 Read the H.10 release page with one read-only request and record the evidence in design.md.
- [x] 1.2 Remove the adapter, the CSV parser, the capability entry, the `FXSource` case and their tests. Check: `swift build` and the `FX` test suites pass.
- [x] 1.3 Correct `docs/currency-rate-integrations.md` and `docs/currency-rate-source-research.md`.

## 2. Count rule for digits

- [x] 2.1 Add the refused and accepted cases to `NativeConversationTests`. Concrete input before the change: "There were 1200 charges." passed; "Spending rose in 2026." was refused.
- [x] 2.2 Bound each count by the context and accept the year, day-month and number-ending forms. Update the instructions. Check: `NativeConversationTests` passes.

## 3. Notification budget

- [x] 3.1 Add the lending tests to `NativeNotificationBudgetTests`. Concrete input before the change: the upcoming-due center kept 32 of 40 requests while the other centers held none.
- [x] 3.2 Add `allowance`, `held` and `pending`, and pass the pending requests at the budget call of the three centers. Check: `NativeNotificationBudgetTests` passes.

## 4. Treasury snapshot

- [x] 4.1 Check for a record date inside a quarter-end month that is not its last day. Result in evidence.md; no source change.
