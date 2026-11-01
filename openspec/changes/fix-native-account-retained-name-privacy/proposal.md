# Proposal

## Why

Account correction copies the accepted name into an unmasked text field. A saved name such as Salary500more can disclose an amount and direction while Hide amounts is active, although the account row, detail and opening are masked.

## What Changes

- Extend the existing hidden Account correction regression with the saved financial name and pre-focus native captures.
- Require the saved name to stay absent before focus and after focus alone, without changing raw account identity or the existing opening correction and failure journey.
- Observe that native failure before changing production. Then use the existing retained-name projection for the Account editor and qualify the same regression.
- Preserve the raw retained name when the hidden field sends its initial empty display value. Apply this rule in the shared projection, while keeping deliberate deletion after replacement input and all visible edits available.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ledger-models`: Retained Account correction names follow hidden display privacy without changing accepted data or command authority.

## Impact

The native regression is NativeCapitalTests/testHiddenAccountDoneAndFailedSaveKeepOriginalOpening. The fix covers NativeAccountCorrectionForm and its shared NativeRetainedNameInput projection. The existing parameterized NativeRetainedNameInputTests cover the initial empty update, exact replacement and deliberate deletion for Account and other retained owners. No native assertion, schema, storage format, dependency, financial calculation or provider authority changes.
