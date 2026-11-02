## ADDED Requirements

### Requirement: Interface language reaches every native string
Every native string, date, and number that the app shows or speaks SHALL use the interface language that the person selected in the app, also when the system language is different. A Russian interface SHALL NOT show English catalog text for a key that has a Russian value.

#### Scenario: Russian interface on an English system
- **WHEN** the system language is English and the person selects Russian in the app
- **THEN** placeholder names such as Account, Local space, Debt, and Amounts are hidden show their Russian values
- **AND** the spoken chart axis titles and dates are Russian

#### Scenario: New strings have both languages
- **WHEN** a palette name, the template load failure, or the model readiness row shows
- **THEN** it has an English and a Russian value in the package catalog

### Requirement: First-launch restore
The first-account setup screen SHALL offer Restore local backup before any account exists. Opening the restore route SHALL NOT create an account.

#### Scenario: Restore on a fresh install
- **WHEN** a fresh install shows the first-account setup
- **THEN** a Restore local backup link is available on the currency step
- **AND** a restored and opened space shows its own accounts without a setup account

### Requirement: Ask AI language default
Ask AI SHALL start in the interface language when the session has no language choice. After the person selects a language, Ask AI SHALL keep that language when the page opens again in the same app session.

#### Scenario: Russian interface
- **WHEN** the interface is Russian and Ask AI opens for the first time
- **THEN** the analysis language is Russian

#### Scenario: Choice is kept
- **WHEN** the person selects English, leaves Ask AI, and opens it again
- **THEN** the analysis language is English

#### Scenario: Readiness row
- **WHEN** the on-device model is available
- **THEN** the readiness row states that the model is ready, in the interface language, and shows no system build string

### Requirement: Example reference day
In example mode, every screen that reads the current day SHALL use the reference day of the example data as today. Example screens SHALL open on periods that contain example records. A period or month that the person changes SHALL stay when the screen appears again.

#### Scenario: Analytics in example mode
- **WHEN** the real date is later than the example month and the person opens Analytics in example mode
- **THEN** the cash flow period is the month of the example reference day

#### Scenario: Month is kept
- **WHEN** the person selects another Overview month in example mode and switches tabs and back
- **THEN** the selected month stays

### Requirement: Record detail order
Record detail SHALL show the record summary first, then its category, tags, payee, report inclusion, and account movements, and Move to Trash last. Category and tags SHALL show only when the record has them and amounts are not hidden. The metadata sheet SHALL always have a way to close it.

#### Scenario: Classified record
- **WHEN** a record with a category and two tags opens
- **THEN** the detail shows the category name and both tag names above the account movements
- **AND** Move to Trash is the last command

#### Scenario: Metadata without an editable component
- **WHEN** the metadata sheet opens for a record that has no editable component
- **THEN** the sheet states that the record is not available and has a Close control

### Requirement: Increase Contrast toolbar ink
Rasterized toolbar glyphs SHALL use the Increase Contrast variant of the palette ink when Increase Contrast is on.

#### Scenario: Increase Contrast
- **WHEN** Increase Contrast is on
- **THEN** the Add plus glyph uses the high-contrast ink, as its label does

### Requirement: Localized time zone choice
The daily logging time zone SHALL show the localized time zone name with its identifier and SHALL be searchable by name or identifier.

#### Scenario: Search by name
- **WHEN** the interface is Russian and the person searches for "Моск"
- **THEN** the list contains Europe/Moscow
