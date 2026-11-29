# Spec Delta

## MODIFIED Requirements

### Requirement: Tint roles and non-color cues

The palette tint SHALL mark interactive controls: the prominent action, links, selection, toggles, focus, and in-content icon buttons. It SHALL also mark the current period of a trend line, context covers, the account monogram, and the selected day of the Over time chart on a screen that shows the light. On a glass control, the tint SHALL color the background, and the symbol SHALL use the on-tint color. Toolbars and tab bars SHALL stay monochrome. Interactive text and the current period SHALL keep a non-color cue in every palette.

#### Scenario: Graphite links

- **WHEN** an inline link renders in the Graphite palette
- **THEN** it shows an underline or a chevron in addition to the tint

#### Scenario: Current period of a trend line

- **WHEN** a trend line renders in any palette
- **THEN** the current period uses the tint with a heavier stroke and an end dot, and earlier periods use the neutral color

#### Scenario: Standalone text action

- **WHEN** a standalone text action such as Save renders in any palette
- **THEN** it has a capsule shape with the neutral fill and a tint label
- **AND** under Increase Contrast it has no fill and a tint outline, so its label meets 7:1 on the surface

#### Scenario: Subscription price change

- **WHEN** the subscription charge stream shows a price change
- **THEN** the mark uses the chart ink with an arrow symbol and the new price as text, and does not use the tint

#### Scenario: Prominent action in the dark appearance

- **WHEN** the Add action renders in the dark appearance
- **THEN** its background uses the dark tint and its symbol uses the dark on-tint color with at least 4.5:1 contrast

#### Scenario: Account monogram

- **WHEN** an account row shows its monogram
- **THEN** the monogram fill uses the tint and its letters use the on-tint color

#### Scenario: Selected day of Over time

- **WHEN** the person selects a day in the Over time chart on a screen that shows the light
- **THEN** the selected column uses the tint, and the readout names the day and its amount as text
