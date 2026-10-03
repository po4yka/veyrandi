# J-060 — Confirm a provider transfer and reconcile it

Status: Planned.

## Goal and linked features

Complete one eligible transfer or exchange and show one actual movement. Features: F-002, F-007, F-022, F-090–F-092, F-130.

## Preconditions

A supported provider route is configured. The user controls the source account; read-only connection alone is insufficient.

## Main path

1. Choose the source, recipient, currencies, and amount. Review the provider quote, fees, destination amount, and expiry.
2. Confirm the exact action and complete authorization at the provider. Preserve the action reference when returning.
3. Check status. Keep an unknown or pending result distinct from failure.
4. On confirmed execution, review the two amounts and fees. Match the subsequent bank feed to the same transfer.

## Result

One confirmed transfer has two account movements and separately represented fees. Its accepted rate remains unchanged when display rates refresh.

## Recovery and alternatives

Cancel before authorization with no actual movement. If a quote expires, review a fresh quote before confirmation. After a timeout, check the original reference before retrying; never assume that no money moved. A mismatched feed item requires review.

## Decisions

Use stable app request and provider references; resolve uncertain status before retry and reconcile proved feed linkage once under [integration contracts](../../architecture/integrations.md). Provider eligibility, action rights and execution evidence remain gates. This path is conditional future scope.
