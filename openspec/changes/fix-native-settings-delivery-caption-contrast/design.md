## Sources and decisions

Read DESIGN.md caption hierarchy and color-system contrast requirements. Mockup references are root-screens.html and root-screens.handoff.md Settings section at f45ab2f8. The native Form stays native. The only deviation is replacing faint implicit native footer styling with the existing ShellSecondaryLabel asset, matching the established explanatory caption role. No new reusable component or design decision is required.

## Validation

TDD uses installed native Settings after real first-account setup. Retain actual screens, full caption crops, exact labels, frame containment and existing NativeExactValuePixels contrast with its unchanged 4.5 floor. Observe red before changing the two foregrounds, then green. Source token parity covers all four asset appearances; it does not replace native render evidence. The separate privacy-caption fix and cold notification-read investigation remain independently owned.
