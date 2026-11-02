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
