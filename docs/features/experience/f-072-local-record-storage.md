# F-072 — Local storage and offline work

Status: Planned.

## Purpose

Keep approved financial actions usable when a network service is unavailable.

## Scope

- Save records and relevant settings locally with clear ownership.
- Separate persisted values from view state and derived reports.
- Support offline read, edit, and creation for the approved local flows.
- Handle storage errors before presenting a save as complete.
- Keep credentials and private financial values out of logs.

## Acceptance

- A saved local record remains available after relaunch while offline.
- A failed write preserves the draft and states that the record was not saved; it does not change displayed account totals.

## Dependencies and decisions

Depends on the chosen money and record contracts. Persistence technology, encryption, file protection, retention, and backup coverage remain open. Use fresh development stores for the current design. This planned feature authorizes no schema migration, legacy decoder, compatibility adapter, or deletion of existing local data.
