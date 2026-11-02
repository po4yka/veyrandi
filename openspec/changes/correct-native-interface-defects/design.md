# Design

## Decisions

- Language: each `String(localized:bundle:)` call now uses `Localizer(locale:)` with the environment locale, the existing path for an explicit locale. Views without a locale read `\.locale`.
- Example day: the app already sets `nativeOverviewReferenceDate` for the whole example mount. `NativeFinancialDay.current(_:)` takes that date, and each caller passes its environment value. Without example mode the value is nil, except inside Overview, which already sets it to its own clock.
- Ask AI: the page keeps an optional page choice. Without it, the page uses the language of the last session load, then the interface language. The session already holds the loaded language for its lifetime.
- Toolbar ink: the trait collection adds `accessibilityContrast`. A main-actor cache keyed by symbol, palette, appearance, contrast, and scale reuses the raster.
- Time zone: a searchable navigation list replaces the 600-row menu picker. Several identifiers share one generic name, so each row also shows the identifier.
- Readiness row: the integration layer still supplies the runtime string; the view shows a localized ready status instead. The integration layer is unchanged.
- Transactions: the search result is stored with its inputs (query, space, generation, locale, Hide amounts) and recomputed in `onChange` when one changes.
- Catalog: the 20 keys with no source use are removed. Investment, Cash, and Credit stay: account types reach them through `rawValue.capitalized`.

## Risks

- The Transactions list renders its result one update after the first appearance.
- Record detail now puts Move to Trash at the end; UI tests that tap it may need to scroll at large text sizes.
