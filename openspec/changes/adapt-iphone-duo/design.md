# Design

## Context

The active app-shell contract requires one stable TabView and independent stacks.
Current code uses sidebarAdaptable and defaultAdaptableTabBarPlacement, which
controls iPad placement. iOS 27 adds defaultTabBarPlacement for the iPhone.
The deployment floor stays iOS 26.0. Newer runtime APIs require availability checks.

The existing regular-iPad search Close is intentional: ordinary regular-width
iPhones already have a system cancellation control. Do not remove that idiom
condition without observing a distinct native Duo presentation failure.

## Goals / Non-Goals

Deliver native width-based navigation and semantic adaptable actions. Preserve
the existing shell owner, entry sessions, privacy coordinator, and navigation paths.
Do not add a second app, multiwindow support, hinge effects, or speculative layouts.

## Decisions

Apply the iOS 27 placement modifier to the same TabView, using the current
horizontal size class as its value. Keep the existing iPad placement modifier.
Use an availability branch that does not depend on changing width, so changing
width does not replace the state owner. iOS 26 keeps its existing native shell.

Supply Add through a native Label, retaining its localized title and approved
plus image ink. Prefer the system representation when bars become vertical.
Inspect the monogram Settings action rather than replacing approved identity
without observed need. SDK 27.1 APIs cannot compile with SDK 27.0; do not invent
API signatures or use runtime availability to hide missing declarations.

## Public test boundaries

Installed-app XCUIAutomation tests exercise navigation presentation and retained
pages on a dedicated wide iPhone. Existing search, keyboard-entry, toolbar ink,
and app-switcher privacy tests cover the affected user boundaries. Observe the
new navigation test fail before implementing the placement change, then pass.
The semantic Label refactor preserves action behavior; existing installed-app
checks protect action identity, localization, ink, and entry presentation.

Duo pose, vertical bars, active fold, and reserved camera-region acceptance require
Xcode 27.1 and a dedicated Duo Simulator. Ordinary phone or iPad rotation is only
regression evidence. Keep these acceptance tasks open if authenticated Apple
downloads or the required toolchain are unavailable.

## Risks

Sidebar opt-in can affect selection helpers and search presentation on wide
ordinary phones. Inspect actual UI and retain exactly one native search Close.
Toolbar labels can change raster ink or disappear into overflow; compare both
appearances and localized accessibility names. State and privacy implementations
already react to window geometry; change them only for an observed failure.

The Duo manual audit found that active search at regular width and the largest
text size can place the forced large Transactions title behind the native
sidebar toggle. Use the native inline title while this regular-width search is
active. Keep large titles in other states; do not add fixed offsets or hide the
sidebar control. Verify title and control geometry in the installed app,
including the collapsed title after scrolling with an active query. The official
[inline title reference](https://developer.apple.com/documentation/swiftui/toolbartitledisplaymode/inline)
defines the smaller native title in the middle of the toolbar; no custom header
geometry is needed.

## Validation

The installed Xcode is now 27.1 (27A9275). Pin native CI to this SDK because
the vertical-label environment is absent from SDK 27.0. Register a distinct
snapshot environment for iPhone 17 with iOS 27.0 (24A434), built with SDK 27.1.
The installed iOS 27.1 runtime (24A94425) supports only Duo. Use that runtime
for Duo acceptance; do not substitute Duo for the reference screenshot device.
Retain previous image references and never use them as proof for this SDK.
Observe a failing metadata/profile test before updating the build and CI pins.

Run strict OpenSpec validation before behavior edits. Use build-gate for all
compiler-backed checks. Run check.sh, analyze.sh, an unsigned Simulator build,
affected installed-app tests, and the full supported Simulator gate for broad
navigation acceptance. Inspect screenshots. Record exact results and toolchain
limits in evidence.md. Commit only intended files; integrate and push as requested.
