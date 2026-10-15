## Why

Actual installed light-mode budget and goal detail value/caption leaves fail the current text contrast floor. Native LabeledContent renders regular values at approximately3.439:1 on white; meaningful captions render approximately4.004:1.

## What Changes

- Set explicit primary semantic text for financial facts, and the canonical generated secondary-label role for explanatory footnote captions in these two owners.
- Preserve native font size, owner masking, exact amount formatting and calculations.
- Reuse the unchanged native contrast diagnostic assertions for acceptance.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `planning-models`: Budget and goal detail facts remain readable in supported appearances.

## Impact

Two UI detail files and the existing dedicated diagnostic fixture only. No catalog, financial schema, calculation or source authority change. Cash budgets remain outside this render proof.
