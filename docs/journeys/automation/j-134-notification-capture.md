# J-134 — Forward an iOS27 bank notification into review

Status: Planned.

## Goal and linked features

Forward an iOS27 bank notification into review. Features: F-020, F-022, F-224, F-220, F-230.

## Preconditions

An eligible iOS27 device supports the user-configured Notification trigger. A synthetic sample tests parsing; actual delivery remains a separate check.

## Main path

1. Select the intended source app in Shortcuts and configure supported title/subtitle/message filters.
2. Add the app capture action and map only fields actually supplied by the trigger; choose book and account explicitly.
3. Run a synthetic action test, then separately validate event delivery on a supported setup when authorized.
4. Inspect the received candidate, extraction uncertainty, and possible Wallet/feed match before acceptance.

## Result

Only forwarded events become traceable candidates; no full notification inbox, history, or verified settlement is implied.

## Recovery and alternatives

Missing/truncated content, lock restrictions, nonpayment messages, no delivery, or duplicate candidates retain review/manual recovery. A trigger definition alone does not prove background execution.

## Decisions

The recording policy defaults to a protected draft and review; only a separately approved complete-input profile may post deterministically. Generic lock-safe notifications and current scope checks follow [product decisions](../../product-decisions.md). Actual trigger payloads, source formats, confirmation and lock execution need runtime evidence.
