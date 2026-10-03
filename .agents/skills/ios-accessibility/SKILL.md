---
name: ios-accessibility
description: Design or review SwiftUI accessibility in Cost Of Life (CoL), including Dynamic Type, VoiceOver, focus order, contrast, Reduce Motion, keyboard use, and adaptive layouts. Use when a UI change affects these behaviors.
---

# Cost Of Life (CoL) accessibility

Use system controls and semantic colors. Give actions meaningful labels and
stable accessibility identifiers for UI automation. Treat Dynamic Type,
including accessibility text sizes, as part of each screen's layout contract.
Allow text to wrap and controls to grow; keep key actions reachable at large sizes.

Check the affected screen at compact and regular widths, portrait and landscape,
and larger text sizes. Inspect clipping, truncation, contrast, touch targets,
VoiceOver labels and reading order. Provide equivalent meaning when a status uses
color or an icon. Respect Reduce Motion when adding animation. For an iPad or
Mac feature, check keyboard focus and commands as part of that feature.

Keep test identifiers separate from spoken labels. Labels, screenshots, and test
logs must not expose real private data. Use synthetic values in previews and tests.
Use SwiftUI previews for layout inspection, XCTest for interaction, and assistive
technology for spoken semantics. A screenshot cannot prove VoiceOver behavior.

Run the relevant repository lanes described in `README.md`. In the handoff,
name the screen, sizes, platform, accessibility modes, and interactions observed.
State which device or assistive-technology checks remain unverified.
