## ADDED Requirements

### Requirement: Native quote submission preserves original preparation time
The native price submission SHALL preserve its immutable command, basis, units, quote observation time and digest through retention and retry. A later dispatch SHALL use its own actual time without changing the original review. No financial write SHALL occur if exact review retention or reconstruction fails.

#### Scenario: Delayed failed Save and relaunch
- **WHEN** a price correction is prepared at one instant and Save is attempted at a later instant but financial persistence fails
- **THEN** reopening the real original review reconstructs the original and proposed quote facts with the preparation instant, original IDs and unchanged cash/quantity

#### Scenario: Exact saved receipt or pending original
- **WHEN** explicit retry finds an exact active receipt or reconstructable pending original
- **THEN** existing commit checks refresh actual authority and reconcile the same original without a second financial application

#### Scenario: Retention acknowledgement lost
- **WHEN** review retention saved but acknowledgement fails
- **THEN** checked original lookup resolves that exact review before dispatch and never creates a replacement review

#### Scenario: Blocked retention or mismatched review
- **WHEN** retention fails before save, a different payload/clock/units exists, or current basis/access differs
- **THEN** dispatch is blocked and accepted source records remain unchanged
