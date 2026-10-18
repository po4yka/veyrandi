## Context

The closed full check records OptionalFieldTests.setUpClass and the accepted-purchase-basis refund test failing with ERR_SCRIPT_EXECUTION_TIMEOUT at mockup_runtime.cjs126. Focused execution passed afterward, so contention remains possible and no deterministic timing cause is claimed. Source confirms that one refund evaluation contains five rendering actions and four field assignments. One inspectForm evaluation performs setup, both drafts, every blank-field plan, form rendering and closure.

## Decisions

Use the existing page.run boundary, not a new runtime or retry. Retain a single page and its state for the complete fixture. Represent form-creation setup as its existing four arguments so open, review, apply and close can execute individually; keep the existing direct seeded-ledger correction in place. Separate default and valid draft preparation, each temporary blank-field plan and restoration, form opening, DOM reading and closure. Each blank-field check restores its original field before the next step.

Split the refund sequence at each original action and field assignment. Keep exact values, record identities, accepted coverage and the later rate change. No tests, forms, assertions or failed results are removed. The 3000 ms VM limit and existing 90/60-second subprocess limits remain unchanged.

## Validation and TDD

This is a fixture refactor with unchanged product expectations. The retained full-check timeouts are the observed red; a new deterministic semantic red is not claimed. Run the same six focused methods after the split and relevant DOM runtime consumers. A focused pass verifies retained fixture behavior, not freedom from timeout under full-suite contention. The parent must rerun the full source gate on the final composition.

## Risks

More VM entries add small test overhead. A single genuine user action can still exceed the unchanged deadline under contention; that failure must remain visible. Setup descriptors must preserve the original argument values and ordering, and the field loop must still visit every field.
