# F-080 — Appearance and presentation options

Status: Planned.

## Purpose

Let the user adjust presentation without losing meaning or accessibility.

## Scope

- Plan system, light, and dark themes with semantic colors.
- Consider gauge, balance, or photo Home presentations; budget gauges, bars, pills, rows, grids, or carousels. Gradient presentations are excluded (DESIGN.md §1).
- Support the selectable palettes (Slate by default, Sage, Stone, and Graphite) and other accent colors, fonts, monochrome display, and alternate icons (the first release has three alternate icons, DESIGN.md §3).
- Consider account/card colors, tag grids, net-worth sparklines/colors, and portfolio lists/cards with asset photos, within neutral-first color (DESIGN.md §9).
- Allow approved image backgrounds and keypad shapes without obscuring content.

## Acceptance

- Switching a presentation keeps amounts, labels, and actions equivalent across themes.
- Every palette keeps the contrast floors of DESIGN.md §9 in light, dark, and Increase Contrast: 4.5:1 for text (7:1 with Increase Contrast) and 3:1 for graphics, with a meaning cue other than color.
- An unavailable image or unsupported style falls back to a readable system presentation; contrast and large text remain usable.

## Dependencies, defaults and gates

Follow DESIGN.md for palettes (the values are in `docs/design/color-tokens.json`: each palette has a light, a dark, and Increase Contrast light and dark tint, so Increase Contrast needs no separate setting), system/light/dark appearance, native controls and accessible typography. The first release has a primary app icon and three alternate icons that the person selects in Appearance settings, all designed monochrome-first for the default, dark, clear, and tinted appearances (DESIGN.md §3). Custom images stay protected locally and per person/space unless explicitly shared. Restore defaults changes presentation only. Paid appearance offers require configured entitlements.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
