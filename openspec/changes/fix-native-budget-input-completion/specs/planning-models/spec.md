## ADDED Requirements

### Requirement: Budget input completion retains the unfinished editor
The native Budget editor SHALL expose exactly one localized Done input action while a field has input focus. The action SHALL be enabled and hittable, have a complete native target of at least 44 by 44 points inside the actual app viewport, and release input focus and the software keyboard through one normal activation. It SHALL preserve the entered values and the open editor without saving or bypassing validation. The input action SHALL disappear when editing ends. At regular height it SHALL use the form-owned footer above Save. During compact-height focused input, Done and Save SHALL use the owning native navigation bar once, retaining their actions, identifiers and eligibility; the footer SHALL return when input ends.

#### Scenario: Complete real Limit input
- **WHEN** real accepted-account setup opens a fresh English Budget form and its native Limit field receives `150`
- **AND** Name and Currency remain unfinished
- **THEN** exactly one Done button is enabled, hittable, at least 44 by 44 points and fully inside the app viewport
- **AND** one normal activation satisfies the original bounded keyboard-disappearance predicate
- **AND** Limit remains exactly `150`, the editor stays open, no Saved state appears, Save remains disabled and Done disappears

#### Scenario: Complete input at the largest accessibility text size
- **WHEN** the same real setup and Limit input run at the largest supported accessibility text size
- **THEN** the same complete-target, keyboard, retained-input and unsaved-editor requirements hold without a font cap or alternate activation coordinate

#### Scenario: Complete a second editing session
- **WHEN** the same Limit field is focused again after the first successful completion
- **THEN** exactly one enabled, hittable Done action reappears with the same minimum target and viewport containment
- **AND** one normal activation dismisses the keyboard, removes Done and keeps Limit `150` and the unfinished editor intact

#### Scenario: Preserve localized and invalid numeric input
- **WHEN** a Budget numeric field receives a locale-valid decimal such as English `150.25` or Russian `150,25`
- **THEN** input completion retains its raw text and the existing exact parser determines its value without changing the amount or currency
- **WHEN** the field instead contains incomplete or invalid input, such as a trailing decimal separator or an exponent
- **THEN** the raw text remains available for correction and input completion does not enable an invalid save or bypass validation
- **AND** the same rules apply to the optional Rollover cap

#### Scenario: Complete active input after rotation
- **WHEN** a person rotates from portrait to landscape with Limit `150` and its software keyboard active
- **AND** then starts another editing session and rotates back to portrait
- **THEN** the native fixture reaches Limit within eight scroll movements, toward the beginning when it is above the modal navigation bar and toward the end when it is below the editor viewport
- **AND** that pre-focus positioning viewport is the actual Form and window intersection below its owning navigation bar and above the footer Save action
- **AND** when an exposed field lies outside that viewport, each movement aims its center at the actual viewport center with slow native velocity and a 0.1-second terminal hold, retaining 44-point touch insets without a minimum travel distance
- **AND** each movement retains its before/after native field and viewport geometry without changing the eight-movement bound or final full-window, full-viewport and hittability assertions
- **AND** each orientation retains the exact raw input and one fully visible, enabled, hittable Done target of at least 44 by 44 points
- **AND** one normal Done activation in each orientation dismisses the keyboard without saving or closing the editor

#### Scenario: Exercise settled native input before Budget commands
- **WHEN** a native Budget journey completes Name input before choosing Currency
- **THEN** it uses the real Done action, proves Name retention and keyboard dismissal, and activates Currency only after native readiness
- **AND** it waits for the registered EUR option before its single activation and verifies the selected currency
- **WHEN** the journey completes numeric input
- **THEN** it waits for actual numeric keys and the complete native Done target before its single activation
- **AND** exact raw input, Save predicates and all later public assertions remain unchanged

#### Scenario: Replace existing Budget input through native software editing
- **WHEN** an original Save/edit or restored-draft journey corrects a prefilled numeric field
- **THEN** actual numeric keys and native field readiness precede one native edit-menu request and one Select All activation followed by disappearance of that same command
- **AND** native typing replaces the exact previous raw value with the exact requested raw value without caret assumptions or programmatic assignment
- **AND** all original Save, relaunch, draft and account-retention assertions remain required
- **AND** intermediate diagnostic captures, sleeps, retry taps and alternate selection routes are not used to stabilize that editing sequence
