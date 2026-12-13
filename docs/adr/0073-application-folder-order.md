# 0073. The folder order of VeyrandiApplication

Status: Historical. The [current folder order](../architecture/module-contracts.md#direction-inside-each-target)
supersedes the remaining cycles and proposals below.

## Context

The structure check (`deslop-please`, see
[code quality](../code-quality.md#structure)) found 19 folders of
`VeyrandiApplication` that used each other in a circle, with 84 folder ties.
Most ties were a value, a contract, or an extension that was in the wrong
folder. For example, `Ledger` held the `IfAvailable` extensions of Capital,
Planning, Purchases, Entry, Reporting, and Overview types, and `Sync` held the
space access values that `Data` uses.

## Decisions

### Folder order

A folder uses only folders in a lower row, except for the ties in "Ties that
stay". The rows go from low to high.

| Row | Folders |
| --- | --- |
| 1 | `Ledger`, `Connectors`, `Diagnostics`, `Preferences` |
| 2 | `Spaces`, `AI`, `Attachments`, `Life`, `Access`, `Exchange`, `Privacy` |
| 3 | `Entry`, `Planning` |
| 4 | `Plans`, `Capital`, `Capture`, `Subscriptions`, `Analysis` |
| 5 | `Overview`, `Purchases`, `Import` |
| 6 | `Story`, `SystemSurfaces` |
| 7 | `Automation`, `Longevity` |
| 8 | `Data` |
| 9 | `Sync`, `Reporting` |
| 10 | `Places` |

Row 1 holds the ledger reads and commands. The middle rows hold the features.
The high rows compose features for a screen, a system surface, or a whole book.

### Where a type goes

- An `IfAvailable` extension goes in the `*Availability.swift` file of the
  folder that owns the type.
- `NativePurchaseRefund` and `NativeRefundPurchaseAllocation` are rules of a
  refund link between ledger records, so they are in `Ledger`.
- `NativeFinancialReport` runs the Core report engine on a ledger read, so it is
  in `Ledger` with `NativeBalanceHistory`.
- `NativeRelatedLinks` maps record identities after a restore. It is in
  `Ledger`. The life record mapping is an extension in `Life`.
- `NativeSpaceAccess.swift` holds roles, access records, and the access store.
  It is in `Spaces`, after the logical folder of the same name in the
  [module contracts](../architecture/module-contracts.md#logical-domain-folders).
- `NativeBookTransfer` moves money between two local books, so it is in `Data`.
- A value goes to the folder that defines its idea: `NativeArchivedAttachment`
  in `Attachments`, `NativeCaptureSource` in `Entry`, `NativeInactiveLink` in
  `Planning`, `NativeAnalysisRecovery` in `Analysis`.

### Ties that stay

Nine folders stay in a circle: `Capital`, `Capture`, `Life`, `Overview`,
`Planning`, `Plans`, `Purchases`, `Story`, and `SystemSurfaces`. Each group
below needs a design decision. A move alone does not make a correct layer.

1. The life book holds plans, and plan operations change the life book.
   `Life` uses `Plans` for 11 plan values, and `Plans` uses `NativeLifeBook`,
   `NativeLifeRules`, `NativePlan`, `NativePlanStatus`, and
   `NativeWishlistState`. Proposal: move `NativePlan`, `NativePlanStatus`, and
   `NativeWishlistState` to `Plans`, give plans their own validation, and move
   the two operations on the whole book (plan search and template save) to
   `Life`.
2. Values with the name of a higher folder: `NativeOverviewQualification` and
   `NativeOverviewShares` (used by `Planning`), `NativeStoryMonth` (used by
   `Planning`), and `NativeOverviewCapital`, `NativeOverviewCapitalRead`,
   `NativeOverviewCapitalSources`, and `NativeOverviewQuery` (used by
   `Capital`). Proposal: give each a name for its idea and move it down. The
   UI uses these names, so the change needs one pull request for both modules.
3. `NativeWeekendSpending` in `Life` uses `NativeBudgetAnalysis.displayAmount`
   of `Planning`. Proposal: decide which folder owns the display rounding of a
   money quantity.
4. `Plans` uses `NativePayInPartsSchedule` and `NativeWaitCandidate` of
   `Purchases`, and `Purchases` uses many plan values. Proposal: decide if a
   payment schedule and the wait rule are plan values or purchase values.
5. `Purchases` uses `SystemSurfaceLink` for purchase reminders and
   `SystemSurfaceBudget` for `NativeWalletReply`. Proposal: move the reply to
   `SystemSurfaces`, and decide if an app link is a lower value of its own.

## Consequences

The structure check reports a smaller circle. A new tie from a lower row to a
higher row is a defect: move the value to the folder of its idea, or record a
decision here.
