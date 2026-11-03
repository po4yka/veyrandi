# Native components and adaptive layout

Use this reference when a Veyrandi HTML screen needs component choices or behavior at
different window sizes. [DESIGN.md](../../../../DESIGN.md) owns appearance and
navigation. [Native UI quality](../../ios-build-test/references/native-ui-quality.md)
owns detailed native layout checks. Record the selected components in the
[native handoff](native-handoff.md).

## Component choices

These are candidates, not a requirement to add new wrappers or app modules.
Check the existing screen and use its native patterns first.

| Screen element | Native candidate | What the HTML artifact must describe |
| --- | --- | --- |
| Phone destination flow | `NavigationStack` | Routes, back behavior, selected record, and draft ownership |
| iPad sidebar and detail | `NavigationSplitView` | Selection, column collapse, and the compact route |
| Primary destinations | `TabView` | Selected destination and state preserved between destinations |
| Operation list | `List`; a custom scroll layout when the design needs it | Row action, selection, grouping, and the reason for custom layout |
| Entry form | `Form`, `TextField`, `Picker`, `DatePicker`, `Toggle` | Input meaning, validation, keyboard needs, and draft state |
| Deeper content that the person returns from | `NavigationStack` push | Back target and the state kept on return ([spec 03](../../../../docs/design/spec/03-information-architecture.md)) |
| A task: entry, import, or review | `.sheet` with its own `NavigationStack` | Detents, Cancel and confirm placement, unsaved input, and the confirmation boundary ([spec 06](../../../../docs/design/spec/06-entry-editing-and-review.md)) |
| A short interruption: a picker, a filter, a period, or item options | `.sheet` with system detents; a popover on iPad ([spec 11](../../../../docs/design/spec/11-iphone-ipad-accessibility-and-localization.md)) | Initial detent and what dismissal keeps |
| Settings and immersive capture | `.fullScreenCover` with Close; Settings has its own `NavigationStack` ([spec 03](../../../../docs/design/spec/03-information-architecture.md)) | Levels, Back, Close, and what a cancel keeps |
| Context actions and destructive confirmation | `Menu`, `confirmationDialog`, or `alert` | Visible action route and any destructive confirmation |
| Financial chart | Swift Charts when suitable | Calculation basis, missing coverage, labels, and an accessible value summary |
| Navigation and system symbols | `Image(systemName:)` | SF Symbol name and meaning; category/context assets follow the icon policy |
| System bars and glass controls | Native navigation, toolbar, and presentation components | Which parts are system-owned and which custom appearance remains an estimate |

Check these native defaults in the description and in the native result. Rapid
repeats and focus after dismissal are in
[native UI quality](../../ios-build-test/references/native-ui-quality.md#controls-and-materials).

- After a confirmed save, import, or AI apply, the flow leaves the stack. Back
  does not open the finished review again.
- Transient state, such as selection mode or an active search, uses the first Back.
- A tap on the active tab returns its stack to the root. Verify this default in
  the selected SDK.

Standard SwiftUI components use system Liquid Glass. CSS blur is an approximation
of the material, not its rendering or interaction model.
[Apple: Applying Liquid Glass to custom views](https://developer.apple.com/documentation/swiftui/applying-liquid-glass-to-custom-views?changes=latest_major).
Use the [SwiftUI skill](../../swiftui-expert-skill/SKILL.md) when implementing a
selected component; the table is not implementation evidence.

## Fixed renders and adaptive behavior

The device measurements in [visual-system.md](visual-system.md) define comparable
render profiles. Scale the complete frame when displaying that profile on a
review page. Separately inspect the app content at the available size needed for
the question. A scaled screenshot does not establish adaptive behavior.

- Keep phone content inside the applicable safe areas. Account for bars, the
  keyboard, and the visible primary action. Native safe areas determine layout;
  HTML inset values are presentation estimates.
- On iPad, use available window width and content needs, not only device names.
  Describe sidebar collapse and restoration. Keep selected records and draft
  destination stable across resizing, rotation, and column changes.
- At larger text sizes, allow labels and rows to grow, stack adjacent content
  when needed, and preserve amount/currency meaning. Avoid shrinking essential
  text to keep a fixed card height.
- Check normal and one larger text size for layout changes. Add narrow or resized
  iPad content when affected. Select other checks by the changed behavior through
  [accessibility](../../ios-accessibility/SKILL.md).

Apple's layout guidance covers resizing, Dynamic Type, and safe areas.
[Apple HIG: Layout](https://developer.apple.com/design/human-interface-guidelines/layout?changes=lat_3__1_2).
`NavigationSplitView` collapses its columns into a stack at narrow size classes;
selection and the compact column must reflect the intended journey.
[Apple: NavigationSplitView](https://developer.apple.com/documentation/swiftui/navigationsplitview?changes=_2).

## Supported OS and native questions

Read [project.yml](../../../../project.yml) and [Package.swift](../../../../Package.swift)
for the supported versions. The current app minimum is iOS 26; iOS 27 is the
visual reference. A mockup does not raise the deployment target. Verify a new
API against the selected SDK and minimum OS before implementation; use native
behavior available on supported versions and gate newer APIs where required.
This is API availability, not permission to preserve earlier unreleased schemas.

When the answer depends on actual keyboard behavior, VoiceOver, gestures, motion
interruption, system sheets, or real glass, route to
[ios-ui-prototype](../../ios-ui-prototype/SKILL.md) within the authorized scope.
If native construction is outside that scope, deliver the comparison brief and
name the unverified question. Browser behavior alone cannot resolve it.
Keep review controls outside the app surface; changing a variant or window size
must not imply a save, repeat a financial effect, or discard a draft.
