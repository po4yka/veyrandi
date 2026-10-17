# Proposal

## Why

The generic sparkle glyph marks Ask AI in the toolbar, the AI analysis row in Settings, the On-device model row, and every data-path line of the entry methods. The same glyph marks AI in Lloyds, PayPal, Copilot, and Origin. The audit of 2026-10-17 (`plans/design-audit-2026-10-17-ai-voice.md`, AV-02) found that Veyrandi's own mark, the Thinking Orb, is never used as the identity of the feature, and that the data-path lines carry an AI glyph where the sentence is about where data goes. The owner selected the implementation on 2026-10-17.

## What Changes

- A static frame of the Thinking Orb at 20 pt is the AI mark: in the Ask AI toolbar button next to its label, in the AI analysis row of Settings, and in the On-device model row of the AI page.
- The data-path lines of the Text card, Voice, receipt, and file sheets use the glyph of their subject: a lock on the device route (nothing leaves the iPhone), an outward arrow on a cloud route (a named recipient).
- The Choose a route cell of an unavailable method uses the route-choice glyph.
- No sparkle glyph remains in the app layer. The Norn companion stays out of UI surfaces (DESIGN.md section 9, owner direction of 2026-10-16).

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: adds the requirement that the AI mark of the root mockup is the Thinking Orb and that data-path lines carry the glyph of their subject.

## Impact

`docs/design/mockups/root-screens.html`, the adapter source `docs/design/mockups/thinking-orbs-player.js` (a one-frame draw helper, re-embedded), one owner decision line in `DESIGN.md` section 7, the root handoff, and `tools/tests/`. No Swift source, dependency, provider, ledger rule, or color token changes. No commit or publication is included in the change itself.
