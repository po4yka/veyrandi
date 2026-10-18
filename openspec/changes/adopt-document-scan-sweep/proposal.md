# Proposal

## Why

The owner decided on 2026-10-17 (DESIGN.md section 10, the processing indicator) that the indicator follows the input kind: a text or voice run shows the Thinking Orb, and a document run (a receipt, a photo, a bank file) shows the scan sweep on the document. The root mockup still draws the searching orb for document runs; the motion-effects catalog defines the sweep.

## What Changes

- The document run body of the root mockup (`recRxRunBody`) shows the document (the receipt sketch, or a document card for a file) with one hard-edged band that crosses it while the run phase is active, the localized status, and Stop. The orb canvas leaves this surface; the Text card and Voice keep the orb.
- The band loops through the root motion module, stops on the result, the failure, or Stop, and stands still at 40 percent with Reduce Motion.
- The scan cycle and its linear curve are defined once as processing tokens on `:root`. The mount reads them through the shared motion readers and preserves the 1.2 s cycle. The upcoming calendar retains its complete mirrored root token set.
- The orb-unify test takes the new expectation for file runs; a new template test covers the document runs; the handoff, the catalog notes, the research document, and the index decision row record that the move is done.

## Capabilities

### Modified Capabilities

- `development-workflow`: the mockup processing example rule gains the document-run case.

## Impact

HTML mockup, its handoff, and template tests. No Swift, dependency, or schema change.
