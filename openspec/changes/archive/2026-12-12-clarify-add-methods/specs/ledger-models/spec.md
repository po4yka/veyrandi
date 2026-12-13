## ADDED Requirements

### Requirement: Choose an entry method by task

Add SHALL separate manual entry from automatic field entry and identify the save destination as context. Each method SHALL open in one tap without a selection step or a horizontal swipe. A method that cannot run SHALL show its state and open the reason on tap.

#### Scenario: Choose a method on a phone
- **WHEN** a person opens Add with all six methods available at the default text size
- **THEN** the medium sheet offers two manual cards and four input sources with distinct names and no icons for the methods

#### Scenario: Read large text
- **WHEN** a person opens Add with accessibility text
- **THEN** the sheet expands and the person can reach each complete method name by vertical scrolling

#### Scenario: Microphone access is off
- **WHEN** the person taps the voice option marked with the microphone state
- **THEN** the sheet offers the reason and other input methods without starting a recording
