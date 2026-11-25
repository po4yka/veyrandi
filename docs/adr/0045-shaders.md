# 0045. Decisions in Shaders

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiUI: Shaders

- Bundle.module stops the process when the bundle is missing. The Metal library loads from the bundle that VeyrandiTypography finds. (`Sources/VeyrandiUI/Shaders/NativeShaderEffects.swift`)
- FrostRevealModifier is disabled at progress 0. The view then keeps its identity and layout. (`Sources/VeyrandiUI/Shaders/NativeShaderEffects.swift`)
- A layer effect cannot sample UIKit views (lists, forms, bars) and draws a placeholder. PageFrostModifier uses the system blur under the grain mask of the frost. (`Sources/VeyrandiUI/Shaders/NativeShaderEffects.swift`)
- The scrub lens is for column charts only. A line chart shows the glass marker of the selected value, because a column has no line for the marker to sit on. Reduce Motion shows no lens. (`Sources/VeyrandiUI/Shaders/NativeShaderEffects.swift`)
- The effect closure of TimedRunModifier takes and returns AnyView. A closure over Content would make the modifier type depend on itself. (`Sources/VeyrandiUI/Shaders/NativeShaderEffects.swift`)
- pageFrostRadius is 3.2 pt. The frost shader averages taps at 3 and 6 pt, and a Gaussian of about 3.2 pt spreads as far. (`Sources/VeyrandiUI/Shaders/NativeShaderPlan.swift`)
