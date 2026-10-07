# Widget privacy repair design

## Context

See proposal.md for scope. The mockup is synthetic and offline. Its presentation
functions build both visible content and accessible labels. CSS hiding alone
cannot establish that sensitive content is absent.

## Goals and non-goals

Restore the existing privacy rules at the generated-content boundary. Keep ordinary
Home Screen output and explicitly permitted Lock Screen amounts available.
Do not implement native widgets, change financial calculations, or fix P2 findings.

## Decisions

Use structured original-currency fields rather than an opaque subtitle containing
money. Generate a safe subtitle in hidden mode. Remove spending pace from generic
Lock Screen output before generating markup. StandBy must select generic content
unless surface permission is present and hidden mode is off. Its night version
uses the same permission decision.

Tests execute the real artifact script with the existing Node VM test boundary.
They inspect generated text, accessible names, and relevant chart markup. The VM
does not provide browser geometry, screen-reader speech, or WidgetKit behavior.
Prefer this bounded harness to introducing a browser dependency.

Correct DESIGN.md using Apple's widget-extension documentation. Distinguish app
surface permission from system privacy settings. A permission does not establish
device authentication. Keep any native enforcement question as an explicit gate.

## Acceptance scenarios

### Account subtitle

- WHEN hidden mode is on, THEN account output contains neither the original GEL
  balance nor its reporting-currency balance, including accessible text.
- WHEN hidden mode is off, THEN the original amount and bank context remain visible.

### Lock Screen spending status

- WHEN generic or hidden Lock Screen content is selected, THEN neither spending
  pace words nor financial progress marks are generated; safe dates and counts stay.
- WHEN surface permission is present and values are visible, THEN the financial
  display remains available.

### StandBy surface permission

- WHEN surface permission is absent, THEN day and night StandBy show generic content
  without amounts, names, financial ratios, or spending-direction information.
- WHEN permission is present and hidden mode is off, THEN the financial cards show.
- WHEN hidden mode is on, THEN it overrides permission on both StandBy variants.

### System privacy explanation

- WHEN the design describes sensitive widgets, THEN it distinguishes app permission
  and system-controlled redaction without promising unconditional hiding until unlock.

## Validation and risks

Observe red then green for each behavior slice. Production TDD is not applicable
to the prose correction because it changes no executable behavior. Run the focused
widget suite, root mockup regressions, strict OpenSpec validation, repository check,
diff review, and structured autoreview. Record evidence after each slice.

Browser file navigation was denied earlier in this chat, including alternate paths.
Do not bypass it. Rendering, actual accessibility output, device lock behavior, and
native widget privacy remain unrun. A companion handoff must preserve these limits.
