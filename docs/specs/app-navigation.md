---
paths:
  - Sources/VeyrandiUI/Entry/NativeEntryKindPicker.swift
  - Sources/VeyrandiUI/Entry/NativeEntryDetails.swift
  - Sources/VeyrandiUI/Entry/NativeEntryForm.swift
  - Sources/VeyrandiUI/SummaryCard/DifferenceCard+Parts.swift
  - Sources/VeyrandiUI/Finance/NativeAccountList.swift
  - Sources/VeyrandiUI/Finance/NativeAccountDetail.swift
  - Sources/VeyrandiUI/Capital/NativeDebtDetail.swift
  - tools/color_tokens.py
---
# app-navigation Specification

## Purpose
Define native navigation and input behavior inside app flows, such as record entry menus and form focus, so that controls are usable and follow platform conventions.

## Requirements

### Requirement: Hidden record type menu has a usable row hit area
A person SHALL be able to open the hidden Record type menu with a center tap inside its visible row. The label SHALL have a rectangular hit area at least 44 points high, without revealing the saved direction.
#### Scenario: Choose transfer in a hidden draft
- **WHEN** a person taps the visible center of Record type
- **THEN** the native menu exposes Expense, Income and Transfer
- **AND** explicit transfer selection preserves the exact chosen source and destination identities

### Requirement: Record Note uses native form focus
The record Note field SHALL participate in the form focus state so keyboard Done dismisses the keyboard while keeping the exact entered note and amount.
#### Scenario: Done after entering a note
- **WHEN** the person enters an amount and a note, then taps keyboard Done
- **THEN** the Note keyboard closes and both original values remain available for reviewed save

### Requirement: Native financial read-only captions meet normal contrast
Native regular Difference captions, account currency captions, and balance-date captions SHALL meet the 4.5:1 normal text floor. Captions SHALL use the canonical secondary-label role required by DESIGN.md, through the generated ShellSecondaryLabel asset. Its base colors and four appearance alphas SHALL come from the unchanged token source; Estimate SHALL remain explicitly primary. Control tint, exact financial values, owner masking and reviewed source policy SHALL remain unchanged.

#### Scenario: Overview light captions
- **WHEN** a real accepted account is shown in light appearance with an empty report
- **THEN** actual Difference, ISO currency and balance-date glyphs meet at least 4.5:1 against their native surfaces

#### Scenario: Capital light values diagnostic
- **WHEN** an accepted personal debt is opened in light appearance
- **THEN** its regular readonly remaining principal, interest, fees and overpayment values meet at least 4.5:1 without changing their exact amounts

### Requirement: Native canonical secondary-label asset has complete generator parity
The color token tool SHALL generate and check ShellSecondaryLabel from system.labelBase and system.label2Alpha for light, dark, increased-contrast light and increased-contrast dark. A missing asset, changed RGB component or changed alpha SHALL fail the existing colorset check. Palette tint/ink assets and obsolete-tint cleanup SHALL keep their existing behavior. No palette or source token SHALL change for this bridge.

#### Scenario: Four source appearance alphas
- **WHEN** the color token tool writes native colorsets
- **THEN** the secondary-label asset contains each original appearance base color and alpha without flattening the color onto a guessed surface

#### Scenario: Missing or drifted native secondary label
- **WHEN** the generated secondary asset is missing or one of its color/alpha components changes
- **THEN** the colorset check fails and names ShellSecondaryLabel

### Requirement: The account page names the account once
The account page SHALL show the name of the account only in its title. The balance row SHALL have the label Balance and the balance; the currency shows once, in the title. The opening balance SHALL be one row with its label, its date, and its amount.

#### Scenario: Open an account
- **WHEN** the person opens the account Everyday from Capital
- **THEN** the name Everyday shows once, the balance row reads Balance, and the opening balance is one row
