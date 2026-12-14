## Context

The Mac target has about 3,000 lines of Swift in `Mac/`. It links Core, Application, Persistence, and Integrations, and the lint rule `mac-ui-import` stops an import of `VeyrandiUI`. Its views use standard controls and none of the design system.

Counts in `Sources/VeyrandiUI` by a text search on 2026-12-14. They show the size of the work and are not a build result:

- 841 Swift files. 672 start with `#if os(iOS)`.
- 24 files import UIKit.
- 46 files call `commit` or `commitOnce` on the book session.
- `NativeLedgerSession`, the object through which the iOS views read and commit (303 environment reads), is outside the iOS condition. The Mac app has its own copy of that role in `MacLedger` and `MacEntrySession`.
- The color sets, the Geist fonts, and the string catalog (about 70,000 lines) are resources of `VeyrandiUI`. `Lumen`, the token namespace, is inside the iOS condition.

The results that a screen shows (Overview, Planning, Capital, Analysis projections) are in `VeyrandiApplication` and build on macOS.

## Goals / Non-Goals

**Goals:**

- The window, the menu bar, the Settings window, Undo, and Transactions of a Mac interface built from Mac views.
- One look and feel through shared elements, not through a copy of them.

**Non-Goals:**

- Overview with its blocks, Planning, Capital, Analytics, Ask AI, capture from files and devices, and the system surfaces. Each gets a later change.
- Mac Catalyst, or the iPad app on the Mac.
- Mac distribution, signing, and notarization.
- A change to the iPhone and iPad behavior.

## Decisions

**The Mac views stay in the Mac target and never import `VeyrandiUI`.** The rule `mac-ui-import` stays. The alternative, to let the Mac target import `VeyrandiUI` and use only its platform-neutral part, puts the iPhone shell, its routes, and its sheets one import away from each Mac view. A compile boundary keeps the owner decision true.

**One new module holds what both apps share.** Working name `VeyrandiPresentation`. It depends on Application and Core. `VeyrandiUI` and the Mac target depend on it. For this change it holds the color sets, the Geist fonts with their registration, `VeyrandiTypography`, the `Lumen` values, the motion tokens, the amount text, the category marks, the light, the veil, the book session, and the entry and record-query state that Transactions needs. A file moves when a task needs it, with its tests and its strings. There is no bulk move. A file that moves must build for macOS 26. The alternative, to put these files in Application, would give Application a SwiftUI and resource dependency that the CLI also links.

Known obstacles of the move, each with its task:

- `VeyrandiTypography` finds its resources in the bundle named `Veyrandi_VeyrandiUI` and also gives `localizationBundle`, which `App/`, `Widgets/`, and `VeyrandiUI` use for strings. The move separates the two roles: the shared module owns the font and color bundle, and `VeyrandiUI` keeps the bundle of its string catalog.
- `tools/color_tokens.py` writes to `Sources/VeyrandiUI/Resources/Colors.xcassets`. The path moves with the color sets in the same task.
- The light uses the Metal shader library of `Sources/VeyrandiUI/Shaders` and a `UIViewRepresentable` probe (`LumenCoverProbe`). The veil uses a `UIGestureRecognizerRepresentable` (`LumenOpticsHold`) for the touch response. The shader source moves with the light. The probe and the touch response stay in `VeyrandiUI` behind the iOS condition, because the Mac has no light optics.
- The amount text gives its row size as a fixed 17 pt. The Mac row size is an open point of section 17; the move gives the size to the caller and keeps the iPhone value.
- `NativeFinancialDay`, an extension that the iOS views use with the session, is inside the iOS condition and reads the calendar of the device. The Mac keeps `DomainTimeZone` for the day of a record, so that the skipped-day requirement of `app-shell` holds. The move does not take `NativeFinancialDay`.

**The Mac app uses the shared book session.** `MacLedger` keeps what is Mac only: the book registry, the mount of a book in the sandbox, the sync state, and the agent files. Reading and committing records go through `NativeLedgerSession`, so entry validation, the retained command review, and drafts are the same code on both apps. `MacEntrySession` goes away.

**State ownership.** The session of a book is one object for all windows of that book, as `MacLedger` is today. A window owns its sidebar selection, table selection, sort order, search text, period, inspector state, and draft, and restores them through scene storage. The agent process writes through a second store handle; the existing refresh notification (`MacLedgerRefresh`) stays the way a window learns of it.

**Undo uses the undo manager of the window.** An undo step calls the Application commands that exist: `NativeRecordActions.revert` for an edit, with the prior and the edited record, and `restore` for a move to Trash. The iPhone banner has no reversal of an add; on the Mac an add is undone with `trash`. A step keeps the record values that `revert` needs in the memory of its window only, and the window drops its steps when the book is covered or changes. `revert` fails with a conflict when the record is not the edited record that the step saw, and a command carries the expected revision of its record. So a record that changed after the step makes the step fail, and Undo reports that nothing was undone.

**Strings.** A string of a shared element moves with the element into the catalog of the shared module. A string of a Mac view is in `Mac/Localizable.xcstrings`. The task that adds a Mac string checks the iOS name first.

**Deployment target.** macOS stays at 26.0. A shared file that needs a newer API uses an availability condition, as AGENTS.md allows for an API newer than the targets.

**Test boundaries.**

- The shared module: `swift test` on the Mac host covers state, validation, formatting, and layout math. The moved tests keep their assertions.
- The Mac app: the desktop UI tests of `MacUITests/` cover the window and Transactions with an isolated book, through `tools/test-mac.py`.
- The iPhone app: the snapshot comparison after each move of a visual element.
- Images: this change adds no Mac snapshot lane. A changed Mac screen is reviewed in the running app in light and dark appearance, and with Reduce Transparency and Increase Contrast.

## Risks / Trade-offs

- A second set of views has a lasting cost: each new feature needs a Mac view and an iOS view. → The shared module carries the logic, and the feature list of task 1.4 states for each feature whether the Mac app has it.
- Logic that sits inside an iOS view must come out before the Mac can use it. → The Transactions tasks start with the extraction of the logic that they need, and the iOS tests of those views run again.
- The light and the veil are measured on iPhone and iPad only. Their legibility over a table and their cost in a large window are not known. → Task 1.2 measures both before a production view uses them.
- The design defaults of section 17 are not owner decisions, and the requirements of this change follow them where a requirement needs a concrete form. → Task 1.3 updates the requirements after the owner selection, before a production view is built.

## Open Questions

The open points of DESIGN.md section 17.
