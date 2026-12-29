---
paths:
  - tools/color_tokens.py
  - docs/design/color-tokens.json
  - Sources/VeyrandiPresentation/Resources/Colors.xcassets
  - Sources/VeyrandiUI/DesignSystem/OverviewColors.swift
  - Sources/VeyrandiUI/DesignSystem/ShellTint.swift
  - Sources/VeyrandiUI/Preferences/NativeAppearance.swift
  - Sources/VeyrandiUI/Privacy/PrivacyWindowCoordinator.swift
---
# color-system Specification

## Purpose
Define the Veyrandi color system: the color layers and their roles, the palette family, the appearance and Increase Contrast values, the contrast floors, the category separation, and the single token source that the native color sets are generated from.

## Requirements

### Requirement: Layered color roles

The color system SHALL assign each color token to one of four layers: system surfaces and labels, palette roles, status colors, or category identity colors. Surfaces SHALL use the Apple semantic color values. A palette change SHALL change only the palette layer, and no surface SHALL change with the palette.

#### Scenario: Change the palette

- **WHEN** a person changes the palette from Slate to Stone in Settings > Appearance
- **THEN** the tint, on-tint, mark, solid, ink, neutral, track, and cover tokens change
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

#### Scenario: Active manual-rate provenance caption

- **WHEN** a user saves a manual rate and reopens Settings with that rate active
- **THEN** the Manual provenance text has at least 4.5:1 contrast against its actual normal-appearance row surface
- **AND** the exact rate, reporting currency, original account amount, and native editing route remain intact

#### Scenario: Active manual-rate date caption

- **WHEN** Settings shows the dated fact for an active saved manual rate
- **THEN** the complete displayed date has at least 4.5:1 contrast against its actual normal-appearance row surface
- **AND** the date remains the same persisted fact exposed by the row's accessible description

### Requirement: Category identity separation

Each category SHALL have one identity color per appearance and contrast mode, taken only from the validated set. A category color SHALL differ from each status color by at least 0.07 and from each chromatic palette tint and mark by at least 0.04 in OKLab. Under normal vision and simulated protanopia, deuteranopia, and tritanopia, any two category colors, Uncategorized included, SHALL differ by at least 0.035. Category text SHALL use the label color.

#### Scenario: Categories that are too similar

- **WHEN** a category color edit reduces the simulated deuteranopia distance of a pair below 0.035
- **THEN** the token gate fails and names both categories and the measured distance

#### Scenario: Category chip text

- **WHEN** a summary chip shows a category
- **THEN** the bead uses the category color, the glyph on it uses the on-identity color, and the chip text uses the label color

### Requirement: Single token source

Every color token value SHALL come from one token source. The native color sets that the generator writes SHALL match it. A check SHALL report each file and token that differs, and fail. Merchant brand colors, shadows, and system-material emulation are not color tokens.

#### Scenario: Hand-edited copy

- **WHEN** a generated color set differs from the token source
- **THEN** the token check fails and names the color set and the token

#### Scenario: Regenerate after a source edit

- **WHEN** a palette tint value changes in the token source and the generator writes every target
- **THEN** the native color sets show the new value and the check passes

### Requirement: Tint roles and non-color cues

The palette tint SHALL mark interactive controls: the prominent action, links, selection, focus, and in-content icon buttons. It SHALL also mark the account monogram. The palette mark SHALL show the one lit part of a thread mark or a chart: the current period of a trend line and the selected day of the Over time chart. The palette solid SHALL fill a switch that is on, a swipe action that does not delete, the Add control, and a prominent button of the Mac app, where the system draws white, and white SHALL have at least 4.5:1 on it. The iPad sidebar in the dark appearance SHALL also use a solid as its tint, because the system draws a white label on the selected row: the Slate palette uses the Graphite solid there, so the sidebar stays neutral. A swipe action that deletes SHALL use the system red. On a glass control, the tint SHALL color the background, and the symbol SHALL use the on-tint color. Toolbars and tab bars SHALL stay monochrome. Interactive text and the current period SHALL keep a non-color cue in every palette.

#### Scenario: Graphite links

- **WHEN** an inline link renders in the Graphite palette
- **THEN** it shows an underline or a chevron in addition to the tint

#### Scenario: Current period of a trend line

- **WHEN** a trend line renders in any palette
- **THEN** the current period uses the mark with a heavier stroke and an end dot, and earlier periods use the neutral color

#### Scenario: Standalone text action

- **WHEN** a standalone text action such as Save renders in any palette
- **THEN** it has a capsule shape with the neutral fill and a tint label
- **AND** under Increase Contrast it has no fill and a tint outline, so its label meets 7:1 on the surface

#### Scenario: Subscription price change

- **WHEN** the subscription charge stream shows a price change
- **THEN** the mark uses the chart ink with an arrow symbol and the new price as text, and does not use the tint

#### Scenario: Switch in the dark appearance

- **WHEN** a switch that is on renders in the dark appearance
- **THEN** its track uses the solid and its white knob has at least 4.5:1 contrast on the track

#### Scenario: Selected row of the dark sidebar

- **WHEN** a person selects a destination in the iPad sidebar in the dark appearance
- **THEN** the white label of the row has at least 4.5:1 contrast on its fill
- **AND** the tab bar at the top and the controls of the page keep the tint

#### Scenario: Label of a prominent action

- **WHEN** a prominent action in the tint renders its label
- **THEN** the label uses the on-tint color, and the secondary label color while the action is disabled

#### Scenario: Prominent action in the dark appearance

- **WHEN** the Add action renders in the dark appearance
- **THEN** its background uses the dark tint and its symbol uses the dark on-tint color with at least 4.5:1 contrast

#### Scenario: Account monogram

- **WHEN** an account row shows its monogram
- **THEN** the monogram fill uses the tint and its letters use the on-tint color

#### Scenario: Selected day of Over time

- **WHEN** the person selects a day in the Over time chart on a screen that shows the light
- **THEN** the selected column uses the mark, and the readout names the day and its amount as text

### Requirement: Native Settings privacy caption contrast

The authentication explanation and Hide amounts footer in native Settings SHALL use the existing secondary-label role and meet the regular-text contrast floor on their actual surfaces. Their copy, Form layout, privacy actions and authentication authority SHALL remain unchanged.

#### Scenario: Meaningful captions in normal light appearance

- **WHEN** a user opens native Settings after first-account setup in normal light appearance
- **THEN** both complete captions remain visible and readable
- **AND** each actual native caption screenshot has at least 4.5:1 core-glyph contrast measured by the existing native pixel helper

#### Scenario: Caption fails the existing floor

- **WHEN** either meaningful caption is below 4.5:1
- **THEN** its native regression test fails and retains the actual crop, screen, frame, hierarchy and ratio
- **AND** no skipped assertion, filtered issue, altered floor or accepted baseline can make that result pass

### Requirement: Native Settings delivery explanations remain readable

The reporting-currency and daily-logging footer explanations SHALL use the existing secondary-label role and meet the regular-text contrast floor on their native surfaces. Copy, Form layout, retained preferences and permission authority SHALL remain unchanged.

#### Scenario: Complete native explanations in normal light appearance

- **WHEN** a person opens Settings after first-account setup and scrolls to either explanation
- **THEN** its complete exact text fits the native viewport
- **AND** the actual caption pixels have at least 4.5:1 core-glyph contrast under the existing pixel algorithm

#### Scenario: A caption remains too faint

- **WHEN** either actual explanation fails the floor
- **THEN** its native test fails and retains its original screen, crop, geometry and measured ratio
- **AND** no changed threshold, skipped assertion or accepted baseline can report success

### Requirement: Chip light contrast

The token source SHALL store the peak alpha values of the chip light: the trail and the flat fill. The lit color of a category SHALL be its dark appearance value. The token gate SHALL fail when the label color on the lit color at these peak values, on a surface of the mode, is below the text floor of that mode, or when the dark value of a category is not lighter than its light value.

#### Scenario: A chip light that is too strong

- **WHEN** an edit raises the dark trail value so that the white label on the Groceries light has less than 4.5:1 on a dark surface
- **THEN** the token gate fails and names the category, the surface, and the measured contrast

#### Scenario: A palette without a lighter dark value

- **WHEN** an edit makes the dark value of a category darker than its light value
- **THEN** the token gate fails and names the category

### Requirement: Stable native window appearance authority

The native application and privacy windows SHALL apply the accepted appearance mode through their own stable window authority. System SHALL follow the real OS interface style; explicit Light and Dark SHALL override it. A mode change SHALL preserve the current page and open native Settings state.

#### Scenario: Foreground System changes

- **WHEN** the accepted app remains foreground in System mode and the OS changes Light, Dark and Light
- **THEN** its actual opaque native account canvas follows each requested appearance with unchanged pixel barriers
- **AND** the accepted page and System setting preference remain present

#### Scenario: Return from a selected mode

- **WHEN** a person opens Settings from Capital, selects Dark and then returns to System
- **THEN** Settings stays open, real subsequent OS changes reach its native canvas, and closing it returns to Capital
- **AND** palette and accepted financial data remain unchanged

#### Scenario: Separate privacy window

- **WHEN** the lock or privacy window covers the scene
- **THEN** it retains the accepted appearance and existing opacity, visibility, accessibility and disclosure rules
- **AND** System follows the OS without retaining an earlier resolved source-window style
