## Purpose

Provide native processing indicators whose motion, readable status, and lifetime remain under the owning workflow's control.

## ADDED Requirements

### Requirement: Distinct native patterns
The indicator SHALL provide Working, Searching, Solving, Listening, Connecting, Weaving, Composing, Breathing, and Shaping at 20 and 64 points. Patterns SHALL use original deterministic geometry and monochrome dots or lines without gradients. Counts SHALL be bounded and marks SHALL remain inside their drawing frame.

#### Scenario: Pattern and size coverage
- **WHEN** each pattern is rendered at both sizes at fixed times
- **THEN** its geometry is finite and reproducible, and its motion is distinct from the other patterns
- **AND** the inline size uses fewer particles rather than only scaling the regular drawing

### Requirement: Visible marks and contrast
Every drawn mark SHALL keep an opacity of at least 0.2. Increase Contrast SHALL raise every mark to at least 0.55 opacity and SHALL keep nearer marks stronger than farther marks.

#### Scenario: Increase Contrast
- **WHEN** the person turns on Increase Contrast
- **THEN** all marks become stronger and the depth order remains visible

### Requirement: Processing lifetime
Animation SHALL run at no more than 30 scheduled updates per second only while active, mounted, visible, and in an active scene. Pausing SHALL retain elapsed animation time. Resuming SHALL not catch up for time spent paused. Changing pattern SHALL reset its phase without changing layout. A change between the horizontal and vertical status arrangement SHALL keep the phase.

#### Scenario: Pause and background
- **WHEN** playback is paused, scrolled out, removed, or the scene becomes inactive
- **THEN** scheduled rendering stops and elapsed animation time is retained
- **AND** resuming continues from that time

#### Scenario: Rapid state changes
- **WHEN** the caller changes the pattern repeatedly, including while paused
- **THEN** the latest pattern is shown from its initial phase and no stale callback changes it

### Requirement: Reduced motion
Reduce Motion SHALL show a deterministic representative frame without a running timeline. It SHALL preserve the saved live phase for a later return to animation.

#### Scenario: Change motion preference during work
- **WHEN** Reduce Motion is enabled and then disabled during an active task
- **THEN** the indicator becomes static, then resumes its saved phase without a time jump

### Requirement: Readable caller-owned status
The status row SHALL require localized caller-supplied text and SHALL expose it once to accessibility. The drawing SHALL be decorative. An optional native Cancel control SHALL call the owner without changing task state itself. Text SHALL wrap and Cancel SHALL move below it when space is insufficient.

#### Scenario: Cancel and task outcome
- **WHEN** the person activates Cancel
- **THEN** the owning closure receives the action
- **AND** the owner can replace the row immediately with canceled, completed, or failed content
- **AND** no animation completion is required for that replacement

#### Scenario: Large text and assistive reading
- **WHEN** English or Russian text is shown at an accessibility text size
- **THEN** the status remains readable and Cancel remains reachable
- **AND** the status and Cancel are separate accessible elements without particle announcements

### Requirement: Development inspection only
The app SHALL expose a native gallery only in DEBUG when launched with -show-thinking-orbs. Normal launch SHALL retain Home. Release SHALL exclude the gallery and launch override. Existing Difference card loading placeholders SHALL remain unchanged.

#### Scenario: Debug gallery
- **WHEN** DEBUG launches with the gallery argument
- **THEN** all patterns and sizes, playback controls, and caller-owned outcome examples can be inspected without services or private data

#### Scenario: Normal or Release launch
- **WHEN** the app launches normally, or Release launches with the gallery argument
- **THEN** Home is displayed and no development gallery is exposed
