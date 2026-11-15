## MODIFIED Requirements

### Requirement: Layered color roles

The color system SHALL assign each color token to one of four layers: system surfaces and labels, palette roles, status colors, or category identity colors. Surfaces SHALL use the Apple semantic color values. A palette change SHALL change only the palette layer, and no surface SHALL change with the palette.

#### Scenario: Change the palette

- **WHEN** a person changes the palette from Slate to Stone in Settings > Appearance
- **THEN** the tint, on-tint, ink, neutral, track, and cover tokens change
- **AND** the surface, label, status, and category tokens keep their values

#### Scenario: Status meaning across palettes

- **WHEN** an over-budget row renders in any palette
- **THEN** it uses the negative status color with its symbol and the word Over

### Requirement: Palette family

The system SHALL offer four palettes: Slate, Sage, Stone, and Graphite. Slate SHALL be the default. Each palette SHALL define its roles for light, dark, Increase Contrast light, and Increase Contrast dark. A stored palette id that is not one of these SHALL render Slate.

#### Scenario: Unknown palette id

- **WHEN** the stored appearance preference names a palette id that the app does not know
- **THEN** the store rejects the stored value and the app renders the Slate palette

#### Scenario: Settings palette list

- **WHEN** a person opens Settings > Appearance
- **THEN** it lists Slate, Sage, Stone, and Graphite with Slate marked as the default

### Requirement: Contrast floors

Each text token, including secondary and caption labels, SHALL have at least 4.5:1 contrast on every surface and fill of its mode, and at least 7:1 in Increase Contrast. Graphic tokens SHALL have at least 3:1, and an Increase Contrast value SHALL NOT have less contrast than its normal value. Tertiary labels SHALL appear only on disabled or decorative content. The floors SHALL hold for every palette, appearance, and lead.

#### Scenario: Token below a floor

- **WHEN** a palette tint is edited to 4.2:1 on the dark grouped background
- **THEN** the token gate fails and names the token, the context, and the measured ratio

#### Scenario: Increase Contrast values

- **WHEN** the app renders with Increase Contrast on
- **THEN** every custom token uses its Increase Contrast value and the 7:1 text floor holds

#### Scenario: Ink lead in the light appearance

- **WHEN** the Ink lead renders in the light appearance
- **THEN** the tint, on-tint, status, and category tokens inside the lead use their dark-appearance values and meet the floors on the lead surface


### Requirement: Single token source

Every color token value SHALL come from one token source. The native color sets that the generator writes SHALL match it. A check SHALL report each file and token that differs, and fail. Merchant brand colors, shadows, and system-material emulation are not color tokens.

#### Scenario: Hand-edited copy

- **WHEN** a generated color set differs from the token source
- **THEN** the token check fails and names the color set and the token

#### Scenario: Regenerate after a source edit

- **WHEN** a palette tint value changes in the token source and the generator writes every target
- **THEN** the native color sets show the new value and the check passes
