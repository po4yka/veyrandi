---
paths:
  - Sources/VeyrandiUI/AccountSetup
---
# first-setup Specification

## Purpose

The first setup takes a person who starts with own data from an empty book to an Overview that is ready for the first record. [Section 12](../design/spec/12-setup-spaces-and-privacy.md#first-setup) of the design owns its form.
## Requirements
### Requirement: One question on each page

A personal book without accounts SHALL open the first setup. The setup SHALL ask, in this order: the color, the currency, the type and the name of the first account, its balance with its date, the earnings of one hour, the country of residence, and the birth year. Between the questions it SHALL show the opened account, a price as work time, the life-time estimate, and a last page. The setup SHALL have at most 12 pages, SHALL show the place of the page in the flow, and SHALL ask for no system permission. It SHALL select no currency, no account type, no country, and no birth year before the person does.

#### Scenario: Go through the whole setup

- **WHEN** a person answers each question and selects Open Overview on the last page
- **THEN** Overview opens with the first account and its opening balance
- **AND** the hourly rate and the life-time profile are saved

#### Scenario: A required answer is missing

- **WHEN** a page needs an answer and has none
- **THEN** its primary action is off and one line above the action names the missing answer

#### Scenario: The line that names a missing answer goes away

- **WHEN** a person gives the missing answer
- **THEN** the space of the line stays free at each text size
- **AND** on the currency page and on the account type page the title, the answers, and the primary action stay in place, also at the largest text size
- **AND** the country row and the All currencies row keep one free line below the title, and a row grows only when a name needs more than that line
- **AND** at the default text size the name of each common currency fits that line in each interface language
- **AND** VoiceOver reads no line that does not show

#### Scenario: Tap an action two times

- **WHEN** a person taps Continue or Skip two times and the first tap changes the page
- **THEN** the second tap does nothing on the new page
- **AND** it saves no account with a zero balance and skips no question that the person did not see

#### Scenario: The page changes

- **WHEN** the setup goes to another page
- **THEN** the title, the answers, the drawing, the progress line, and the spoken step change together
- **AND** no part of the screen stays on the earlier page

#### Scenario: Go back

- **WHEN** a person goes back before the account is saved, or between the questions after it
- **THEN** each earlier answer is still there
- **AND** no way back leads to the form of a saved account

#### Scenario: Find a currency

- **WHEN** a person opens All currencies and types a code or a localized name
- **THEN** the list shows the currencies that match, and a selection returns to the page with that currency
- **AND** the All currencies row shows the code and the localized name of the selection
- **AND** VoiceOver returns to that row and reads it

#### Scenario: Change the currency

- **WHEN** a person selects another currency
- **THEN** the rosette takes the form of the new code, and no two supported codes have the same form

#### Scenario: Read a currency at an accessibility text size

- **WHEN** the text size is an accessibility size
- **THEN** each row of the currency list has the name below the code
- **AND** a word that is wider than the row gets smaller and does not break
- **AND** the All currencies row shows only the code, so that a selection moves nothing, and VoiceOver reads the name

### Requirement: The account is saved once and before the optional questions

The setup SHALL save the first account, its opening balance, and the starter categories in one command on the balance page. It SHALL show the opened account only after the durable save. Repeated taps SHALL make at most one account.

#### Scenario: The save fails

- **WHEN** the save of the first account fails
- **THEN** the balance page stays with each entry and says that the setup was not saved
- **AND** a second save makes one account

#### Scenario: The outcome is unknown

- **WHEN** the app cannot tell if the save succeeded
- **THEN** the answers, the primary action, Back, and Skip are off, and Check original operation reads the book again
- **AND** when the book has the account, the setup continues with the opened account

#### Scenario: The app closes after the save

- **WHEN** the app closes after the account is saved and before the last page
- **THEN** the next launch opens Overview with the account
- **AND** the app does not show the setup or its remaining questions again; they stay available in Settings

### Requirement: Optional questions have Skip

The hourly rate and the life-time questions SHALL have Skip. Skip of the hourly rate SHALL save no rate and SHALL leave out the price page. Skip of a life-time question SHALL save no profile and SHALL open the last page. The [life-time specification](life-time-estimate.md) owns the profile.

#### Scenario: Skip both

- **WHEN** a person skips the hourly rate and then the country
- **THEN** the last page shows, and the app saves no rate and no profile

#### Scenario: A failed read of the stored rate or profile

- **WHEN** the purchase settings or the stored profile cannot be read
- **THEN** the setup leaves out the questions that would write over them

### Requirement: A price shows as work time

The hourly rate page SHALL ask for the pay of one hour after tax and SHALL say that 8 hours of work are one work day. The price page SHALL show a price that the person can move, and the work time of that price at the entered rate. The price SHALL be an example only: the setup SHALL save the rate and no price. The step of the price SHALL be 1, 2, or 5 times a power of ten, the first of these that is not less than the pay of a quarter hour, and not less than the smallest unit of the currency. The price SHALL start at the step nearest to 1.6 hours of work and SHALL stay from one step to one 40-hour week.

#### Scenario: Move the price

- **WHEN** a person enters 20 euros for one hour
- **THEN** the price starts at 30 euros, moves in steps of 5 euros, and stops at 5 euros and at 800 euros

#### Scenario: Go back from the price

- **WHEN** a person goes back to the hourly rate and does not change it
- **THEN** the price page shows the price that the person left there

### Requirement: Amounts of the setup follow the currency and hidden amounts

The balance field SHALL show the currency symbol on the side that the locale uses. When a symbol belongs to more than one currency, the field SHALL show the form that names one currency. When amounts are hidden, the setup SHALL show digits only in the field where the person types, and SHALL hide the saved balance, the price, and the rate, also in the values that VoiceOver speaks. The setup SHALL then show each digit of the saved account name as "•", as [each sentence with a name](app-shell.md) does.

#### Scenario: Hidden amounts

- **WHEN** a person continues the setup with hidden amounts
- **THEN** the opened account shows no balance and the price page shows no price
- **AND** the account "Card 4417" has the name "Card ••••" on the page of the opened account and on the last page

### Requirement: Other ways into a book show no setup page

The example SHALL show no setup page. A restored book SHALL open with its own accounts, with no setup account and no remaining question. A new space other than Personal SHALL ask only for the currency, the account, and the balance. The sheet for another account SHALL keep its own form and SHALL ask none of the setup questions.

#### Scenario: Choose a currency in the sheet for another account

- **WHEN** a person selects a currency at the end of the list
- **THEN** the list and the primary action stay in place, and the line that asked for the currency goes away

#### Scenario: Restore from the first page

- **WHEN** a person selects Restore local backup on the first page and restores a book
- **THEN** the restored book opens on Overview

#### Scenario: Import in place of a typed balance

- **WHEN** a person imports a file from the balance page and the import makes an account
- **THEN** Overview opens and the setup makes no account of its own
