## Context

Hidden entry defaults keep the selected account without exposing saved financial names.

## Goals / Non-Goals

Fix only this observed Settings boundary. Do not change financial execution, persisted values, or unrelated workflows.

## Decisions

Use a small typed UI projection/editor state consumed by the actual native view. Verify the public boundary through Swift Testing before changing view behavior. Installed-app tests remain separate evidence; controlled first-read failure is restricted to an explicit test composition seam.

## Risks / Trade-offs

Portable tests cannot prove native layout, spoken focus, or controls. Root must run the dedicated native fixture.

## Migration Plan

No migration or compatibility layer; storage does not change.

## Open Questions

None.
