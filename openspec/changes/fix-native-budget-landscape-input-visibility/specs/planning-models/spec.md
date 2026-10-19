## ADDED Requirements

### Requirement: Budget active input remains visible through rotation
The Budget editor SHALL keep its complete active field and its visible label below its owning navigation bar, clear of input actions and above the software keyboard and its visible prediction or accessory regions after rotation. It SHALL retain input focus, exact raw text and editor identity. Done SHALL keep its native minimum target and one-activation behavior; Save validation and privacy rules SHALL remain unchanged.

#### Scenario: Rotate active Limit to landscape and back
- **WHEN** a person enters `150` in Limit with the software keyboard active, rotates to landscape, then refocuses Limit and rotates back to portrait
- **THEN** the complete active Limit value and label frames remain in the Form/window intersection below navigation, clear of Done and Save and above the keyboard and its actual prediction/accessory regions in each orientation
- **AND** keyboard focus and exact `150` remain, with one complete enabled hittable Done target and one complete Save target, each at least 44 by 44 points with complete visible command labels
- **AND** one native Done activation ends the keyboard session without saving or closing the editor

#### Scenario: Retain larger-text input completion
- **WHEN** the Budget editor receives Limit input at the largest supported accessibility text size and rotates to landscape and back
- **THEN** the complete active input and its label remain visible and the native completion action remains reachable in both poses without capping text size
- **AND** completion preserves exact raw input, the unfinished form and its original Save eligibility

#### Scenario: Use compact-height native commands
- **WHEN** an input is focused in the native compact vertical size class
- **THEN** the owning navigation bar presents the same Done and Save actions once, with their original identifiers and Save eligibility
- **AND** the footer returns after completion or when height is regular, without recreating the Form or changing raw input or focus

#### Scenario: Preserve unfinished and protected input
- **WHEN** the layout adapts while Budget fields are unfinished or private input is protected
- **THEN** layout changes do not change input values, focus identity, privacy permissions or Save eligibility
- **AND** existing privacy transitions continue to clear protected input focus when required

#### Scenario: Reposition the active row after native viewport changes
- **WHEN** rotation or keyboard avoidance changes the Budget Form size or native safe-area insets while an input remains focused
- **THEN** layout handling keeps the complete focused row, including its label, in the usable native editor viewport
- **AND** layout observation does not write focus or raw input, recreate the Form, add a timer or delay, or apply measured safe-area insets as new layout padding
- **AND** one Form size/safe-area signature excludes scroll offset and targets the same stable focused-row identity

#### Scenario: Exact money input and actual keyboard accessories
- **WHEN** a person enters a raw Budget amount with the software keyboard active
- **THEN** automatic spelling corrections do not replace that raw amount
- **AND** the complete active amount and label remain clear of every visible native keyboard prediction/accessory region, whether autocorrection settings hide that region or leave it present
- **AND** the field keeps its existing supported characters, exact raw input, focus and validation rules

#### Scenario: Read the complete compact completion command
- **WHEN** a focused Budget input uses compact native navigation actions at the largest supported text size
- **THEN** the native Done and Save labels remain visibly complete without font caps or truncation
- **AND** actual captured Done pixels retain the complete localized command independently of its accessibility label and minimum target frame

#### Scenario: Measure visibility on the actual capture grid
- **WHEN** the native accessibility frames differ at a shared visible boundary only by an amount that has no pixel on the captured window grid
- **THEN** containment and obstruction checks compare those frames projected to that actual capture scale
- **AND** any complete physical pixel outside the viewport or inside an obstruction still fails at both 2x and 3x scales
- **AND** native Done and Save minimum width and height remain checked against the raw 44-point floor, while all focus, raw-input, lifecycle and visible-text assertions remain unchanged

#### Scenario: Arrange the next focus within the clear viewport
- **WHEN** the first Done activation completes and the next Limit focus requires native scrolling below its navigation bar and above footer Save
- **THEN** at most eight native movements target the exposed field center at the actual viewport center using slow velocity and a 0.1-second terminal hold
- **AND** 44-point touch insets constrain endpoints without imposing a minimum travel distance
- **AND** before/after movement receipts and the existing complete-window, complete-viewport, hittability, raw-input, Done, Save and OCR requirements remain unchanged
