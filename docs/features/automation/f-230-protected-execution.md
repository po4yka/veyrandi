# F-230 — Protected action execution and target policy

Status: Planned.

## Purpose

Keep finance actions inside approved device, authentication, and foreground boundaries.

## Scope

- Set each action's authentication, supported modes, data protection, and minimum OS. Never rely on permissive platform defaults for sensitive content.
- Conditionally restrict iOS 27 app/intent/widget execution processes. This controls code placement, not model recipients or the entire user workflow's network use.
- Distinguish system trigger confirmation, locked-running settings, action authentication, and app confirmation. They are separate requirements.
- Recheck access before writes and output. Denied unlock or unavailable protected storage stops or defers safely without leaking amounts.

## Acceptance

- Allow Running When Locked cannot bypass app authentication or unavailable protected data.
- An unattended action needing UI never reports a saved record before completion; it returns a defined blocked or deferred outcome.

## Dependencies and decisions

Uses F-071–F-077, F-089, F-224, F-231. Specify foreground handoff, execution targets, lock policy, and entity-query/output protection independently. See [automation contracts](../../automation/action-contracts.md) and [platform eligibility](../../automation/platform-capabilities.md).
