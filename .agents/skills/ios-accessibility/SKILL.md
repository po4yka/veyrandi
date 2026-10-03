---
name: ios-accessibility
description: Design or review SwiftUI accessibility in Cost Of Life (CoL), including Dynamic Type, VoiceOver, focus order, contrast, Reduce Motion, keyboard use, and adaptive layouts. Use when a UI change affects these behaviors.
---

# Cost Of Life (CoL) accessibility

Use system controls and semantic colors. Give actions meaningful labels and
stable accessibility identifiers for UI automation. Treat Dynamic Type,
including accessibility text sizes, as part of each screen's layout contract.
Allow text to wrap and controls to grow; keep key actions reachable at large sizes.

## Validation matrix

This skill owns the accessibility matrix. Other UI procedures refer here.
Select the rows affected by the task and record the exact cases observed.

| Dimension | Checks |
| --- | --- |
| Layout and text | Compact and regular widths; supported orientations and resizing; largest accessibility text sizes; wrapping, clipping, reachable actions, and touch targets |
| Difficult content | Long labels, extreme and negative amounts, missing values, multiple currencies, and RTL content where supported; preserve the domain contract and distinguish zero from unavailable |
| Exact values | A readable route to complete sums, currency, sign, period, and scope; abbreviated charts and summaries expose their full values without relying on animation |
| VoiceOver | Meaningful labels, logical reading order, actions, focus changes and return; hidden or locked data stays hidden in spoken values and hints |
| Visual access | Contrast across themes, palettes, and material settings; meaning beyond color or icons; Reduce Transparency and Increased Contrast |
| Motion | The `DESIGN.md` Reduce Motion equivalent; final data and required actions remain available without decorative movement |
| iPad input | Touch, keyboard, and pointer reach the same required actions; visible focus, standard editing commands, accessible alternatives to drag and hover, and usable keyboard insets |

For a future Mac feature, extend only that feature's input and layout checks.
Keep the current platform scope from the authorized task.

Keep test identifiers separate from spoken labels. Labels, screenshots, and test
logs must not expose real private data. Use synthetic values in previews and tests.
Use SwiftUI previews for layout inspection, XCTest for interaction, and assistive
technology for spoken semantics. A screenshot cannot prove VoiceOver behavior.
Read [ios-privacy](../ios-privacy/SKILL.md) when values are hidden, locked, or shared.

Run the relevant repository lanes described in `README.md`. In the handoff,
name the screen, sizes, platform, accessibility modes, and interactions observed.
State which device or assistive-technology checks remain unverified.
