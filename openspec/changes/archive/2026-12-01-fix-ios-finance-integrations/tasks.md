## 1. Implement and verify the audit fixes

- [x] 1.1 Enforce export permission at both CSV destinations and test the role boundary.
- [x] 1.2 Scope Wallet deduplication to its book and test matching payments in two books.
- [x] 1.3 Use distinct monthly file paths and test colliding names and UUID prefixes.
- [x] 1.4 Apply the settlement cutoff and test the days before and on settlement.
- [x] 1.5 Make entry request replay idempotent and test retained requests.
- [x] 1.6 Reject bank messages without an amount and verify both outcomes.
- [x] 1.7 Preserve pending purchase and warranty reminders on error and test retry.
- [x] 1.8 Check the coverage of due-date answers and test an incomplete period.
- [x] 1.9 Remove notification inspection from book startup and verify delayed reconciliation.
