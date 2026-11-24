# Proposal

## Why

On 2026-11-22 the owner decided that widgets show real amounts and names, and that the system mask covers the values on a locked device and in hidden mode ([product decisions](../../../docs/product-decisions.md), Amounts in widgets; DESIGN.md section 16). The code shows generic content in every widget, as the completed change `fix-native-audit` requires: days, counts, and dates, with no name and no amount.

## What Changes

- **BREAKING** for the contract: a widget shows its amounts and names on the Home Screen, on the Lock Screen, and in StandBy.
- On the Lock Screen and in StandBy the widget marks this content privacy sensitive, so that the system covers it while the device is locked.
- Hidden mode shows no amount and no financial mark. The app lock shows the block name with the lock symbol.
- The trip Live Activity keeps generic content. The owner decision covers widgets only.
- No detailed-output preference is added.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `service-models`: the requirement "Lock Screen and StandBy output permission" is replaced by three requirements: one for amounts and names in widgets, one for the change of a privacy state, and one that keeps generic content for the trip Live Activity.

## Impact

- Code: `Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceDisplay.swift` (the disclosure rule returns generic for every audience today), the snapshot content that the app writes, `Widgets/SurfaceChrome.swift`, and the widget views.
- Privacy: financial content leaves the app in the widget snapshot and can show on the Home Screen and on an unlocked Lock Screen. Review with the `ios-privacy` skill. No new collected data and no network use.
- Documents: DESIGN.md section 16, `docs/features/experience/f-084-home-lock-widgets.md`, `docs/product-decisions.md`, and `.agents/skills/widget-generator/veyrandi-surfaces.md` lose their "not built" notes.
- Order: the completed change `fix-native-audit` holds a delta of the same requirement and is not archived. Archive it before this change; its delta is the text that this change removes.
