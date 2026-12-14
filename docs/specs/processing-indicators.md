---
paths:
  - Sources/VeyrandiUI/ThinkingOrbs
---
# processing-indicators Specification

## Purpose
Provide native processing indicators whose motion, readable status, and lifetime remain under the owning workflow's control.

## Requirements

### Requirement: Distinct native patterns
The indicator SHALL provide Working, Searching, Solving, Listening, Connecting, Weaving, Composing, Breathing, and Shaping at 20 and 64 points. Patterns SHALL use original deterministic geometry and monochrome dots or lines without gradients. Counts SHALL be bounded and marks SHALL remain inside their drawing frame.

#### Scenario: Pattern and size coverage
- **WHEN** each pattern is rendered at both sizes at fixed times
- **THEN** its geometry is finite and reproducible, and its motion is distinct from the other patterns
- **AND** the inline size uses fewer particles rather than only scaling the regular drawing

### Requirement: Visible marks and contrast
Stable marks SHALL keep a base opacity of at least 0.2. Increase Contrast SHALL raise the base to at least 0.55 and SHALL preserve depth order. Transient particles, path ghosts, ribbon edges, and changing connections SHALL apply a separate visibility envelope after contrast mapping so that fades remain continuous.

#### Scenario: Increase Contrast
- **WHEN** the person turns on Increase Contrast
- **THEN** base marks become stronger, depth order remains visible, and transient fades remain continuous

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

### Requirement: Complete state choreography
The nine patterns SHALL include every motion layer in the design choreography table. Each state
SHALL tune timing and particle roles separately at 20 and 64 points. Geometry SHALL remain original,
deterministic, bounded to 256 dots and 64 lines, and independent of actual task progress.

#### Scenario: Independent orbits
- **WHEN** Working advances through several phases
- **THEN** particles move at different signed speeds on varied orbit planes and radii while faint paths and the assembly rotate
- **AND** the visible arrangement does not repeat after one uniform sample step

#### Scenario: Searching and listening
- **WHEN** the spherical patterns advance
- **THEN** Searching combines globe rotation, tilt, and a front-facing scan that increases dot size and emphasis
- **AND** Listening combines globe rotation with two radial waves across rings and crest emphasis
- **AND** samples become less numerous near the poles

#### Scenario: Scramble and solve
- **WHEN** Solving completes a cycle
- **THEN** eased quarter-turns on X, Y, and Z scramble bands in sequence and reverse to their original arrangement
- **AND** the active band is emphasized, turns have short holds, and the solved state has a visible rest

#### Scenario: Changing network
- **WHEN** Connecting advances
- **THEN** independently moving surface nodes change the proximity network, edge emphasis follows proximity and depth, and nodes pulse
- **AND** packets travel on the surface between changing node pairs without abrupt visible endpoint jumps

#### Scenario: Spherical strands and ribbon
- **WHEN** Weaving advances
- **THEN** three pole-to-pole strands carry particles, cross over and under, fade at the poles, and rotate over a faint sphere
- **WHEN** Composing advances
- **THEN** a fixed-orientation multi-lane spherical ribbon carries two waves with soft edges and a faint sphere

#### Scenario: Breathing band
- **WHEN** Breathing advances
- **THEN** two traveling radial waves deform a face-on dotted band into lobes and pinches without globe rotation or a ghost sphere

#### Scenario: Legible shape sequence
- **WHEN** Shaping advances through circle, triangle, and square
- **THEN** formed shapes hold before short eased transitions, the square is axis-aligned, and the outline has a small pulse
- **AND** each intermediate outline is re-sampled by arc length with open spacing between visible dots at both sizes

### Requirement: Temporal visual regression evidence
Motion acceptance SHALL include sequence-level geometry tests and reviewed deterministic phase
sheets for all nine states at both sizes in light and dark appearances. Existing contrast, status,
lifecycle, normal-launch, and Release-exclusion checks SHALL remain in force.

#### Scenario: Review motion changes
- **WHEN** choreography changes
- **THEN** the tests reject the old simplified behavior, candidate sheets are inspected, and comparison mode passes after review
- **AND** native motion is inspected on dedicated iPhone and iPad Simulators without claiming physical-device performance
