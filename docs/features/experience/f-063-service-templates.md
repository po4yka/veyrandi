# F-063 — Service templates, logos, and payment methods

Status: In the app.

## Purpose

Reduce setup work while keeping service identification clear and editable.

## Scope

- Offer service templates with names, logos, and suggested categories.
- Allow custom names, images, colors, and payment-method labels.
- Search templates by brand or service; retain a manual creation option.
- Keep user-entered prices and dates separate from template suggestions.
- Label external brand lookup and retain text identification beside logos.

## Acceptance

- Selecting a template creates an editable draft without asserting a current provider price.
- Unavailable brand lookup leaves manual entry usable; a missing logo does not hide the service name.

## Dependencies, defaults and gates

Manual templates and local images work offline. Remote brand lookup is opt-in, with minimized queries and clear cache deletion. Image rights and an approved bounded direct provider are activation gates. Payment-method labels grant no execution authority.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
