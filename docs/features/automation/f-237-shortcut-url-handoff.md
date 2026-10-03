# F-237 — User-initiated shortcut URL handoff

Status: Planned.

## Purpose

Launch a user-selected workflow from the app with visible return and recovery states.

## Scope

- Open an existing shortcut by its reviewed name through the documented URL scheme, or open its editor for user setup.
- Keep this foreground handoff separate from the iOS 27 widget-only system-shortcut API. It neither creates nor enables personal triggers.
- Default to no financial input. Review any limited text disclosure; never place credentials, raw receipts, or complete financial records in URLs or the clipboard.
- Encode URL components and validate configured destinations, callback routes, and pending request identity. Treat callback values as untrusted input.
- Show success, cancellation, error, and unknown return states. A callback is not authenticated financial evidence or proof of a saved record.

## Acceptance

- A missing, renamed, cancelled, or interrupted shortcut produces a recoverable state without an automatic retry or write.
- Returned text cannot select an account, bypass authorization, or assert ledger success. Resolve app-owned operation identity and current records when available.
- The app does not inspect the selected shortcut graph or promise silent background execution.

## Dependencies and decisions

Uses F-068, F-220, F-223–F-224, F-229–F-230. Keep the reviewed selected name separate from stable operation identity. Default to no outbound content, validate callbacks against the current pending request, and retain no-return as unknown. Interrupted requests resolve app-owned state before retry; supported callback/runtime behavior needs device evidence. See [platform evidence](../../automation/platform-capabilities.md) and [action contracts](../../automation/action-contracts.md).
