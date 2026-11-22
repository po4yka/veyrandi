# Spec Delta

## MODIFIED Requirements

### Requirement: Tint and glass

The app tint SHALL be the tint of the default palette in the color token source (`docs/design/color-tokens.json`, change rebuild-color-system), with its light, dark, and increased-contrast values. Only controls and selection SHALL use the tint. Liquid Glass SHALL appear on system navigation, on controls, and on floating elements, and SHALL NOT be a content surface. The shell SHALL NOT use a gradient other than the aurora behind a root, which the surface-layers capability defines. It SHALL NOT add a haptic or custom motion to tabs, Add, or menus. System materials and the tinted Add button SHALL follow Reduce Transparency, Increase Contrast, and Differentiate Without Color.

#### Scenario: Light tint

- **WHEN** the tint is read for the light appearance
- **THEN** it equals the light tint of the default palette in the color token source

#### Scenario: Dark tint

- **WHEN** the tint is read for the dark appearance
- **THEN** it equals the dark tint of the default palette in the color token source

#### Scenario: Ink on the tint

- **WHEN** the shell draws text or a glyph on a tint fill, such as the avatar monogram
- **THEN** it uses the on-tint color of the default palette in the color token source for the current appearance
- **AND** the contrast of the ink on the tint is at least 4.5 to 1 in both appearances, and at least 7 to 1 with Increase Contrast

#### Scenario: Native feedback only

- **WHEN** the user changes a tab, activates Add, or opens a menu
- **THEN** only the system feedback and the system motion occur

#### Scenario: System accessibility settings

- **WHEN** Reduce Transparency or Increase Contrast is on
- **THEN** the bars, the menus, and the Add button stay legible

#### Scenario: Aurora behind a root

- **WHEN** a root screen is shown
- **THEN** the aurora is the only gradient that the shell draws, behind the page
