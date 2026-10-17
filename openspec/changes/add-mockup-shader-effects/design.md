# Design

## Context

The root mockup has a motion module (`moAnimate`, `MO.running`, `moCancel()` at each render, the `--mo-*` tokens) and the Thinking Orbs processing example with a lifecycle contract. Native code has no shader today; SwiftUI exposes `colorEffect`, `distortionEffect`, and `layerEffect` with `[[ stitchable ]]` Metal functions since iOS 17, inside the iOS 26.0 deployment target.

## Goals / Non-Goals

Show four state-bound effects in the browser with the same tokens the native build will read, and hand off the Metal functions in prose. Do not add a WebGL runner, a dependency, a decorative loop, a gradient, native code, or an owner decision in DESIGN.md.

## Decisions

- **DOM and the Web Animations API, not WebGL.** Three targets are DOM text and bars with no raster to upload; the design index already mounts nine frames; headless tests run without a GPU; GLSL in a page does not help a Metal port. The research document carries the Metal signatures, uniforms, and per-pixel rules.
- **Catalog first.** `motion-effects.html` follows the card catalogs: boards, a review panel, a notes panel with the handoff, `readHash`/`writeHash`/`hashchange`, `frame=1`, and the generated color-token region. Each board has a live preview with a trigger control in the review layer and three frozen beat frames at fixed progress, because a browser recording needs a dependency that is not approved.
- **Root integration behind `shaderfx=on`, default off**, copying the `glassfx` read, write, panel, and dataset pattern. The frost runs inside the privacy show cause and the unlock handler after render; the bleed extends the figure-state diff so it plays once per flipped envelope; the lens is drawn by `cashPreview` in place and removed by the settle render. No new listeners, no canvas, no second player registry.
- **Scan sweep stays catalog-only here.** The recognition run body shows the searching orb and DESIGN.md allows one indicator at a time (AV-01). The owner decided on 2026-10-17: the orb for text and voice, the sweep on the document for a receipt, a photo, or a bank file; a separate change moves the root document run.
- **Decisions of 2026-10-17 applied in this change.** The frost targets are the hero, the sentence elements, and the tile heroes, each with its own grain; the lead sheet and the chart are not filtered. The over-state diff records only the new Planning lead bar (`lead-bar`), a design default that renders without the key; the envelope rows update at once. The lens keeps the slot of the selected day as its x and sits two points above the baseline. The key stays off by default because the browser stand-ins are approximations, as `glassfx` is; the native build has no key.
- **Hard edges only.** The sweep band and the lens rim have no soft falloff; the frost grain and the bleed edge are transient noise masks that add no color (§9). Reduce Motion: frost becomes a 0.1 s crossfade, the sweep a static band, the lens nothing, the bleed the final bar.
- **Tests at the public boundary.** Runtime tests read the catalog boards, keys, labels, and dispatched actions in `mockup_runtime.cjs`; headless Chrome checks that `motion=reduced` leaves the final frame and that the frost filter returns to none after the Short duration. Root tests check the key, the panel, the default, and the guards. Geometry proof stays in the browser.

## Risks / Trade-offs

- Other sessions hold uncommitted edits in `root-screens.html` (space header, processing-indicator unification). Root slices start only after a fresh `git status` shows no other writer; otherwise they stop and report.
- Browser timing does not establish native timing; the handoff makes no native acceptance claim.
- Headless Chrome renders filters in software; the tests assert computed style and classes, not pixels.
