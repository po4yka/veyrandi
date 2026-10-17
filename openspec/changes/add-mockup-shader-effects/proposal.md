# Proposal

## Why

The owner asked which shader-grade (Metal) animations would give the iOS app a recognizable motion language, prototyped now in the HTML mockups with the Thinking Orbs work as the pattern. DESIGN.md §9 and §10 ban gradients and decorative loops, so the research selects effects that start from a state change and end by themselves.

## What Changes

- Add `docs/design/shader-motion-research.md`: platform facts, the candidate table with rejections, one motion plan per selected effect (frost reveal, scan sweep, scrub lens, ink bleed) with the Metal function signatures for the native handoff, performance notes, and the open owner decisions.
- Add the catalog mockup `docs/design/mockups/motion-effects.html`: one board per effect with a live web prototype, trigger controls in the review layer, three frozen beat frames, EN and RU, the shared review keys, and the native handoff in its notes panel. Register it in the design index, the catalog README, the key table, and the color token targets.
- Add the review key `shaderfx=on` to the root mockup (default off) and wire the frost reveal (show amounts, app-lock lift), the ink bleed (an envelope flips over its limit), and the scrub lens (the Over time chart while the finger is down) through the existing motion module. The scan sweep stays catalog-only in this change; the owner accepted it for document runs on 2026-10-17 and a separate change moves the root document run to it.
- Add template tests for the catalog and the root key, and a dated section in the root handoff.
- Apply the owner decisions of 2026-10-17 (taken on the catalog the same day): DESIGN.md sections 5, 9, and 10 record them; the frost runs on the hero, the sentence values, and the tile figures; the lens sits above the axis; the Planning lead gains a 14 pt spent-versus-limit bar and the ink bleed plays on its over part only; the scan sweep is accepted for document runs (the root document run moves to it in a separate change).

## Capabilities

### Modified Capabilities

- `development-workflow`: offline shader-effect examples in screen mockups follow the processing-example contract (lifecycle, Reduce Motion, no financial write, native handoff separate from acceptance).

## Impact

Design artifacts, DESIGN.md owner decisions, the decision log, and template tests change. No Swift, dependency, provider, ledger rule, schema, or persistence change. No WebGL runner, no new embed tool. No commit or publication is included.
