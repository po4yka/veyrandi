# Proposal

## Why

The root mockup shows three different pictures of "the phone is working" inside one AI feature: the Thinking Orb row on Ask AI, a sliding progress bar in the Text card and receipt runs, and a tinted disc with a static waveform glyph and a timed ring pulse in Voice listening. The audit of 2026-10-17 (`plans/design-audit-2026-10-17-ai-voice.md`, AV-01, AV-03, AV-16, AV-20) found that the bar implies measured progress, the Voice pulse does not follow the voice, and the orb is faint on Paper.

## What Changes

- Every AI run in the root mockup (Ask AI phases, the Text card, receipt and file reading, Voice listening) draws the same Thinking Orb with its named state. The progress bar and the static waveform glyph are removed.
- The Voice listening orb takes a level input. The mockup drives it from the cadence of the scripted transcript; the handoff names the native input (the capture level of the speech session).
- The orb draws in the palette ink of the surface it sits on (the `--ink` token on Paper and the row fill; the `--on-tint` token inside the tinted Voice disc), through the browser adapter and without a change to the pinned engine.
- The root handoff, the mockup catalog, and the template tests describe the one indicator and its native counterpart.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: adds the requirement that offline screen mockups use one processing indicator for every AI run, with a level input for listening and the surface ink for its marks.

## Impact

Only `docs/design/mockups/root-screens.html`, its adapter source `docs/design/mockups/thinking-orbs-player.js` (re-embedded by `tools/embed-thinking-orbs.py`), the root handoff and catalog, and `tools/tests/`. The pinned engine, its license, and its hash do not change. No Swift source, dependency, provider, ledger rule, color token, or persistence changes. Native work stays with `ThinkingOrb` and `ThinkingOrbStatusRow` in VeyrandiUI and is proposed in the handoff, not performed here. No commit or publication is included.
