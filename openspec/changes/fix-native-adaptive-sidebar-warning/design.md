## Context

AppShell uses one sidebar-adaptable TabView and requests sidebar placement. The closed numeric candidate retained a state-update runtime warning in all six native results. Its minimum largest-Russian Transactions Search method passed with one exact test and no skips. This is a matched behavior and warning baseline; it does not identify application code as the warning's source.

## Decision

Compare only `.defaultAdaptableTabBarPlacement(.sidebar)` with `.automatic` in production. Preserve the native container, selection binding, sidebar header, destination stacks and sheet ownership. Keep native interactions, warnings, screenshots and exact test inventory. Do not suppress a warning or replace a native action with a handler call.

Automatic placement is a candidate until actual portrait and landscape views establish that native sidebar navigation remains available and the selected destination and stack survive. DESIGN.md section 7 and the app-shell contract still require native sidebar navigation on iPad. If the comparison removes that capability, reject it; a warning reduction alone is not acceptance.

## Verification

Repeat the unchanged minimum largest-Russian submitted Search method. Its query, real record identity/count, selected root, native Return, disclosure, Close, exit and relaunch assertions remain. Require an empty SDK runtime-warning inventory, separately from the test-body result. Then qualify the two complete example/Search journeys and the existing iPad navigation lane, inspect actual native captures, and run applicable source, compiler and build checks.

Budget input completion is a separate change. Its parser, field values and footer are unchanged by this comparison. The Add accessibility failure is also separate and remains enforced.

## Positive sidebar capability gate

The all-destination regression must positively open and use the native iPad sidebar in each existing pose. Top tabs alone do not prove sidebar support. After the original `assertShellTabs` call, detect visible sidebar cells by their native cell identity, hittability and vertical arrangement. If absent, match the native sidebar toggle with the existing case-insensitive public identifier predicate (`identifier ==[c] %@`, `ToggleSidebar`) used by `selectShellRoot` and `assertShellTabs`, then tap it once. The retained native hierarchy spells this identifier `ToggleSideBar`; this spelling difference does not authorize another locator or a repeated tap. Require five native cells matched uniquely by their complete English labels, complete window containment, vertical order and the expected Analytics selection. Retain the actual open-sidebar screen, activate Capital through its cell once, and require actual Capital content and Capital selection. Keep every original assertion and apply these additional checks only on iPad. No alternate locator, repeated toggle, sleep or production change is authorized.
