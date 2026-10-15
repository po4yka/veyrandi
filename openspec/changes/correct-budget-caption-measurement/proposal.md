## Why

The installed Budget caption renders the correct Expense limit text. On the exact screenshot passed to the current OCR assertion, iOS Vision returns Expense lımit with a dotless i. This stops the contrast test before the full accessibility audit.

## What Changes

Validate the complete caption through its exact accessibility label and visible geometry. Measure its original rendered leaf pixels with the existing contrast algorithm and 4.5 floor. Keep OCR for numeric substrings within combined financial rows. Retain exact failed OCR input and candidates for diagnosis.

## Capabilities

No product contract changes. This corrects the test boundary for an existing caption.

## Impact

NativePlanningContrastTests and its exact-value diagnostic helper only. No app styling, text, financial rules, audit filtering, or floor changes.
