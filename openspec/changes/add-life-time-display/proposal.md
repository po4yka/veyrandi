## Why

The owner's original product idea is to show how spending relates to the length of a person's life. Today the app shows a purchase only as an earning-time equivalent (F-144), and the project documents state that this is a monetary equivalent and not life that was lost. The owner changed the positioning on 2026-11-27: the app speaks about spent life, for fatalism and self-reflection.

This is stage 1 of five. It needs no life-time profile and depends on no other change. It sets the wording, the default earning basis, and the display unit switch that the other four stages use. A claim that a purchase shortens life, or that saving extends it, has no support (Cesarini et al., QJE 2016), so the truth boundary stays.

## What Changes

- **Positioning changed by the owner:** the app speaks about spent life, for fatalism and self-reflection. The work time of a cost is named "hours of your life". The purchase check shows the work time of the planned cost. The tone is a direct challenge. The app still never states that a purchase shortens life.
- Add one default earning basis for the whole space: one job or one rate, chosen in Personal facts and in the first-launch offer. Each existing comparison keeps its own inputs.
- Show the life time of a cost in the transaction row, the transaction detail, the period summaries, the purchase check lines, and the converter.
- Add one display unit switch that changes the unit of each amount in the reporting currency between money and life time, with a `life` mood of the aurora, a ring effect, and fallbacks. Income and balances change unit too. Money widgets stay in money.
- Add the rate between money and work time in both directions, with a converter.
- Show the life time before a planned cost with no question, and show the reflection question only after the fact.
- Hide amounts also hides each financial equivalent from the screen and VoiceOver.
- Change the `DESIGN.md` rules that this positioning changes: the tone test of section 1, the "other four roots show the neutral mood" rule of the Lumen foundation, the mood table, and section 10 for a whole-screen effect. Each change has a decision-log entry.

Acceptance criteria:

- With no profile, earning-time and saving-time calculations keep their values. When amounts are visible and the earning basis is available, each cost row shows the selected unit and its detail shows both units.
- With amounts visible, a row for a cost of 120 at 20 per hour reads as 6 hours in the life-time unit and as 120 in the money unit. Hide amounts also hides financial equivalents from the screen and VoiceOver.
- No text states or implies that a purchase changes the length of life.

Out of scope for this change:

- The remaining-life estimate, the day count, and the share of remaining life (`add-life-time-estimate`).
- The category report and the month review page (`add-life-time-reports`), the widget and the reminder (`add-life-time-outputs`), the financial independence delay and healthy years (`add-life-time-scenarios`).
- Value-of-life figures and charity comparisons.

## Capabilities

### New Capabilities

- `life-time-display`: the wording of life time, the default earning basis, the life time in cost views, the display unit switch with its transition and fallbacks, the unit of income and balances, the money widgets, hide amounts, the life time before a planned cost, the reflection question, and the money and time rate.

### Modified Capabilities

None. No requirement in `openspec/specs/` forbids this wording today. The current restriction is in the documents listed under Impact.

## Impact

- **Dependencies on other changes:** none. `add-life-time-estimate`, `add-life-time-reports`, `add-life-time-outputs`, and `add-life-time-scenarios` depend on this change.
- **Documents with a changed contract:** `docs/brand-origin.md` (section "What hours of life means"), `docs/brand-research/time-metaphor-and-language.md`, `DESIGN.md` (voice of screen text, the Lumen foundation, the mood table, section 10), `docs/features/insights/f-144-purchase-wage-equivalents.md`, `docs/features/planned-spending/f-208-plan-comparison.md`, `docs/journeys/insights/j-074-purchase-work-equivalent.md`, `docs/mascot-concept-research.md`, and `docs/product-decisions.md`.
- **Code:** the earning-equivalent presentation next to `Sources/VeyrandiCore/Domain/Analytics/FinancialEquivalentModels.swift`; `NativeTransactionRow`, the transaction detail, the Overview lead, `NativePurchaseCheckLines`, `NativeConverterSheet`, and the Mac ledger row; a new part in `Sources/VeyrandiUI/Preferences/NativePersonalFactsHub.swift`; the aurora mood and `VeyrandiEffects.metal`.
- **Dependencies:** none added.
