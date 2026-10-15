## Decisions

Use the accepted-shell helper to create a real EUR account in a fresh test namespace. Reuse the namespace after process termination. Require actual analysis context during background and foreground transitions, and require the saved account after relaunch. Keep all original SpringBoard card captures, OCR, crop, cover and hide/show assertions.

## Validation

The public boundary is the installed native app. Existing fixtures are invalid by source inspection: their unavailable-page identifiers no longer exist and launch omits required setup. No production behavior changes, so a new business-rule red/green cycle is not applicable. Run all three affected methods, retain and inspect their real captures, and run source and compiler checks. Adaptive-layout fixtures remain separate work.
