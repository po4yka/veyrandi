# Design

## Context

See proposal.md. The root HTML owns session record state, API-profile settings, and derived views. Existing Python tests drive its actual script through mockup_runtime.cjs. Browser geometry tests use the existing Chrome runner.

## Goals / Non-Goals

Keep the five fixes inside the existing prototype. Keep native source, providers, schema, and fixture isolation unchanged. No new dependency or asynchronous credential service is needed.

## Decisions

- Public test boundaries are existing record/edit/search actions, displayed insight/card text, API-profile selection/replacement/cancel actions, rendered Capital controls, and catalog wording. These are the established repository regression seams authorized by this fix request.
- Derive the wage basis from current net pay and the stated paid hours. Format pay multiples and hours reproducibly; use an amount/count sentence, as DESIGN.md requires, rather than a percentage sentence. Invalid basis is unavailable. Keep hidden text and bar projections neutral.
- Keep replacement input as a sheet draft. The active profile stays until confirmation; cancel discards only the draft. Reject invalid input using the existing preview validator. No real credential is stored or sent.
- Search a current record projection. Include original amount units and transfer legs without inserting principal into actual income/expense totals. Select historical records from the current space before applying date and text filters. Use existing currency precision parsing.
- Give chart points a displayed 44-point target instead of relying on scaled SVG radius. Dense points use a nearest selection surface and the existing exact list where needed. Avoid overlapping independent buttons.
- Goal wording uses the approved F-040 scope; its catalog compositions can remain proposals.

## Risks / Trade-offs

- Search source expansion can change counts: preserve default month/cutoff behavior and extend only requested query/filter scope; test existing totals and spaces.
- A hit-area change can intercept adjacent points: verify effective regions and distinct list selections at actual sizes.
- Mockups still have session-only storage and synthetic validation. Handoffs retain these limits. Browser checks do not establish VoiceOver or native acceptance.

No migration or compatibility path is required or allowed for unreleased formats.
