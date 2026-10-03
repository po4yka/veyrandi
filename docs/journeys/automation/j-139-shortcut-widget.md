# J-139 — Configure a user-selected shortcut widget button

Status: Planned.

## Goal and linked features

Configure a user-selected shortcut widget button. Features: F-229, F-084, F-085, F-230.

## Preconditions

The approved widget exists on supported iOS27. The system shortcut is user-selected and opaque to the app.

## Main path

1. Choose the desired shortcut in the supported widget configuration.
2. Inspect the workflow in Shortcuts yourself; the app cannot certify its contents.
3. Tap the supported widget button and satisfy required system/action authentication.
4. Inspect finance results in the app if its own actions were invoked.

## Result

The widget launches the selected system workflow without promising arbitrary in-app invocation or finance success.

## Recovery and alternatives

Missing selection or unsupported OS preserves an app-owned entry alternative. The launcher cannot create personal triggers, inspect the graph, or silently pass private finance data.

## Decisions

Validate supported widget API use, selection, interaction, lock behavior, and result visibility.
