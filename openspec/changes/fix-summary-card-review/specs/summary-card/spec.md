## ADDED Requirements

### Requirement: Pinned precision for card amounts

The hero, summary amounts, and accessibility text SHALL use the reporting currency's pinned fractional precision. Operating-system currency defaults SHALL NOT remove valid fractional digits or turn a nonzero amount into zero. Hidden amounts SHALL keep the existing four-dot form.

#### Scenario: System and catalog precision differ

- **WHEN** the card shows MGA with the pinned precision of two fractional digits
- **THEN** 123.45 keeps both fractional digits in the hero, summary, and accessibility text
- **AND** a Difference of +0.01 or -0.01 keeps its sign and fractional value in English and Russian

#### Scenario: Other precisions and hidden amounts

- **WHEN** a card shows JPY, EUR, or KWD
- **THEN** values use zero, two, or three fractional digits respectively
- **AND** hiding any of these currencies shows four dots and no digits or sign

### Requirement: Same-name chip replacement motion

A change of the chip entity, kind, glyph, or color SHALL crossfade the whole summary text when the owner animates the change, even when the name stays the same. An amount-only update SHALL keep the text identity. Without an owner animation, or with Reduce Motion, the new content SHALL appear at once.

#### Scenario: Same name with another category

- **WHEN** the owner animates replacement of Uncategorized with a category named Uncategorized and another glyph
- **THEN** the whole summary text crossfades to the new chip

#### Scenario: Same entity with a changed style

- **WHEN** the owner animates a glyph or color change of the shown category
- **THEN** the whole summary text crossfades

#### Scenario: Amount-only update

- **WHEN** the owner animates new amounts with the same chip, sentence forms, state, currency, and sign
- **THEN** the unchanged words keep their position and the text is not replaced as a whole
