## ADDED Requirements

### Requirement: Mockup AI route facts and Apply motion

The AI analysis page of the root HTML mockup SHALL show, under each cloud route name, the recipient and who pays, and SHALL show the inline breathing orb on the On this device row when the model is ready and its reason sentence when it is not. The AI change preview SHALL name both categories of a move as chips in its sentence, and on Apply a saved row MUST draw its checkmark once and the changed digits of its recomputed totals MUST roll, with static results under Reduce Motion.

#### Scenario: Route facts

- **WHEN** the AI analysis page renders
- **THEN** the OpenAI key row reads "Recipient: OpenAI · Paid by: your API account" under its name and the ChatGPT plan row reads "Recipient: OpenAI · Paid by: your ChatGPT plan"
- **WHEN** the device model is ready
- **THEN** the On this device row shows the breathing orb
- **WHEN** the device model is downloading or unsupported
- **THEN** the row shows its reason sentence and no orb

#### Scenario: Apply motion

- **WHEN** the change preview opens for a category move
- **THEN** the sentence shows the source and the target category as chips
- **WHEN** the person applies the change
- **THEN** the saved row shows a checkmark that draws once and its totals mark their changed digits for the roll
- **AND** under Reduce Motion the results are static
