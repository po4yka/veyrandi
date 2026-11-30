## Context

The sentence chip is in the app since the change `replace-sentence-chip-with-light-bead`. This change corrects four defects of that work. It adds no new behavior for a category chip.

## Goals / Non-Goals

**Goals:**

- The motion requirements and the code agree for a space change.
- Each chip has an opaque form with Reduce Transparency and with Increase Contrast.
- The form identity of a sentence does not depend on the text description of an optional value.
- A test draws a frame of the cast through the production renderer.

**Non-Goals:**

- A change of the cast, of its duration, or of the look of a category chip.
- A UI test of the cast. The accessibility tree shows only the new sentence during the cast, so a UI test cannot see the motion.
- The snapshot profiles `xcode27-ios26.5` and `xcode27-ios27`: their toolchains are not installed.

## Decisions

1. **A space change is a first view.** The owner decision of 2026-11-29 plays the cast while the sentence stays on screen. Section 10 of the design specification replaces the content at once on a space change, and `App/NativeAppView.swift` gives the shell the identity of the space. Thus the sentence of the new space is a new view and has no old entry to cast from. The requirements now state this; the code does not change. The alternative, a cast across a space change, is against the space change rule of section 10.
2. **One fill decision in the paint.** `LumenChipPaint.fill` selects the trail, the neutral fill, or the flat fill from the form and the tone. `open` comes from the same value. Before, a chip with the label tone returned the translucent fill before the form was read. A neutral chip uses the dark value of the Uncategorized color as its lit color, the same rule as a category, so the token gate already checks the contrast of the name on this fill.
3. **Increase Contrast uses the same selection.** A neutral chip with Increase Contrast gets the outlined flat form, as a category chip does. One selection for each chip is simpler than a second rule for the neutral tone.
4. **The cast frame is a snapshot of `ChipCastPair` with a fixed progress.** The view is internal for this test. The frame does not depend on time, so the test has no wait.
5. **The Reduce Transparency reference sets `_accessibilityReduceTransparency` in the test environment.** UIKit has no trait for this setting, and the public environment value has no setter. The underscored value is in the public interface of SwiftUI and is used only in the snapshot test.

## Risks / Trade-offs

- The underscored environment value can leave the SDK. Then the snapshot case fails to compile, and the host test of the fill selection stays.
- The rule that a space change gives the shell a new identity has no test of its own. A UI test of a space change is not in this change.

## Migration Plan

None. No stored data changes.
