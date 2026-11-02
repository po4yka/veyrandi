## ADDED Requirements

### Requirement: Native Account correction retains explicit input and Save authority

Account correction SHALL expose one native Done action only while an editor field is focused without an explicit keyboard toolbar host. Done SHALL clear focus without saving, changing raw input or granting hidden-value access. Inline Save, Cancel and all existing financial and recovery semantics SHALL remain unchanged.

The opening field SHALL retain its localized accessible name Opening balance independently of its placeholder and value, including while hidden, focused, typed, after Done and after a known Save failure. The accessible name SHALL NOT include the retained or typed financial value.

#### Scenario: Masking preserves the opening field purpose

- **WHEN** the same opening field is visible or hidden during the complete ordinary, largest-text or known-failure Account correction journey
- **THEN** its public accessibility label is exactly Opening balance in English at each existing input observation
- **AND** the hidden value remains the mask before typing and after Done or failure, while fresh input remains exact raw400 during typing
- **AND** original native pixels and full hierarchy precede the first hidden label assertion, and focused geometry facts retain the actual label
- **AND** no additional activation, timeout, financial command or weaker value assertion substitutes for the semantic name

#### Scenario: Complete native Done preserves the raw opening

- **WHEN** the user replaces the real Account opening500 with raw450.25 and invokes Done
- **THEN** the keyboard dismisses and the exact raw450.25 remains in the same editor
- **AND** Done disappears after focus ends without saving or mutating account facts
- **AND** Done remains complete and usable with a minimum44x44 native target while focused, separate from Cancel and actual keyboard UI at ordinary and largest text
- **AND** no delay, retap, focus rewrite or warning filter substitutes for qualification

#### Scenario: Explicit Save retains the corrected opening after relaunch

- **WHEN** the user invokes the unchanged inline Save and observes Account saved before relaunch
- **THEN** the same account retains its corrected450.25 opening
- **AND** the original command, raw parsing, name/type/currency/date and persistence assertions remain required
- **AND** original SDK runtime warnings and matching own-AUT Invalid-frame events must be absent for qualification

#### Scenario: Hidden and failed correction retains existing authority

- **WHEN** values are hidden, focus ends, or a correction is failed, retained or unknown
- **THEN** the existing masking and newlyTyped policy remain unchanged
- **AND** Done cannot save, discard, repeat a command or grant access to protected input
- **AND** original Save eligibility, Cancel restrictions and explicit review/retry behavior remain unchanged


#### Scenario: Largest correction preserves its responder through both poses

- **WHEN** the original raw450.25 opening is focused at largest English text and the native window rotates between portrait and landscape
- **THEN** the same field and keyboard remain active without a retap, delay or focus assignment
- **AND** the complete input is clear below the native Edit account bar and above actual keyboard or input-assistant UI
- **AND** unique complete Done and Cancel remain separate, enabled and hittable, with the original window pixels and hierarchy captured before assertions
- **AND** one Done then the unchanged explicit Save, Account saved acknowledgement and relaunch preserve the complete original financial journey
- **AND** any false observation fails before early return, without skipping a pose or claiming largest qualification

#### Scenario: Retain the original native edit-menu diagnostic boundary

- **WHEN** either original Account journey completes its single one-second opening-field press
- **THEN** the fixture retains the original native-window pixels and full app hierarchy before the existing Select All wait
- **AND** the exact Select All action, ten-second wait, raw450.25 replacement and complete Save/relaunch assertions remain unchanged
- **AND** diagnostic capture cannot count as successful selection, input geometry or native qualification


#### Scenario: Hidden Done and a known failed Save keep the original opening

- **WHEN** the original opening is500, amounts are hidden and the user enters fresh400 in the same Account correction field
- **THEN** the original opening remains masked before and after focus until fresh input is typed
- **AND** the mask is presentation only and never part of editable text; fresh400 is exactly400 in the visible and accessible field value
- **AND** masking preserves the raw draft, and invalid raw input remains subject to the unchanged strict parser
- **AND** one Done dismisses the keyboard, hides Done and masks the field again without Account saved
- **AND** one explicit Save through the existing read-only test executor reports the known save failure while the input remains masked and no saved acknowledgement appears
- **AND** explicit Cancel and Discard followed by relaunch show the same account with its original500 and no unfinished intent
- **AND** this regression adds no unknown-outcome or device-lock claim and leaves all financial commands and recovery authority unchanged
