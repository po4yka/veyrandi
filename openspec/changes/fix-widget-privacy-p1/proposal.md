# Widget privacy repair

## Why

The widget mockup exposes an original-currency balance and a spending status in
hidden mode. StandBy also shows amounts without the Lock Screen surface permission.
The design text overstates the protection supplied by system privacy redaction.

## What Changes

- Hide original-currency account subtitles before producing widget content.
- Remove spending pace information from generic and hidden Lock Screen output.
- Apply the Lock Screen surface permission to StandBy, including night mode.
- Correct the system-redaction explanation in DESIGN.md.
- Add regression tests and record observed results for each repair.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. This restores the existing financial presentation requirement in
`development-workflow`, DESIGN.md section 12, and F-077/F-084. It adds no native
feature or spec-level behavior. The change uses `skip_specs: true`.

## Impact

Only the widget HTML artifact, its focused tests and handoff, design wording, and
these change records are affected. No dependency, entitlement, store, application
code, or external service changes. Each of the four defects gets a separate commit
on main. Push is outside this request.
