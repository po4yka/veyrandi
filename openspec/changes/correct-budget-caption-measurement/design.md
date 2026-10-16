## Decision

Use exact native accessibility text for the complete caption leaf. Require the complete leaf inside the window and retain that same leaf screenshot. Use the single recognized text observation rectangle to isolate its glyphs from the native Form separator; do not compare OCR spelling for this complete leaf. The exact native accessibility label remains required. Numeric substring measurements still use exact OCR bounding boxes. Do not normalize OCR text or accept alternate spellings.

## Evidence and acceptance

The original four-case native run returned xcodebuild65: three adaptive cases passed; Budget failed before its full audit. The retained original OCR input renders Expense limit; iOS candidate text is Expense lımit at confidence1. The public native test must reach its original full contrast audit. Any resulting audit finding remains a failure to diagnose.

## TDD applicability

This is a test-boundary correction, not a production behavior change. The original installed failure is retained. The corrected native test must run with the unchanged contrast algorithm, floor and unhandled full audit.

The original caption screenshot contains3042separator pixels at RGB232 and1162glyph-core pixels at RGB105/105/110. Measuring the entire row would select the separator as foreground. Its text observation rectangle is therefore the measurement region, with the existing two-pixel padding and original contrast algorithm.
