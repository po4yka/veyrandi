# 0070. The clock seam

Status: Accepted

## Context

Code read the system clock in many places: `Date()`, `Date.now`, `.now`,
`timeIntervalSinceNow`, `Calendar.isDateInToday` and similar calls. Some
initializers had a `now: @Sendable () -> Date = { Date() }` default, so a caller
that forgot the argument used the real clock with no error. In the UI,
`NativeFinancialDay.current(_:)` and `NativeFinancialDay.instant(_:)` read the
clock for their callers. Tests and previews could not fix the time in a
dependable way, and a review could not see where "now" came from.

Each read is in one of four categories:

1. A business "now": the instant of a command, a record stamp, a cutoff, a
   financial day, an expiry check.
2. An animation or frame time: `TimelineView` dates, shader time, motion
   phases.
3. A default argument of a type that already takes `now:`.
4. Preview, fixture and debug code.

## Decisions

### One seam in each layer

- The seam is the existing shape `now: @escaping @Sendable () -> Date`. It has
  no default value. A type that needs the time stores the closure; a function
  that needs one instant takes `at instant: Date`.
- Core takes a `Date` parameter and never a clock. Core stays a pure function of
  the dates that its caller passes.
- Application, Persistence and Integrations take `now:` or a `Date` parameter.
  The category 3 defaults are removed, so each caller states its clock.
- Only the composition roots name the system clock: `App`, `Mac`, `Widgets`,
  `Share` and `VeyrandiCLI`. A root passes `Date.init` (or `Date()` for one
  instant). The CLI names the clock one time, in `VeyrandiCLIClock`.
- A test passes a fixed date, or `Date.init` when the test needs real time. A
  preview passes a fixed date. There is no global or static clock that a test
  must set and reset.

### The UI gets the time from the ledger session

- `NativeLedgerSession` holds `now` from its root. `instant(_:)` and
  `financialDay(_:)` replace `NativeFinancialDay.instant(_:)` and
  `NativeFinancialDay.current(_:)`. Both take the reference date of the example
  book, so the example book keeps its fixed day.
- A screen, form or sheet reads the time from the session
  (`ledger.now()`, `ledger.financialDay(referenceDate)`).
- A leaf view (a chart, a row, a tile, a card) does not read the session. It
  takes `today: FinancialDate?` or `now: Date` as a parameter from its screen.
  A data value that a screen calculates for one day carries that day
  (`NativeSubscriptionCostsData.today`, `NativePlannedCalendarData.today`).
  Previews of leaf views have no ledger session, and the parameter lets them
  pass a fixed day.
- A `@State` date that starts at "now" gets its first value in `init` from a
  `now: Date` parameter, which the parent passes as `ledger.now()`. When the
  view has the session but its caller has no date, it keeps an optional state
  and reads `chosen ?? ledger.now()`. Both forms show the correct date in the
  first frame.
- A view that must change at midnight or on a tick still uses `TimelineView` or
  its scene phase to redraw. Each redraw reads the session clock again.

### Rejected alternatives

- An environment clock with a default value. `NativeAddSheetPresentation`
  hosts the add sheet through UIKit and copies only some environment values. A
  missing value would fall back to the default and stamp records from the
  wrong clock with no error. The session is always injected again, so it has no
  such gap.
- A global or static clock, such as a `static var now`. Tests that run in
  parallel would share it, and a test would have to reset it.
- A new `Clock` protocol or type. The closure shape is already in use, it is
  `Sendable`, and a test can make one in one line. A new type adds a dependency
  of each module on a shared declaration and changes nothing for the user.
- Keep the defaults. A default hides a missing clock and makes the ratchet
  unable to see the read.

### The example book reference

`nativeOverviewReferenceDate` and `nativeOverviewValuationInstant` are one idea:
the fixed moment of the example book, as a day and as an instant. They are a
display override of the book's day, not a clock, so this change keeps them. The
later wave can move them into the session (for example a `reference` value next
to `now`) when it converts the Overview folders.

### The ratchet

- The `real-clock` rule in `tools/swift_rules.py` counts real-clock reads in
  `Sources`. It skips the CLI clock file and the animation-time code:
  `Sources/VeyrandiUI/DesignSystem`, `Sources/VeyrandiUI/Shaders`,
  `Sources/VeyrandiUI/ThinkingOrbs`, `Capture/NativeCaptureVoiceInput.swift`,
  `Chrome/NativeUnitSwitch.swift` and `Shell/LumenUnitPhase.swift`. The roots
  `App`, `Mac`, `Widgets` and `Share` are outside `Sources`.
- `Capture/NativeCaptureVoiceInput.swift` holds frame time only: the start of
  the recording timer, which a `TimelineView` compares with its own date, and
  the instant of the last heard word, which sets the voice level of the orb.
- The baseline is per folder of each module in `Sources`. It can
  only shrink. Core, Application, Persistence, Integrations and CLI are at zero.
- The rule counts calls to `NativeFinancialDay.current(` and
  `NativeFinancialDay.instant(`, because these read the clock for their caller.

### Calendar, time zone and locale

The current calendar, time zone and locale reads go to a later rule, not to
`real-clock`:

- They are a different seam. SwiftUI already gives `\.calendar`, `\.timeZone`
  and `\.locale`, and the `locale-current` and `core-device-clock` rules
  already cover part of them.
- A change to the source of the time zone can move an instant to another
  financial day. That can change calculation results, and this change must
  change none.
- Two migrations in one baseline hide each other: a folder could convert one
  kind of read and add the other with no change in its count.

### Migration rule for the later wave

For each UI folder in the `real-clock` baseline:

1. Replace `NativeFinancialDay.current(x)` with `ledger.financialDay(x)` and
   `NativeFinancialDay.instant(x)` with `ledger.instant(x)` in a view that has
   the session.
2. Replace `Date()` and `.now` with `ledger.now()` in a view that has the
   session.
3. In a leaf view with no session, add a `today:` or `now:` parameter and pass
   it from the screen. Do not add the session to a leaf view only to read the
   time.
4. Seed a `@State` date through `init` or an optional state, as above.
5. Keep animation and frame time as it is. If a file holds only that kind of
   read, add it to the exclusions of the rule and state why here.
6. Run `python3 tools/swift_rules.py update` so the folder's baseline shrinks.
   When no folder remains, remove `NativeFinancialDay.current(_:)` and
   `NativeFinancialDay.instant(_:)`.
