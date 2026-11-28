# 0003. Decisions in Access

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiApplication: Purchases

- The Store formats the price and the periods for the storefront of the buyer. NativeAccessOffer therefore holds text and no amount. (`Sources/VeyrandiApplication/Access/NativeAccess.swift`)
- NativeAccessTransaction keeps the verification result on the value, so only the evaluation can turn it into a right. (`Sources/VeyrandiApplication/Access/NativeAccess.swift`)
- Product access does not include book membership, balances, or local data. Losing access removes nothing, and a restored purchase returns no book. (`Sources/VeyrandiApplication/Access/NativeAccess.swift`)
- access returns one result per product, strongest first: a granting transaction, then a verified one, then the latest. An unverified or refunded transaction cannot hide a separate current right. A transaction that Core rejects grants nothing and hides nothing. (`Sources/VeyrandiApplication/Access/NativeAccess.swift`)
- The App Store sets the purchase date. A device clock behind it must not hold back a verified purchase, so the right starts no later than the check instant. (`Sources/VeyrandiApplication/Access/NativeAccess.swift`)
- NativeAccessSession reads rights from the Store each time and stores none. A backup, a restored book, or a changed membership cannot carry a purchase right. (`Sources/VeyrandiApplication/Access/NativeAccessSession.swift`)
- run follows the Store so that a renewal or refund arrives with no open page. It subscribes before the first read, so a change during that read is not lost. (`Sources/VeyrandiApplication/Access/NativeAccessSession.swift`)
- read reads offers and rights apart, because a closed storefront says nothing about a right. A failed read keeps the last known value, because a network problem is not an expiry. A read that finishes after a later one changes nothing. (`Sources/VeyrandiApplication/Access/NativeAccessSession.swift`)
- StoreKit owns the purchase history, so the app keeps no local copy of a purchase right. (`Sources/VeyrandiApplication/Access/NativeAccessStore.swift`)
- Only a person's action may call restore, because it can ask them to sign in. (`Sources/VeyrandiApplication/Access/NativeAccessStore.swift`)

### VeyrandiIntegrations: StoreKit access

- StoreKitAccessStore finishes only a verified transaction. It sends no purchase data anywhere. (`Sources/VeyrandiIntegrations/Access/StoreKitAccessStore.swift`)
- The Store gives no end date for a non-renewing product, and a consumable is not a right. Neither may look like a lifetime right, so mayGrant excludes them until the product decisions state their terms. (`Sources/VeyrandiIntegrations/Access/StoreKitAccessStore.swift`)
- A returning subscriber is not eligible and pays at once. The Store offer alone does not promise a trial, so trial(of:) checks eligibility. (`Sources/VeyrandiIntegrations/Access/StoreKitAccessStore.swift`)
- The unsafe payload only names the product and dates of an unverified transaction. The verification result stays on the value, and the evaluation grants nothing from it. (`Sources/VeyrandiIntegrations/Access/StoreKitAccessStore.swift`)
- The subscription status belongs to the group. For another product of the group it says nothing about this one, so the dates of this transaction decide. (`Sources/VeyrandiIntegrations/Access/StoreKitAccessStore.swift`)
- An unverified renewal record gives no end. The evaluation grants nothing past the paid period. (`Sources/VeyrandiIntegrations/Access/StoreKitAccessStore.swift`)

### VeyrandiUI: Access

- nativeAccess follows the Store while the app runs. No transaction update then waits for the page. (`Sources/VeyrandiUI/Access/NativeAccessPage.swift`)

### VeyrandiUI: Access layout

- The outcome is the last text of the page, below the last action. On a tall screen Restore shows above the fold with its outcome below, so the page scrolls to its end. (`Sources/VeyrandiUI/Access/NativeAccessPage.swift`)

## Checks

[Rules and their checks](../rules.md) maps the rules of this document to these checks:
[`store-restore-owner`](../rules.md#source-rules).
