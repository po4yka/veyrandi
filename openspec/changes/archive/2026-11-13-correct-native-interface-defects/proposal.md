# Proposal

## Why

The native UI audit of 2026-11-02 (`.local-output/audit-2026-11-02/code-ui.md`, items D1 to D16) found native defects. The in-app language did not reach 45 string lookups. A fresh install could not restore a backup before it made an account. Ask AI always started in English. Example mode mixed its reference day with the real clock. Toolbar glyphs ignored Increase Contrast. Other items were smaller presentation, localization, and performance defects.

## What Changes

- Strings and dates that resolved against the process language now resolve against the interface locale.
- The first-account setup screen links to Restore local backup.
- Ask AI starts in the interface language and keeps the last choice while its session lives.
- Example mode uses its reference day as today on every screen that reads the current day.
- Toolbar ink glyphs select the Increase Contrast ink and reuse their raster.
- The record metadata sheet always has a close control. Record detail shows the record, its category and tags, and then Move to Trash last.
- Palette names, the template load failure, and the model readiness row are localized; the readiness row no longer shows the system build string.
- The daily logging time zone shows localized names with search.
- The Overview chart axis uses the minus sign; the hours insight uses the percent style of the locale.
- The example Overview month and the Analytics period open once per reference, not on each appearance.
- Example notification sessions no longer accumulate per mount.
- The Transactions search result is computed once per input change, not in each body evaluation.
- Twenty catalog keys without a source use are removed.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `app-shell`: interface language, first-launch restore, Ask AI language, example reference day, and record detail order.

## Impact

`Sources/VeyrandiUI`, `App/NativeAppView.swift`, the package String Catalog, `Tests/VeyrandiShellTests`, and the generated Xcode project. No stored format, dependency, entitlement, or privacy manifest changes. Core, Persistence, and Integrations are unchanged.
