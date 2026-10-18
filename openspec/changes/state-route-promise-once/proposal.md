# Proposal

## Why

The promise that Veyrandi never switches to another route or provider by itself is repeated on the Review request sheet, in every cloud failure banner, and on the AI analysis page of Settings. A promise that appears everywhere reads as noise, and the person stops reading it. The audit of 2026-10-17 (`plans/design-audit-2026-10-17-ai-voice.md`, AV-12) asked for it once per surface.

## What Changes

- The Review request sheet loses its standalone foot sentence. Its intro, the data envelope, and the Choose another route cell carry the meaning.
- The AI analysis page of Settings keeps the long sentence as the foot of the route group, the place where a route is chosen.
- A cloud failure banner keeps the short sentence "Veyrandi did not switch routes." only when it offers a retry or a route action: rate limit, credit used up, no answer yet, offline, and the unavailable cloud route. The Key rejected banner offers only Replace the key and drops the sentence.
- The prior-attempt lines and the canceled block never carry the sentence, so a page shows it at most once.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: adds the requirement that the root mockup states the route promise once per surface.

## Impact

Only `docs/design/mockups/root-screens.html` (two lines of the review body and the failure banner), the root handoff, and `tools/tests/`. No string is added or removed, and no Swift source, dependency, provider, or color token changes. No commit or publication is included in the change itself.
