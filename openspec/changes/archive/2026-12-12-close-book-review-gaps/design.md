## Context

An asynchronous action can outlive the decision or permission that started it.

## Goals / Non-Goals

Preserve the reviewed effect across retry, handoff and analysis. Keep the existing controls and the same test gates. Live replication and provider evaluation remain outside this change.

## Decisions

Check the actual conflict decision before reporting success. Authorize the current book again after asynchronous delivery preparation. Preserve movement amounts and distinguish allocations. Prepare only the selected card facts. Renew stale analysis from an authorized source with a new review.

## Risks / Trade-offs

Do not issue an extra financial command on retry. Additional CSV rows must not duplicate cash amounts. Never broaden a selection to compensate for unavailable data.
