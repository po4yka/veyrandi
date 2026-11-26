# J-065 — Companion expense entry and review

The native Mac app supports the personal book path. Watch entry remains planned.

## Goal and linked features

Continue a selected financial task on another device using the same book and validation rules. Features: F-001, F-007, F-013, F-021, F-069–F-073, F-077, F-082, F-086, F-087.

## Preconditions

For the Mac and iPhone path, both apps use the same test or personal Apple Account and CloudKit environment. Enable sync on the device with the book and join it on the other device with the recovery kit. See [F-087](../../features/experience/f-087-mac-companion.md).

## Main path

1. Open the companion, authenticate where required, and select an authorized book. Show data freshness and pending delivery.
2. On a watch (planned), review a compact balance or enter an eligible transaction with explicit amount, currency, category, and account.
3. On a Mac, review history or use an eligible entry action with keyboard and accessible controls. Apply the same validation as phone entry.
4. Confirm a valid record. Show local and delivery state, then reconcile it once on the phone and other authorized surfaces.

## Result

The selected task uses the same money, book, privacy, and permission rules on each approved platform. A companion estimate or queued action does not become a second actual record.

## Recovery and alternatives

If the phone or network is unavailable, only approved offline tasks remain available with visible pending state. Revoked book access cannot deliver a queued edit. A locked surface hides protected amounts. Unsupported fields or actions open the phone path with the draft preserved where authorized. Conflict recovery keeps both sources inspectable.

## Decisions

Companions use the same domain commands, stable replay identity, encrypted sync and conflict/access rules. Offline queues are pending until accepted; missing access cannot commit late work. Platform eligibility, supported actions, device authentication/handoff and accessible layouts require a separate implementation change.
