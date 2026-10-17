# Design

## Context

The workflow already invokes each heavy entry through `build-gate --`. `require_gate` also checks `BUILD_GATE_SLOT.isdigit()`. The working agreement defines `BUILD_GATE_HELD=1` as the reentrant marker. Local slot numbering is not a portable admission interface. The original failure log does not expose which of the two conditions failed; hosted confirmation remains required.

## Goals / Non-Goals

Use the held marker consistently while preserving the real machine lock, phase limits and child cleanup. Do not install a new gate, synthesize admission in the workflow or change unrelated CI failures.

## Decisions

The coordinator consumes the documented held marker only. The installed gate owns locking and slot allocation. Requiring a particular slot format couples consumers to a private gate implementation; setting a slot in the workflow would fabricate metadata and does not fix that contract.

Public test boundary: `python3 tools/ci-ios.py run-phase`. Controlled short Python children cover marker-only admission and exact child status. Missing, empty and invalid held markers reject before creating a child side effect even when a slot is supplied. These transport tests do not grant compiler or native acceptance. A separate smoke command uses the genuine installed gate.

## Risks / Trade-offs

Environment markers are a trusted process convention, not a security credential. Workflow entries must continue to acquire the installed gate; callers must never invent a held marker for a real build. The hosted gate is a separate installation, so its result must be observed after push. Other CI failures are reported separately.
