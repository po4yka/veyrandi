# F-087 — Native Mac ledger

The native Mac development app supports account setup, balance review and expense entry.
Historical trends and a menu-bar summary remain planned.

## Use the ledger

- Create an account with its currency and opening balance, or join an existing personal book with its recovery kit.
- Use Overview to see the selected account balance. Use **⇧⌘N** to enter an expense and Journal to review it.
- Open another window with **⌘N** to keep the balance visible while entering expenses. Hiding the book covers all windows.
- Enable **iCloud sync** to exchange encrypted records with the iPhone app. Offline expenses stay in the local journal until sync succeeds.

## Acceptance

The desktop UI tests exercise expense validation, two-window updates, the privacy cover
and relaunch. Separate SwiftData stores and the production encryption engine reproduced
bidirectional delivery without duplicates in a local integration test. A live CloudKit
round trip on a provisioned Mac and iPhone remains open.

[Run on Mac](../../../README.md#run-on-mac) · [Mac ledger tests](../../testing.md#mac-ledger) · [Security and recovery](../../architecture/security-and-recovery.md)
