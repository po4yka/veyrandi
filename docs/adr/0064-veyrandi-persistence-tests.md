# 0064. Decisions in VeyrandiPersistenceTests

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### File protection

- A Simulator keeps a requested file protection class only when the file system of its host has data protection classes. On a GitHub-hosted runner every class that is not none reads back as complete until first user authentication (run 46736591965). The test probes the file system first; there, it expects that class, and it cannot show that a stronger class stays. The local Simulator and a device still show it. (`Tests/VeyrandiPersistenceTests/Data/NativeLocalBookCreationRecoveryTests.swift`)

### Investment actions

- Restore from the trash gives records new identities. Tests compare the removed cash and its trash group by count. (`Tests/VeyrandiPersistenceTests/NativeInvestmentActionReversalTests.swift`)
- After a split, the old price per unit does not value the new units. The holding value is unknown until a new price exists. (`Tests/VeyrandiPersistenceTests/NativeInvestmentActionTests.swift`)

### Investment basis

- Inside one date, buys apply before sells. (`Tests/VeyrandiPersistenceTests/NativeInvestmentAverageBasisTests.swift`)
- A same-day sale reviewed before an accepted sale is stale after it. The ledger refuses it with the named conflict. A sale is never replayed before an accepted sale of the same day by creation time. (`Tests/VeyrandiPersistenceTests/NativeInvestmentAverageBasisTests.swift`)

### Purchase wait

- New time zone data can move the calculated end of a wait. The stored end stays the end of the wait. (`Tests/VeyrandiPersistenceTests/Purchases/PurchaseWireBookTests.swift`)

### Subscriptions

- A subscription can store one expense category (owner decision 2026-11-08). (`Tests/VeyrandiPersistenceTests/NativeSubscriptionCategoryTests.swift`)
- An edit before the first charge starts on that charge. Core needs the anchor on or before the start of the terms. (`Tests/VeyrandiPersistenceTests/NativeSubscriptionEditStartTests.swift`)

### Sync

- Sync keeps a rejected command and tries it again in later rebuilds, so the same command can arrive again at a store. (`Tests/VeyrandiPersistenceTests/NativeReviewedCommandExecutorRecoveryTests.swift`)
