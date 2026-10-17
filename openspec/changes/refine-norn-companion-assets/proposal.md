# Proposal

## Why

The companion audit found weak prop readability at 64 CSS pixels, inconsistent framing, and a gallery that clamps the chosen size and applies dark appearance to only eight of twelve images. The selected dimensional character also needs an explicit, narrow exception in the design rules.

## What Changes

- Add compact compositions for all twelve companion poses and align the two older waist-up poses with the newer set.
- Make both gallery groups use the selected appearance and exact displayed image size, including narrow viewports.
- Use compact artwork at 64 CSS pixels and regular artwork at larger review sizes.
- Document the selected design 04 exception without changing app surfaces, icons, color tokens, or native behavior.

## Capabilities

### New Capabilities

- `companion-artwork`: Identity, size-specific composition, and review behavior for the selected Nordic companion.

### Modified Capabilities

None. The existing color-system requirements remain unchanged.

## Impact

`DESIGN.md`, this bounded specification, and the local companion PNGs and HTML preview under `.local-output/icon-art/veyrandi-norn/ui-companion-norse/`. No app source, dependency, data, account, commit, or push changes.
