# Fix Places map design P2 defects

## Why

The audit of the Places spending map on 2026-10-11 found these P2 defects in the root mockup:

- The place card was taller than the summary card, so it covered pins and the map attribution, and the card height jumped.
- On iPad, the place name drew a focus ring.
- The card spacing and the address line broke at large text.
- The category read as the type of the place.
- The selection ring was weak on a pin of the same hue.
- The map view and the list view had different headers.
- There were no filters, and a list row lost the map context.
- "Not on the map" mixed two causes and shared a glyph with "Location is off".
- There were no map controls.
- The handoff mapped the card to a native sheet that iPad does not show that way.
- Smaller defects: Russian short months, a tap on the selected pin, the water color, and fixture wording in the scope status.

The P1 change also left the person's position on the last place of the store.

## What Changes

- **One card detent.** The summary card and the place cards share one height: the tallest state, at most a third of the map. Content that does not fit scrolls in the card. The pin region is measured above the card and the attribution, so no pin is under them. The pan is removed.
- **Card content.**
  - The place name takes focus without a ring.
  - The spacing is fixed.
  - The address has its own line.
  - The category line says "Mostly …" when a place has more than one category.
  - The selected pin has a ring in the label color and a filled amount capsule.
  - A tap on the selected pin keeps it.
- **One header.** The list uses the same inline title and period subtitle as the map, and it has no space menu. On a compact phone, the period subtitle stays visible.
- **Filters.** A Filters toolbar button opens Period (Week, Month, Year, previous and next), one account, and one category. Active filters show as removable chips.
- **List and map.** A list row opens its place on the map with the place card.
- **Not on the map.**
  - It uses the list glyph.
  - Its sheet splits "No place" from "No map position", and each part has its own fix.
- **Location button.** A user location button shows when location access is on. The person's position always uses the current-place entry.
- **Handoff.** The native mapping changes to an overlay card with `.safeAreaPadding`.
- **Smaller fixes.**
  - Russian short months use the Intl form.
  - The water uses the tint.
  - The partial scope status says "partial data".

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. This change applies DESIGN.md sections 8, 10, and 11 to the root artifact. It changes no production or workflow contract, so skip_specs applies.

## Impact

Only the root HTML artifact, its regression tests and handoff, the design index, and this change. No Swift behavior, provider, database, or dependency changes.
