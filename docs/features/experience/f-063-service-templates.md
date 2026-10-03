# F-063 — Service templates, logos, and payment methods

Status: Planned.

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

## Dependencies and decisions

Depends on F-060 and F-089. Choose asset rights, lookup provider, cache retention, image handling, and network consent before implementation. Payment methods are labels, not stored card numbers or payment authority. Generated colors must meet the accessibility contract in F-082.
