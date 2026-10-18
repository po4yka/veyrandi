## ADDED Requirements

### Requirement: Mockup Ask AI composer takes a spoken question

The Ask AI composer of the root HTML mockup SHALL have a microphone button before the send arrow, with the accessible name "Ask by voice" and a 44 pt target. The button MUST open the Voice sheet in a question mode: the title reads "Ask by voice", the stage, Start and Stop, the heard marks of the device route, and the transcript field are the same as in Voice, and the docked action after Stop reads "Ask". The sheet MUST show no "Saves to" line and MUST NOT create an AI draft review or a record. The Ask action MUST close the sheet and start the question through the one entry of a typed question, so the cloud route opens the Review request and the device route runs. The microphone MUST follow the availability rules of the Voice method, and the Off route MUST hide it together with the composer. Hidden mode MUST keep the masked transcript, and the question bubble MUST NOT show a spoken amount.

#### Scenario: The microphone in the composer

- **WHEN** the Ask AI page shows its composer on a route that is not Off
- **THEN** a button named "Ask by voice" sits before the send arrow
- **WHEN** the route is Off
- **THEN** the page shows no composer and no microphone

#### Scenario: A spoken question on the device route

- **WHEN** the person taps the microphone, starts, and stops
- **THEN** the sheet is titled "Ask by voice", shows the transcript field, shows no "Saves to" line, and the docked action reads "Ask"
- **WHEN** the person taps Ask
- **THEN** the sheet closes, the question bubble holds the transcript, and the run reaches its answer

#### Scenario: A spoken question on a cloud route

- **WHEN** the person taps Ask on a cloud route that needs a review
- **THEN** the Review request opens with the spoken question and nothing is sent before Send

#### Scenario: Voice is not available

- **WHEN** microphone access is denied
- **THEN** the microphone opens the existing explanation with its fixes, and the fix "Type instead" returns to the composer

#### Scenario: Hidden amounts

- **WHEN** amounts are hidden and the question holds a digit
- **THEN** the transcript is masked and the question bubble reads "Amounts are hidden"
