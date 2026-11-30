## MODIFIED Requirements

### Requirement: Difference card motion

The card SHALL add one animation of its own to a change: the chip cast of the Chip replacement motion requirement. The card SHALL NOT add another animation of its own to a value change: values that the owner supplies without an animation SHALL change at once, which covers the first view, a tab return, a space change, and the change from loading to values. A space change replaces the whole content of the root, so the card of the new space is a first view: its values and its chip SHALL show at once, and no cast SHALL play. When the owner animates a change of the Difference with the same sign and currency, only the changed digits SHALL roll, and the words SHALL NOT move. A change of the sign, the currency, or the state SHALL crossfade the whole figure and the whole text. A replaced chip SHALL change as the Chip replacement motion requirement states. Hiding amounts SHALL replace the values at once; showing them SHALL fade them in over about 0.2 s with no digit roll; a hide SHALL stop a running show. With Reduce Motion on, every change SHALL show the final value at once.

#### Scenario: First view

- **WHEN** the card first shows loaded values
- **THEN** no digit roll or transition plays

#### Scenario: Value update

- **WHEN** the owner animates a change of the Difference from +2031.78 to +2081.78 EUR
- **THEN** only the changed digits roll and the words of the text do not move

#### Scenario: Hide and show

- **WHEN** a person hides amounts and then shows them
- **THEN** the values disappear at once, and on show they fade in over about 0.2 s without a digit roll

#### Scenario: Space change

- **WHEN** a person changes the space and the card of the new space names another category
- **THEN** the new values and the new chip show at once, and no cast plays

### Requirement: Chip replacement motion

A change of the chip entity, kind, glyph, or color while the sentence stays on screen in the same state and form SHALL play the chip cast, even when the name stays the same and even when the owner supplies the change without an animation: in 0.45 s on the settle curve the bead turns to the new color, and the name and the text after it change behind one front. No cast SHALL play on first view or when the state or the form changes. A space change is a first view, because it replaces the whole content of the root. An amount-only update SHALL keep the text identity. With Reduce Motion, the new content SHALL appear at once.

#### Scenario: Another category

- **WHEN** the period changes and the largest category changes from Housing to Groceries while the sentence stays in the Values state
- **THEN** the bead turns from the Housing color to the Groceries color, and the name and the amount after it change behind one front in 0.45 s

#### Scenario: Same name with another category

- **WHEN** Uncategorized is replaced with a category named Uncategorized and another glyph
- **THEN** the cast plays and the bead shows the new glyph

#### Scenario: Same entity with a changed style

- **WHEN** the glyph or the color of the shown category changes
- **THEN** the cast plays

#### Scenario: Amount-only update

- **WHEN** the owner animates new amounts with the same chip, sentence forms, state, currency, and sign
- **THEN** the unchanged words keep their position and the text is not replaced as a whole

#### Scenario: First view and state change

- **WHEN** the sentence first shows, or its state changes from Values to Incomplete
- **THEN** no cast plays

#### Scenario: Middle of the cast

- **WHEN** the cast from Housing to Groceries is at half of its time
- **THEN** the bead is in its turn, the text behind the front is the new text, and the text before the front is the old text

#### Scenario: Reduce Motion

- **WHEN** Reduce Motion is on and the chip changes
- **THEN** the new chip shows at once

### Requirement: Chip forms for accessibility settings

With Increase Contrast or Reduce Transparency, each chip SHALL show no trail of light and no rim on the bead. The bead SHALL be a flat disc of the chip color of that mode, and the capsule SHALL be a closed opaque fill. The chip color SHALL be the category color for a category chip and the color of the Uncategorized category for a chip of the Uncategorized category, an account, or a trip. With Increase Contrast the capsule SHALL also have a line of 1 pt in the chip color. The name SHALL keep the label color. The chip SHALL keep its form with Differentiate Without Color, because the name is next to the mark.

#### Scenario: Increase Contrast

- **WHEN** Increase Contrast is on and a sentence names Housing
- **THEN** the chip shows a flat disc in a closed opaque capsule with a line of 1 pt in the Housing color

#### Scenario: Reduce Transparency

- **WHEN** Reduce Transparency is on and a sentence names Housing
- **THEN** the chip shows a flat disc in a closed opaque capsule with no line and no trail of light

#### Scenario: Reduce Transparency with an account chip

- **WHEN** Reduce Transparency is on and a sentence names the account Main card
- **THEN** the chip shows a neutral disc in a closed opaque capsule, and the capsule has no translucent fill
