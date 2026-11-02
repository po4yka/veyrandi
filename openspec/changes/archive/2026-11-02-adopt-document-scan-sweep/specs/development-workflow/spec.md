## ADDED Requirements

### Requirement: Mockup document runs show the scan sweep

The root HTML mockup SHALL show the scan sweep for a document recognition run (a receipt, a photo, a bank file) and the Thinking Orb for a text or voice run. The sweep MUST be one hard-edged band that crosses the document only while the run phase is active, with a readable localized status and a Stop control, and it MUST stand still with Reduce Motion.

#### Scenario: A document run

- **WHEN** a receipt or a file run starts
- **THEN** the sheet shows the document with the band, the status names the run, and Stop is a separate control
- **AND** no orb canvas is in the sheet

#### Scenario: The run ends

- **WHEN** the result, a failure, or Stop replaces the run phase
- **THEN** the band is gone with the next render and no band animation keeps running

#### Scenario: Reduce Motion

- **WHEN** the review key `motion=reduced` or the system setting is on
- **THEN** the band stands at 40 percent of the document height and no animation starts

#### Scenario: Text and voice keep the orb

- **WHEN** a Text card run or a Voice capture runs
- **THEN** the orb canvas is shown as before and no band exists

#### Scenario: Shared processing motion tokens

- **WHEN** a document run starts with the default processing tokens
- **THEN** its band repeats with a 1200 ms cycle and a linear curve
- **AND** the duration and curve come from `--mo-scan-cycle` and `--mo-ease-scan` through the shared motion readers, with no duration or curve literal in the mount
- **WHEN** a browser check changes these CSS token values before the run
- **THEN** the real band animation uses the changed values, and Stop still cancels it
