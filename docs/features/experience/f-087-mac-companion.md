# F-087 — Future Mac companion

Status: The native Mac development app supports local account setup, overview, expense entry, and opt-in encrypted sync with a personal iPhone book. A live iCloud round trip needs a provisioned device pair. Trends and the menu-bar summary remain planned.

## Purpose

Plan desktop access to approved financial tasks without assuming a phone interface is a native desktop product.

## Scope

- Consider a native overview, historical trends, entry, and a menu-bar summary.
- Plan commands, keyboard focus, windows, pointer use, and resizable layouts.
- Use the same source amounts and rules as the selected iOS flows.
- Show account, space, sync, and entitlement states explicitly.
- Protect private values in desktop previews and shared screens.

## Acceptance

- A future desktop view identifies its source period and produces totals consistent with the matching iOS contract.
- A stale or unavailable service shows its state without replacing local records or exposing locked information.

## Dependencies, defaults and gates

Later Mac scope supports the same authorized financial tasks with native multi-window navigation and optional menu-bar summary. Reuse shared domain/E2EE contracts. The VeyrandiMac scheme exercises window ownership and local persistence. Distribution requires separate acceptance.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
