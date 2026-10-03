# F-020 — Wallet and bank notification capture

Status: Planned.

## Purpose

Plan capture from eligible financial notifications where permitted. Distinguish notification text from verified account activity and disable the route on unsupported configurations.

## Scope

- Provide a supported notification shortcut or setup guide with required permissions.
- Identify the source and extract candidate merchant, amount, currency, and date.
- Choose a destination and review uncertain values before confirmation.
- Show whether a route is experimental, disabled, or ready on the current OS.
- Match overlapping Wallet and bank events through capture review.
- Use the documented iOS 27 Notification trigger only through user-selected app/content filters and forwarded inputs. It does not grant the app direct access to another app's notification inbox or history.
- Verify actual payload, privacy redaction, and locked execution; filter labels are not a complete input schema. Earlier OS versions keep other eligible or manual capture routes.

## Acceptance

- An eligible sample notification produces a traceable draft in the selected destination.
- No notification, denied access, or an unsupported OS creates no inferred payment and explains the limitation.
- Two source notifications for the same reviewed purchase do not silently create two confirmed expenses.

## Dependencies and decisions

Depends on system capabilities, source parsing, and reconciliation. Decide supported OS versions, banks, regions, templates, and automatic-acceptance rules. This planned feature does not read a live bank balance or backfill history.

See [source evidence](../../automation/platform-capabilities.md). F-224 owns profile setup, F-225 communications, F-226 selected visual/text routes, and F-223/F-022 composition and reconciliation.
