# F-082 — Accessible and adaptive interfaces

Status: Planned.

## Purpose

Make the planned financial flows usable with assistive technology and different layouts.

## Scope

- Support Dynamic Type, VoiceOver, meaningful labels, and logical focus order.
- Use text or shape as well as color for status and event distinctions.
- Provide accessible chart summaries and equivalent lists or tables.
- Respect Reduce Motion and offer controls for optional haptics.
- Plan compact and regular widths, orientation changes, keyboard use, and iPhone/iPad adaptation.

## Acceptance

- At accessibility text sizes, primary actions remain reachable and amounts retain their currency and meaning.
- VoiceOver identifies an event type and amount without its logo; reduced motion does not remove necessary state feedback.

## Dependencies, defaults and gates

First release supports iPhone and iPad with EN/RU. Verify compact/regular widths, rotation, keyboard focus, VoiceOver, Dynamic Type and Reduce Motion. Screenshots do not prove interaction. New controls need deployment availability checks; no companion target is added.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
