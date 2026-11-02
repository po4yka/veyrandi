## ADDED Requirements

### Requirement: Mockup states the route promise once per surface

The root HTML mockup SHALL state that Veyrandi does not switch routes or providers by itself at most once on each surface. The AI analysis page of Settings MUST keep the long sentence as the foot of the route group. The Review request sheet MUST NOT carry a standalone route sentence. A cloud failure banner on the Ask AI page SHALL carry the short sentence only when it offers a retry or a route action, and the page MUST show the sentence at most once.

#### Scenario: Settings and the review sheet

- **WHEN** the AI analysis page of Settings opens
- **THEN** the long route sentence appears once, as the foot of the route group
- **WHEN** a question on any cloud route opens the Review request sheet
- **THEN** neither route sentence appears on the sheet
- **AND** the Choose another route cell stays on the sheet

#### Scenario: Cloud failure banners

- **WHEN** a cloud run fails with a rate limit, used-up credit, a timeout, or an offline error
- **THEN** the banner carries "Veyrandi did not switch routes." once, and the page shows it once
- **WHEN** a cloud route is not ready
- **THEN** the banner carries the short sentence once
- **WHEN** a cloud run fails because the key is rejected
- **THEN** the banner offers Replace the key and carries no route sentence

#### Scenario: Second attempt, canceled run, and Russian

- **WHEN** a second attempt fails after a first failure
- **THEN** the prior-attempt line carries no route sentence and the page shows the short sentence once
- **WHEN** a run is canceled
- **THEN** the page carries no route sentence
- **WHEN** the interface language is Russian
- **THEN** the same surfaces keep the same counts with the Russian sentences
