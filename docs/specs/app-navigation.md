---
paths:
  - Sources/VeyrandiUI/Entry/NativeEntryKindPicker.swift
  - Sources/VeyrandiUI/Entry/NativeEntryDetails.swift
  - Sources/VeyrandiUI/Entry/NativeEntryForm.swift
  - Sources/VeyrandiUI/Entry/NativeEntryFormNotes.swift
  - Sources/VeyrandiUI/Sheets/AddSheet.swift
  - Sources/VeyrandiUI/Sheets/AddSheet+Flow.swift
  - Sources/VeyrandiUI/Sheets/AddSheet+Opening.swift
  - Sources/VeyrandiPresentation/EntryState/NativeEntrySession+Start.swift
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

### Requirement: Add opens the entry form at once
The Add sheet SHALL show the entry form as its first content, with the title of the form from the first frame and the focus in the amount field. It SHALL NOT show the page of entry methods first, and SHALL NOT wait for the drafts or the entry defaults. When the defaults arrive, they SHALL fill only the fields that the person did not change. The page of entry methods SHALL show only after Entry method, or when the form cannot start.

#### Scenario: Default Add
- **WHEN** a person taps Add
- **THEN** the sheet shows New record with the amount field in focus
- **AND** the navigation bar has no Back button

#### Scenario: Entry method and return
- **WHEN** the person taps Entry method in a clean form, and then taps By hand
- **THEN** the page of entry methods shows, and the form opens on it

#### Scenario: Drafts are not readable
- **WHEN** the drafts cannot be opened and the person typed nothing
- **THEN** the sheet shows the page of entry methods with the reason and Retry

#### Scenario: Typing before the defaults arrive
- **WHEN** the person types an amount before the drafts and the defaults are read
- **THEN** the form keeps the amount

#### Scenario: Add from a trip
- **WHEN** the person opens Add from a trip that has a travel account
- **THEN** the form uses the travel account, also after the defaults arrive

### Requirement: A new record and Edit use one form
The page of entry methods SHALL have one way to type a record, By hand. Edit, Repeat recent, Duplicate, a template and a resumed draft SHALL open the same entry form as Add: the order of the rows, the expense and income switch, the large amount, the payee under the amount, and More details. The differences SHALL be only the title, Save changes, no Entry method, no Save as template and no "Saves to" line, a previous value under each changed field, no keyboard at the start when the amount has a value, and More details open when the record has a note, tags, a place, or the report exclusion.

#### Scenario: Edit an expense
- **WHEN** the person taps Edit on an expense
- **THEN** the form shows the expense and income switch, the amount above Payee, and More details
- **AND** it shows no Entry method, no "Saves to" line and no keyboard

### Requirement: Save closes the entry form
After a confirmed save, the entry form SHALL close with no Saved page and no Done button, also when a purchase decision opened it. The undo banner SHALL show the new record. Only three records SHALL show the Saved page with Done, because the form has more work after the save: a record of a trip, a record of a plan payment, and a record from a capture that has other drafts. A failed save SHALL keep the form open with the input.

#### Scenario: Save a new record from Add
- **WHEN** the person opens Add, enters an amount, and taps Save
- **THEN** the form closes and the undo banner shows the record
- **AND** no Saved page shows while the form closes, and the form keeps its layout during the save
- Test: `NativeEntryTests.testManualExpenseReachesSavedAndAddAnother`
- Test: `NativeRecordLandingTests.testARecordSavedTodaySettlesWithoutMovingTheList`

#### Scenario: Save the record of a purchase decision
- **WHEN** the person selects Buy now, then Add new, and taps Save in the filled form
- **THEN** the form and the Decide sheet close
- **AND** the plan shows Bought and the new record is linked to the purchase
- Test: `NativePurchasePlanFlowTests.testBuyNowFromAddOpensTheFilledFormAndTheSavedRecordBuysThePlan`

#### Scenario: Add the record of a bought purchase later
- **WHEN** the person selects Add a record on a plan that has a purchase with no record, then Add new, and taps Save
- **THEN** the form and the Decide sheet close
- **AND** the plan offers Add a record no more and shows the difference from the last price
- Test: `NativePurchasePlanFlowTests.testBoughtWithoutARecordShowsOnTheRowAndARecordAddedLaterLinksIt`

#### Scenario: Save the record of a plan payment
- **WHEN** the person selects Record payment on a plan and taps Save
- **THEN** the Saved page shows, and Done closes it
- **AND** the plan counts the payment as paid
- Test: `NativePlansTests.testRecordPaymentPaysTheFirstUnpaidStageAcrossARelaunch`

### Requirement: Category chips show the category
Each category chip of the entry form SHALL show the icon of the category in the category color, and the name in the label color. The chip SHALL have a target of 44 points or more and a pressed state. An outline and the selected trait SHALL mark the selection. The chips SHALL NOT show when amounts are hidden.

#### Scenario: Select a chip
- **WHEN** the person taps the chip Groceries
- **THEN** the chip has the outline and the selected trait, and a second tap clears both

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
The account page SHALL show the name of the account only in its title. The balance SHALL be the hero figure of the page below the caption Balance with the date; the currency code shows once, in the title. The opening balance SHALL be one row with its label, its amount, and its date.

#### Scenario: Open an account
- **WHEN** the person opens the account Everyday from Capital
- **THEN** the name Everyday shows once, the figure below the caption Balance is the hero of the page, and the opening balance is one row
