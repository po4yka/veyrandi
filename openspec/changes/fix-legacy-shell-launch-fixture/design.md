## Context

`AppShell` presents native setup until an account exists. The raw launch helper passes only the caller's arguments. The legacy launch tests pass language arguments and immediately expect the shell. The frozen full native gate at `1b7f3a34` observed both tests fail with “Overview navigation must exist.” Its later consolidated captures show the real Russian Currency setup page in the Russian failure and a startup spinner in the English failure. No retained-store open error was shown. The English startup delay is a separate unresolved boundary.

## Goals / Non-Goals

Goals:
- Establish the accepted shell precondition through real UI controls.
- Isolate each launch case without deleting or migrating retained stores.
- Preserve the same namespace in `launchArguments` for any subsequent relaunch.
- Retain every existing English and Russian shell assertion.

Non-goals:
- Change production onboarding, seed account data, or bypass setup.
- Change the raw launch helper, native setup cases, E2E fixtures, or empty-state tests.
- Record snapshots, filter assertions, or retry failed interactions.

## Decisions

Add `launchAcceptedShell` beside `launchShell`. It delegates launch and teardown to the raw helper, adds one UUID namespace, selects EUR, enters a synthetic account name and zero opening balance, and saves after the existing native-action readiness check. Each required setup control has a bounded assertion. The fixture then requires the real account dashboard before returning the application.

Make only the two launch methods asynchronous so they can await keyboard-aware save readiness. Keep their assertions unchanged.

## Risks / Trade-offs

The fixture adds native setup interactions and therefore execution time. Existing readiness checks bound the waits and retain failure evidence. The Russian path must pass on the actual runtime; source review alone cannot prove localization or keyboard behavior.

## Validation

Use the already observed two launch failures as the regression red. Validate this change before editing Swift. After the active full gate releases its dedicated device, run both unchanged launch scenarios with the new fixture, inspect the retained screenshots and hierarchy, then run the relevant repository checks. Do not credit runtime green until observed.

## Bounded navigation fixture extension

The five `ShellNavigationTests` cases still use the raw fixture and the removed `shell.askAI.unavailable` placeholder. They must use accepted setup and the actual `native.analysis.context` header. Readiness is the existing runtime text or unavailable-reason text; no test forces model eligibility. Root checks use the existing native account list, Planning list/new-budget action, and Analytics cash-flow content. No production metadata is added.

All original stack, Back, rotation, Add selection, localized title, no-alert, and root-toolbar-absence checks remain. This is a test adaptation to existing behavior, not a new product behavior. No old navigation case ran in the interrupted aggregate, so source mismatches are not claimed as observed runtime reds. Draft checks remain unaccepted until real cases run after the startup boundary is resolved.

## Bounded privacy fixture extension

The six `ShellPrivacyTests` methods require the accepted shell before inspecting its privacy commands. Root owns that file separately. Its prepared change only makes each case asynchronous and calls `launchAcceptedShell`; every existing assertion and helper remains unchanged. Main retains its original file until runtime green.

The joint bounded acceptance contains 13 cases: two launch, five navigation, and six privacy cases. It cannot establish full native acceptance or replace the interrupted aggregate. No privacy-menu case ran in that aggregate, so its source mismatch is not reported as an observed runtime failure. The existing rendered-symbol pixel checks and state transitions must remain.
