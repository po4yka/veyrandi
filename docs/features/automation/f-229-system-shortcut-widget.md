# F-229 — User-selected shortcut widget launcher

Status: Planned.

## Purpose

Offer a conditional widget button for a shortcut chosen by the user.

## Scope

- Assess iOS 27 SystemShortcut and RunSystemShortcutIntent only for supported Button(intent:) use in a widget.
- Keep the system shortcut opaque; the app cannot inspect its action graph, parameters, or implementation.
- Distinguish launching a user-selected workflow from exposing the app's own quick finance action.
- Explain disclosure and destination choices within the selected workflow; do not inject finance data or assume an approved recording policy from its title.

## Acceptance

- An unsupported OS or missing shortcut leaves a usable app-owned quick entry alternative.
- A widget launch proves neither a finance write nor a completed arbitrary workflow. This API provides no general in-app runner or personal-trigger creation API. The distinct foreground URL handoff belongs to F-237.

## Dependencies and decisions

Uses F-084, F-085, F-220, F-230. Use user-selected configuration and lock-safe minimal display under [product decisions](../../product-decisions.md). Supported launcher APIs and actual device execution need runtime validation. No new widget is implemented. See [automation contracts](../../automation/action-contracts.md) and [platform eligibility](../../automation/platform-capabilities.md).
