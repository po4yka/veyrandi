# F-075 — Scoped data deletion

Status: Planned.

## Purpose

Make record and account deletion precise across local and shared storage.

## Scope

- Separate deleting a record, leaving a space, deleting an owned space, and deleting service data.
- Preview affected records, attachments, backups, devices, and members.
- Require explicit confirmation for irreversible deletion.
- Expose whether cloud deletion is pending and what local removal covers.
- Explain that uninstalling the app does not establish cloud or provider deletion.

## Acceptance

- Leaving a shared space removes access without deleting another member's source records.
- A failed cloud deletion shows its pending scope and retry path; it does not report complete deletion or erase unrelated containers.

## Dependencies and decisions

Depends on F-070, F-072 through F-074, and F-078. Decide recovery windows, backup retention, remote propagation, ownership authority, and deletion of identifiable support data. No blanket deletion or destructive action is authorized by this planned document.
