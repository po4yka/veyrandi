## ADDED Requirements

### Requirement: Native Overview spoken money

Overview's accessible monetary text SHALL name the currency in full in the selected locale and retain the exact displayed value, pinned fractional precision and requested sign. An estimate SHALL retain its qualification. Hidden and unavailable values SHALL expose only their existing localized state text.

#### Scenario: English zero

- **WHEN** Overview shows an exact zero EUR amount in English
- **THEN** its spoken text names euros and retains the zero value and two fractional digits
- **AND** its visible text remains `€0.00`

#### Scenario: Russian signed and foreign-currency amounts

- **WHEN** Overview exposes a signed negative or positive amount in Russian with a currency independent from the locale
- **THEN** its spoken text retains the amount, sign and full localized currency name
- **AND** its visible text keeps the existing localized symbol format

#### Scenario: Estimate, unavailable and hidden amounts

- **WHEN** an Overview amount is estimated, unavailable or hidden
- **THEN** estimated money keeps the localized approximation qualification
- **AND** unavailable text does not become a zero amount
- **AND** hidden text contains neither an amount nor a currency value

#### Scenario: Currency-name punctuation survives sign normalization

- **WHEN** an English spoken BAM amount is positive or negative and requests an explicit sign
- **THEN** the spoken numeric sign is `+` or U+2212 respectively
- **AND** the complete localized currency name retains its original `Bosnia-Herzegovina` hyphen
- **AND** sign normalization does not replace punctuation inside currency names
