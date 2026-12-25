# F-009 — Categories, subcategories, and groups

Status: In the app.

## Purpose

Give each record a useful classification without forcing the user to build a large taxonomy first. Groups and subcategories support later detail while preserving a simple initial entry path.

## Scope

- Create, rename, reorder, and archive expense and income categories.
- Organize categories into groups and add subcategories with a visible parent.
- Allow uncategorized records and distinguish them in lists and summaries.
- Choose one of 91 category icons, in groups by subject, and a color from the validated identity set, without relying on color alone (DESIGN.md §2 and §9).
- Open a category to inspect its subcategories and associated records.

## Acceptance

- A subcategory record contributes once to its parent and remains separately discoverable.
- Archiving a used category preserves record labels and prevents silent reassignment.
- Duplicate names or an invalid parent relationship produce a clear correction path without altering existing records.

## Dependencies and decisions

Category is optional. Hierarchy is acyclic with no product depth cap. Rename/move retains identity; archive used labels or explicitly reclassify before removal. Current reports use current labels while saved snapshots retain their basis. Symbol suggestions are presentation only and need readable accessible labels. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
