# Evidence

## Owner decision (2026-12-04)

The owner chose an unlinked refund kind: a history row can have the kind `refund`, and approval adds it as a refund record with no link to a purchase.

## Checks

- `build-gate -- swift test --jobs 4 --filter 'NativeHistory|NativeImport|NativeAgentSkill'`: exit 0, 73 tests in 8 suites passed, including `NativeHistoryStageTests/refundRowIsMoneyInAndNoDuplicateOfItsPurchase()` and `NativeHistoryApprovalTests/approvedRefundIsAnUnlinkedRefundInAnExpenseCategory()`.
- `xcrun swift-format lint --strict` and `swiftlint lint --strict --quiet` on the changed Swift files: exit 0.
- `./tools/openspec.sh validate add-history-refund-kind --strict`: valid.

## Not checked

The Mac review view was not run. Its source is unchanged; it filters categories by the row kind, and the review now lists `refund` for expense categories. The complete `./tools/check.sh` was not run.
