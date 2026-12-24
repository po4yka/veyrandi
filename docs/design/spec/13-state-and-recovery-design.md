# 13. State and recovery design

This file holds section 13 of the [Veyrandi design](../../../DESIGN.md) router.

| State | Required presentation and next action |
| --- | --- |
| No transactions | Explain the selected period and offer Add or supported import |
| Missing comparison inputs | Name the missing basis and open its optional setup |
| Unsupported or stale statistics | Show availability/freshness and retain ordinary reports |
| Chart has too little data | Show exact available values; avoid a fabricated trend |
| Loading | Keep the block frame with static placeholders; no figure and no zero stand in for the value; the latest input wins; the Lumen hero placeholders pulse (section 10) |
| Load error | Name what did not load, keep the last good values with their time, and offer Retry |
| Partial data | Show the exact available values with the word Incomplete and the reason, for example the count of records without a rate; no fabricated total |
| Stale rates | Show the cached rate with its date, for example "cached rate, offline"; a total that uses it carries "≈" (Number display, section 2) |
| Offline | Distinguish usable local data from queued or unavailable operations |
| Syncing | Show a quiet progress state in the space menu or Settings; content stays usable and does not move |
| Waiting to sync | Say that local changes are saved on this device and wait for a connection; no error color |
| Sync paused | Name the reason, such as low power or a closed lock, and offer the action that resumes it |
| Sync conflict | Name the records in conflict, keep both versions until the person chooses, and never apply one silently |
| Permission denied | Explain the affected route and keep alternatives available |
| Capture uncertain or duplicate | Keep a reviewable draft with source and corrections |
| Save/apply failure | Preserve unsaved work and show actual saved/unresolved results |
| Shared access changed | Explain scope and permissions; retain recoverable pending work |
| Hidden or locked data | Safe placeholders, accessible state, deliberate reveal/unlock |
| Empty context | Name the context and offer Add or Link existing records |
| Canceled task | Return to the prior context without falsely reporting success |

**Owner decision (2026-11-22):** an empty state or an error of the whole screen
sits on the open page, with no veil. An empty state of one block stays in the veil
of that block ([section 9](09-visual-system.md#surfaces-glass-and-light)).
**Owner decision (2026-12-24), exception:** the Plans page without plans keeps
its card, because the card holds the actions and becomes the first plan row
([native-plans](../../specs/native-plans.md)).
