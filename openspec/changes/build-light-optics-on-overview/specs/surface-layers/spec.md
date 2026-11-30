# Spec Delta

## ADDED Requirements

### Requirement: Light optics on the Overview root

In a compact width, the Overview root SHALL draw its page light as an aurora in the colors of the mood of the month: a soft glow that fills the sky, and bands with a clear lower edge and a fine ray texture, with no single streaks. In light appearance the page SHALL be a little darker than the page color, and the part of a band above its lower edge SHALL be brighter than white on a display with the range. In dark appearance the aurora SHALL be a tint only.

#### Scenario: Light appearance with the range

- **WHEN** the Overview root is shown in light appearance on a display with a high dynamic range and Low Power Mode is off
- **THEN** the curtain shows the colors of the mood, and the cores of its folds are brighter than the white of a card

#### Scenario: Light appearance with no range

- **WHEN** Low Power Mode is on in light appearance
- **THEN** the curtain shows the colors of the mood with no part brighter than white

#### Scenario: Dark appearance

- **WHEN** the Overview root is shown in dark appearance
- **THEN** the curtain is a tint in the colors of the mood, and no part of it is brighter than white

#### Scenario: Mood of the month

- **WHEN** the month changes from a surplus to a deficit
- **THEN** the colors of the curtain change to the deficit colors in a cross-fade

### Requirement: Optical veil on the Overview root

A card on the Overview root SHALL show the light as a slab of frosted glass: its edge SHALL bend the light that is behind the card, and its top edge SHALL take the light of the curtain, which fades with the depth in the card. The optical veil SHALL have no shadow, SHALL NOT be Liquid Glass, and SHALL NOT contain a second veil.

#### Scenario: Card below the curtain

- **WHEN** a card on the Overview root is below the lower edge of the curtain
- **THEN** the top of the card shows a tint in the color of the curtain that fades down the card

#### Scenario: Card scrolls under the curtain

- **WHEN** the person scrolls a card under the curtain
- **THEN** the edge of the card shows the light behind it, moved by the bend of the edge

#### Scenario: No shadow

- **WHEN** an optical veil is shown in light appearance
- **THEN** no shadow is drawn around it

### Requirement: Text contrast on the optical veil

Text on the Overview root SHALL keep a contrast of 4.5 to 1 or more on the page under the curtain and on the optical veil, for the secondary ink, the palette tint, and the status text colors, in each mood and in light and dark appearance. The limits of the light SHALL come from a calculation with those text colors. In light appearance the color that is brighter than white SHALL be lighter than the page behind it, also when a display shows it as white.

#### Scenario: Each mood and appearance

- **WHEN** the contrast of each text color is calculated on the page and on the optical veil with the light at its limit, for the surplus, deficit, and neutral moods, in light and dark appearance
- **THEN** the lowest value is 4.5 to 1 or more

#### Scenario: Bright color against the page

- **WHEN** the luminance of the bright color of each mood is calculated with each channel held at the white of the display
- **THEN** it is higher than the luminance of the page behind the curtain

### Requirement: Light optics follow the settings of the light

The curtain on the Overview root SHALL move only while the root is on screen, the scene is active, no sheet is above it, Reduce Motion is off, and Low Power Mode is off, and it SHALL continue from the same frame after a stop. With Reduce Transparency or Increase Contrast, the Overview root SHALL show the opaque card and the calm aurora that each other screen shows with that setting.

#### Scenario: Reduce Motion

- **WHEN** Reduce Motion is on and the Overview root is shown
- **THEN** the curtain is still, and no new frame is drawn for it

#### Scenario: Sheet above the Overview root

- **WHEN** the person opens a sheet above the Overview root and then closes it
- **THEN** the curtain stays visible and still under the sheet, and it continues from the same frame when the sheet closes

#### Scenario: Reduce Transparency

- **WHEN** Reduce Transparency is on and the Overview root is shown
- **THEN** each card is the opaque card color, and the page shows the calm aurora of that setting

#### Scenario: Increase Contrast

- **WHEN** Increase Contrast is on and the Overview root is shown
- **THEN** each card is the opaque card of Increase Contrast with its plain edge

### Requirement: Light optics stay in place during a scroll

While the person scrolls the Overview root, the curtain SHALL stay in place on the screen, and the speed of the scroll SHALL NOT move it or change its form. A card SHALL change with its position under the curtain only.

#### Scenario: Scroll

- **WHEN** the person scrolls the Overview root up and down
- **THEN** the folds of the curtain do not move to a side, and they are where they are with no scroll

#### Scenario: Card under the curtain

- **WHEN** a card moves under the curtain during a scroll
- **THEN** the light in the card follows the position of the card, with no change from the speed of the scroll

### Requirement: Light optics stay on the Overview root

The light optics SHALL apply to the Overview root in a compact width only. A pushed page, each other root, a sheet, and the Overview root in a regular width SHALL keep the aurora and the veil that they have without the light optics.

#### Scenario: Push from the Overview root

- **WHEN** the person opens a detail page from the Overview root
- **THEN** the detail page shows the neutral aurora and the veil, with no curtain and no optical veil

#### Scenario: Sheet from the Overview root

- **WHEN** the person opens a sheet from the Overview root
- **THEN** a card in the sheet has the sheet surface, with no optical veil

#### Scenario: Regular width

- **WHEN** the Overview root is shown in a regular width, as on an iPad at its full size
- **THEN** it shows the aurora of the mood and the veil, with no curtain and no optical veil

#### Scenario: Another root

- **WHEN** the person opens the Transactions root
- **THEN** it shows the neutral aurora and the veil
