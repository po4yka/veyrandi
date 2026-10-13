## ADDED Requirements

### Requirement: Mockup device chrome follows one measured profile

HTML mockups that draw the iPhone 18 Pro Max SHALL use one device profile and the
iOS 27 chrome values that the visual system reference records with their sources.
A value that no source fixes SHALL be marked as an estimate and SHALL be the same
in every artifact.

#### Scenario: Live Activity island matches the device frame

- **WHEN** a reviewer opens a Live Activity board in the widget or card catalog
- **THEN** the compact island sensor gap has the width and height of the device-frame island
- **AND** the notes name the size as an estimate

#### Scenario: Device frame shows the hardware controls

- **WHEN** a mockup renders the iPhone frame
- **THEN** the frame shows the Action button, both volume buttons, the side button, and the Camera Control

#### Scenario: Status bar matches iOS 27

- **WHEN** a mockup renders the iPhone status bar
- **THEN** the time and the signal, Wi-Fi, and battery glyphs use the measured iOS 27 positions and sizes

#### Scenario: Scroll edge matches iOS 27

- **WHEN** content scrolls under the toolbar
- **THEN** the edge band ends at the toolbar bottom with a hairline and no fade

#### Scenario: Glass and tab selection match iOS 27

- **WHEN** a mockup renders glass controls in light or dark appearance
- **THEN** the glass has a defined rim and a small shadow
- **AND** in dark appearance the selected tab lens is darker than the tab bar

#### Scenario: Menu and sheet match native geometry

- **WHEN** a reviewer opens the More menu or a medium sheet
- **THEN** a button menu starts at the top of its button with 42 pt rows and leading symbols
- **AND** a row context menu opens below or above its row and does not cover it
- **AND** the medium sheet uses an 8 pt inset with 38 pt top and 54 pt bottom corners over a 20 % backdrop
