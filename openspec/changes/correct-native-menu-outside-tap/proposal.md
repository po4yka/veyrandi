## Why

The hosted iPad Analytics journey leaves the native Space menu open after its fixed outside-tap coordinate. That coordinate is inside the menu's complete accessibility collection frame, so the fixture does not establish its declared outside-menu action.

## What Changes

- Measure the owning native menu collection, command frames and current native window.
- Capture original PNG, AX and the measured point before one tap outside all those menu bounds.
- Reject invalid or obstructed geometry without tapping; preserve the original ten-second closure assertion and all route/privacy checks.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `test-validation`: physically outside native menu dismissal in installed-app journeys.

## Impact

Only dismissShellMenu and its private geometry support in UITests/ShellUITestSupport.swift. Existing native journeys supply regression coverage. No app source, project graph, retries, timeout changes or new test inventory.
