# Fix design audit round 3: native tab bar

## Why

The iOS 27.0 native check (R3N) showed two things. The native selected tab item has the selection lens and the tint; every symbol is filled and every label has the same weight, so the mockup's heavier selected symbol and 600 label (R2S-10) are not native. The Graphite light tint `#5B5B5B` is drawn by the tab bar as about `#737274` on a `#E5E4EA` lens, which is 3.79:1; text needs 4.5:1 (R3N-01).

## What Changes

- Remove the `.sf-heavy` selected-symbol stroke and the 600 weight of the selected tab label from the root mockup. R2S-10 is decided by the iOS 27 check.
- Darken the Graphite light tint in the token source, chosen by measuring the rendered label in the Simulator. Regenerate the generated regions and the color sets with the tool. Update the Graphite tint row in DESIGN.md section 9 and in the visual-system reference, and refresh the skills lock.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. This change applies the contrast floor of DESIGN.md section 9 and the native behavior of the tab bar. It changes no workflow contract; skip_specs applies.

## Impact

The root mockup tab bar CSS and template, the color token source and its generated output, the Graphite tint row of DESIGN.md section 9 and of the visual-system reference, `skills-lock.json`, the related tests, and the root handoff. No Swift source edit: the tint color set is generated.
