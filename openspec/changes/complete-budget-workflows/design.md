# Design

## Context

See proposal.md. BUD owns a per-space in-memory expense-limit configuration. The root fixture derives September amounts. Existing plan funding has received-cash helpers and allocation identities; new budget reservations must share their backing rather than create a second pool.

## Goals / Non-Goals

Complete the quoted mockup gap with positive reviewable commands. Keep the existing EUR reporting fixture and native component language. Native Core already owns exact financial arithmetic; JavaScript minor-unit examples and screenshots do not prove native execution, durable transactions or sharing authority.

## Decisions

- Extend the budget lane and existing grouped editor. Anchored UTC financial-day boundaries use the original day with month-end clamp; custom periods use an inclusive date span. This avoids changing report calendar scopes.
- Select periods independently from report navigation. Sparse actuals, period overrides and closed bases drive rollover replay; visible history is paged. Empty spans can advance carry without constructing every day as a separate object.
- Period limits exist only in limit mode. In cash mode envelope input is a desired target, capacity is accepted funding, and carry is zero. Mode changes with outstanding funding require reviewed release first.
- Stable category targets and dated allocation identities own budget funding. Received source rows retain signed balances and eligibility reasons. Current/future category holds, goal reserves and plan allocations share backing; goal-sourced plan holds consume their goal reservation rather than duplicating it.
- Gross funded capacity and remaining outstanding backing are separate. Actual spending consumes backing once; refunds restore consumed coverage within the original assignment. Reallocation releases source identities and creates one destination assignment in one command.
- Every funding preview captures configuration and backing generation. Confirmation rechecks the same read and current role/space. Failure keeps the draft; a conflict requires fresh review. Operation IDs retain one result on retry.
- Target proposals are local, selected and deterministic. Full desired need remains visible even when received cash permits only a partial proposal. Protected release and minimum reserve are separate constraints.
- Public tests dispatch actual editor/history/funding/record controls in mockup_runtime.cjs. Review-fixture source/role/failure inputs stay synthetic. Browser renders check geometry, focus and reachable state transitions.

## Risks / Trade-offs

- Fixed September assumptions in roots and charts: project budget results separately while calendar reports retain their existing ledger scope.
- Duplicate backing across budget/plan/goal views: one shared funding projection, with integration regressions.
- Stale and cross-space forms: validate target key, role and generation at confirmation, not only at open.
- Hidden shortage/status disclosures: mask values and comparisons and keep fixed category order.
- Reference access: Mobbin previews were inspected in the ignored research context. 60fps is unavailable; no new motion or unique visual language is introduced.

No migration, compatibility adapter or new dependency is required.
