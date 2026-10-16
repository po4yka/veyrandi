## MODIFIED Requirements

### Requirement: Contrast floors

Each text token, including secondary and caption labels, SHALL have at least 4.5:1 contrast on every surface and fill of its mode, and at least 7:1 in Increase Contrast. Graphic tokens SHALL have at least 3:1, and an Increase Contrast value SHALL NOT have less contrast than its normal value. Tertiary labels SHALL appear only on disabled or decorative content. The floors SHALL hold for every palette, appearance, and lead.

#### Scenario: Token below a floor

- **WHEN** a palette tint is edited to 4.2:1 on the dark grouped background
- **THEN** the token gate fails and names the token, the context, and the measured ratio

#### Scenario: Increase Contrast values

- **WHEN** a mockup renders with `prefers-contrast: more`
- **THEN** every custom token uses its Increase Contrast value and the 7:1 text floor holds

#### Scenario: Ink lead in the light appearance

- **WHEN** the Ink lead renders in the light appearance
- **THEN** the tint, on-tint, status, and category tokens inside the lead use their dark-appearance values and meet the floors on the lead surface

#### Scenario: Active manual-rate provenance caption

- **WHEN** a user saves a manual rate and reopens Settings with that rate active
- **THEN** the Manual provenance text has at least 4.5:1 contrast against its actual normal-appearance row surface
- **AND** the exact rate, reporting currency, original account amount, and native editing route remain intact

#### Scenario: Active manual-rate date caption

- **WHEN** Settings shows the dated fact for an active saved manual rate
- **THEN** the complete displayed date has at least 4.5:1 contrast against its actual normal-appearance row surface
- **AND** the date remains the same persisted fact exposed by the row's accessible description
