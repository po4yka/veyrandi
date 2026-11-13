# Proposal

## Why

The original manual-entry Done flow completes, but the installed app emits an invalid-frame runtime warning. Two UUID-verified public stacks place the warning in native InputAccessoryBar body layout.

## What Changes

- Require warning-free native numeric input completion while preserving exact raw input and explicit draft decisions.
- Remove the keyboard-toolbar host. Use the existing form-owned Save inset in regular height and native navigation confirmation actions while a field is focused in compact height, after the initial inset candidate exposed landscape clipping.
- Preserve ordinary and regular-height accessibility action layouts, complete native labels and at least 44-point hit regions. Keep the complete active field visible through rotation without changing focus or raw input.
- Keep the candidate unqualified until the unchanged original native method passes without a debugger and with no SDK runtime warnings.

## Capabilities

### Modified Capabilities

- `service-models`: warning-free manual numeric input completion.

## Impact

Only NativeEntryForm input-action placement changes. No parser, money rules, stored format, permission, dependency, keyboard hint, Save action or privacy change.
