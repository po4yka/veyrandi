# 13. State and recovery design

This file holds section 13 of the [Veyrandi design](../../../DESIGN.md) router.

| State | Required presentation and next action |
| --- | --- |
| No transactions | Explain the selected period and offer Add or supported import |
| Missing comparison inputs | Name the missing basis and open its optional setup |
| Unsupported or stale statistics | Show availability/freshness and retain ordinary reports |
| Chart has too little data | Show exact available values; avoid a fabricated trend |
| Loading | Keep the block frame with static placeholders; no figure and no zero stand in for the value; the latest input wins; the Lumen hero placeholders pulse (section 10); [Waits](#waits) gives the form of each wait |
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

## Waits

**Design default:** each wait on iPhone and iPad has one of these four cases. The
case sets the form, so a page does not jump when its content arrives. This section
owns the rule; other files link to it. The launch, the first load of the Overview,
the app lock, and the Share extension are not in this rule.

| Case | When | Form | Shared part |
| --- | --- | --- | --- |
| A page or a block loads | The content does not exist on the screen yet | Static placeholders in the frame of the content: rows for a list, a figure and a chart area for a block. A map, a file preview, or another page with no known frame has one spinner in its center | `LumenWaitRows`, `LumenWaitBlock` |
| An action runs | A person pressed a button or a row | A spinner in the trailing space of that button or row. The space is reserved, so the size does not change. No row or section appears for the wait. A toolbar button or a capsule has no such space, so the spinner takes the place of its text | `lumenWorking`, `LumenWorkButton` |
| A long run | An import, an export, a restore, or an AI run | A status row with text, and Cancel where the work can stop. The input kind sets the indicator ([section 10](10-motion-and-feedback.md)) | `LumenWaitStatus`, `NativeDocumentRunStatus`, `ThinkingOrbStatusRow` |
| Content changes on the same page | A month or a period changes, or a form saves its draft | Keep the last content with its own title. It accepts no action. VoiceOver does not read an old month or an old chart; after the hold, placeholders replace its text. The fields of a form stay readable | `lumenSlow`, `lumenKept` |

- **The hold is 300 ms** (`LumenHeroMotion.hold`). Before it ends, a wait shows
  nothing. A local save has no indicator: its controls stay in place and accept
  no input until it ends.
- **A person who uses VoiceOver hears the state.** Placeholders are one element
  that says "In progress"; a spinner in a button adds the same words to its label;
  a status row says its text. Use `LumenSpinner`: a bare `ProgressView` has no
  words.
- **The form does not move.** A placeholder has no pulse and no fade, so Reduce
  Motion shows the same form. With Reduce Motion, `LumenSpinner` is a static
  symbol. The exceptions are in section 10: the pulse of the
  Lumen hero, the scan sweep, and the Thinking Orb.
- A placeholder does not show a zero, a real name, or an old amount.
