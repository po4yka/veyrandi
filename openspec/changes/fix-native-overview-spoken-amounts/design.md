## Context

The closed native diagnostic exported the failing `€0.00` daily-average element and its full-device image. `OverviewPresentation.spoken` calls the symbol formatter. The amount-display and accessibility skills require a separate full-name spoken form.

## Decisions

Add `Localizer.spokenMoney` beside `money`, using the same Decimal currency style, locale, pinned minor units, optional signed strategy and minus normalization, with full-name currency presentation. Reuse one private style builder so visible and spoken precision cannot drift. Route only the existing Overview spoken helper to it; do not change visible amount strings or unrelated financial views. Hidden and unavailable branches stay ahead of amount formatting.

The public red is the existing installed-app semantic audit, with its original types and no issue handler. Add exact EN/RU formatter regressions for zero, signs, foreign currency and non-two-digit minor units. Compilation alone is not a behavior red. Repeat the same native audit without instrumentation and inspect the affected capture. A label-string test does not prove actual VoiceOver audio.

## Risks / Trade-offs

Full currency names depend on Foundation locale data. Keep observed supported-runtime strings as regression expectations and retain native validation. The separate navigation warning and Budget contrast finding remain open; neither is waived by this change.

## Currency-name punctuation

Spoken sign normalization applies only to a leading numeric minus. It must not rewrite hyphens inside Foundation's full currency name. Add positive and negative signed English BAM examples at the public Localizer boundary before changing the formatter. Preserve the original ten cases and all visible formatting.
