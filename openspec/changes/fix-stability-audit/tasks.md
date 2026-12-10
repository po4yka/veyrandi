## 1. Cloud and local stores

- [x] 1.1 Verify that device removal copies side data and checks every required write before it removes the source. Test a remote attachment, partial failure and retry.
- [x] 1.2 Allow a kept copy to open in a fresh local store. Test recovery, shared setup and rejection of stale writes.
- [x] 1.3 Verify zone identity, keys, sharing, transfer and deletion state under retry and concurrent calls with the relevant sync and persistence tests.

## 2. Device apps and agent access

- [ ] 2.1 Verify app lock, presentation, split editing, capture, notification and task lifetimes with package and native tests.
- [ ] 2.2 Verify agent access, pending history review, book selection and CLI input at their authorization and process boundaries.
- [x] 2.3 Check the privacy declarations for the affected app products and the widget test bundle configuration.

## 3. Numeric and service boundaries

- [x] 3.1 Verify bounded chart, growth, life-time and longevity calculations and profile saves with package tests.
- [x] 3.2 Verify import format detection, records and recurring dates with package tests.
- [ ] 3.3 Verify the AI stream and budget, StoreKit verification and backup and provider error paths with the affected tests.

## 4. Integration

- [ ] 4.1 Run the selected repository and native checks on the integrated changes and record the actual results and gaps.
