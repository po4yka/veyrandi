## ADDED Requirements

### Requirement: Mockup Ask AI runs entry is a lead link

The Ask AI page of the root HTML mockup SHALL offer the Analysis runs page as a tertiary text link in the lead, under the route line, that reads "Analysis runs" and the number of stored runs. The link MUST be at least 44 pt tall, MUST show only when at least one run exists, and MUST open the runs page with the same action as the Settings AI row. The page MUST NOT show a runs row between the conversation and the composer. The Settings AI page SHALL keep its own Analysis runs row.

#### Scenario: The link follows the first run

- **WHEN** the Ask AI page opens and no run exists
- **THEN** the page shows no Analysis runs link
- **WHEN** a question has completed as a run
- **THEN** the lead shows the link "Analysis runs · 1" under the route line
- **AND** no Analysis runs row is shown between the answer and the composer

#### Scenario: The link opens the runs page

- **WHEN** a person selects the link
- **THEN** the Analysis runs page opens with the stored runs
- **WHEN** a second run completes
- **THEN** the link reads "Analysis runs · 2"

#### Scenario: Russian and the Off route

- **WHEN** the interface language is Russian
- **THEN** the link reads "Запуски анализа · N"
- **WHEN** the analysis route is Off and a run is stored
- **THEN** the link stays in the lead, because the runs are stored on the iPhone

#### Scenario: Settings keeps its row

- **WHEN** the Settings AI page opens
- **THEN** its History group still shows the Analysis runs row
