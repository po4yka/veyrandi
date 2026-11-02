# Design

## Decision

Use the native numbers-and-punctuation keyboard hint already qualified by the Budget input fix for the manual amount and rate fields. The initial keyboard-hint slice preserved the keyboard toolbar, Done handler and identifiers. The later fix-native-entry-keyboard-accessory-layout decision deliberately moves the same Done handler and identifier into the existing form-owned Save inset while removing the keyboard-toolbar host; it retains this numeric hint and every input contract. That layout candidate remains unqualified until its unchanged native flow and complete SDK warning array pass. A keyboard hint does not validate input; retain the existing locale-aware parser and incomplete-input rejection.

The actual failed full AX contains both a full keyboard and a separate UIKeyboardLayoutStar Preview numeric popover with a full-window PopoverDismissRegion. This matches the earlier Budget input-completion evidence. Do not add coordinate taps, gesture retries, a custom keyboard or arbitrary delays. The same native readiness and keyboard-dismissal assertions must pass before crediting the change.

## Public boundary and checks

Use NativeEntryTests/testManualCancelKeepsIncompleteRawInputUntilExplicitDiscard: choose the current account, type exact raw 12., activate the single native Done once, require keyboard disappearance, Keep editing and explicit Discard without a save. Retain the real save, paused draft, account correction and transfer journeys. Verify phone and M5, localized decimal input, and hidden-mode behavior through the existing selected journeys and shared parser tests. Run repository/compiler gates with the full-screen Add composition.

## Scope

This fixes manual numeric input completion. The independent invalid-frame runtime warning reaches native InputAccessoryBar body in UUID-verified public stacks. It has also occurred without account selection, so account Picker is not an established cause. The warning and Budget/Settings audit findings remain open until their own unfiltered checks pass. No schema migration or compatibility path is needed.
