# Design

## Context

DESIGN.md requires 4.5:1 for meaningful regular text. Native Settings uses a NavigationStack and Form, as described by docs/design/mockups/root-screens.handoff.md, Settings section. The reference is docs/design/mockups/root-screens.html at df73a976. Native Form structure and both exact sentences remain unchanged; no mockup deviation is introduced.

## Decisions

The public boundary is two new methods in ShellPrivacyTests, each using the real first-account setup and Settings route. Verify the complete target frame inside the unobscured window, verify its actual light canvas, then measure its element screenshot with the unchanged NativeExactValuePixels helper. Retain the whole screen, target crop, frame, hierarchy and measured ratio. A failed floor is an actual test failure, with no issue filters or accepted baselines.

After the red, use Color("ShellSecondaryLabel", bundle: .module) on only the authentication explanation and Hide amounts footer. This existing token already covers normal and increased-contrast appearances. Keep the asset and all existing privacy controls and six test methods unchanged.

## Risks and Limits

App-switcher captures are scaled and cannot establish full native acceptance. Native tests must supply that evidence. Light normal appearance is the observed defect; other modes continue to use the existing unchanged token contract. Device authorization and physical-device behavior are outside this caption fix. No schema or concurrency change applies.
