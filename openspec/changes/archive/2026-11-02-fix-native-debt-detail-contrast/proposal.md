# Correct native debt detail read-only contrast

## Why
The actual English light iPhone diagnostic measured Remaining principal at3.438876789:1, below the mandatory4.5 normal-text floor. SwiftUI LabeledContent value roles inherit secondary gray.

## What Changes
Use semantic primary text for debt detail quantities, unavailable/hidden placeholders, opening and settlement dates, and repayment caption. Preserve arithmetic, owner masking, type sizes, accessibility identifiers and action tint.

## Impact
Only NativeDebtDetail and the unchanged actual pixel diagnostic. No dependencies, schema, catalog, App or execution changes.
