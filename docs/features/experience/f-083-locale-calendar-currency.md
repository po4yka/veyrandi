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

## Dependencies, defaults and gates

First release languages are EN/RU and markets EU/US/Russia/Georgia. Locale and currency are independent; parse locale-aware decimal input with visible fiat codes. Capture device timezone at entry and preserve stored date meanings after changes. Week start is configurable; future languages/RTL require their own coverage.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
