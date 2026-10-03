# J-046 — Display privacy across application and system surfaces

Status: Planned.

## Goal and linked features

Keep a user's financial display choice consistent when the application moves between foreground and system surfaces. Linked features: [F-066](../../features/experience/f-066-reminder-controls.md), [F-077](../../features/experience/f-077-private-display-lock.md), [F-084](../../features/experience/f-084-home-lock-widgets.md), [F-085](../../features/experience/f-085-system-entry-search.md).

## Preconditions

A synthetic book has one expense, an upcoming service event, a configured widget, and a query shortcut. The chosen privacy policy defines what each surface may reveal.

## Main path

1. Enable private display in the application and review which labels and amounts will be concealed.
2. Background and lock the application. Inspect the application switcher image, widget, and event notification.
3. Run the query shortcut under the same device-lock state. Confirm that its response follows the approved privacy and authentication policy.
4. Return to the application, complete the permitted unlock path, and inspect the same book and event without losing navigation context.

## Result

Each surface reveals only the permitted content. A widget or shortcut cannot use stale authorization to expose a concealed amount. Authentication restores the intended view without changing financial values.

## Recovery and alternatives

Unavailable biometrics use the approved fallback. A denied notification or unavailable system action provides an application route. Cached content uses the same privacy policy or a safe unavailable state.

## Selected defaults and activation gates

Default to normal opening with optional device-authentication lock, protected snapshots and quick value hiding. Lock policy covers accessibility, widgets and cached outputs. Key access/recovery follows the security contract; a custom numeric passcode requires its own verified implementation.

Follow [F-077](../../features/experience/f-077-private-display-lock.md) and the
[product baseline](../../product-decisions.md). Synthetic steps are acceptance
inputs; conditional provider/security routes need observed evidence.
