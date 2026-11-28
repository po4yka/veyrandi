# Spec Delta

## ADDED Requirements

### Requirement: Light in a page transition

Each page SHALL have its own light. In a push or a pop, the light of a page SHALL move with that page and SHALL NOT stay fixed to the screen. The change from the mood of a root to the neutral light of a pushed page SHALL occur with the page and not as a separate animation.

#### Scenario: Push from a root

- **WHEN** the person opens a detail page from a root that shows the mood of the month
- **THEN** the mood light leaves with the root, and the neutral light enters with the detail page

#### Scenario: Interactive pop

- **WHEN** the person drags a pushed page back and then releases it before the threshold
- **THEN** each light stays attached to its page during the drag and returns with it

#### Scenario: Reduce Motion

- **WHEN** Reduce Motion is on and the person opens or closes a pushed page
- **THEN** the light of the old page cross-fades to the light of the new page with no movement, in the reduced duration

### Requirement: Aurora loop on a pushed page and under a sheet

The aurora loop SHALL run on a pushed page under the same conditions as on a root: the page is on screen, the scene is active, Reduce Motion is off, and Low Power Mode is off. While a sheet is open above a page, the light of that page SHALL stay visible and its loop SHALL stop. The loop SHALL continue from the same frame when the sheet closes.

#### Scenario: Pushed page

- **WHEN** a detail page is on screen with Reduce Motion off and Low Power Mode off
- **THEN** its neutral aurora moves in the loop

#### Scenario: Sheet above a page

- **WHEN** the person opens a sheet above a page that shows the light
- **THEN** the aurora of the page stays visible and does not move while the sheet is open

#### Scenario: Sheet closes

- **WHEN** the sheet closes
- **THEN** the loop continues from the frame at which it stopped, with no jump

#### Scenario: Reduce Motion or Low Power Mode

- **WHEN** Reduce Motion or Low Power Mode is on and a pushed page is shown
- **THEN** the aurora is still, and no new frame is drawn for it
