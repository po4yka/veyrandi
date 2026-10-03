# F-056 — Grocery lists and running totals

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Help the user manage a shopping list and estimate the basket cost before recording a confirmed purchase.

## Scope

- Create items with quantities, estimated prices, checked state, and optional categories.
- Show a running basket total and distinguish unknown prices from zero prices.
- Provide a grocery shortcut and optional Live Activity for the active list, including Dynamic Island presentation where supported.
- Create a reviewed transaction after checkout; retain the list as separate planning data.

## Acceptance

- Checking an item updates the basket estimate, and recording checkout creates one explicitly confirmed transaction.
- A missing price, failed save, or denied Live Activity access is visible; the usable in-app list remains available.

## Dependencies and decisions

Needs decimal amounts, categories, transaction entry, and system surfaces. Decide quantity units, tax or discount inputs, shared editing, activity privacy, and how an actual receipt replaces estimated prices.
