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
- A timed run can wait. NativeShaderPlan.run(plays:held:) gives still, now, or held. A run that is held keeps the effect at progress 0, which is its start state, and its timeline is paused; the run starts when the hold ends. The hold is in the modifier, because the start time of a run is state of the modifier and the trigger is the data: a caller cannot move the change of the data to a later moment. A trigger change that does not play ends a wait. (`Sources/VeyrandiUI/Shaders/NativeShaderEffects.swift`, `Sources/VeyrandiUI/Shaders/NativeShaderPlan.swift`)
- Only the ink bleed gives a hold (owner decision 2026-11-30): a save comes from a sheet above the Planning root, and a run of 0.35 s that started at the save was complete before the sheet closed. The frost effects give no hold and start at once. The caller owns the condition of the hold; the reserve has it in LumenReserveMark ([ADR 0019](0019-design-system.md#veyrandiui-reserve)). (`Sources/VeyrandiUI/Shaders/NativeShaderEffects.swift`)
- pageFrostRadius is 3.2 pt. The frost shader averages taps at 3 and 6 pt, and a Gaussian of about 3.2 pt spreads as far. (`Sources/VeyrandiUI/Shaders/NativeShaderPlan.swift`)
