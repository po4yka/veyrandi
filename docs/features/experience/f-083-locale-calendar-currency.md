# F-083 — Language, calendar, and currency settings

Status: Planned.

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

## Dependencies and decisions

Depends on money values, F-061, F-064, F-065, and F-082. Supported languages, decimal entry rules, RTL layouts, timezone selection, and fallback translations remain open. A translated store listing is not evidence of app-language support; release claims must follow validated interface coverage.
