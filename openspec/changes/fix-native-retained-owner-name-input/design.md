## Context

The four source-confirmed edit paths copy the saved name into an unmasked TextField. Previously accepted detail-name masking did not cover these raw editor fields.

## Goals / Non-Goals

Fix these retained owner inputs. Do not broaden to first-create investment names, account/space labels or Debt repayment.

## Decisions

A small typed UI state tracks the exact replacement typed while hidden. Its getter reveals only that exact replacement while the name field is focused, and it never mutates the source raw string. The setter is refused while hidden and unfocused. Each actual binding assigns raw input only after an accepted replacement, resets presentation permission on blur/hide/review and uses the existing keyboard Done focus state. Debt directly adopts name/principal string focus IDs; no compatibility Bool shim. Existing original/prepared commands, draft lifecycle and amount parsing remain unchanged.

## Risks / Trade-offs

Portable projection tests prove no original disclosure or accidental raw-value mutation. Dedicated installed-app tests must prove focus/typing/Done/discard/relaunch interaction. No native credit from portable tests.

## Migration Plan

No schema or data format changes.

## Open Questions

None.
