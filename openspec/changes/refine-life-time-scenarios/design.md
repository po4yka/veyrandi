## Context

Owner decisions of 2026-12-03 on the design review of `add-life-time-scenarios` (PR 26). The widget symbol `calendar` and the wording "of your life" of `add-life-time-outputs` stay as they are.

## Goals / Non-Goals

**Goals:** a short purchase check line, a target with no fraction digits, a way to show amounts from the hidden page, and the share rows outside the Time value.

**Non-Goals:** no change to the engine, the inputs, or the healthy-years data.

## Decisions

1. **Short line.** The purchase check line keeps the two rates, because they are the assumptions that a person cannot see in the price or the ledger. The amounts are on the Financial independence page, which "Set a scenario" opens. The spec changes from "each assumption next to the result" to "each assumption on the page; the rates on the line".
2. **Target format.** The engine rounds the target up to a whole unit, so the page formats it with zero fraction digits in the currency style. Other amounts keep the house money format.
3. **Show amounts.** The hidden page shows the shared Show amounts action that `NativeEntrySettings` uses: it calls `ShellState.setAmountsHidden(false)` for the whole app, with the caption "Shows amounts across the app."
4. **Share rows.** `NativeLifeShareText` already draws two labelled rows. The purchase check puts it in the section after the Time row, not in the trailing value stack of that row.

## Risks / Trade-offs

- The line no longer shows the scenario amounts. Mitigation: the page shows them, and the line names the two rates.
