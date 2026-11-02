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
