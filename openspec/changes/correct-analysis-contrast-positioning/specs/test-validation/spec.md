## ADDED Requirements

### Requirement: Native contrast sample positioning

Native text contrast checks SHALL measure a complete text frame inside the unobscured viewport. Positioning SHALL use bounded native scrolling without relaxing containment or contrast floors. A failed positioning check SHALL retain the target frame, window and scroll-container frames, hierarchy and screenshot from the actual run.

#### Scenario: Complete native sample

- **WHEN** an account-analysis contrast check reaches a text sample at normal or largest accessibility text size
- **THEN** the complete text frame is inside the test's unobscured viewport before its pixels are measured
- **AND** the existing contrast floor remains enforced

#### Scenario: Positioning cannot complete

- **WHEN** bounded scrolling cannot place the complete target in the unobscured viewport
- **THEN** the check fails without measuring a clipped sample as acceptance
- **AND** actual geometry, hierarchy and a screenshot remain available for diagnosis
