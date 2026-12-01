# Spec Delta

## ADDED Requirements

### Requirement: Tilt band of the Overview hero threads

While the light of the Overview root moves, a tilt of the device to a side SHALL move one highlight band across the thread bundle of the Overview hero. The band SHALL change a thread by 25 % at most. With no tilt, with Reduce Motion, or with Increase Contrast the hero SHALL have no band.

#### Scenario: Tilt to a side

- **WHEN** the person tilts the device to a side while the Overview root is shown with the light optics
- **THEN** one band of light moves across the threads of the hero to the side of the tilt

#### Scenario: No tilt

- **WHEN** the device has no tilt from its neutral position
- **THEN** the threads of the hero have no band

### Requirement: Switch for the tilt and touch effects

Settings SHALL have one switch, Tilt and touch effects, in the Appearance group below the Haptics switch. It SHALL be on by default, and it SHALL keep its value for the device after a restart of the app. While the switch is off, the tilt response, the touch response, and the read of the device motion sensor SHALL stop, and the light SHALL continue to move.

#### Scenario: First launch

- **WHEN** the person opens the Appearance page of Settings for the first time
- **THEN** the Tilt and touch effects switch is below the Haptics switch, and it is on

#### Scenario: Switch off

- **WHEN** the person turns the switch off and goes back to the Overview root
- **THEN** a tilt of the device and a hold on a card do not change the light, the motion sensor is not read, and the curtain continues to move

#### Scenario: Switch on again

- **WHEN** the person turns the switch on again and goes back to the Overview root
- **THEN** a tilt of the device moves the light, and a hold on a card sends a ring

#### Scenario: Restart

- **WHEN** the person turns the switch off and starts the app again
- **THEN** the switch is off

## MODIFIED Requirements

### Requirement: Tilt response of the light optics

While the light of the Overview root moves, a tilt of the device SHALL shift the page light by a small distance, SHALL lean the sheen of each card rim to the side of the tilt, and SHALL move one wide band of the color of the curtain across the front of each card. With no tilt a card SHALL have no band. The way the person holds the device SHALL become the neutral position in some seconds. The directions of a tilt SHALL be those of the interface in each orientation of it.

#### Scenario: Tilt to a side

- **WHEN** the person tilts the device to a side while the Overview root is shown with the light optics
- **THEN** the page light shifts by 16 points at most, and a band of light moves across each card

#### Scenario: Device held still

- **WHEN** the person holds the device still at an angle for some seconds
- **THEN** the light returns to its place, and the cards show no band

#### Scenario: Landscape orientation

- **WHEN** the interface is in a landscape orientation with the light optics, and the person tilts the device to the right side of the screen
- **THEN** the page light and the band of each card move as they do for a tilt to the right side in the portrait orientation

### Requirement: Responses stop with the light

The tilt response and the touch response SHALL run only while the curtain moves and the Tilt and touch effects switch is on. The curtain moves while the Overview root is on screen in a compact width, the scene is active, no sheet is above it, the thermal state is below serious, and Reduce Motion, Low Power Mode, Reduce Transparency, and Increase Contrast are off. The device motion sensor SHALL be read only in that state.

#### Scenario: Reduce Motion

- **WHEN** Reduce Motion is on and the person tilts the device or taps a card
- **THEN** the light does not change, and the motion sensor is not read

#### Scenario: Another screen

- **WHEN** the person opens another root or a pushed page
- **THEN** the motion sensor is not read

#### Scenario: Serious thermal state

- **WHEN** the thermal state of the device is serious and the person tilts the device or holds a finger on a card
- **THEN** the light does not change, and the motion sensor is not read

#### Scenario: Switch off

- **WHEN** the Tilt and touch effects switch is off and the person tilts the device or holds a finger on a card
- **THEN** the light does not change, and the motion sensor is not read
