# Design

## Context

Use the current root mockup and its scoped owner lanes. The report predates several positive workflows. Preserve those commands and fill confirmed gaps rather than add a separate demonstration application.

## Goals / Non-Goals

Complete every reviewable matrix state and test existing positive alternatives. Keep native and live-service acceptance boundaries explicit. No native UI, production transport, purchases or external execution.

## Decisions

- Reuse the current owner pages, sheets, command receipts and scoped draft stores. A generic state hub would duplicate commands and obscure their actual boundaries.
- Select dated jobs and hours explicitly for work equivalents; retain the current salary basis as an explicit fixture option, never infer a replacement basis.
- Show sparse values as text/list and only join adjacent available observations. Missing is not zero.
- Recheck scope, authority and input revisions at confirmation. Retain input after failure or cancellation review; after a remote request, resolve the original identity before any retry.
- Keep state controls in the review layer; user-facing next actions use the existing native form/list structure. Hidden/locked state suppresses sensitive accessible and export projections.
- Parent owns commits and integration; workers get disjoint state responsibilities and retain all other edits. Each state lands with its regression and short handoff evidence. Tests use the real artifact via the public event harness, not replacement implementations.

## Risks / Trade-offs

- HTML state is session-only: no durable/relaunch or real permission claim.
- Sparse chart changes can affect existing geometry: run the affected chart tests and inspect representative renders.
- Multiple workers share a large file: exact scoped edits and per-state review before staging; no whole-file formatting.

## Validation

Observe red then green for changed behavior at public dispatched actions. Existing compliant behavior needs regression evidence rather than a fabricated red. Render representative EN/RU, normal/large text and protected states. Run strict OpenSpec, handler hygiene and the full repository gate once the combined implementation is stable.
