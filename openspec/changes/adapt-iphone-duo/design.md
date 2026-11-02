# Design

## Native first-account fixture visibility

Closed-display inspection shows that the software keyboard and the fixed Create
account bar can obscure the opening-balance field after the account name is
entered. The Duo acceptance drivers must expose that field with real form
scrolling before one tap and input. Calculate the visible form viewport from
the actual window, navigation bar, keyboard, and save control. Require full
field containment and hittability. Bound geometry-based drags and retain the
observed frames on failure. Do not retry taps, substitute direct model writes,
or relax accepted-account and retained-value assertions.

At the largest Russian text size, the fixed Continue action can cover the EUR
currency row before the account form opens. Apply the same visible-control
contract to that row, with the actual Continue control as the lower boundary.
After one visible currency selection, wait for the real Continue action to be
ready before one tap. Reuse the measured native arrangement helper for both
current control types; do not keep a duplicate field-only path.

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

Entry toolbar commands must also supply semantic titles and symbols. The actual
Closed Duo largest-Russian test found no Cancel in the complete accessibility
tree, including after one Done dismissed the keyboard and retained `12,`.
The [Apple vertical-bar talk](https://developer.apple.com/videos/play/tech-talks/111462/)
explains that text-only items remain horizontal, while a title and image allow
the system to select the bar axis. Use native Labels for Cancel (`xmark`), Choose
method (`square.grid.2x2`), and saved Done (`checkmark`). Preserve their localized
Text.shell titles, placements, actions, and identifiers. Do not force a bar axis,
add offsets, or replace the navigation container.

The root-screen handoff at commit `cb83770d`, Records and entry and Native Add
full-screen presentation, supplies the task and draft rules. Native symbol
representations are the platform adaptation allowed by DESIGN.md sections 2 and
6; the horizontal HTML chrome is approximate. No task or dismissal rule changes.
Use the installed-app before-focus, focused-amount, and after-Done regression;
retain native images and AX receipts and inspect both bar axes.

Measure actual touch activation separately from a button's AX visual frame.
Native labels exposed 38 pt AX frames, while real taps near all corners of a
44 pt square activated the intended command. The regression therefore tests
the 44 pt touch area through actual draft dialogs and Keep editing, with exact
raw-input retention and keyboard-state restoration in all three phases. It
does not infer a larger target from an expanded rectangle alone.

A separate largest-text Duo customization test passed with its existing native
Cancel and Done labels. The source audit's other text-only toolbar items are
not confirmed defects. Preserve those presentations; do not perform a blanket
symbol replacement based only on a source pattern.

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

The search audit must use the observed native presentation. On compact reference
iPhone 17, scrolling moves the large title to y=-217.667 while the native search
field and Close remain visible and usable. An AX element's existence does not
make that offscreen title visible. Assert this native scroll collapse on tab
navigation, retaining the complete-title and sidebar-separation assertions for
sidebar navigation. Both paths must verify the exact query, keyboard, complete
search field and unique reachable Close inside the current window. This is a
test-oracle correction; RootChrome's production behavior does not change.

The native build uses Xcode 27.1 or later (27.1 was 27A9275; the pin is now 27.2,
27B52). Pin native CI to the pinned SDK because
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

The full reference run exhausted the available margin on the system volume:
its active result bundle reached 1.8 GiB with only 2.6 GiB free and most UI cases
still pending. Preserve the interrupted result, then restart with artifacts on
the external volume. Add `VEYRANDI_TEST_OUTPUT_ROOT` to the supported runner,
defaulting to the repository's `.local-output`. Put result bundles, summaries,
test trees, snapshot differences, and a unique per-run command log under that
root. Keep DerivedData separately controlled by `VEYRANDI_DERIVED_DATA`.
Do not change selectors, result assertions, comparison mode, or the machine gate.
Do not add an alias to the old shared log. Test output routing with controlled
commands before the script change; this proves runner behavior, not native UI.

## Compact Add regression found by final acceptance

The full native reference run rejected Add's absent child text on Overview.
A separate installed-app reference iPhone 17 capture confirmed that the painted
horizontal control also contained only the plus. This is a product regression,
not a flattened-accessibility-tree assumption. Preserve the existing toolbar
assertion. Correct how the semantic Label's explicit style reaches the native
button, while retaining the approved image, localized title, vertical adaptation,
and availability gates. Verify the existing all-root toolbar and ink tests and
Duo vertical Add before final-source validation.

The first control-level custom LabelStyle candidate still painted only the
plus. Use native iconOnly/titleAndIcon styles at the control boundary, with a
ViewModifier selecting the representation from the same measured width and
vertical edge. The semantic Label and approved raster remain unchanged.

## Source keyboard while showing the privacy cover

The complete reference E2E run exposed the keyboard and generic suggestions
inside the actual covered App Switcher card. No amount or note glyph was observed,
but the existing app-name-only snapshot contract is violated. Source inspection
shows endEditing(true) is currently restricted to immediate lock. Apply that
existing public operation whenever this coordinator shows the cover, before
making its window visible. Do not add window-level guesses, private APIs,
responder restoration shims, new data flows, or draft writes. Preserve the exact
existing two-cycle Add E2E assertions and root/Settings privacy regressions.
The privacy implementation is unchanged from main before this correction;
its earlier test outcome and the precise OS composition mechanism are unknown.

The real width diagnostic confirms compact width while all three semantic-Label
style candidates still paint an icon alone. Preserve the approved horizontal
composite of image plus localized Text explicitly in that presentation. Use a
native semantic Label for the icon representation in regular-width and vertical
bars. Select these actual presentations from the current width and vertical-edge
environment, sharing title, image and action. This changes no task, action, tint,
font or identity. Do not add an empty wrapper or change a test to conceal the
missing caption. Remove temporary diagnostics before final validation.
