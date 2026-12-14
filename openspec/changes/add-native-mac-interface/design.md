## Context

The Mac target has about 3,000 lines of Swift in `Mac/`. It links Core, Application, Persistence, and Integrations, and the lint rule `mac-ui-import` stops an import of `VeyrandiUI`. Its views use standard controls and none of the design system.

`VeyrandiUI` has 839 Swift files. 682 of them are inside `#if os(iOS)` as a whole file. Counts by search on 2026-12-14, not by a build:

- 24 files use a UIKit symbol.
- About 100 of the files inside the iOS condition declare no view. They hold form state, drafts, formatting, and layout math.
- `NativeLedgerSession`, the object through which 295 places of the iOS views read and commit, is outside the condition. The Mac app has its own copy of that role in `MacLedger` and `MacEntrySession`.
- The color sets, the Geist fonts, and the 70,000-line string catalog are resources of `VeyrandiUI`. `Lumen`, the token namespace, is inside the condition.

The results that a screen shows (Overview, Planning, Capital, Analysis projections) are in `VeyrandiApplication` and build on macOS.

## Goals / Non-Goals

**Goals:**

- A Mac interface built from Mac views, with the window, menu, keyboard, and pointer conventions of macOS.
- One look and feel through shared elements, not through a copy of them.
- The same financial result on both apps for the same book.

**Non-Goals:**

- Mac Catalyst, or the iPad app on the Mac.
- A Mac view for each catalog feature in this change. DESIGN.md section 17 lists the candidates that the Mac app does not need.
- Mac distribution, signing, and notarization.
- A change to the iPhone and iPad behavior.

## Decisions

**The Mac views stay in the Mac target and never import `VeyrandiUI`.** The rule `mac-ui-import` stays. The alternative, to let the Mac target import `VeyrandiUI` and use only its platform-neutral part, puts the iPhone shell, its routes, and its sheets one import away from each Mac view, and the first deadline would use them. A compile boundary keeps the owner decision true.

**One new module holds what both apps share.** Working name `VeyrandiPresentation`. It depends on Application and Core. `VeyrandiUI` and the Mac target depend on it. It holds:

- the design tokens: the color sets, the Geist fonts with their registration, `VeyrandiTypography`, the `Lumen` values, and the motion tokens;
- the visual elements that carry the identity and need no platform shell: the amount text, the chart marks and chart style, the category and account marks, the summary sentence and its chip, the light, and the veil;
- the book session (`NativeLedgerSession`) and the state that a form or a list needs with no view: drafts, validation, the record query, and formatting.

A file moves when a Mac task needs it, with its tests and its strings. There is no bulk move first. A file that moves loses its `#if os(iOS)` and must build for macOS 26. The alternative, to put these files in Application, would give Application a SwiftUI and resource dependency that the CLI also links.

**The Mac app uses the shared book session.** `MacLedger` keeps what is Mac only: the book registry, the mount of a book in the sandbox, the sync panel state, and the agent files. Reading and committing records go through `NativeLedgerSession`, so entry validation, the retained command review, and drafts are the same code on both apps. `MacEntrySession` goes away.

**State ownership.** The session of a book is one object for all windows of that book, as `MacLedger` is today. A window owns its sidebar selection, table selection, sort order, search text, period, inspector state, and draft, and restores them through scene storage. The agent process writes through a second store handle; the existing refresh notification (`MacLedgerRefresh`) stays the way a window learns of it.

**Undo uses the undo manager of the window.** Each registered action calls the same Application command that the undo banner of iPhone calls. The undo manager holds no record data, only the identifiers that the command needs.

**Strings.** A string of a shared element moves with the element into the catalog of the shared module. A string of a Mac view is in `Mac/Localizable.xcstrings`. The same thing has the same name in both catalogs; the task that adds a Mac string checks the iOS name first.

**Deployment target.** macOS stays at 26.0. A shared file that needs a newer API uses an availability condition, as AGENTS.md allows for an API newer than the targets.

**Test boundaries.**

- The shared module: `swift test` on the Mac host covers state, validation, formatting, and layout math. The moved tests keep their assertions.
- The Mac app: the desktop UI tests of `MacUITests/` cover each destination with an isolated book, through `tools/test-mac.py`.
- Parity of results: one test opens a synthetic book and compares the totals that each Mac page reads with the Application projection that the iOS page reads.
- Images: this change adds no Mac snapshot lane. A changed Mac screen is reviewed in the running app in light and dark appearance, and with Reduce Transparency and Increase Contrast.

## Risks / Trade-offs

- A second set of views has a lasting cost: each new feature needs a Mac view and an iOS view. → The shared module carries the logic, and the feature catalog states for each feature whether the Mac app has it.
- Logic that sits inside an iOS view must come out before the Mac can use it. 23 iOS view files commit to the book directly. → Each destination task starts with the extraction of the logic that it needs, and the iOS tests of that view run again.
- A move of resources out of `VeyrandiUI` touches `Bundle.module` lookups in many files. → Move the color sets and fonts in one task with the snapshot comparison of the iOS app as its check.
- The light and the veil are measured on iPhone and iPad only. Their legibility over a table and their cost in a large window are not known. → The prototype task measures both before a production view uses them.
- The design defaults of section 17 are not owner decisions. → The first task is a SwiftUI prototype, and the owner selects a variant before the window is built.

## Open Questions

The open points of DESIGN.md section 17: the place of the entry form, the table surface, the sidebar parts, the text styles, the shortcuts, and the features that the Mac app leaves out.
