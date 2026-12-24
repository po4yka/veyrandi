# F-012 — Templates and entry defaults

Status: In the app.

## Purpose

Enter frequent records quickly with visible fields. Templates and defaults reduce repeated work without turning an old transaction into an automatic payment.

## Scope

- Save a template with type, account, category, tags, note, and optional amount.
- Open a template as a draft and confirm current date and monetary values.
- Configure default account, category, date behavior, and visible optional fields.
- Provide amount arithmetic for recording a personal share or calculated purchase.
- Offer compact pickers and keypad styles with an accessible full entry path.

## Acceptance

- Using a template shows the resulting fields and changes no balance before confirmation.
- Hidden fields retain known defaults that can be inspected and changed.
- An archived account, invalid calculation, or stale required value blocks saving and identifies the field to correct.

## Dependencies and decisions

Design default: explicit user preferences precede template defaults, which precede compatible last-entry defaults. Preview destination, currency and date on every draft. Templates do not create recurrence unless selected. Archived accounts or invalid labels require a new choice. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
