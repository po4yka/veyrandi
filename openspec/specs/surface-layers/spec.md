# surface-layers Specification

## Purpose
This capability defines the three surface layers of a screen: the light behind the page, the translucent veil for content, and Liquid Glass for controls and floating elements. It states where each layer appears, the contrast that text keeps on it, and its behavior with the system accessibility settings.

## Requirements

### Requirement: Veil content surface

On a root screen, a content card and a list section SHALL use the veil: a translucent surface through which the aurora behind the page is visible. A veil SHALL have no shadow. A veil SHALL NOT contain a second veil.

#### Scenario: Aurora shows through a card

- **WHEN** an Overview card is above the aurora in light or dark appearance
- **THEN** the color of the aurora behind the card changes the color of the card surface

#### Scenario: Root list section

- **WHEN** the Transactions, Planning, Capital, or Analytics root shows a list section
- **THEN** the section surface is the veil and not an opaque system row background

#### Scenario: No shadow

- **WHEN** a veil is shown in light appearance
- **THEN** no shadow is drawn around it

### Requirement: Text contrast on the veil

Text on a veil SHALL keep a contrast of 4.5 to 1 or more against the veil over each mix of the aurora colors at their full limits, in light and dark appearance. This floor SHALL apply to the secondary ink, the palette tint, and the status text colors.

#### Scenario: Each mood and appearance

- **WHEN** the contrast of each of these text colors is calculated on the veil over each mix of the surplus, deficit, and neutral moods, in light and dark appearance
- **THEN** the lowest value is 4.5 to 1 or more

#### Scenario: A value below the floor

- **WHEN** a veil opacity, an aurora limit, or a text color is changed so that one pair is below 4.5 to 1
- **THEN** the contrast check fails and names the pair

### Requirement: Opaque veil with accessibility settings

With Reduce Transparency or Increase Contrast, a veil SHALL be the opaque card color, so that the aurora does not show through it.

#### Scenario: Reduce Transparency

- **WHEN** Reduce Transparency is on and a card is above the aurora
- **THEN** the card surface is the opaque card color in each place

#### Scenario: Increase Contrast

- **WHEN** Increase Contrast is on and a card is above the aurora
- **THEN** the card surface is the opaque card color of Increase Contrast, with its plain edge

### Requirement: Liquid Glass on floating elements

An element that floats above content SHALL use Liquid Glass and SHALL NOT use a system material fill. In this stage the elements are the record undo banner, the budget undo banner, and the floating card of the Places report. Their text, actions, identifiers, and timing SHALL NOT change.

#### Scenario: Undo banner

- **WHEN** a record or a budget change shows its undo banner
- **THEN** the banner surface is Liquid Glass
- **AND** the message, the Undo action, the Close action, and the announcement are the same as before

#### Scenario: Places card

- **WHEN** the Places report shows the card of a selected place above the map
- **THEN** the card surface is Liquid Glass

#### Scenario: Reduce Transparency on glass

- **WHEN** Reduce Transparency is on and a floating element is shown
- **THEN** the element follows the system form of Liquid Glass and its text stays legible

### Requirement: Glass is not a content surface

A card, a list row, a chart, and an amount SHALL NOT use Liquid Glass. View code outside the design system SHALL NOT apply a glass effect or a system material fill to a surface. System bars and the system glass button styles are not part of this rule.

#### Scenario: Source check

- **WHEN** the lint check runs on view code that applies a glass effect or a system material fill outside the design system
- **THEN** the check reports the file and the line, and fails

#### Scenario: Design system source

- **WHEN** the lint check runs on the current view code after this change
- **THEN** it reports no surface finding
