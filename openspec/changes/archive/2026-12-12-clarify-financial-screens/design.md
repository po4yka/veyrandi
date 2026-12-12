# Design

## Context

The review of 77ef54542 reproduced conflicting date scopes, repeated figures and dead ends. A day or range overrides the month until the person explicitly selects another month.

## Goals / Non-Goals

Make a result readable with its scope. Keep the current navigation stacks, user layout choices, amount renderer and editable detail paths. No change to the ledger, authorization, system appearance or language of user names.

## Decisions

Use the existing per-window query and snapshot. Clear date conflicts in the same main-actor action as month selection. Name an unrestricted search. Use the same side-specific estimate policy for labels and detail. Derive sparse presentation from available records without persisting a new arrangement. Keep full reports reachable. Use the existing form and save paths. Adapt long names, large type and wide layouts with native controls. Translate sample names only when creating the example.

## Risks / Trade-offs

The visible default changes for sparse data. Check empty, single and mixed data, hidden amounts, incomplete values, custom order and recovery. Check the real root, detail, first account and entry with synthetic books. Use targeted UI tests and rendered review on the dedicated simulators.
