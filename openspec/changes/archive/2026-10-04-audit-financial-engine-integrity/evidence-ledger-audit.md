# Ledger and foundation audit evidence

## Scope and axes

Reviewed financial changes after 0fc780f through 3f69424: ledger commands, working reads, replay, grouped trash/restore, immutable revisions, balances, transfer/conversion validation, financial dates, exact decimal/rational arithmetic, quantization, interval bounds, typed operands, dependency/date gaps, common read freshness and numerical root evidence.

Standards: shared rules remain pure Swift values and preserve user-owned workspace changes. No new dependency, storage migration or external route is needed. No separate actionable standards finding was confirmed. Formatting, safety and graph checks are completed by the repository gates.

Spec findings:

- P1: matched rule resolution ranked removed rules and checked only the winning rank's space. Removed high-priority rules could change classification; foreign lower-priority rules bypassed scope validation.
- P1: historical account type could change and reinterpret retained activity.
- P1: mixed interest direction could be accepted as a net magnitude, then fail every activity/report read that classifies interest direction.

Checked hypotheses without a confirmed defect: event rebasing retains conversion annotations; read dictionaries check uniqueness before construction; component money validates native directions and transfer conservation; command replay compares the complete command; trash restores complete child effects; exact fractions cross-cancel before multiplication; rational comparison avoids oversized cross-products; solver bounds remain conditional on caller error and continuity assertions. These observations are source review, not durable storage or runtime UI evidence.

## Rule resolution TDD

- `swift test --filter LedgerRuleAuditTests` before the fix: 2 compiled tests failed with 3 assertions. `removedRuleDoesNotWin` returned the removed action, and `foreignLowerPriorityRuleFails` returned a value without an error. Log: `.local-output/audit-rule-red.log`.
- The same command after the fix: 2 tests passed. Log: `.local-output/audit-rule-green.log`.
- Both tests use public `ClassificationRule.resolveMatched`. Expected selection and scope are taken from the validated delta, not from the implementation.

## Interest acceptance TDD

`swift test --filter LedgerInterestAuditTests` failed one compiled runtime test
with one assertion before the fix (`audit-interest-red.log`). Mixed signed
interest was accepted. After the fix, `swift test --filter
'LedgerInterestAuditTests|LedgerRuleAuditTests|LedgerClassificationTests'` passed
8 tests in 3 suites (`audit-ledger-green.log`). The regression uses public
`LedgerEvent` construction.

## Historical account type TDD

The data-model contract requires historical account types to remain stable.
`swift test --filter LedgerAccountTypeAuditTests` ran two tests: the historical
edit failed its rejection assertion before the fix, while the unused-account
edit passed (`audit-account-type-red.log`). The fix rejects a type change once
any unit has an opening or historical movement.
`swift test --filter 'LedgerAccountTypeAuditTests|LedgerBookExecutionTests|LedgerBookCommandSafetyTests'`
passed 13 tests in 3 suites (`audit-account-type-green.log`). Name and inclusion
policy updates retain their existing command path.

## Independent review follow-up: historical unit ownership

The second independent review found that a command could move an anchored unit
first, then change its original account's type. The original guard looked only
at working unit ownership. A sibling case corrected a historical movement to
another unit before reparenting the original unit.

This is an in-scope ledger integrity finding. It implements the existing rule
that edits cannot reinterpret historical account activity. It does not add a
storage format, migration, dependency or new external action. After two review
repair cycles, the parent reclassified this remaining finding against the
original audit scope before any further production edit.

Added ownership and operation-order scenarios, then passed
`./tools/openspec.sh validate audit-financial-engine-integrity --strict` before
the production correction (`audit-unit-ownership-spec.log`).
`swift test --scratch-path .local-output/ledger-audit-final-build --filter
LedgerAccountTypeAuditTests` observed runtime red: five tests in one suite,
three failed assertions. Standalone and combined reparent commands returned
accepted books; the corrected-movement case also accepted the reparent. The
unused-unit test passed. Log: `.local-output/audit-unit-ownership-red.log`.

The working read now retains pre-command historical unit IDs. Historical unit
ownership cannot change; current openings and movements also protect ownership.
Account-type checks use the same history predicate. Unused ownership remains
editable. After the fix,
`swift test --scratch-path .local-output/ledger-audit-final-build --filter
'LedgerAccountTypeAuditTests|LedgerBook|LedgerInterestAuditTests|LedgerRuleAuditTests'`
passed 23 tests in seven suites (`audit-unit-ownership-green.log`).
`./tools/lint.sh` passed (`audit-lint-unit-ownership.log`). The parent repeats
final gates and the independent review for the corrected bundle.
