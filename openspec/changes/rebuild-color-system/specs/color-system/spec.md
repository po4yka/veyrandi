## Purpose

Define the Veyrandi color system: the color layers and their roles, the palette family, the appearance and Increase Contrast values, the contrast floors, the category separation, and the single token source that the design artifacts and native color assets are generated from.

## ADDED Requirements

### Requirement: Layered color roles

The color system SHALL assign each color token to one of four layers: system surfaces and labels, palette roles, status colors, or category identity colors. Surfaces and labels SHALL use the Apple semantic color values. A palette change SHALL change only the palette layer.

#### Scenario: Change the palette

- **WHEN** a reviewer changes the palette from Slate to Stone in a mockup
- **THEN** the tint, on-tint, ink, neutral, track, and cover tokens change
- **AND** the surface, label, status, and category tokens keep their values

#### Scenario: Status meaning across palettes

- **WHEN** an over-budget row renders in any palette
- **THEN** it uses the negative status color with its symbol and the word Over

### Requirement: Palette family

The system SHALL offer four palettes built from one recipe: Slate, Sage, Stone, and Graphite. Slate SHALL be the default. Each palette SHALL define its roles for light, dark, Increase Contrast light, and Increase Contrast dark. The `pal` review key SHALL accept only these ids, and an unknown value SHALL select Slate.

#### Scenario: Unknown palette id

- **WHEN** a mockup opens with `pal=harbor`
- **THEN** it renders the Slate palette and writes `pal=slate` to the address

#### Scenario: Settings palette list

- **WHEN** a reviewer opens Settings > Appearance in the root mockup
- **THEN** it lists Slate, Sage, Stone, and Graphite with Slate marked as the default

### Requirement: Contrast floors

Every text token SHALL have at least 4.5:1 contrast on each surface it can appear on, and large text SHALL have at least 3:1. Graphic tokens SHALL have at least 3:1. In Increase Contrast, text SHALL have at least 7:1 and graphics at least 4.5:1. These floors SHALL be checked for every palette, appearance, and lead.

#### Scenario: Token below a floor

- **WHEN** a palette tint is edited to 4.2:1 on the dark grouped background
- **THEN** the token gate fails and names the token, the context, and the measured ratio

#### Scenario: Increase Contrast values

- **WHEN** a mockup renders with `prefers-contrast: more`
- **THEN** every custom token uses its Increase Contrast value and the 7:1 text floor holds

### Requirement: Category identity separation

Each category SHALL have one identity color per appearance and contrast mode, taken only from the validated set. Category colors SHALL stay at least 20 degrees of hue from status colors and chromatic palette tints, unless chroma and lightness differ enough. Under simulated protanopia, deuteranopia, and tritanopia, any two category colors SHALL differ by at least 0.05 in OKLab. Category text SHALL use the label color.

#### Scenario: Categories that are too similar

- **WHEN** a category color edit reduces the simulated deuteranopia distance of a pair below 0.05
- **THEN** token generation fails and names both categories and the measured distance

#### Scenario: Category chip text

- **WHEN** a summary chip shows a category
- **THEN** the glyph uses the category color and the chip text uses the label color

### Requirement: Single token source

All color values SHALL come from one token source. The design index, every mockup, and the native shell tint colors SHALL match it. A check SHALL report each file and token that differs, and fail. Mockups SHALL stay self-contained and SHALL NOT fetch the source at runtime.

#### Scenario: Hand-edited copy

- **WHEN** a mockup token block differs from the token source
- **THEN** the token check fails and names the mockup and the token

#### Scenario: Regenerate after a source edit

- **WHEN** a palette hue changes in the token source and the generator runs in write mode
- **THEN** every mockup, the design index, and the native colorsets show the new values and the check passes

### Requirement: Tint roles and affordance

The palette tint SHALL mark only the one prominent action, links, selection, toggles, focus, the current period of a trend line, and context covers. On a glass control, the tint SHALL color the background and not the symbol. Toolbars and tab bars SHALL stay monochrome. Interactive text SHALL keep a non-color cue in every palette.

#### Scenario: Graphite links

- **WHEN** an inline link renders in the Graphite palette
- **THEN** it shows an underline or a chevron in addition to the tint

#### Scenario: Prominent glass action

- **WHEN** the Add action renders on glass
- **THEN** its background uses the tint and its symbol uses the on-tint color
