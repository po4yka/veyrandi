# Finance automation through Shortcuts

Status: partly in the app. The app has App Intents, App Shortcuts, and a Shortcuts
page (F-220 to F-222, F-224, F-225, F-230, F-232, F-236); the other features are
planned. Official sources were reviewed on 2026-10-03. Execution by Siri and by
Shortcuts on a device is not verified.

## Product boundary

Expose small typed finance actions that people can combine in Shortcuts: capture
selected evidence, validate drafts, query exact totals, prepare plans, review
funding, match payments, and export selected reports. The app's financial owners
remain authoritative. A system trigger starts a workflow; it is not proof of a
settled payment or complete financial coverage.

Three components are separate: the app supplies actions and entities; the user
configures a shortcut and its triggers; iOS decides when and how that workflow
can execute. The app does not gain a general notification inbox, bank history,
or control of every personal automation. iOS 27 expands the available composition
surfaces; it does not remove consent, protected storage, or financial validation.

Read [platform capabilities](platform-capabilities.md) for dated source evidence
and exact versions, [action contracts](action-contracts.md) for candidate action
inputs/outputs, and [implementation checks](implementation-plan.md) for privacy,
execution, and validation. Detailed research and source samples remain ignored.

## Accepted product decisions

The [product decisions](../product-decisions.md) select the languages of F-083 and the complete
catalog as the target. Localized action titles and parameters must cover both
languages. There is no operator service to execute workflows while devices are
unavailable. Scheduling and external delivery remain best effort through supported
device/provider routes, with explicit missed and unknown outcomes. Shared workflows
contain templates and opaque references, never financial credentials or space
keys; another person must bind accessible accounts and authorize their own run.

## Feature ownership

| Features | Planned scope |
| --- | --- |
| F-220–F-223 | Typed actions, exact queries, finance entities, pipelines and replay control |
| F-224 | Source profiles, user-guided setup, synthetic test and observed health |
| F-225–F-226 | Selected communication and image/text capture routes |
| F-227–F-229 | Minimal system storage, shared workflow rebinding, optional widget launcher |
| F-230–F-232 | Protected execution, cancellation/undo, and side-effect-free review |
| F-233–F-234 | Intelligent composition and bounded scheduled/contextual recipes |
| F-235–F-236 | Plans, goals, obligations, reports, facts, and export outputs |
| F-237 | Reviewed foreground launch and return through a shortcut URL |

The [feature registry](../features/README.md) contains each description. The
[journey registry](../journeys/README.md) adds J-130–J-149, including typed entry,
notification forwarding, selected communications, screenshots, stateful/shared
workflows, widget use, locked execution, undo, funding, export, and overlap review.

F-019 owns Wallet capture. F-020 owns notification intake. F-021 owns ledger
action behavior; F-022 owns capture reconciliation; F-068 owns setup guidance;
F-084/F-085 own widgets and system discovery. New features extend these paths
without creating another ledger, authorization system, or finance calculator.

## Example recipes

- A selected card tap or matching bank-app notification forwards available fields
  into a traceable draft and duplicate review.
- A selected receipt, screenshot, message, or invoice becomes one or more drafts
  with unresolved fields preserved.
- A time/NFC/app/context trigger opens a review, returns budget information, or
  prepares a plan. Context alone never records a payment.
- A plan action creates an intention; a funding proposal uses existing cash
  assignments; a report action returns a scoped file for a separately selected
  destination.
- An eligible intelligent shortcut explains minimized exact results, while
  generated values and write proposals retain validation and review.

The first implementation must select one bounded journey and specify exact
inputs, confirmation, access, source identity, outputs, and recovery in a spec
of `docs/specs/`. Keep the iOS 27 floor; availability-gate features newer than 27.0. No new
extension, companion target, service, dependency, booking, or payment is selected.
