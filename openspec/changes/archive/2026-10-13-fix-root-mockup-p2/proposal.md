# Fix root mockup P2 defects

## Why

The HTML audit found three P2 defects in the review artifact: lost view state,
incorrect income styling and control semantics, and claims without evidence.
These defects prevent reliable comparison of the root screens.

## What Changes

- Keep each root screen's scroll position across navigation, appearance changes,
  text-size changes, and review overlays.
- Correct the income amount rule. Keep Cover outside other interactive elements
  and keep URL screen keys restricted to supported values; both were fixed in P1.
- Replace review claims with explicit shown, proposed, and checked status.
- Add focused regression checks and update the native handoff. Commit each audit
  finding separately on main.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. Existing development-workflow requirements own the artifact handoff.
This repair changes no production or workflow contract; `skip_specs: true` applies.

## Impact

Only root-screens-v2.html, its tests and handoff, and this change are affected.
Preserve concurrent DESIGN.md and widgets.html work and all P1 repairs. No app
source, financial fixture, dependency, storage, provider, or native layout changes.
