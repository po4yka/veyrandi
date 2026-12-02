## Context

Financial dates have no time zone. The existing Mac UI turns a financial day into local noon. Some zones skipped a complete day. The test plan also exercises different store behavior in Debug and Release.

## Decisions

Use a fixed zone to render the original day on both Mac surfaces. Keep dates of real instants local. Probe the agent entry point of both packaged apps without any token. Check the SDK result counts and private handoffs separately.

## Risks / Trade-offs

Desktop window tests need an interactive Mac session. The product probe runs without a window or cloud credentials.

The desktop review also decodes wire metadata through the agent JSON value type. A fractional timestamp must remain a number. Exact integer fields must keep their original integer precision.
