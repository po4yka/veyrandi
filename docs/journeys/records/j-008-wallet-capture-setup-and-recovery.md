# J-008 — Wallet capture setup and recovery

Status: Planned.

## Goal and linked features

Configure an eligible payment capture action and recover from a missed trigger. Uses F-019, F-021, F-068, F-022, F-069, and F-089.

## Preconditions

The device supports the selected automation surface. The user has a destination account and can edit system automation. The walkthrough uses synthetic data and makes no real purchase.

## Main path

1. Open capture setup and inspect supported triggers and excluded payment routes.
2. Configure the transaction action with the selected account, currency, and review policy.
3. Run the supported synthetic action test. Inspect the resulting 8.00 draft and its destination.
4. Confirm the draft and check that one 8.00 record exists.
5. For a simulated missed trigger, create a manual 6.00 record from user-held evidence. Compare it with any later captured candidate before acceptance.

## Result

The test record reaches the chosen space once. The missed event has an explicit manual recovery path. A later candidate can link to that record without another expense.

## Recovery and alternatives

Unsupported triggers, missing mappings, denied access, and locked execution show clear setup or capture errors. A test action cannot establish coverage for all real payment routes.

## Decisions

Choose OS eligibility, supported fields, and automatic acceptance policy. System entry navigation is defined by F-085.
