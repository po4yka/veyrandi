# F-082 — Accessible and adaptive interfaces

Status: Planned.

## Purpose

Make the planned financial flows usable with assistive technology and different layouts.

## Scope

- Support Dynamic Type, VoiceOver, meaningful labels, and logical focus order.
- Use text or shape as well as color for status and event distinctions.
- Provide accessible chart summaries and equivalent lists or tables.
- Respect Reduce Motion and offer controls for optional haptics.
- Plan compact and regular widths, orientation changes, keyboard use, and future iPad adaptation.

## Acceptance

- At accessibility text sizes, primary actions remain reachable and amounts retain their currency and meaning.
- VoiceOver identifies an event type and amount without its logo; reduced motion does not remove necessary state feedback.

## Dependencies and decisions

Depends on each affected screen and system surface. Validate spoken semantics, clipping, contrast, focus, and interaction separately from screenshots. Future iPad layouts are planned within the current platform boundary; this document adds no target. Supported modes and test devices must be recorded in implementation evidence.
