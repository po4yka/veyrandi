## Why

The main budget block of Planning has two marks for one value: a 14 pt spent bar and a compact pace chart. The owner selected one hero for it, the reserve, from lab variants on 2026-11-29 (`docs/design/lumen-elements-reserve.md`). The shared hero kit is on `main`, so the reserve can replace the two marks with production code.

## What Changes

- The main budget block shows the reserve: a bundle of 24 threads that is the limit, with the light of each thread to the day on which the spending took its part.
- The 14 pt spent bar and the compact pace chart leave the main budget block. The budget detail keeps its pace chart, and each budget row keeps its 8 pt bar.
- The ink bleed moves from the bar to the threads below the baseline of the reserve.
- The light of the Planning root follows the state of the reserve: surplus, neutral, or deficit.
- A person selects a day of the reserve with a tap, with a press and a drag, or with the adjustable action. The figure and one line below the mark state that day.
- The lab page `reserve`, its variants, and its launch arguments are removed.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `planning-models`: The main budget block of Planning shows the reserve, and the reserve gives the mood of the root light.

## Impact

- New files in `Sources/VeyrandiUI/DesignSystem`: `LumenReserveMath.swift`, `LumenReserveScene.swift`, `LumenReserveMark.swift`. They use the hero kit (`LumenThreadPaint`, `LumenHeroClock`, `.lumenHeroBand(across:)`, `LumenHeroThreads`).
- `Sources/VeyrandiUI/Planning`: `NativeBudgetLeadCard.swift` shows the reserve; `NativeBudgetReserve.swift` is new; `NativeBudgetBar.swift` loses its lead style; `NativeBudgetPaceChart.swift` and `NativeBudgetPacePlot.swift` lose their compact form.
- `NativeBudgetPace` of `VeyrandiApplication` gets `margin(after:)` for the amount of a selected day. No stored format changes.
- `RootChrome` takes the mood of the hero of a root and gives it to `LumenRootBackdrop(mood:hero:)`.
- Removed: `LumenLabReserve*.swift`, the reserve part of `LumenLabMath.swift`, and their tests.
- No new string: the reserve uses strings of the pace chart.
