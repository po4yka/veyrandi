# Spec Delta

## REMOVED Requirements

### Requirement: Lock Screen and StandBy output permission

**Reason**: The owner decided on 2026-11-22 that widgets show real amounts and names, and that the system mask covers them on a locked device. This requirement kept names and amounts out of every widget.

**Migration**: Widgets follow "Amounts and names in widgets". The trip Live Activity follows "Generic Live Activity content", which keeps the earlier rule for it.

## ADDED Requirements

### Requirement: Amounts and names in widgets

A widget SHALL show the amounts and names of its block on the Home Screen, on the Lock Screen, and in StandBy. On the Lock Screen and in StandBy it SHALL mark them privacy sensitive, so that the system covers them while the device is locked. Hidden mode and the app lock SHALL take priority over this rule. A widget SHALL provide no detailed-output preference.

#### Scenario: Home Screen budget

- **WHEN** hidden mode is off and the budget Groceries has EUR 120 left and 6 days left
- **THEN** the Home Screen widget shows the budget name, the amount left, and the days left

#### Scenario: Unlocked Lock Screen

- **WHEN** the device is unlocked and the rectangular budget accessory is shown for the same budget
- **THEN** the accessory shows the amount left and the days left

#### Scenario: Locked device

- **WHEN** the device is locked and the same accessory is shown
- **THEN** the system covers the amount and the name
- **AND** the days left can stay visible

#### Scenario: Hidden mode

- **WHEN** hidden mode is on and a widget is rendered for the Home Screen, the Lock Screen, or StandBy
- **THEN** the widget shows no amount, no sign, and no financial mark
- **AND** its accessibility label contains no amount

#### Scenario: App lock

- **WHEN** the app lock is on and a widget is rendered
- **THEN** the widget shows its name, the lock symbol, and Locked with no figure

### Requirement: Widget privacy state change

When hidden mode or the app lock comes on, the app SHALL remove the system surface snapshot and request a new render of each widget. The new state SHALL apply to a widget at its next render.

#### Scenario: Hidden mode comes on

- **WHEN** the person turns on hidden mode while a widget shows amounts
- **THEN** the app removes the snapshot and requests a reload of all widget timelines
- **AND** the next render of the widget shows no amount
- **AND** an earlier render can stay visible on an unlocked device until that render

#### Scenario: App lock comes on

- **WHEN** the person turns on the app lock while a widget shows amounts
- **THEN** the app removes the snapshot and requests a reload of all widget timelines
- **AND** the next render of the widget shows its name, the lock symbol, and Locked

### Requirement: Generic Live Activity content

The trip Live Activity SHALL show generic content in all render contexts. It MAY show days, counts, and dates. It SHALL omit names, amounts, and financial marks, and SHALL provide no detailed-output preference.

#### Scenario: Trip in progress

- **WHEN** a named trip with a budget is in progress
- **THEN** the Live Activity shows Trip and a day count, and its payload contains no trip name or amount
