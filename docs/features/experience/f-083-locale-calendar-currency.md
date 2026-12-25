# F-083 — Language, calendar, and currency settings

Status: In the app.

## Purpose

Keep dates and amounts unambiguous for the selected language and locale.

## Scope

- Localize interface strings, plural forms, and user-visible errors.
- Support a chosen week start and locale-aware date and number display.
- Keep user-defined names unchanged when the interface language changes.
- Disambiguate currency symbols with ISO codes where needed.
- Separate display timezone from schedule ownership and rate timestamps.

## Acceptance

- Changing language preserves custom payment-method names and displays an ambiguous dollar amount with its currency identity.
- A locale change does not reinterpret a stored amount or silently move an event across its defined billing date.

## Dependencies, defaults and gates

First release languages are English, Russian, Latin American Spanish (`es-419`), Brazilian Portuguese (`pt-BR`), French, German, Italian, Turkish, Japanese, Korean, Simplified Chinese (`zh-Hans`), Traditional Chinese (`zh-Hant`), Arabic, Indonesian, Hindi, Vietnamese, Thai, Polish, Ukrainian, and Dutch (owner decision 2026-12-23), and Swedish, Danish, Norwegian Bokmål (`nb`), Finnish, and Hebrew (owner decision 2026-12-24); `AppLanguage` lists them, and a language picker offers each one whose translation is in the String Catalog. Markets are EU/US/Russia/Georgia. Locale and currency are independent; parse locale-aware decimal input with visible fiat codes. Capture device timezone at entry and preserve stored date meanings after changes. Week start is configurable. Each screen supports a right-to-left layout and long text before a language needs it (owner decision 2026-11-28, [DESIGN.md section 11](../../design/spec/11-iphone-ipad-accessibility-and-localization.md)); a new language enters with its translation.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
