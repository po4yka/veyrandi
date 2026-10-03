# F-080 — Appearance and presentation options

Status: Planned.

## Purpose

Let the user adjust presentation without losing meaning or accessibility.

## Scope

- Plan system, light, and dark themes with semantic colors.
- Consider gauge, balance, photo, or gradient Home presentations; budget gauges, bars, pills, rows, grids, or carousels.
- Support selected accent colors, fonts, monochrome display, and alternate icons.
- Consider account/card colors, tag grids, net-worth sparklines/colors, and portfolio lists/cards with asset photos.
- Allow approved image backgrounds and keypad shapes without obscuring content.

## Acceptance

- Switching a presentation keeps amounts, labels, and actions equivalent across themes.
- An unavailable image or unsupported style falls back to a readable system presentation; contrast and large text remain usable.

## Dependencies, defaults and gates

Follow DESIGN.md for palettes, system/light/dark appearance, native controls and accessible typography. Custom images stay protected locally and per person/space unless explicitly shared. Restore defaults changes presentation only. Paid appearance offers require configured entitlements.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
