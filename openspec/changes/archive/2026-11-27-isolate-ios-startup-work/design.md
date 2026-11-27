## Context

The app opens optional preferences during financial startup. Registry reads can create the first personal book. The period row has up to 1,200 months.

## Goals

Keep financial data available when AI preferences cannot open. Keep the first personal book under foreground control. Preserve exact amounts, missing rates, privacy and locale in month captions.

## Decisions

Open the AI container on first use and cache only a successful open. Keep the existing registry identity check and use read-only access for discovery. Capture one financial source and validate one report index for the requested months. Use the existing report rules on that month's events. Build the row's month list and caption lookup once per evaluation.

## Risks

An error must still reach an AI operation or a damaged ledger. Test a blocked store and recovery. Compare the caption output across periods and repeat the synthetic workload.
