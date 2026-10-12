# Design

## Context

See proposal.md. Session records already retain space IDs, exact presentation amounts, account-unit effects, evidence and split identities. The missing boundary is the current-space record projection: detail lookup uses the demo ledger, non-demo rows are inert, and selection is restricted to demo Personal.

## Goals / Non-Goals

Reuse one detail/command family for demo, fresh Personal and shared session records. Complete the quoted journey with the existing supported forms and expense split kinds. Keep the one-space default; shared flows remain under the persisted-spaces review scenario. Native UI, real files/permissions, durable writes, sync transport and new split kinds are not added.

## Decisions

- Current-space lookup resolves a stable record or transfer ID and returns no object across the active space boundary. Demo state remains separate from authority.
- Rows use existing record and transfer row builders and action wrappers. The same record projection supplies selection, previews and financial/category metrics, rather than a second implementation for shared spaces.
- Role checks occur again at commit. A missing shared membership grants no write rights. Failed or denied commits preserve the existing draft/selection and display a reason.
- Attachments/location and split use their current controllers after the projection is fixed. Split/undo remains one financial effect and one source identity; metadata changes do not move money.
- Public tests drive setup/account/entry/detail/Edit/Select/evidence/location/Split actions through mockup_runtime.cjs. Synthetic failure and role changes use the existing review-fixture input boundary. Browser tests check actual layout and hit/navigation behavior.

## Risks / Trade-offs

- Demo assumptions in helpers can leak personal data or compute wrong shared previews: map and replace only those assumptions at the current-space record boundary, and test both modes plus isolation.
- A stale edit can outlive a role change: revalidate current target and authority at commit and retain the draft.
- Global role/write helpers serve other prototype flows: preserve owner/editor success and run the full regression suite.
- HTML is session-only: reload resets the synthetic ledger; handoff never claims durable/native or remote role acceptance.

No migration or compatibility path is required or allowed.
