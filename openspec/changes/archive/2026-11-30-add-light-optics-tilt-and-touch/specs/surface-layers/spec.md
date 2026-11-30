# Spec Delta

## ADDED Requirements

### Requirement: Tilt response of the light optics

While the light of the Overview root moves, a tilt of the device SHALL shift the page light by a small distance, SHALL lean the sheen of each card rim to the side of the tilt, and SHALL move one wide band of the color of the curtain across the front of each card. With no tilt a card SHALL have no band. The way the person holds the device SHALL become the neutral position in some seconds.

#### Scenario: Tilt to a side

- **WHEN** the person tilts the device to a side while the Overview root is shown with the light optics
- **THEN** the page light shifts by 16 points at most, and a band of light moves across each card

#### Scenario: Device held still

- **WHEN** the person holds the device still at an angle for some seconds
- **THEN** the light returns to its place, and the cards show no band

### Requirement: Touch response of the light optics

A press on a card of the Overview root with the light optics SHALL send one ring of light from the point of the press through the page light and the cards, which fades in about two seconds. The ring SHALL start when the finger has stayed on the card for about a tenth of a second with no move. A scroll that starts on a card SHALL NOT send a ring, and the press SHALL keep the action of the card. The response SHALL add no haptic.

#### Scenario: Press on a card

- **WHEN** the person presses a card of the Overview root
- **THEN** a ring of light goes out from the point of the press while the finger is down, and the action of the card runs when the finger lifts, as before

#### Scenario: Scroll from a card

- **WHEN** the person puts a finger on a card and moves it at once to scroll
- **THEN** no ring goes out, and the page scrolls as before

### Requirement: Responses stop with the light

The tilt response and the touch response SHALL run only while the curtain moves: the Overview root is on screen in a compact width, the scene is active, no sheet is above it, and Reduce Motion, Low Power Mode, Reduce Transparency, and Increase Contrast are off. The device motion sensor SHALL be read only in that state.

#### Scenario: Reduce Motion

- **WHEN** Reduce Motion is on and the person tilts the device or taps a card
- **THEN** the light does not change, and the motion sensor is not read

#### Scenario: Another screen

- **WHEN** the person opens another root or a pushed page
- **THEN** the motion sensor is not read

### Requirement: Motion values of the light optics stay in memory

The values of the device motion sensor SHALL be used only to draw the light. They SHALL NOT be stored, logged, or sent, and the read SHALL need no permission. The privacy manifest and the usage descriptions SHALL NOT gain an entry for it.

#### Scenario: Privacy declarations

- **WHEN** the change is complete
- **THEN** the privacy manifest and the usage descriptions are the same as before the change

#### Scenario: No record of the motion

- **WHEN** the source of the change is reviewed
- **THEN** no call writes a motion value to storage, a log, or the network
