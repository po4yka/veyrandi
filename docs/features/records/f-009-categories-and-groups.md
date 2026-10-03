# F-009 — Categories, subcategories, and groups

Status: Planned.

## Purpose

Give each record a useful classification without forcing the user to build a large taxonomy first. Groups and subcategories support later detail while preserving a simple initial entry path.

## Scope

- Create, rename, reorder, and archive expense and income categories.
- Organize categories into groups and add subcategories with a visible parent.
- Allow uncategorized records and distinguish them in lists and summaries.
- Choose category icons, emoji, and colors without relying on color alone.
- Open a category to inspect its subcategories and associated records.

## Acceptance

- A subcategory record contributes once to its parent and remains separately discoverable.
- Archiving a used category preserves record labels and prevents silent reassignment.
- Duplicate names or an invalid parent relationship produce a clear correction path without altering existing records.

## Dependencies and decisions

Depends on ledger classification and report aggregation. Decide nesting depth, rename history, category deletion, and optional symbol suggestions. Icons must have readable names and accessible labels.
