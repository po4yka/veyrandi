## ADDED Requirements

### Requirement: Native investment opening save feedback remains visible at its action

The investment opening correction SHALL expose its actual unsupported,
known-failure or unknown-save status once, in the native bottom action area
above unchanged Save. A known failed save SHALL keep the exact original reviewed
command, original/corrected facts and recovery route; it SHALL NOT claim
success, create an extra owner or change cash.

#### Scenario: Real known save failure in ordinary English
- **WHEN** the existing real save-failure journey reviews quantity 12 and exact cost 0.0001 from original quantity 10 and full cost EUR 100, then presses Save
- **THEN** one exact Changes were not saved message is fully visible above the unchanged actionable Save without test scrolling
- **AND** original native pixels and full hierarchy are retained before visibility assertions
- **AND** relaunch exposes exactly one retained review with unchanged original and corrected facts
- **AND** reconfirmation and another relaunch retain corrected quantity 12/cost 0.0001, ownership 50% and cash EUR 500

#### Scenario: Unsupported or unknown status
- **WHEN** the existing form state identifies an unsupported opening correction or an unknown save outcome
- **THEN** its same original status appears once above the unchanged original action
- **AND** an unknown outcome retains Check save status semantics and is not reported as known failed or acknowledged success
- **AND** unsupported eligibility, Review again, original facts, privacy and original command identity remain unchanged

#### Scenario: The original diagnostic does not support the proposed cause
- **WHEN** original post-Save AX or pixels show an unknown outcome, acknowledged success or another cause instead of known failed feedback outside clear content
- **THEN** the placement candidate is not adopted as that failure's fix
- **AND** the original red and missing causal evidence remain explicit until the actual boundary is diagnosed

### Requirement: Investment opening save feedback keeps the existing form

The status SHALL remain complete and visible without scrolling after Save.
Existing Save eligibility, action, labels, pending-command semantics, keyboard
and the Form's secondary Review again action SHALL remain unchanged.

#### Scenario: The same retained review at largest English text
- **WHEN** the complete same public journey runs with the existing largest accessibility text argument
- **THEN** the status wraps without clipping and the complete status and Save remain in the actual clear viewport
- **AND** every original exact-value, retained-review, reconfirmation and relaunch assertion remains enforced
