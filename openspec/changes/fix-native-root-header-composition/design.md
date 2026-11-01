## Context

The Xcode 27.1 run on Main 18027b1 stops the Russian Search diagnostic while writing a drag observation: reading identifier resolves the missing transaction before the bounded reveal can continue. Read the identifier only when the element exists; otherwise record an explicit unrealized-control marker. Preserve all native movements, limits, geometry, exact result and query checks. This repairs diagnostic evaluation, not Search filtering or result acceptance. The complete original Russian method remains required on the current toolchain.

Source baseline: Main 4ff21edae019052fbc853727b449821494581116, including captured working-tree DESIGN and handoff preimages. Reference: docs/design/mockups/root-screens.html at that revision plus the owner's accepted 2026-10-16 header decision. The mockup remains a visual reference; native acceptance is outstanding.

## Goals / Non-Goals

Add a reachable native space command while preserving the Overview composition, example exit, local search state and existing controls. Do not introduce another environment key, hoist search state, replace the root scroller, move service composition, alter private data or weaken a test.

## Decisions

A concrete NativeRootHeader child reads the existing nativeRootHeader app value. It composes a noninteractive container around SpaceMenu and keeps the inherited banner outside the search condition. List roots use a native Section header; Overview uses its existing VStack. The header layout uses accessibility containment so the Menu owns its accessible control. RootChrome continues to own title and toolbar, with plain inline subtitle in RootToolbar. App/NativeAppView's writer and empty/setup-state safeAreaInset remain untouched.

An environment writer inside RootChrome cannot change @Environment reads belonging to the root that returned that modifier. Capital has a separate descendant consumer, making that incorrect composition inconsistent across roots. The concrete child removes that direction dependency without adding a key.

## Deviations

- The old toolbar largeSubtitle Menu becomes the explicitly approved native scroll header. The collapsed title retains a plain space subtitle.
- Overview remains a ScrollView with its current financial blocks and natural header alignment. List roots retain native section semantics.
- Mockup switching/New space/Join commands remain outside the one-current-space native contract.

## Validation

The public boundary is installed native UI: retain all four original SpaceMenu geometry/audit methods, all eight symmetric probes, real checked-space and Settings commands. Add demo/non-demo all-root assertions and Transactions search assertions proving Menu disappears while the independent example banner remains, then returns on close. Parent owns those fixture changes.

The two example-data journeys run as separate English and largest-Russian XCTest methods in the existing header support file. The original ten-case iPad lane keeps every original method and assertion. The owner-approved `correct-native-empty-search-framing` exception moves only the empty Transactions result assertion in the shared chrome helper after its existing single native Close and bounded root reveal; the exact text, timeout, Search/keyboard/hidden-Menu/Close checks and both poses remain. This does not qualify empty-result readability with the keyboard open. The header qualification selects the four strict Menu methods, two existing accepted-content toolbar methods and both complete example journeys. Each example method keeps both orientations, all five roots, active Search with its keyboard, disclosure expansion and collapse, the real exit and retained exit after relaunch. This isolates the additional work from the iPad lane's unchanged execution cap; it does not omit a journey from normal discovery or acceptance.

A lightweight structural regression may protect environment ownership and native insertion contracts, but is not runtime TDD or visual acceptance. No heavy build, rendering or Simulator work is authorized in this preparation. Compilation, native red/green, matched visual comparison, critique and composed checks remain required before completion.

## Risks

The measured nested AX ownership fix has not been established for the current Overview build. Preserve all original native assertions and negative results. The independent banner must keep its action identity and disabled environment. No accepted provider or cloud outcome follows from header work.

## Contract reconciliation and consolidation order

The complete MODIFIED blocks supersede only placement wording in Active space is visible, Root toolbar, and Space menu. All original scenarios and unrelated clauses remain; earlier implementation measurements and observations retain their historical scope.

The original app-shell addition in add-app-navigation-shell is still active, and no consolidated openspec/specs/app-shell/spec.md exists yet. Consolidate that addition before this MODIFIED delta. This dependency does not authorize archiving incomplete work or closing native validation tasks. The new app-content ownership requirement remains ADDED.

## Current-geometry visibility after native lifecycle events

The original Native79 Transactions roundtrip fails at the partial rest: the actual Menu extends27⅔ points into the native viewport and its own44-point label extends17⅔ points, while the inline subtitle is already present. Actual rotation captures also show the duplicate. The child currently has independent geometry and onDisappear writers; the latter can latch false while a previously positive geometry projection stays unchanged. The bounded replacement publishes the current finite positive-intersection geometry directly through a noninteractive background preference and keeps only the existing root preference state. Unknown geometry cannot prove the Menu has left. No layout,44-point target, source content, Search or activation contract changes. This removes the independent lifecycle latch; original exact runtime qualification is still required before claiming the cause is resolved.


## Actual native List host geometry (2026-10-18)

Native91 establishes the remaining cause: every Menu leaf lookup of the named ancestor bounds returns nil across the native List host. The conservative branch therefore publishes visible=true even when the actual44-point control is at global y46..90 and completely behind native navigation. The root itself reports the correct unobscured viewport at(0,116,402,675). Those bounds already exclude the top and bottom chrome; applying safeAreaInsets a second time would be wrong.

Pass the original Menu geometry through the existing preference boundary in actual window coordinates and resolve the root's own bounds in that same coordinate plane. Keep positive intersection, conservative invalid-geometry handling and the root's single visibility owner. Do not require named coordinate-space lookup across the native List cell, add an environment key, change a List/ScrollView, inset the measured root twice, or use UIScreen. Preserve the original partial, covered, return, Search, activation and rotation checks. Remove temporary geometry diagnostics before qualification.

## Reconstructed example Search qualification — 2026-10-17

The prior ignored candidate and native artifacts were externally removed. Reconstruct the fixture from committed d3734e9ee8b61d4540d1cc1ef9235039c4089d6f and retained source text in a separate managed worktree. This is new source requiring fresh validation; no deleted manifest, former helper hash or native outcome proves these bytes. Do not alter production, project registration or Main for this reconstruction.

Keep two complete example journeys: English/default and Russian/largest text, all five roots, Portrait and Landscape Left, independent banner and native Menu, real Search, exact unique amount query (30.80/30,80), event identity 76657972-616E-4469-8076-000000000084, exactly one result and selected Transactions. Reach lazy result rows toward the end and reposition the banner/disclosure independently. Keep the native viewport excluding bars and keyboard, eight movements, positive44-point drag floor,80-percent/44-point-interior caps and0.05-second press duration. Record bounded test-process uptime and target/viewport geometry around each unchanged drag.

At accessibility sizes, require one enabled, hittable, full-window native image-containing disclosure control. Assert actual exit content absent before expansion, present/enabled/reachable after one activation, absent after one collapse activation, and present after re-expansion before the real exit. Do not depend on the framework image identifier collapsed or its language. This changes an unqualified diagnostic fixture assumption, not product behavior. The original failure remains historical; a localized image identity was not established from its incomplete result. Public content visibility and actionability remain required.

Before native Return, require keyboard, hidden space Menu and sole Close; after Return, require keyboard dismissal, exact query, real matching record and root. Disclosure interaction need not preserve keyboard focus. After all result/exit checks, an explicit native field tap may restore focus for the separate Close contract, followed only by passive query/root checks and Close. Closing and reopening must clear prior query and remove the localized Clear search and filters action before typing again; do not guess a platform placeholder value. Reopened query is submitted and the same real result checked before final focus/Close. The actual example exit and its persisted setup state after relaunch remain required.

Add one Russian/largest Landscape Left Transactions-only diagnostic in the same registered class, omitting unrelated root visits and the second pose only for minimization. It preserves every Search/disclosure/Close/exit/query/result postcondition above. Original native1200 bounds/default diagnostics and required complete journeys remain. Preparation/format/spec checks are not production TDD, a repair or native acceptance; all pending tasks stay open.

## Independent example poses — proposed fixture isolation

The combined run's complete Russian journey reached the unchanged1800-second command cap without a body result. Repeated60-second XCTest animation-idle waits began after reopening Search in Portrait and continued in Landscape. A bounded parent-owned one-second sample observed the main thread idle at that instant; it does not establish the missing animation notification's cause or the full interval. Retain that failed same-process result.

After every Portrait assertion has passed, terminate and relaunch unconditionally with the identical arguments and real isolated store before starting Landscape. Do not retry an action or a failed pose. Both poses retain every root/Menu, submitted-query/result, disclosure and Close/reopen assertion. Keep the actual example exit and its persisted personal setup proof once after both poses. The original iPad rotation/navigation methods keep their continuous app lifetime. This is a fixture-isolation experiment, not a product or SDK fix; new native qualification remains required.
