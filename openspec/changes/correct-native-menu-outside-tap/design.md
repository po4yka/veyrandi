## Context

CI 39482273595 attempt 1 iPad: the Analytics native-navigation journey failed because Settings stayed visible after dismissShellMenu. Original PNG E4C7002A and AX 6F347117 show a window of 834 by 1210 points and a visible popup at (40,148,224,109), but its owning CollectionView spans (40,148,224,1210). The fixed normalized point (0.1,0.7), or (83.4,847), falls inside that complete collection. Subsequent original AX attachments retain Settings at (40,211,224,38). The underlying native hit-routing cause is not established.

## Decisions

Require one owning collection containing the actual item and finite positive window, collection and command frames. Use the complete measured collection and all command frames, clipped to the window, as a conservative exclusion rectangle. Choose the center of the largest remaining rectangular strip inside the window, inset one point from its edges. Require that point to be outside the original complete collection and every command frame. If no safe point exists, capture the original window screenshot and AX with geometry and fail without tapping.

For valid geometry capture the same original evidence plus the point, then send one native window-relative tap. Keep waitForNonExistence(timeout: shellTimeout), the existing ten-second bound. Do not choose a command, use Escape, retry, enlarge waits or change menu implementation. Existing root selection, content, privacy and stack assertions remain unchanged.

The geometry is fixture arrangement, not a product correction or proof of a framework defect. The hosted public failure is the observed RED. Current native acceptance requires the same iPad journey and existing all-root menu journeys, including original closure checks.

## Risks / Trade-offs

A conservative bounding rectangle can leave no safe strip even when irregular empty space exists. Fail closed in that case rather than infer a hit target. Native event routing may still reject a geometrically outside tap; preserve that failure and its evidence. A source check cannot prove native dismissal.

## Native status area is outside the dismissal surface

The current fixture is `ShellMenuGeometry.outsideTarget` with the presentation viewport from correct-native-validation-execution. On the phone at the largest English and Russian text sizes it chooses a target centered at (201,31), inside the system status area above the native root navigation bar at y62. The earlier strip fixture chose (201,31.5). The menu viewports (8,62,370,874) and (24,62,370,874) extend below the 402x874 window, so the top band was the only complete 44-point band.

Bind exactly one navigation bar in the same window whose identifier is an English or Russian root title. The tap surface is the window below the measured top of that bar. Below the bar these viewports leave only 24-point and 8-point side bands. On 2026-11-02 the owner accepted a narrower target for this case: when no outside band holds a complete 44-point target, use the largest outside band inset by one point from each edge, at most 44 points in each dimension. A complete 44-point target stays preferred. No status-area tap, command choice, retry or wait increase is allowed. A missing, ambiguous, invalid or out-of-window bar fails before the one original tap.

## Absorbed: correct-native-menu-audit-fixtures (2026-11-02)

### Proposal

#### Why

Five existing Menu and semantic-audit fixtures still launch without accepted first-account setup. The Russian sheet fixture also expects an obsolete unavailable message instead of the current Manual chooser.

#### What Changes

- Reach a fresh accepted shell through real native setup in the five existing methods.
- Select Overview before commands that depend on its toolbar and preserve all Menu and audit assertions.
- Require the actual Russian Manual button and its localized title.

#### Capabilities

##### New Capabilities

None.

##### Modified Capabilities

- `test-validation`: accepted native setup for the remaining Menu fixtures.

#### Impact

Only the five named methods and their shared audit helper in ShellAccessibilityTests.swift and ShellSheetTests.swift. No production, graph, audit-type, threshold, baseline or test inventory change.

### Design

#### Decisions

Use the existing asynchronous launchAcceptedShell helper, which saves a synthetic first account through native UI in a fresh store. Select Overview explicitly before commands that assume its toolbar. Keep all five existing method names and update only their signatures/setup and the shared audit helper. The English all-root Menu journey still visits every root before selecting Overview for Settings.

The Russian sheet journey must assert the actual native.entry.manual button and its complete localized title, Вручную. It must not remove the Add assertion or retain obsolete unavailable-feature copy. All four semantic audit types, selected-space/checkmark/two-row assertions, Settings/privacy checks and other fixtures stay unchanged. No production or project graph edit is needed.

#### Evidence boundaries

This is a fixture reachability correction, not new production behavior. Production TDD is not applicable. The current raw-launch mismatch is source-confirmed; no retained exact-method startup red was found in the bounded review. The parent is preparing a separate fresh five-method raw-source run. Its actual outcome and a later corrected run must be recorded without inventing historical red or borrowing unrelated Menu results.

Source formatting and strict specification checks do not prove native acceptance. Complete source and native qualification remain parent-owned and pending. Frozen validation clones are not edited.
