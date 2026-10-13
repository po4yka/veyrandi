## ADDED Requirements

### Requirement: Mockups review Liquid Glass states and fidelity

HTML mockups that draw Liquid Glass SHALL let a reviewer select the iOS 27 glass
setting and the Reduce Transparency and Increase Contrast settings from the shared
review state. The root screens SHALL offer optional glass fidelity effects that
degrade to the regular glass. The repository SHALL provide a tool that produces
native glass screenshots for comparison.

#### Scenario: Select a glass state

- **WHEN** a reviewer sets `glass` to `clear`, `tinted`, `reduced`, or `contrast` in the index or an address
- **THEN** every mockup that draws glass changes only its glass tokens to that state
- **AND** `reduced` draws opaque glass with no blur
- **AND** an invalid value keeps `regular`

#### Scenario: Press a glass control

- **WHEN** a reviewer presses a glass control with full motion
- **THEN** the control scales down slightly and brightens, then returns
- **AND** with Reduce Motion it only brightens

#### Scenario: Turn on glass fidelity effects

- **WHEN** a reviewer opens the root screens with `glassfx=on` in a Chromium browser
- **THEN** the tab bar and toolbar glass refract their edges through a displacement filter
- **AND** the rim highlight follows the pointer unless Reduce Motion is on
- **AND** a button menu morphs from its button and back when motion is full, and a row context menu keeps its scale motion

#### Scenario: Effects in another browser

- **WHEN** the browser cannot apply an SVG filter in `backdrop-filter`
- **THEN** the glass keeps the regular blur and no element loses its glass

#### Scenario: Make native glass references

- **WHEN** a contributor runs `tools/native-chrome-probe.sh`
- **THEN** a throwaway Simulator produces light, dark, and Increase Contrast screenshots of native glass chrome in `.local-output/`
- **AND** the Simulator and the build folder are deleted when the script ends
