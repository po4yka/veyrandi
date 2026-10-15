## Why
The installed Note editor ignores the keyboard Done command because its text field does not participate in the form focus state.
## What Changes
Bind Note to the same native focus state as amount input. Preserve entered note and amount, keyboard toolbar and saved command.
## Capabilities
### Modified Capabilities
- `app-navigation`: Record entry keyboard dismissal.
## Impact
Native entry form and the real saved/search/correction UI regression. No schema or dependencies.
