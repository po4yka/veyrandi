# Design

## Context

See `proposal.md`. Current documents own capture, manual records, source review,
queries, plans, AI, export, privacy, and system entry. App Intents and automation
adapters are not implemented. The architecture retains an iOS 26 deployment floor.

## Goals / Non-Goals

**Goals:** A coherent action and workflow catalog with verified version evidence,
explicit source limits, data disclosure, execution, and recovery contracts.

**Non-Goals:** Install actions, enable automation, read personal communications,
purchase test items, add an extension/SDK, change entitlements, or implement finance.

## Decisions

- Keep app actions, user shortcuts, and system triggers separate. A single generic
  capture feature would hide who controls the source, graph, and execution.
- Reuse existing financial command/query owners through a thin intent adapter.
  Parameters and typed results carry scope and provenance; no second ledger exists.
- Treat notifications and screenshots as evidence candidates. The new27 trigger
  is a forwarding opportunity, not a direct notification-reading or bank-history API.
- Protect explicit entity identity and current access. Device-consistent IDs and
  ownership metadata do not synchronize content or grant rights.
- Keep system storage minimal and non-authoritative. App persistence owns replay
  safety and actual records; convenience checkpoints cannot prove atomic delivery.
- Separate authentication, trigger confirmation, foreground modes, execution
  processes, protected storage, and write review. A system allow-setting is not
  permission to bypass financial protection or send context to another recipient.
- Keep the existing URL scheme as a reviewed foreground handoff with untrusted
  callback output; resolve app-owned state before claiming financial success.
- Limit the new system-shortcut runner to its widget-only supported use. The graph
  is opaque; a launcher cannot certify completion or programmatically add triggers.
- Treat Shortcuts model composition separately from app AI configuration. Output
  handed to Shortcuts can leave app control; generated financial values need review.
- Render interactive snippets read-only. Explicit validated commands own writes,
  cancellation, operation identity, partial failure, and genuine local undo.
- Use dated official releases/versioned guides for system changes and exact symbol
  availability for APIs. Record source conflicts and missing payload details.

## Future public test boundaries

Pure finance services own input validation, authorization, exact queries, draft
creation, assignment/payment matching, and replay/undo rules. Adapters own entity
resolution, metadata, typed transport, protected execution, and observed outcomes.
Keep UI on the main actor, async work structured, and cancellation/source revisions
visible. Add a target only when the selected implementation flow requires it.

Test invalid money, missing fields, stale IDs, revoked access, output disclosure,
repeat invocations, partial saves, snippets, cancellation, uncertain completion,
file cleanup, and protected storage through those boundaries. Eligible27 intent
infrastructure testing complements real Shortcuts/Siri/widget/trigger checks;
direct perform calls cannot prove system delivery or locked behavior.

## Risks / Trade-offs

- Trigger support implies complete feed → keep source/schema/runtime coverage explicit.
- Multiple devices or sources duplicate writes → operation identity plus reviewed matching.
- System storage/model exposure leaks data → minimal output, consent, protected app secrets.
- Mode declaration implies unattended success → distinguish requested from observed execution.
- New API mistaken for a general runner → retain widget-only contract and opaque content.
- Metadata/indexing bypasses privacy → minimal properties, current access, stale withdrawal.

## Later implementation decisions

Exact action subset, accepted event schema, automatic-recording policy, source
retention, supported devices/languages, runtime modes, identity, indexing/donation
defaults, optional27 adoption, and confirmation require the selected behavior
slice's specification. This documentation task does not select those integrations.
