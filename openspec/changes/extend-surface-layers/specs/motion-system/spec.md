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
