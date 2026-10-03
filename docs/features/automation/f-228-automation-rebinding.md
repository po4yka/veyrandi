# F-228 — Shared and synced automation rebinding

Status: Planned.

## Purpose

Keep shared or synced workflows from writing to the wrong book or duplicating capture.

## Scope

- On iOS 27, explain sharing and synchronization of shortcuts with embedded automations; receiving-device activation remains a user step.
- Share reusable templates without personal accounts, keys, private text, or assumed authorization.
- Rebind local books, accounts, categories, trigger sources, policy, and permissions before enabling on another device.
- Detect overlapping captures through observed source/operation evidence; show how to disable a route in Shortcuts without claiming app control of all system workflows.

## Acceptance

- An imported shortcut cannot silently bind a missing account to another available account.
- A synced shortcut arriving disabled is not reported as a running automation. Similar events across devices remain review candidates unless identity is proved.

## Dependencies and decisions

Uses F-069–F-073, F-222–F-224, F-227. Only existing approved app destinations are in scope; no new companion target is added. See [automation contracts](../../automation/action-contracts.md) and [platform eligibility](../../automation/platform-capabilities.md).
