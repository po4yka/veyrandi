## 1. Language and localization

- [x] 1.1 Resolve the 45 `String(localized:bundle:)` lookups and the spoken chart dates with the interface locale (D1); add Russian resolution tests.
- [x] 1.2 Localize palette names, the template load failure, and the model readiness row; remove the system build string from the row (D7, D8, D11).
- [x] 1.3 Show localized, searchable time zone names (D9).
- [x] 1.4 Remove the 20 catalog keys without a source use and update `ShellCatalogTests` (D16).

## 2. Flows

- [x] 2.1 Add Restore local backup to the first-account setup (D2).
- [x] 2.2 Start Ask AI in the interface language and keep the session choice; update the Russian Ask AI UI test (D3).
- [x] 2.3 Use the example reference day as today on every screen that reads the current day; open the example Overview month and Analytics period once per reference (D4, D12).
- [x] 2.4 Order record detail per DESIGN.md section 6, show category and tags, and give the metadata sheet a Close control (D6, D13).

## 3. Rendering and performance

- [x] 3.1 Select the Increase Contrast toolbar ink and cache its raster (D5).
- [x] 3.2 Use the minus sign on the Overview chart axis and the locale percent style in the hours insight (D10).
- [x] 3.3 Keep one idle example notification session per mount (D14).
- [x] 3.4 Compute the Transactions search result once per input change (D15).

## 4. Checks

- [x] 4.1 Pass focused package tests, the full package test run with warnings as errors, lint, the unsigned Simulator build, and strict OpenSpec validation.

## Dropped checks

Owner decision (2026-11-13): the final check task 4.2 is removed and not run. The checks that `evidence.md` already records stay valid; this change makes no claim beyond them.
