## Why

Two Simulator tests failed during the CI audit. The lock screen continued to show authentication after a test requested a successful unlock. A cold renderer returned blank images for visible orb marks.

## What Changes

Find the cause of each failure. Restore the tests of the retained manual entry and the production orb pixels. Keep the existing app privacy and processing indicator requirements.

## Capabilities

The existing service-models and processing-indicators specs define the expected results. This repair adds no capability.

## Impact

The affected boundaries are lock and resume in an installed app, and orb rendering in the iOS test host. Use separate commits for the two repairs.
