# Proposal

## Why

The Russian account-analysis contrast test fails while positioning the completed header at the largest text size. Its current failure does not record enough geometry to distinguish test scrolling from a product layout defect.

## What Changes

- Capture native target, window and scroll geometry and screenshots around the existing positioning boundary.
- If the native evidence confirms test scrolling overshoot, use bounded viewport targeting while preserving complete-text and contrast assertions.
- Keep production layout, colors, launch arguments and test deadlines unchanged.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `test-validation`: Require complete visible native text samples and retained positioning failure evidence for contrast checks.

## Impact

Only `UITests/NativeAnalysisContrastTests.swift` and this change are in scope. A confirmed production defect requires a separate scope decision. No dependency or stored-data change is required.
