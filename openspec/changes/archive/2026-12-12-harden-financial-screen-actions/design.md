## Context

The first goal replaces its own tile while the completion view still needs the sheet.

## Goals / Non-Goals

Preserve the normal goal completion, privacy and calendar navigation. Keep the existing ledger commands.

## Decisions

Own presentation above the changing tiles. Use the existing saved state and Done action. Use the current hidden sentence and the localized record count.

Keep net worth history in the account area when its tile has no useful comparison. Derive each spending estimate from its own rows. Use the exact total for both the whole-unit label and the amount at currency precision.

## Risks / Trade-offs

Test both the new direct route and existing planning path. A marker must not reveal amounts through its accessible value.
