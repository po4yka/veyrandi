# Disambiguate hidden local book selection

## Why
Hidden local-book and export controls currently repeat Local space for every registered book, so the user cannot select the intended source.

## What Changes
Share an immutable descriptor/SpaceID label projection indexed by full registry order. Use the existing Local space %lld phrase when hidden and preserve exact original names when visible. Add stable export selection/scope identifiers and local-book selected accessibility trait. Retained file scope labels use only original archive scope order.

## Impact
Only UI labels/identifiers, shared label projection and focused public/native fixtures. No commands, disabled-state, file lifecycle, dependencies, catalogs, App or authority change.
