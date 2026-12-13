# Shader motion research

Date: 2026-10-17. Status: research and motion plan; the owner decided on the same day (the decisions section at the end, DESIGN.md sections 5, 9, and 10, and the decision log). The companion HTML catalog `motion-effects.html` was retired on 2026-11-15; the native target is VeyrandiUI.

## Question

Which GPU-shaded animations give Veyrandi a recognizable motion language on iOS 26 without breaking DESIGN.md: no gradients in app surfaces (§9), no decorative loops, stable financial text and chart marks, a processing indicator that loops only while its workflow is active, and a static final frame with Reduce Motion (§10)? The Thinking Orbs are the reference for the process: a reviewed web prototype with a lifecycle contract, then an independent native implementation with its own tests.

## Platform facts

- SwiftUI has three shader entry points since iOS 17, so each is available at the iOS 26.0 deployment target without a gate: `colorEffect` changes the color of each pixel, `distortionEffect` moves the position that each pixel samples, and `layerEffect` receives the whole view layer and can sample neighbor pixels. The Metal function is marked `[[ stitchable ]]`, runs once per pixel with no knowledge of its neighbors, and keeps no state between frames; animation passes a changing value, such as time or progress, as a shader argument. A `distortionEffect` and a `layerEffect` declare `maxSampleOffset`, the farthest distance a pixel may read, which bounds the GPU work. Source: Apple, "Compose advanced graphics effects with SwiftUI" (WWDC26 session 322) and the `Shader` documentation.
- Time comes from `TimelineView(.animation(minimumInterval:paused:))`. A paused timeline schedules nothing, which is how the orbs stop when inactive, offscreen, or backgrounded (`Sources/VeyrandiUI/ThinkingOrbs/ThinkingOrb.swift`). A one-shot effect does not need a timeline: a `withAnimation` on a progress value that the shader reads is enough, and the animation ends by itself.
- A noise texture is passed as an `.image` argument and sampled with a repeating sampler; sampling it at a position offset by a first sample (domain warp) gives organic edges. Veyrandi uses noise only as a transient mask edge or grain, never as a visible texture (§9).
- Liquid Glass is a system material. A shader may not try to redraw it; the native glass morph of a control into a menu or a sheet uses `GlassEffectContainer` with `glassEffectID`, not Metal. That morph is a native follow-up, not part of this research.
- Correction 2026-11-22: this item is the state of 2026-10-17. The repository now has Metal code in `Sources/VeyrandiUI/DesignSystem/LumenEffects.metal`, the motion tokens are in `Sources/VeyrandiUI/Motion/Motion.swift`, and no symbol has the name `NativeOverviewMotion`. Read `NativeOverviewMotion` below as the `Motion` namespace.
- The repository has no Metal code today. The native motion constants are `NativeOverviewMotion` in `Sources/VeyrandiUI/CashFlowCharts/NativeOverviewChartMotion.swift` (stagger 18 ms, medium 350 ms, the settle curve, a 0.2 s fade). Every effect below reads those values or the DESIGN.md §10 tokens and adds no new duration.

## Selection rule

An effect is selected when it passes four tests: it starts from a state change that the person caused or that the app reports (not idle time); the meaning is available without the motion; it ends by itself or with its workflow; and it keeps the gradient and stable-mark rules. The web pattern libraries were read for the interaction pattern only; the local research notes in `.local-output/design-research/` hold the shot list. Tracked files name no reference product.

## Candidates

| Candidate | Trigger | Verdict | Reason |
| --- | --- | --- | --- |
| Frost reveal | Show amounts after hidden mode; the app-lock cover lifts | Selected | A state change that already has a 0.2 s fade in §10; the frost explains "was hidden, now readable" better than a plain fade, and it ends by itself |
| Scan sweep | Recognition of a receipt, a photo, or a bank file runs | Selected, catalog only | A processing indicator bound to its workflow; it conflicts with the one-indicator rule while the orb owns the recognition run, so the owner picks orb or sweep |
| Scrub lens | The finger is down on the Over time chart | Selected, proposal | Direct manipulation that helps read dense day columns; it moves marks under the finger, which §10 restricts, so it stays gated until the owner accepts it |
| Ink bleed | A save or a Cover flips an envelope from within to over its limit | Selected | Explains changed data once, at the moment it changes, then stays static |
| Animated mesh cover | Idle | Rejected | A gradient and a decorative loop (§9, §10) |
| Flow diagram particles | Idle | Rejected | A decorative loop on chart marks |
| Gyroscope parallax on covers | Device motion | Rejected | No user purpose; Reduce Motion removes it; adds a motion sensor read |
| Heat shimmer on an over-limit hero | Idle | Rejected | Financial text must stay stable |
| Metal port of the Thinking Orbs | None | Not an effect | An energy study for the regular size; it belongs to a performance task with Instruments evidence |
| Glass morph of Add into the chooser | Tap | Native follow-up | `glassEffectID`, no shader |

## Effect plans

Each plan follows the motion design skill: trigger, identity, purpose, native mechanism, interruption, Reduce Motion, and an acceptance scenario. Durations are review values from DESIGN.md §10 until a device check tunes them.

### 1. Frost reveal

- **Trigger and identity.** The person turns hidden amounts off, or authenticates on the app-lock cover. The lead hero figure, its caption, and the tiles keep their identity; only their legibility changes. Hide stays immediate (§10).
- **Purpose.** Shows that the same values return from a protected state. Frequency: a few times a day at most.
- **Presentation.** Start: the final layout with the figures blurred and covered by a fine monochrome grain at full strength. End: the plain figures. Progress runs from 1 to 0 on the Short token (0.2 s) with the settle curve. The grain is a transient mask, not a texture of the surface.
- **Native mechanism.** `layerEffect` on the lead container. Metal: `[[ stitchable ]] half4 frostReveal(float2 position, SwiftUI::Layer layer, float progress, float2 size, texture2d<half> noise)`. The function blurs with a small box kernel whose radius is `6 * progress` points (`maxSampleOffset` 6) and mixes in the noise sample at `progress` strength, where the noise is thresholded so that it only lightens or darkens the sampled color and adds no hue. The SwiftUI side animates a `@State` progress with `.animation(NativeOverviewMotion.settle)` and removes the modifier when progress is 0, so the steady state has no shader.
- **Interruption.** A hide during the reveal replaces the content at once and cancels the progress. A second show while one runs restarts from the current progress, not from 1. A tab change or a scene change drops the effect; the final state is the plain figures.
- **Reduce Motion.** No blur and no grain: the figures appear at once, as the §10 table states for hide or show amounts and for the app lock.
- **Accessibility.** The accessibility value is the final figure at once. The effect is hidden from assistive technology.
- **Acceptance scenario.** WHEN hidden mode turns off on Overview THEN the hero and the tiles reach their plain state within 0.2 s, VoiceOver reads the final values at once, and a hide during the reveal shows the hidden state without a visible jump.

### 2. Scan sweep

- **Trigger and identity.** Recognition starts on a captured receipt, a photo, or a bank file preview. The preview keeps its identity; a narrow light band crosses it.
- **Purpose.** Tells the person that the system reads this document and nothing else. It is a processing indicator in the sense of §10 and loops only while the run phase is active.
- **Presentation.** A hard-edged band about 24 pt wide, in the label color at 12 percent, moves from the top to the bottom of the preview in about 1.2 s and repeats; the preview under it is unchanged. The band stops at once on the result, the failure, or Cancel. No soft falloff: a soft band is a gradient under §9.
- **Native mechanism.** `colorEffect` on the preview image. Metal: `[[ stitchable ]] half4 scanSweep(float2 position, half4 color, float time, float2 size, half4 ink)`. The band position is `fract(time / 1.2) * size.y`; a pixel inside the band mixes `ink` at 0.12 into `color`. Time comes from `TimelineView(.animation(paused: !isRunning))`.
- **Interruption.** The result replaces the preview with the draft at once. Cancel keeps the preview and removes the band. A scroll that hides the preview pauses the timeline.
- **Reduce Motion.** A static band at 40 percent of the height for the whole run, with the readable status text.
- **Conflict.** The recognition run already shows the searching orb with its status text, and DESIGN.md allows one indicator at a time. The owner decides whether recognition uses the orb (the current design) or the sweep on the document. Until then the sweep exists only in the catalog.
- **Acceptance scenario.** WHEN recognition runs THEN one indicator is visible, the band moves only while the run phase is active, and it stops within one frame of the result, the failure, or Cancel.

### 3. Scrub lens

- **Trigger and identity.** The finger is down on the Over time chart or the Capital net worth chart. The selected day keeps its identity; the columns near the finger are shown larger while the finger is down.
- **Purpose.** Dense day columns (30 in 400 pt) are hard to read under a finger. The lens makes the selected column and its neighbors readable without changing the readout, which stays the source of truth.
- **Presentation.** A circle of about 36 pt radius centered on the finger magnifies the plot by 1.35 with a hard rim (one hairline in the separator color). Marks outside the circle do not move. The lens appears on touch down on the Fast token and leaves on release on the Fast token.
- **Native mechanism.** `distortionEffect` on the plot. Metal: `[[ stitchable ]] float2 scrubLens(float2 position, float2 center, float radius, float scale)`: inside the radius the function returns `center + (position - center) / scale`; outside it returns `position`. `maxSampleOffset` is `radius * (1 - 1 / scale)`. The gesture state sets `center`; the modifier is removed on release.
- **Interruption.** A second finger or a cancelled gesture removes the lens. A period change during the drag ends the drag (the latest input wins, §10).
- **Reduce Motion.** No lens; the selection emphasis and the readout stay.
- **Conflict.** §10 says chart marks remain stable. The lens moves marks under the finger while the finger is down, and only there. The owner decides whether direct manipulation is an exception. Until then the lens ships behind the review key and is tagged a proposal.
- **Acceptance scenario.** WHEN the finger is down on a column THEN the readout names that day, the lens shows the column and its neighbors at 1.35, and the chart returns to its stable layout within 0.12 s of release.

### 4. Ink bleed

- **Trigger and identity.** A saved record, a Cover move, or an edited limit flips one envelope from within to over its limit. The bar keeps its identity; its over segment appears.
- **Purpose.** Explains changed data at the moment it changes: the person sees where the limit was crossed. It plays once. A later first view, a sync, an import, or a rate change shows the static over state (§10 amount update rule).
- **Presentation.** The over segment grows from the crossing point to its final length on the Medium token (0.35 s) with the settle curve. Its leading edge is irregular by a static noise threshold, which reads as ink entering paper; the edge is not a gradient because every pixel is either the segment color or the track. The final frame is the ordinary bar.
- **Native mechanism.** `colorEffect` on the over segment. Metal: `[[ stitchable ]] half4 inkBleed(float2 position, half4 color, float progress, float origin, float length, texture2d<half> noise)`: a pixel is visible when `(position.x - origin) / length < progress + 0.08 * (noise - 0.5)`. The SwiftUI side animates `progress` 0 to 1 once per flipped envelope id and removes the modifier at 1.
- **Interruption.** A second flip in the same render plays once for each flipped envelope. An undo during the bleed shows the within state at once. A render that does not flip an envelope plays nothing.
- **Reduce Motion.** The final bar at once.
- **Size.** The envelope row bar is 8 pt tall; the catalog also shows the Planning lead bar (14 pt) so the owner can judge legibility.
- **Acceptance scenario.** WHEN a save pushes Groceries over its limit THEN the over segment of that row grows once from the crossing point over 0.35 s, no other row moves, and a reload shows the static over bar.

## Web prototypes

Correction 2026-11-22: the catalog, the root mockup, and the `--mo-*` tokens were retired on 2026-11-15. This section is a record of the prototypes; the Metal functions above and section 10 are the current sources.

The catalog and the root mockup show the effects with DOM, CSS, and the Web Animations API through the existing root motion module (`moAnimate` and the `--mo-*` tokens): a blur filter and a grain mask for the frost, a translated band for the sweep, an SVG clip and a scaled copy of the columns for the lens, and a clip reveal with a noise mask edge for the bleed. A WebGL runner was considered and rejected: the targets are DOM text and bars with no raster to upload, the design index already mounts nine frames, headless tests run without a GPU, and GLSL in a page does not help a Metal port. The Metal functions above are the handoff.

## Performance notes

- A shader runs once per pixel of its view. The frost on the lead container is about 400 by 200 pt at 3x, or 720k samples per frame with a 6-point box blur, for 12 frames. The sweep is one mix per pixel. The lens reads at most `radius * (1 - 1 / scale)` away. The bleed is one noise read per pixel of a bar.
- Remove the modifier when an effect ends, so the steady state has no shader pass and no timeline.
- Pause the sweep timeline when the preview is offscreen (`onScrollVisibilityChange`, as the orb does) or the scene is inactive.
- Measure on a device with the Animation Hitches instrument before a value is accepted; the Simulator proves nothing about energy.

## Owner decisions (2026-10-17)

1. Recognition indicator: the orb for text and voice runs, the scan sweep on the document for a receipt, a photo, or a bank file. The root document run shows the sweep since 2026-10-18 (`adopt-document-scan-sweep`).
2. The scrub lens is accepted as the one exception to "chart marks remain stable"; the circle sits above the axis, centered on the selected day.
3. The frost reveal replaces the plain fade for the hero, the sentence values, and the tile figures on Show amounts, and for the page on the app-lock lift; the chart marks keep their fade. A transient monochrome mask is not a gradient or a texture (§9).
4. The ink bleed plays on the Planning lead bar only; the main budget block gains a 14 pt spent-versus-limit bar (§5); the envelope rows update at once.
5. Native order: one shared Motion namespace in VeyrandiUI for the §10 tokens, then the frost reveal as a `layerEffect` spike measured on a device.
6. The grain stays in the frost: the §9 rule names it.

## Sources

- Apple, WWDC26 session 322, "Compose advanced graphics effects with SwiftUI": https://developer.apple.com/videos/play/wwdc2026/322/
- Apple, `Shader` documentation: https://developer.apple.com/documentation/swiftui/shader
- Apple, Human Interface Guidelines, Motion: https://developer.apple.com/design/human-interface-guidelines/motion
- Hacking with Swift, "How to add Metal shaders to SwiftUI views using layer effects": https://www.hackingwithswift.com/quick-start/swiftui/how-to-add-metal-shaders-to-swiftui-views-using-layer-effects
- Cindori, "SwiftUI shaders: wave": https://cindori.com/developer/swiftui-shaders-wave
- Interaction pattern references: `.local-output/design-research/shader-motion-2026-10-17.md` (local only).
