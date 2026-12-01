# Spec Delta

## ADDED Requirements

### Requirement: Page light stops in a hot device

The loop of the page light SHALL stop on each screen while the thermal state of the device is serious or critical. The light SHALL stay visible and still in that state, and it SHALL continue from the same frame when the thermal state goes below serious.

#### Scenario: Serious thermal state

- **WHEN** the thermal state of the device becomes serious while a screen with the page light is shown
- **THEN** the light stays visible and still, and no new frame is drawn for it

#### Scenario: Device cools

- **WHEN** the thermal state goes from serious to fair while the screen is shown
- **THEN** the light moves again from the frame at which it stopped

## MODIFIED Requirements

### Requirement: Responses stop with the light

The tilt response and the touch response SHALL run only while the curtain moves: the Overview root is on screen in a compact width, the scene is active, no sheet is above it, the thermal state is below serious, and Reduce Motion, Low Power Mode, Reduce Transparency, and Increase Contrast are off. The device motion sensor SHALL be read only in that state.

#### Scenario: Reduce Motion

- **WHEN** Reduce Motion is on and the person tilts the device or taps a card
- **THEN** the light does not change, and the motion sensor is not read

#### Scenario: Another screen

- **WHEN** the person opens another root or a pushed page
- **THEN** the motion sensor is not read

#### Scenario: Serious thermal state

- **WHEN** the thermal state of the device is serious and the person tilts the device or holds a finger on a card
- **THEN** the light does not change, and the motion sensor is not read

### Requirement: Light optics follow the settings of the light

The curtain on the Overview root SHALL move only while the root is on screen, the scene is active, no sheet is above it, Reduce Motion is off, Low Power Mode is off, and the thermal state is below serious, and it SHALL continue from the same frame after a stop. With Reduce Transparency or Increase Contrast, the Overview root SHALL show the opaque card and the calm aurora that each other screen shows with that setting.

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

#### Scenario: Serious thermal state

- **WHEN** the thermal state of the device is serious and the Overview root is shown
- **THEN** the curtain and the light in each card are still, and they move again when the thermal state goes below serious
